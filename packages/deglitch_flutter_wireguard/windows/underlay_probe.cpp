#include "underlay_probe.h"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif  // WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <iphlpapi.h>
#include <bcrypt.h>

#include <algorithm>
#include <chrono>
#include <cstring>
#include <memory>
#include <string>
#include <cstdint>
#include <ipifcons.h>
#include <stdexcept>
#include <vector>
#include <limits>

#pragma comment(lib, "Ws2_32.lib")
#pragma comment(lib, "Iphlpapi.lib")
#pragma comment(lib, "Bcrypt.lib")

namespace flutter_wireguard {
namespace {
class WinsockScope {
 public:
  WinsockScope() { if (WSAStartup(MAKEWORD(2, 2), &data_) != 0) throw std::runtime_error("WSAStartup failed"); }
  ~WinsockScope() { WSACleanup(); }
 private:
  WSADATA data_{};
};

struct AdapterChoice {
  ULONG index = 0;
  ULONG metric = (std::numeric_limits<ULONG>::max)();
  std::string name;
};

AdapterChoice FindPhysicalAdapter() {
  ULONG size = 16 * 1024;
  std::vector<BYTE> storage(size);
  auto* adapters = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(storage.data());
  ULONG code = GetAdaptersAddresses(AF_INET,
      GAA_FLAG_INCLUDE_GATEWAYS | GAA_FLAG_SKIP_ANYCAST |
      GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER,
      nullptr, adapters, &size);
  if (code == ERROR_BUFFER_OVERFLOW) {
    storage.resize(size);
    adapters = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(storage.data());
    code = GetAdaptersAddresses(AF_INET,
        GAA_FLAG_INCLUDE_GATEWAYS | GAA_FLAG_SKIP_ANYCAST |
        GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER,
        nullptr, adapters, &size);
  }
  if (code != NO_ERROR) throw std::runtime_error("GetAdaptersAddresses failed: " + std::to_string(code));

  AdapterChoice best;
  for (auto* a = adapters; a != nullptr; a = a->Next) {
    if (a->OperStatus != IfOperStatusUp || a->IfType == IF_TYPE_SOFTWARE_LOOPBACK ||
        a->IfType == IF_TYPE_TUNNEL || a->IfType == IF_TYPE_PPP ||
        a->FirstGatewayAddress == nullptr || a->IfIndex == 0) continue;
    const ULONG metric = a->Ipv4Metric;
    if (metric < best.metric) {
      best.index = a->IfIndex;
      best.metric = metric;
      if (a->FriendlyName) {
        const int needed = WideCharToMultiByte(CP_UTF8, 0, a->FriendlyName, -1, nullptr, 0, nullptr, nullptr);
        std::string friendly(needed > 0 ? needed : 1, '\0');
        if (needed > 0) {
          WideCharToMultiByte(CP_UTF8, 0, a->FriendlyName, -1, friendly.data(), needed, nullptr, nullptr);
          if (!friendly.empty() && friendly.back() == '\0') friendly.pop_back();
        }
        best.name = friendly;
      } else {
        best.name = "ifIndex=" + std::to_string(a->IfIndex);
      }
    }
  }
  if (best.index == 0) throw std::runtime_error("No active physical adapter with an IPv4 gateway was found.");
  return best;
}

bool RandomBytes(unsigned char* out, ULONG length) {
  return BCryptGenRandom(nullptr, out, length, BCRYPT_USE_SYSTEM_PREFERRED_RNG) == 0;
}
}  // namespace

UnderlayProbeSnapshot ProbeUnderlay(const std::string& host, uint16_t port,
                                    int attempts, int timeout_ms) {
  UnderlayProbeSnapshot out;
  out.host = host;
  out.port = port;
  out.attempts = attempts;
  try {
    WinsockScope winsock;
    const auto adapter = FindPhysicalAdapter();
    addrinfo hints{};
    hints.ai_family = AF_INET;
    hints.ai_socktype = SOCK_DGRAM;
    hints.ai_protocol = IPPROTO_UDP;
    addrinfo* raw = nullptr;
    const auto service = std::to_string(port);
    const int gai = getaddrinfo(host.c_str(), service.c_str(), &hints, &raw);
    if (gai != 0 || raw == nullptr) throw std::runtime_error("The probe host must resolve to IPv4.");
    std::unique_ptr<addrinfo, decltype(&freeaddrinfo)> target(raw, freeaddrinfo);

    SOCKET socket_handle = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
    if (socket_handle == INVALID_SOCKET) throw std::runtime_error("Unable to create UDP socket.");
    struct SocketCloser { SOCKET value; ~SocketCloser(){ if(value != INVALID_SOCKET) closesocket(value); } } closer{socket_handle};
    DWORD iface = htonl(adapter.index);
    if (setsockopt(socket_handle, IPPROTO_IP, IP_UNICAST_IF,
                   reinterpret_cast<const char*>(&iface), sizeof(iface)) == SOCKET_ERROR) {
      throw std::runtime_error("Could not bind UDP probe to physical interface: " + std::to_string(WSAGetLastError()));
    }
    DWORD timeout = static_cast<DWORD>(timeout_ms);
    setsockopt(socket_handle, SOL_SOCKET, SO_RCVTIMEO,
               reinterpret_cast<const char*>(&timeout), sizeof(timeout));

    const unsigned char magic[4] = {0x44, 0x47, 0x50, 0x31};
    for (int i = 0; i < attempts; ++i) {
      unsigned char packet[20]{};
      std::memcpy(packet, magic, sizeof(magic));
      if (!RandomBytes(packet + 4, 16)) throw std::runtime_error("Secure nonce generation failed.");
      const auto start = std::chrono::steady_clock::now();
      const int sent = sendto(socket_handle, reinterpret_cast<const char*>(packet), sizeof(packet), 0,
          target->ai_addr, static_cast<int>(target->ai_addrlen));
      if (sent == sizeof(packet)) {
        unsigned char response[64]{};
        sockaddr_storage source{};
        int source_len = sizeof(source);
        const int got = recvfrom(socket_handle, reinterpret_cast<char*>(response), sizeof(response), 0,
            reinterpret_cast<sockaddr*>(&source), &source_len);
        if (got == sizeof(packet) && std::memcmp(response, packet, sizeof(packet)) == 0 &&
            source.ss_family == AF_INET) {
          auto* from = reinterpret_cast<sockaddr_in*>(&source);
          auto* expected = reinterpret_cast<sockaddr_in*>(target->ai_addr);
          if (from->sin_addr.s_addr == expected->sin_addr.s_addr && from->sin_port == expected->sin_port) {
            const auto end = std::chrono::steady_clock::now();
            out.rtt_ms.push_back(std::chrono::duration<double, std::milli>(end - start).count());
          }
        }
      }
      if (i + 1 < attempts) Sleep(120);
    }
    out.route_kind = "underlay";
    out.interface_name = adapter.name;
  } catch (const std::exception& e) {
    out.route_kind = "unknown";
    out.error = e.what();
  }
  return out;
}
}  // namespace flutter_wireguard
