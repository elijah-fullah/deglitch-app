#ifndef DEGLITCH_UNDERLAY_PROBE_H_
#define DEGLITCH_UNDERLAY_PROBE_H_

#include <cstdint>
#include <string>
#include <vector>

namespace flutter_wireguard {
struct UnderlayProbeSnapshot {
  std::string host;
  uint16_t port = 51821;
  int attempts = 0;
  std::vector<double> rtt_ms;
  std::string route_kind = "unknown";
  std::string interface_name;
  std::string error;
};

UnderlayProbeSnapshot ProbeUnderlay(const std::string& host, uint16_t port,
                                    int attempts, int timeout_ms);
}  // namespace flutter_wireguard
#endif
