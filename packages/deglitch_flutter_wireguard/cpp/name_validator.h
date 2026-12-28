#ifndef FLUTTER_WIREGUARD_NAME_VALIDATOR_H_
#define FLUTTER_WIREGUARD_NAME_VALIDATOR_H_

#include <string>

namespace flutter_wireguard {

// Linux WireGuard interface constraints; intentionally shared with the
// Windows NT tunnel-service name validator. Maximum IFNAMSIZ-1 (15) bytes.
inline bool IsValidTunnelName(const std::string& name) {
  if (name.empty() || name.size() > 15 || name == "." || name == "..") {
    return false;
  }
  for (unsigned char c : name) {
    const bool valid =
        (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
        (c >= '0' && c <= '9') || c == '_' || c == '=' || c == '+' ||
        c == '.' || c == '-';
    if (!valid) return false;
  }
  return true;
}

}  // namespace flutter_wireguard

#endif  // FLUTTER_WIREGUARD_NAME_VALIDATOR_H_
