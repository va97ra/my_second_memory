# Значки ежедневника

Исходные контуры лежат в `build_icons.py`. На сетке 24 × 24 заданы оптические поля, круглые окончания и обычная толщина штриха 1,8. У каждого раздела есть контур и заполненная форма для выбранного состояния. Цвет задаёт тема Flutter.

Шрифт `assets/fonts/DiaryIcons.ttf` и константы `packages/ez_design/lib/src/tokens/app_icons.dart` генерируются вместе. В сборке приложения Python не требуется. При добавлении значка сохраняйте порядок существующих символов, чтобы не менять их коды.

Для пересборки в PowerShell из корня проекта с Python 3.10 или новее используйте отдельное окружение.

```powershell
python -m venv output/icon-tools
output/icon-tools/Scripts/python -m pip install fonttools==4.59.2 skia-pathops==0.9.2 Pillow==11.3.0
output/icon-tools/Scripts/python tool/icons/build_icons.py
dart format packages/ez_design/lib/src/tokens/app_icons.dart
output/icon-tools/Scripts/python tool/icons/proof.py
```

Последняя команда рисует образец `output/icons.png` из готового шрифта в размерах 20, 24 и 44 пикселя. Проверьте просветы, поля и различимость состояний в обеих темах, затем проверьте шрифт в release-сборке с отсечением неиспользуемых символов.
