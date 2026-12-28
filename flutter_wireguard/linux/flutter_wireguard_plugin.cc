// Linux plugin glue. Bridges Pigeon-generated GObject HostApi vtable to the
// pure-C++ WgBackend, and pushes status events back to Dart via the
// FlutterApi proxy.
#include "include/flutter_wireguard/flutter_wireguard_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

#include <memory>
#include <thread>
#include <utility>
#include <vector>
#include <string>
#include <sstream>
#include <regex>
#include <chrono>
#include <cstring>
#include <stdexcept>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <arpa/inet.h>

#include "messages.g.h"
#include "process_runner.h"
#include "wg_backend.h"

#define FLUTTER_WIREGUARD_PLUGIN(obj)                                        \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), flutter_wireguard_plugin_get_type(),    \
                              FlutterWireguardPlugin))

namespace fwg = flutter_wireguard;

struct _FlutterWireguardPlugin {
  GObject parent_instance;
  fwg::WgBackend* backend;                            // owned (raw)
  FlutterWireguardWireguardFlutterApi* flutter_api;   // owned via g_object
  guint poll_timer_id;
  // Set while a background status poll is running; the GLib timer skips
  // the tick instead of queueing another worker, so a slow pkexec call
  // can't cause unbounded thread growth.
  bool poll_in_flight;
  FlMethodChannel* auto_connect_channel;
};

G_DEFINE_TYPE(FlutterWireguardPlugin, flutter_wireguard_plugin, g_object_get_type())

