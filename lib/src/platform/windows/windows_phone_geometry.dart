/// Размеры телефона, в котором окно живёт на Windows. Экран приложения того же
/// размера, что был у окна без корпуса; строка часов, низ с чертой и корпус
/// добавляются вокруг.
const double windowsPhoneScreenWidth = 420;
const double windowsPhoneScreenHeight =
    windowsPhoneStatusHeight + 868 + windowsPhoneHomeHeight;

/// Строка часов сверху экрана, с вырезом под камеру.
const double windowsPhoneStatusHeight = 52;

/// Низ экрана под закруглёнными углами.
const double windowsPhoneHomeHeight = 22;

/// Металл и чёрное стекло вокруг экрана: по кругу одинаковые.
const double windowsPhoneBezel = 15;
const double windowsPhoneRim = 6.5;
const double windowsPhoneBodyRadius = 75;

/// Боковые кнопки выступают за корпус с обеих сторон.
const double windowsPhoneSideButtonsOutset = 3;

/// Вырез под камеру.
const double windowsPhoneIslandWidth = 92;
const double windowsPhoneIslandHeight = 30;
const double windowsPhoneIslandTop = 12;
