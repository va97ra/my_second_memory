#include "feel_channel.h"

#include "sound_player.h"

#include <windows.h>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <filesystem>
#include <fstream>
#include <iterator>
#include <map>
#include <memory>
#include <string>
#include <vector>

namespace {

// Звуки лежат в памяти до конца работы: их читают, пока они играют.
std::map<std::string, std::vector<char>> sounds;

std::filesystem::path AssetPath(const std::string& asset) {
  wchar_t executable[MAX_PATH];
  const DWORD length = ::GetModuleFileNameW(nullptr, executable, MAX_PATH);
  return std::filesystem::path(std::wstring(executable, length)).parent_path() /
         L"data" / L"flutter_assets" / std::filesystem::path(asset);
}

const std::vector<char>& Load(const std::string& asset) {
  const auto found = sounds.find(asset);
  if (found != sounds.end()) return found->second;
  std::ifstream file(AssetPath(asset), std::ios::binary);
  return sounds
      .emplace(asset, std::vector<char>(std::istreambuf_iterator<char>(file),
                                        std::istreambuf_iterator<char>()))
      .first->second;
}

template <typename T>
const T* Find(const flutter::EncodableValue* arguments, const char* name) {
  const auto* map = std::get_if<flutter::EncodableMap>(arguments);
  if (map == nullptr) return nullptr;
  const auto found = map->find(flutter::EncodableValue(name));
  if (found == map->end()) return nullptr;
  return std::get_if<T>(&found->second);
}

std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel;

}  // namespace

void RegisterFeelChannel(flutter::BinaryMessenger* messenger) {
  channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "ezhednevnik_v2/feel",
      &flutter::StandardMethodCodec::GetInstance());

  channel->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) {
        if (call.method_name() == "load") {
          const auto* assets =
              std::get_if<flutter::EncodableList>(call.arguments());
          if (assets != nullptr) {
            for (const auto& asset : *assets) {
              if (const auto* name = std::get_if<std::string>(&asset)) {
                Load(*name);
              }
            }
          }
          result->Success();
          return;
        }
        if (call.method_name() == "play") {
          const auto* name = Find<std::string>(call.arguments(), "asset");
          const auto* volume = Find<double>(call.arguments(), "volume");
          if (name != nullptr && volume != nullptr) {
            PlayWave(Load(*name), static_cast<float>(*volume));
          }
          result->Success();
          return;
        }
        result->NotImplemented();
      });
}
