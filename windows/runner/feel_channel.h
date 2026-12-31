#ifndef RUNNER_FEEL_CHANNEL_H_
#define RUNNER_FEEL_CHANNEL_H_

#include <flutter/binary_messenger.h>

// Канал отклика кнопок: короткие звуки нажатий.
void RegisterFeelChannel(flutter::BinaryMessenger* messenger);

#endif  // RUNNER_FEEL_CHANNEL_H_
