#include "flutter_wireguard_plugin.h"

#include <windows.h>

#include <atomic>
#include <memory>
#include <mutex>
#include <queue>
#include <stdexcept>
#include <thread>
#include <cstdint>
#include <functional>

#include "../cpp/name_validator.h"
#include "broker_client.h"
#include "messages.g.h"
#include "utils.h"
#include "underlay_probe.h"

namespace flutter_wireguard {

namespace {

// Cross-thread dispatcher: status callbacks fire on the BrokerClient reader
// thread, but BinaryMessenger is engine-thread-affine. We park each event on a
// hidden HWND_MESSAGE window and post WM_USER; the platform thread's message
// loop drains the queue and calls WireguardFlutterApi::OnTunnelStatus.
class StatusDispatcher {
 public:
  static constexpr UINT kWmDrain = WM_USER + 1;

  StatusDispatcher(flutter::BinaryMessenger* messenger,
                   std::unique_ptr<WireguardFlutterApi> api)
      : api_(std::move(api)) {
    (void)messenger;
    static std::once_flag once;
    std::call_once(once, []() {
      WNDCLASSW wc{};
      wc.lpfnWndProc = &StatusDispatcher::WndProc;
      wc.hInstance = ::GetModuleHandleW(nullptr);
      wc.lpszClassName = L"FlutterWireguardDispatcher";
      ::RegisterClassW(&wc);
    });
    hwnd_ = ::CreateWindowExW(0, L"FlutterWireguardDispatcher", nullptr, 0, 0,
                              0, 0, 0, HWND_MESSAGE, nullptr,
                              ::GetModuleHandleW(nullptr), nullptr);
    if (hwnd_ != nullptr) {
      ::SetWindowLongPtrW(hwnd_, GWLP_USERDATA,
                          reinterpret_cast<LONG_PTR>(this));
    }
  }

  ~StatusDispatcher() {
    if (hwnd_ != nullptr) ::DestroyWindow(hwnd_);
  }

  void Post(BrokerStatus s) {
    {
      std::lock_guard<std::mutex> lock(mu_);
      queue_.push(std::move(s));
    }
    if (hwnd_ != nullptr) ::PostMessage(hwnd_, kWmDrain, 0, 0);
  }

  void PostTask(std::function<void()> task) {
    {
      std::lock_guard<std::mutex> lock(mu_);
      tasks_.push(std::move(task));
    }
    if (hwnd_ != nullptr) ::PostMessage(hwnd_, kWmDrain, 0, 0);
  }

 private:
  static LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    if (msg == kWmDrain) {
      auto* self = reinterpret_cast<StatusDispatcher*>(
          ::GetWindowLongPtrW(hwnd, GWLP_USERDATA));
      if (self != nullptr) self->Drain();
      return 0;
    }
    return ::DefWindowProcW(hwnd, msg, wp, lp);
  }

  void Drain() {
    std::queue<BrokerStatus> local;
    std::queue<std::function<void()>> tasks;
    {
      std::lock_guard<std::mutex> lock(mu_);
      std::swap(local, queue_);
      std::swap(tasks, tasks_);
    }
    while (!local.empty()) {
      const auto& s = local.front();
      TunnelStatus st(s.name,
                      s.state == 2 ? TunnelState::kUp
                                    : (s.state == 1 ? TunnelState::kToggle
                                                    : TunnelState::kDown),
                      s.rx, s.tx, s.handshake_ms);
      api_->OnTunnelStatus(st, [] {}, [](const FlutterError&) {});
      local.pop();
    }
    while (!tasks.empty()) {
      auto task = std::move(tasks.front());
      tasks.pop();
      task();
    }
  }

  std::unique_ptr<WireguardFlutterApi> api_;
  HWND hwnd_ = nullptr;
  std::mutex mu_;
  std::queue<BrokerStatus> queue_;
  std::queue<std::function<void()>> tasks_;
};

std::shared_ptr<StatusDispatcher>& Dispatcher() {
  static std::shared_ptr<StatusDispatcher> d;
  return d;
}

std::mutex& DispatcherMutex() {
  static std::mutex mutex;
  return mutex;
}

std::shared_ptr<StatusDispatcher> GetDispatcher() {
  std::lock_guard<std::mutex> lock(DispatcherMutex());
  return Dispatcher();
}

}  // namespace