namespace {

FlutterWireguardTunnelState ToPigeonState(fwg::TunnelStateCpp s) {
  switch (s) {
    case fwg::TunnelStateCpp::kUp:     return FLUTTER_WIREGUARD_TUNNEL_STATE_UP;
    case fwg::TunnelStateCpp::kDown:   return FLUTTER_WIREGUARD_TUNNEL_STATE_DOWN;
    case fwg::TunnelStateCpp::kToggle: return FLUTTER_WIREGUARD_TUNNEL_STATE_TOGGLE;
  }
  return FLUTTER_WIREGUARD_TUNNEL_STATE_DOWN;
}

FlutterWireguardBackendKind ToPigeonBackend(fwg::BackendKindCpp k) {
  switch (k) {
    case fwg::BackendKindCpp::kKernel:    return FLUTTER_WIREGUARD_BACKEND_KIND_KERNEL;
    case fwg::BackendKindCpp::kUserspace: return FLUTTER_WIREGUARD_BACKEND_KIND_USERSPACE;
    case fwg::BackendKindCpp::kUnknown:   return FLUTTER_WIREGUARD_BACKEND_KIND_UNKNOWN;
  }
  return FLUTTER_WIREGUARD_BACKEND_KIND_UNKNOWN;
}

FlutterWireguardTunnelStatus* ToPigeonStatus(const fwg::TunnelStatusCpp& s) {
  return flutter_wireguard_tunnel_status_new(
      s.name.c_str(), ToPigeonState(s.state), s.rx, s.tx, s.handshake);
}

// ---- Async dispatch helpers ----------------------------------------------
//
// HostApi vtable callbacks fire on the GLib main thread. Any blocking work
// (subprocess invocations) must move to a worker thread. We use a small struct
// per call to capture inputs+outputs and bounce the response back via
// g_idle_add so we touch FlBinaryMessenger only from the main thread.

struct StartCtx {
  FlutterWireguardPlugin* plugin;
  FlutterWireguardWireguardHostApiResponseHandle* handle;
  std::string name;
  std::string config;
  std::string error;
  bool ok = false;
};

gboolean StartReply(gpointer data) {
  auto* c = static_cast<StartCtx*>(data);
  if (c->ok) {
    flutter_wireguard_wireguard_host_api_respond_start(c->handle);
  } else {
    flutter_wireguard_wireguard_host_api_respond_error_start(
        c->handle, "START_FAILED", c->error.c_str(), nullptr);
  }
  g_object_unref(c->handle);
  g_object_unref(c->plugin);
  delete c;
  return G_SOURCE_REMOVE;
}

void HandleStart(const gchar* name, const gchar* config,
                 FlutterWireguardWireguardHostApiResponseHandle* handle,
                 gpointer user_data) {
  auto* plugin = FLUTTER_WIREGUARD_PLUGIN(user_data);
  g_object_ref(plugin);
  g_object_ref(handle);
  auto* ctx = new StartCtx{plugin, handle, name, config, "", false};
  std::thread([ctx]() {
    try {
      ctx->plugin->backend->Start(ctx->name, ctx->config);
      ctx->ok = true;
    } catch (const std::exception& e) {
      ctx->error = e.what();
      ctx->ok = false;
    }
    g_idle_add(StartReply, ctx);
  }).detach();
}

struct StopCtx {
  FlutterWireguardPlugin* plugin;
  FlutterWireguardWireguardHostApiResponseHandle* handle;
  std::string name;
  std::string error;
  bool ok = false;
};

gboolean StopReply(gpointer data) {
  auto* c = static_cast<StopCtx*>(data);
  if (c->ok) {
    flutter_wireguard_wireguard_host_api_respond_stop(c->handle);
  } else {
    flutter_wireguard_wireguard_host_api_respond_error_stop(
        c->handle, "STOP_FAILED", c->error.c_str(), nullptr);
  }
  g_object_unref(c->handle);
  g_object_unref(c->plugin);
  delete c;
  return G_SOURCE_REMOVE;
}

void HandleStop(const gchar* name,
                FlutterWireguardWireguardHostApiResponseHandle* handle,
                gpointer user_data) {
  auto* plugin = FLUTTER_WIREGUARD_PLUGIN(user_data);
  g_object_ref(plugin);
  g_object_ref(handle);
  auto* ctx = new StopCtx{plugin, handle, name, "", false};
  std::thread([ctx]() {
    try {
      ctx->plugin->backend->Stop(ctx->name);
      ctx->ok = true;
    } catch (const std::exception& e) {
      ctx->error = e.what();
      ctx->ok = false;
    }
    g_idle_add(StopReply, ctx);
  }).detach();
}

struct StatusCtx {
  FlutterWireguardPlugin* plugin;
  FlutterWireguardWireguardHostApiResponseHandle* handle;
  std::string name;
  fwg::TunnelStatusCpp result;
  std::string error;
  bool ok = false;
};

gboolean StatusReply(gpointer data) {
  auto* c = static_cast<StatusCtx*>(data);
  if (c->ok) {
    FlutterWireguardTunnelStatus* status = ToPigeonStatus(c->result);
    flutter_wireguard_wireguard_host_api_respond_status(c->handle, status);
    g_object_unref(status);
  } else {
    flutter_wireguard_wireguard_host_api_respond_error_status(
        c->handle, "STATUS_FAILED", c->error.c_str(), nullptr);
  }
  g_object_unref(c->handle);
  g_object_unref(c->plugin);
  delete c;
  return G_SOURCE_REMOVE;
}

void HandleStatus(const gchar* name,
                  FlutterWireguardWireguardHostApiResponseHandle* handle,
                  gpointer user_data) {
  auto* plugin = FLUTTER_WIREGUARD_PLUGIN(user_data);
  g_object_ref(plugin);
  g_object_ref(handle);
  auto* ctx = new StatusCtx{plugin, handle, name, {}, "", false};
  std::thread([ctx]() {
    try {
      ctx->result = ctx->plugin->backend->Status(ctx->name);
      ctx->ok = true;
    } catch (const std::exception& e) {
      ctx->error = e.what();
      ctx->ok = false;
    }
    g_idle_add(StatusReply, ctx);
  }).detach();
}

void HandleTunnelNames(FlutterWireguardWireguardHostApiResponseHandle* handle,
                       gpointer user_data) {
  auto* plugin = FLUTTER_WIREGUARD_PLUGIN(user_data);
  auto names = plugin->backend->TunnelNames();
  g_autoptr(FlValue) list = fl_value_new_list();
  for (const auto& n : names) {
    fl_value_append_take(list, fl_value_new_string(n.c_str()));
  }
  flutter_wireguard_wireguard_host_api_respond_tunnel_names(handle, list);
}

void HandleBackend(FlutterWireguardWireguardHostApiResponseHandle* handle,
                   gpointer user_data) {
  auto* plugin = FLUTTER_WIREGUARD_PLUGIN(user_data);
  auto info = plugin->backend->Backend();
  FlutterWireguardBackendInfo* bi = flutter_wireguard_backend_info_new(
      ToPigeonBackend(info.kind), info.detail.c_str());
  flutter_wireguard_wireguard_host_api_respond_backend(handle, bi);
  g_object_unref(bi);
}

const FlutterWireguardWireguardHostApiVTable kVTable = {
    /*start=*/HandleStart,
    /*stop=*/HandleStop,
    /*status=*/HandleStatus,
    /*tunnel_names=*/HandleTunnelNames,
    /*backend=*/HandleBackend,
};

// One-second status poller. The GLib timer fires on the main loop, but the
// actual `Status()` calls reach into PrivilegedSession (blocking I/O on the
// pkexec pipe) so we hand the work to a worker thread and post the per-tunnel
// updates back via g_idle_add. A simple in-flight flag prevents queueing.
struct StatusPollContext {
  FlutterWireguardPlugin* plugin;
  std::vector<std::pair<std::string, fwg::TunnelStatusCpp>> results;
};

gboolean StatusPollDispatch(gpointer user_data) {
  std::unique_ptr<StatusPollContext> ctx(
      static_cast<StatusPollContext*>(user_data));
  auto* self = ctx->plugin;
  if (self->flutter_api != nullptr) {
    for (auto& [_, s] : ctx->results) {
      FlutterWireguardTunnelStatus* status = ToPigeonStatus(s);
      flutter_wireguard_wireguard_flutter_api_on_tunnel_status(
          self->flutter_api, status, nullptr, nullptr, nullptr);
      g_object_unref(status);
    }
  }
  self->poll_in_flight = false;
  g_object_unref(self);
  return G_SOURCE_REMOVE;
}

gboolean StatusPollCallback(gpointer user_data) {
  auto* self = FLUTTER_WIREGUARD_PLUGIN(user_data);
  if (self->backend == nullptr || self->flutter_api == nullptr) {
    return G_SOURCE_CONTINUE;
  }
  if (self->poll_in_flight) {
    // Previous tick still talking to pkexec; don't pile up.
    return G_SOURCE_CONTINUE;
  }
  self->poll_in_flight = true;
  g_object_ref(self);
  std::thread([self] {
    auto* ctx = new StatusPollContext{self, {}};
    for (const auto& name : self->backend->TunnelNames()) {
      try {
        ctx->results.emplace_back(name, self->backend->Status(name));
      } catch (...) {
        // skip this tunnel
      }
    }
    g_idle_add(StatusPollDispatch, ctx);
  }).detach();
  return G_SOURCE_CONTINUE;
}

// ---- DēGlitch independent underlay probe channel ------------------------

struct UnderlayReplyContext {
  FlMethodCall* call;
  std::string host;
  int port;
  int attempts;
  int timeout_ms;
  std::string json;
  std::string error;
};

std::string JsonString(const std::string& json, const std::string& key) {
  const std::regex pattern("\\\"" + key + "\\\"\\s*:\\s*\\\"([^\\\"]*)\\\"");
  std::smatch match;
  return std::regex_search(json, match, pattern) ? match[1].str() : std::string();
}

int JsonInt(const std::string& json, const std::string& key, int fallback) {
  const std::regex pattern("\\\"" + key + "\\\"\\s*:\\s*(-?[0-9]+)");
  std::smatch match;
  if (!std::regex_search(json, match, pattern)) return fallback;
  try { return std::stoi(match[1].str()); } catch (...) { return fallback; }
}

std::vector<double> JsonDoubleArray(const std::string& json, const std::string& key) {
  const std::regex pattern("\\\"" + key + "\\\"\\s*:\\s*\\[([^\\]]*)\\]");
  std::smatch match;
  std::vector<double> result;
  if (!std::regex_search(json, match, pattern)) return result;
  std::stringstream values(match[1].str());
  std::string item;
  while (std::getline(values, item, ',')) {
    try { result.push_back(std::stod(item)); } catch (...) {}
  }
  return result;
}

std::string RunLinuxUnderlayProbe(const std::string& host, int port,
                                  int attempts, int timeout_ms) {
  // The helper runs as root with a constrained Unix socket API. The host is
  // allow-listed again by the helper; this layer validates it too.
  in_addr parsed{};
  if (inet_pton(AF_INET, host.c_str(), &parsed) != 1) {
    throw std::runtime_error("Linux underlay probes require a numeric IPv4 gateway address.");
  }
  if (port != 51821 || attempts < 3 || attempts > 20 || timeout_ms < 100 || timeout_ms > 3000) {
    throw std::runtime_error("Probe request is outside the permitted bounds.");
  }
  const int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
  if (fd < 0) throw std::runtime_error("Unable to create helper socket.");
  struct FdGuard { int fd; ~FdGuard() { if (fd >= 0) close(fd); } } guard{fd};
  sockaddr_un address{};
  address.sun_family = AF_UNIX;
  std::strncpy(address.sun_path, "/run/deglitch-underlay-probe.sock", sizeof(address.sun_path) - 1);
  if (connect(fd, reinterpret_cast<sockaddr*>(&address), sizeof(address)) != 0) {
    throw std::runtime_error("Underlay probe helper is unavailable. Run its system installer and re-login.");
  }
  const std::string request = "{\"host\":\"" + host + "\",\"port\":" +
      std::to_string(port) + ",\"samples\":" + std::to_string(attempts) +
      ",\"timeoutMs\":" + std::to_string(timeout_ms) + "}\n";
  if (send(fd, request.data(), request.size(), MSG_NOSIGNAL) != static_cast<ssize_t>(request.size())) {
    throw std::runtime_error("Could not send probe request to helper.");
  }
  std::string response;
  char buffer[2048];
  while (response.size() < 8192) {
    const auto count = recv(fd, buffer, sizeof(buffer), 0);
    if (count <= 0) break;
    response.append(buffer, static_cast<size_t>(count));
    if (response.find('\n') != std::string::npos) break;
  }
  if (response.empty()) throw std::runtime_error("Probe helper returned an empty response.");
  return response;
}

gboolean UnderlayReplyOnMain(gpointer user_data) {
  std::unique_ptr<UnderlayReplyContext> ctx(static_cast<UnderlayReplyContext*>(user_data));
  FlValue* map = fl_value_new_map();
  const auto set_string = [map](const char* key, const std::string& value) {
    fl_value_set(map, fl_value_new_string(key), fl_value_new_string(value.c_str()));
  };
  const auto set_int = [map](const char* key, int value) {
    fl_value_set(map, fl_value_new_string(key), fl_value_new_int(value));
  };
  set_string("host", ctx->host);
  set_int("port", ctx->port);
  set_int("attempts", ctx->attempts);
  set_string("platform", "linux");
  if (!ctx->error.empty()) {
    set_int("responses", 0);
    set_string("routeKind", "unknown");
    set_string("error", ctx->error);
    fl_value_set(map, fl_value_new_string("rttSamplesMs"), fl_value_new_list());
  } else {
    const auto route = JsonString(ctx->json, "routeKind");
    const auto iface = JsonString(ctx->json, "interfaceName");
    const auto error = JsonString(ctx->json, "error");
    const auto responses = JsonInt(ctx->json, "responses", 0);
    set_int("responses", responses);
    set_string("routeKind", route.empty() ? "unknown" : route);
    set_string("interfaceName", iface);
    if (!error.empty()) set_string("error", error);
    FlValue* values = fl_value_new_list();
    for (double value : JsonDoubleArray(ctx->json, "rttSamplesMs")) {
      fl_value_append_take(values, fl_value_new_float(value));
    }
    fl_value_set(map, fl_value_new_string("rttSamplesMs"), values);
  }
  FlMethodResponse* response = fl_method_success_response_new(map);
  fl_method_call_respond(ctx->call, response, nullptr);
  g_object_unref(response);
  g_object_unref(map);
  g_object_unref(ctx->call);
  return G_SOURCE_REMOVE;
}

void HandleAutoConnectMethod(FlMethodChannel* channel, FlMethodCall* call,
                             gpointer user_data) {
  (void)channel;
  auto* plugin = FLUTTER_WIREGUARD_PLUGIN(user_data);
  const gchar* method = fl_method_call_get_name(call);
  if (g_strcmp0(method, "capabilities") == 0) {
    FlValue* map = fl_value_new_map();
    fl_value_set(map, fl_value_new_string("platform"), fl_value_new_string("linux"));
    fl_value_set(map, fl_value_new_string("underlayProbe"), fl_value_new_bool(true));
    fl_value_set(map, fl_value_new_string("nativeBackgroundSupervisor"), fl_value_new_bool(false));
    fl_value_set(map, fl_value_new_string("routeMode"), fl_value_new_string("SO_BINDTODEVICE via privileged allow-listed helper"));
    FlMethodResponse* response = fl_method_success_response_new(map);
    fl_method_call_respond(call, response, nullptr);
    g_object_unref(response);
    g_object_unref(map);
    return;
  }
  if (g_strcmp0(method, "probeUnderlay") != 0) {
    FlMethodResponse* response = fl_method_not_implemented_response_new();
    fl_method_call_respond(call, response, nullptr);
    g_object_unref(response);
    return;
  }
  FlValue* args = fl_method_call_get_args(call);
  const FlValue* host_value = args && fl_value_get_type(args) == FL_VALUE_TYPE_MAP
      ? fl_value_lookup_string(args, "host") : nullptr;
  const gchar* host = host_value && fl_value_get_type(host_value) == FL_VALUE_TYPE_STRING
      ? fl_value_get_string(host_value) : nullptr;
  const FlValue* port_value = args ? fl_value_lookup_string(args, "port") : nullptr;
  const FlValue* samples_value = args ? fl_value_lookup_string(args, "samples") : nullptr;
  const FlValue* timeout_value = args ? fl_value_lookup_string(args, "timeoutMs") : nullptr;
  const int port = port_value && fl_value_get_type(port_value) == FL_VALUE_TYPE_INT
      ? static_cast<int>(fl_value_get_int(port_value)) : 51821;
  const int attempts = samples_value && fl_value_get_type(samples_value) == FL_VALUE_TYPE_INT
      ? static_cast<int>(fl_value_get_int(samples_value)) : 10;
  const int timeout_ms = timeout_value && fl_value_get_type(timeout_value) == FL_VALUE_TYPE_INT
      ? static_cast<int>(fl_value_get_int(timeout_value)) : 900;
  if (host == nullptr || std::strlen(host) > 128) {
    FlMethodResponse* response = fl_method_error_response_new("invalid_probe_arguments", "Invalid numeric IPv4 host.", nullptr);
    fl_method_call_respond(call, response, nullptr);
    g_object_unref(response);
    return;
  }
  auto* ctx = new UnderlayReplyContext{FL_METHOD_CALL(g_object_ref(call)), host, port, attempts, timeout_ms, "", ""};
  std::thread([ctx]() {
    try {
      ctx->json = RunLinuxUnderlayProbe(ctx->host, ctx->port, ctx->attempts, ctx->timeout_ms);
    } catch (const std::exception& e) {
      ctx->error = e.what();
    }
    g_idle_add(UnderlayReplyOnMain, ctx);
  }).detach();
}

}  // namespace

