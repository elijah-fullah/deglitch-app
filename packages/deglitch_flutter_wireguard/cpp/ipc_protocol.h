#ifndef FLUTTER_WIREGUARD_IPC_PROTOCOL_H_
#define FLUTTER_WIREGUARD_IPC_PROTOCOL_H_

#include <cstddef>
#include <cstdint>
#include <cstring>
#include <limits>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

// Shared wire format between the Windows Flutter plugin and its elevated
// helper process. All integer fields are encoded little-endian.
namespace flutter_wireguard {
namespace ipc {

constexpr uint32_t kProtocolVersion = 1;
constexpr uint32_t kMaxFrameBytes = 64u * 1024u;
constexpr uint32_t kMaxConfigBytes = 60u * 1024u;

constexpr uint8_t kStatusOk = 0;
constexpr uint8_t kStatusError = 1;

constexpr uint8_t kFlagNone = 0;
constexpr uint8_t kFlagEvent = 1u << 0;

constexpr uint32_t kOpHello = 1;
constexpr uint32_t kOpStart = 2;
constexpr uint32_t kOpStop = 3;
constexpr uint32_t kOpStatus = 4;
constexpr uint32_t kOpTunnelNames = 5;
constexpr uint32_t kOpBackend = 6;
constexpr uint32_t kOpSubscribe = 7;
constexpr uint32_t kOpEventStatus = 8;

constexpr const wchar_t* kPipeNameFormat = L"\\\\.\\pipe\\flutter_wireguard_%lu";

class Writer {
 public:
  void U8(uint8_t value) { data_.push_back(value); }

  void U32(uint32_t value) {
    data_.push_back(static_cast<uint8_t>(value & 0xffu));
    data_.push_back(static_cast<uint8_t>((value >> 8) & 0xffu));
    data_.push_back(static_cast<uint8_t>((value >> 16) & 0xffu));
    data_.push_back(static_cast<uint8_t>((value >> 24) & 0xffu));
  }

  void I64(int64_t value) {
    const uint64_t bits = static_cast<uint64_t>(value);
    for (unsigned i = 0; i < 8; ++i) {
      data_.push_back(static_cast<uint8_t>((bits >> (i * 8)) & 0xffu));
    }
  }

  void Str(const std::string& value) {
    if (value.size() > kMaxConfigBytes ||
        value.size() > (std::numeric_limits<uint32_t>::max)()) {
      throw std::length_error("IPC string exceeds the maximum permitted size");
    }
    U32(static_cast<uint32_t>(value.size()));
    data_.insert(data_.end(), value.begin(), value.end());
  }

  std::vector<uint8_t> Take() { return std::move(data_); }

 private:
  std::vector<uint8_t> data_;
};

class Reader {
 public:
  Reader(const uint8_t* data, size_t size) : data_(data), size_(size) {
    if (data_ == nullptr && size_ != 0) {
      throw std::invalid_argument("IPC reader received a null buffer");
    }
  }

  uint8_t U8() {
    Require(1);
    return data_[offset_++];
  }

  uint32_t U32() {
    Require(4);
    uint32_t value = static_cast<uint32_t>(data_[offset_]) |
                     (static_cast<uint32_t>(data_[offset_ + 1]) << 8) |
                     (static_cast<uint32_t>(data_[offset_ + 2]) << 16) |
                     (static_cast<uint32_t>(data_[offset_ + 3]) << 24);
    offset_ += 4;
    return value;
  }

  int64_t I64() {
    Require(8);
    uint64_t bits = 0;
    for (unsigned i = 0; i < 8; ++i) {
      bits |= static_cast<uint64_t>(data_[offset_ + i]) << (i * 8);
    }
    offset_ += 8;
    int64_t value;
    static_assert(sizeof(value) == sizeof(bits), "64-bit integer width mismatch");
    std::memcpy(&value, &bits, sizeof(value));
    return value;
  }

  std::string Str() {
    const uint32_t length = U32();
    if (length > kMaxConfigBytes) {
      throw std::length_error("IPC string exceeds the maximum permitted size");
    }
    Require(length);
    std::string value(reinterpret_cast<const char*>(data_ + offset_), length);
    offset_ += length;
    return value;
  }

  size_t Remaining() const { return size_ - offset_; }

 private:
  void Require(size_t count) const {
    if (count > size_ - offset_) {
      throw std::runtime_error("truncated IPC payload");
    }
  }

  const uint8_t* data_;
  size_t size_;
  size_t offset_ = 0;
};

inline std::vector<uint8_t> BuildFrame(uint32_t op, uint32_t seq,
                                       uint8_t flags,
                                       const std::vector<uint8_t>& payload) {
  if (payload.size() > kMaxFrameBytes - 9u) {
    throw std::length_error("IPC frame exceeds the maximum permitted size");
  }
  const uint32_t body_size = 9u + static_cast<uint32_t>(payload.size());
  std::vector<uint8_t> frame;
  frame.reserve(static_cast<size_t>(body_size) + 4u);
  frame.push_back(static_cast<uint8_t>(body_size & 0xffu));
  frame.push_back(static_cast<uint8_t>((body_size >> 8) & 0xffu));
  frame.push_back(static_cast<uint8_t>((body_size >> 16) & 0xffu));
  frame.push_back(static_cast<uint8_t>((body_size >> 24) & 0xffu));
  frame.push_back(static_cast<uint8_t>(op & 0xffu));
  frame.push_back(static_cast<uint8_t>((op >> 8) & 0xffu));
  frame.push_back(static_cast<uint8_t>((op >> 16) & 0xffu));
  frame.push_back(static_cast<uint8_t>((op >> 24) & 0xffu));
  frame.push_back(static_cast<uint8_t>(seq & 0xffu));
  frame.push_back(static_cast<uint8_t>((seq >> 8) & 0xffu));
  frame.push_back(static_cast<uint8_t>((seq >> 16) & 0xffu));
  frame.push_back(static_cast<uint8_t>((seq >> 24) & 0xffu));
  frame.push_back(flags);
  frame.insert(frame.end(), payload.begin(), payload.end());
  return frame;
}

}  // namespace ipc
}  // namespace flutter_wireguard

#endif  // FLUTTER_WIREGUARD_IPC_PROTOCOL_H_