// static
void FlutterWireguardPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto plugin = std::make_unique<FlutterWireguardPlugin>(registrar->messenger());
  WireguardHostApi::SetUp(registrar->messenger(), plugin.get());
  registrar->AddPlugin(std::move(plugin));
}

FlutterWireguardPlugin::FlutterWireguardPlugin(
    flutter::BinaryMessenger* messenger) {
  auto api = std::make_unique<WireguardFlutterApi>(messenger);
  {
    std::lock_guard<std::mutex> lock(DispatcherMutex());
    Dispatcher() = std::make_shared<StatusDispatcher>(messenger, std::move(api));
  }
  auto_connect_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "deglitch/autoconnect_native",
      &flutter::StandardMethodCodec::GetInstance());
  auto_connect_channel_->SetMethodCallHandler(
      [this](const auto& call, std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "capabilities") {
          flutter::EncodableMap map;
          map[flutter::EncodableValue("platform")] = flutter::EncodableValue("windows");
          map[flutter::EncodableValue("underlayProbe")] = flutter::EncodableValue(true);
          map[flutter::EncodableValue("nativeBackgroundSupervisor")] = flutter::EncodableValue(false);
          map[flutter::EncodableValue("routeMode")] = flutter::EncodableValue("IP_UNICAST_IF");
          result->Success(flutter::EncodableValue(map));
          return;
        }
        if (call.method_name() != "probeUnderlay") {
          result->NotImplemented();
          return;
        }
        const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
        if (!args) { result->Error("invalid_arguments", "Expected a map."); return; }
        auto getInt = [&](const char* key, int fallback) {
          auto it = args->find(flutter::EncodableValue(key));
          if (it == args->end()) return fallback;
          if (auto value = std::get_if<int32_t>(&it->second)) return static_cast<int>(*value);
          if (auto value = std::get_if<int64_t>(&it->second)) return static_cast<int>(*value);
          return fallback;
        };
        auto hostIt = args->find(flutter::EncodableValue("host"));
        const auto* host = hostIt == args->end() ? nullptr : std::get_if<std::string>(&hostIt->second);
        const int port = getInt("port", 51821);
        const int samples = getInt("samples", 10);
        const int timeout = getInt("timeoutMs", 900);
        const bool allowed_host = host && (*host == "143.198.198.246" ||
            *host == "144.126.237.195" || *host == "167.71.92.239");
        if (!allowed_host || port != 51821 || samples < 3 || samples > 20 || timeout < 100 || timeout > 3000) {
          result->Error("invalid_probe_arguments", "Only published DēGlitch gateways on UDP 51821 are permitted.");
          return;
        }
        auto result_holder = std::shared_ptr<flutter::MethodResult<flutter::EncodableValue>>(std::move(result));
        auto dispatcher = GetDispatcher();
        std::thread([host = *host, port, samples, timeout, result_holder, dispatcher]() mutable {
          auto snapshot = flutter_wireguard::ProbeUnderlay(host, static_cast<uint16_t>(port), samples, timeout);
          flutter::EncodableList rtts;
          for (double value : snapshot.rtt_ms) rtts.emplace_back(value);
          flutter::EncodableMap map;
          map[flutter::EncodableValue("host")] = flutter::EncodableValue(snapshot.host);
          map[flutter::EncodableValue("port")] = flutter::EncodableValue(static_cast<int64_t>(snapshot.port));
          map[flutter::EncodableValue("attempts")] = flutter::EncodableValue(static_cast<int64_t>(snapshot.attempts));
          map[flutter::EncodableValue("responses")] = flutter::EncodableValue(static_cast<int64_t>(snapshot.rtt_ms.size()));
          map[flutter::EncodableValue("rttSamplesMs")] = flutter::EncodableValue(rtts);
          map[flutter::EncodableValue("routeKind")] = flutter::EncodableValue(snapshot.route_kind);
          map[flutter::EncodableValue("platform")] = flutter::EncodableValue("windows");
          map[flutter::EncodableValue("interfaceName")] = flutter::EncodableValue(snapshot.interface_name);
          map[flutter::EncodableValue("error")] = snapshot.error.empty() ? flutter::EncodableValue() : flutter::EncodableValue(snapshot.error);
          if (dispatcher) {
            dispatcher->PostTask([result_holder, map = std::move(map)]() mutable {
              result_holder->Success(flutter::EncodableValue(std::move(map)));
            });
          }
        }).detach();
      });

  BrokerClient::Instance().SetStatusCallback([](const BrokerStatus& s) {
    if (auto dispatcher = GetDispatcher()) dispatcher->Post(s);
  });
}

