import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';

/// Спрашивает, откуда взять фотографию: из галереи или с камеры.
Future<ImageSource?> askImageSource(BuildContext context) {
  final strings = AppStrings.of(context);
  return showKeycapMenu(
    context,
    options: [
      KeycapOption(
        ImageSource.gallery,
        strings.gallery,
        icon: Icons.photo_library_rounded,
      ),
      KeycapOption(
        ImageSource.camera,
        strings.camera,
        icon: Icons.photo_camera_rounded,
      ),
    ],
  );
}
