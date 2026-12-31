/// Все картинки оформления приложения. Пути записаны только здесь, а темы и экраны
/// ссылаются на эти имена.
abstract final class AppTextures {
  static const blackLeather = 'assets/textures/black_leather.webp';
  static const silverLeather = 'assets/textures/silver_leather.webp';

  /// Карта высот той же кожи и шейдер, который по ней светит. Все три картинки
  /// считает `tool/textures/leather.py` с одного рельефа.
  static const leatherRelief = 'assets/textures/leather_relief.webp';
  static const leatherLight = 'shaders/leather_light.frag';
  static const keycap = 'shaders/keycap.frag';
  static const lensGlass = 'shaders/lens_glass.frag';
  static const phoneBody = 'shaders/phone_body.frag';

  /// Волокна бумаги без своего цвета: прозрачные свет и тень. Одна картинка на
  /// светлую и тёмную бумагу; её считает `tool/textures/paper.py`.
  static const paperGrain = 'assets/textures/paper_grain.webp';

  /// Белые листки на стене, их тени и булавки. Их снимает в Blender сцена
  /// `tool/textures/pinned_sheet.py`. Тень — под тем же номером, что листок.
  static const wideSheets = [
    'assets/textures/sheet_wide_1.webp',
    'assets/textures/sheet_wide_2.webp',
    'assets/textures/sheet_wide_3.webp',
  ];
  static const squareSheets = [
    'assets/textures/sheet_square_1.webp',
    'assets/textures/sheet_square_2.webp',
    'assets/textures/sheet_square_3.webp',
  ];
  static const wideShades = [
    'assets/textures/shade_wide_1.webp',
    'assets/textures/shade_wide_2.webp',
    'assets/textures/shade_wide_3.webp',
  ];
  static const squareShades = [
    'assets/textures/shade_square_1.webp',
    'assets/textures/shade_square_2.webp',
    'assets/textures/shade_square_3.webp',
  ];
  static const redPin = 'assets/textures/pin_red.webp';
  static const whitePin = 'assets/textures/pin_white.webp';

  /// Мишура, серпантин и конфетти поверх листка дня рождения, вместе с тенью:
  /// сцена `tool/textures/party_trim.py`.
  static const partyTrim = 'assets/textures/party_trim.webp';

  /// Печать, которой отмечают сделанное дело, её тень (сцена
  /// `tool/textures/seal.py`) и то, как ложатся чернила (`seal_ink.py`).
  static const seal = 'assets/textures/seal.webp';
  static const sealShadow = 'assets/textures/seal_shadow.webp';
  static const sealInk = 'assets/textures/seal_ink.webp';

  static const lightWood = 'assets/textures/light_wood.webp';
  static const lightPaper = 'assets/textures/light_paper.webp';
  static const lightLeather = 'assets/textures/light_leather.webp';

  static const vacationRibbon = 'assets/textures/vacation_ribbon.webp';
}
