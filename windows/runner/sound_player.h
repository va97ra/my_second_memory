#ifndef RUNNER_SOUND_PLAYER_H_
#define RUNNER_SOUND_PLAYER_H_

#include <windows.h>

#include <vector>

// Играет короткие звуки: у каждого своя громкость, и новый не обрывает
// прежний.
//
// Звуковой движок открыт, только пока нажимают. Приложение весь день живёт в
// трее, и незакрытый звуковой поток не давал бы компьютеру заснуть.
//
// |wav| читается, пока звук играет, и должен жить до конца работы.
void PlayWave(const std::vector<char>& wav, float volume);

#endif  // RUNNER_SOUND_PLAYER_H_