FlutterWireguardPlugin::~FlutterWireguardPlugin() {
  BrokerClient::Instance().SetStatusCallback({});
  if (auto_connect_channel_) auto_connect_channel_->SetMethodCallHandler(nullptr);
  auto_connect_channel_.reset();
  {
    std::lock_guard<std::mutex> lock(DispatcherMutex());
    Dispatcher().reset();
  }
}

void FlutterWireguardPlugin::Start(
    const std::string& name, const std::string& config,
    std::function<void(std::optional<FlutterError> reply)> result) {
  if (!IsValidTunnelName(name)) {
    result(FlutterError("START_FAILED", "invalid tunnel name"));
    return;
  }
  // Run on a worker thread: launching the broker (UAC + pipe handshake) can
  // block several seconds.
  std::thread([name, config, result = std::move(result)]() mutable {
    try {
      BrokerClient::Instance().Start(name, config);
      result(std::nullopt);
    } catch (const std::exception& e) {
      result(FlutterError("START_FAILED", e.what()));
    }
  }).detach();
}

void FlutterWireguardPlugin::Stop(
    const std::string& name,
    std::function<void(std::optional<FlutterError> reply)> result) {
  if (!IsValidTunnelName(name)) {
    result(FlutterError("STOP_FAILED", "invalid tunnel name"));
    return;
  }
  std::thread([name, result = std::move(result)]() mutable {
    try {
      BrokerClient::Instance().Stop(name);
      result(std::nullopt);
    } catch (const std::exception& e) {
      result(FlutterError("STOP_FAILED", e.what()));
    }
  }).detach();
}

void FlutterWireguardPlugin::Status(
    const std::string& name,
    std::function<void(ErrorOr<TunnelStatus> reply)> result) {
  if (!IsValidTunnelName(name)) {
    result(FlutterError("STATUS_FAILED", "invalid tunnel name"));
    return;
  }
  std::thread([name, result = std::move(result)]() mutable {
    try {
      BrokerStatus s = BrokerClient::Instance().Status(name);
      TunnelStatus st(s.name,
                      s.state == 2 ? TunnelState::kUp
                                    : (s.state == 1 ? TunnelState::kToggle
                                                    : TunnelState::kDown),
                      s.rx, s.tx, s.handshake_ms);
      result(st);
    } catch (const std::exception& e) {
      result(FlutterError("STATUS_FAILED", e.what()));
    }
  }).detach();
}

void FlutterWireguardPlugin::TunnelNames(
    std::function<void(ErrorOr<flutter::EncodableList> reply)> result) {
  std::thread([result = std::move(result)]() mutable {
    try {
      auto names = BrokerClient::Instance().TunnelNames();
      flutter::EncodableList out;
      out.reserve(names.size());
      for (auto& n : names) out.emplace_back(n);
      result(out);
    } catch (const std::exception& e) {
      result(FlutterError("LIST_FAILED", e.what()));
    }
  }).detach();
}

void FlutterWireguardPlugin::Backend(
    std::function<void(ErrorOr<BackendInfo> reply)> result) {
  std::thread([result = std::move(result)]() mutable {
    try {
      BrokerBackend b = BrokerClient::Instance().Backend();
      BackendKind kind = BackendKind::kUnknown;
      if (b.kind == 0) kind = BackendKind::kKernel;
      else if (b.kind == 1) kind = BackendKind::kUserspace;
      result(BackendInfo(kind, b.detail));
    } catch (const std::exception& e) {
      result(FlutterError("BACKEND_FAILED", e.what()));
    }
  }).detach();
}

}  // namespace flutter_wireguard