static void flutter_wireguard_plugin_dispose(GObject* object) {
  auto* self = FLUTTER_WIREGUARD_PLUGIN(object);
  if (self->poll_timer_id != 0) {
    g_source_remove(self->poll_timer_id);
    self->poll_timer_id = 0;
  }
  g_clear_object(&self->flutter_api);
  g_clear_object(&self->auto_connect_channel);
  delete self->backend;
  self->backend = nullptr;
  G_OBJECT_CLASS(flutter_wireguard_plugin_parent_class)->dispose(object);
}

static void flutter_wireguard_plugin_class_init(FlutterWireguardPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = flutter_wireguard_plugin_dispose;
}

static void flutter_wireguard_plugin_init(FlutterWireguardPlugin* self) {
  self->backend = nullptr;
  self->flutter_api = nullptr;
  self->poll_timer_id = 0;
  self->poll_in_flight = false;
  self->auto_connect_channel = nullptr;
}

void flutter_wireguard_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  auto* plugin = FLUTTER_WIREGUARD_PLUGIN(
      g_object_new(flutter_wireguard_plugin_get_type(), nullptr));

  auto runner = std::make_unique<fwg::RealProcessRunner>();
  plugin->backend = new fwg::WgBackend(std::move(runner));

  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  // Hand strong ownership of `plugin` to the method handlers; the engine will
  // call g_object_unref via the destroy_notify when the channel is torn down.
  flutter_wireguard_wireguard_host_api_set_method_handlers(
      messenger, /*suffix=*/nullptr, &kVTable, plugin, g_object_unref);
  plugin->flutter_api = flutter_wireguard_wireguard_flutter_api_new(messenger, nullptr);

  FlStandardMethodCodec* codec = fl_standard_method_codec_new();
  plugin->auto_connect_channel = fl_method_channel_new(
      messenger, "deglitch/autoconnect_native", FL_METHOD_CODEC(codec));
  g_object_unref(codec);
  fl_method_channel_set_method_call_handler(
      plugin->auto_connect_channel, HandleAutoConnectMethod, plugin, nullptr);

  plugin->poll_timer_id = g_timeout_add_seconds(1, StatusPollCallback, plugin);
}
