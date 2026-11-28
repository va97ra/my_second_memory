import 'dart:ui' as ui;

import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zxing_lib/common.dart' show HybridBinarizer;
import 'package:zxing_lib/qrcode.dart' show QRCodeReader;
import 'package:zxing_lib/zxing.dart';

final financeReceiptCaptureProvider =
    Provider<Future<FinanceReceipt?> Function()>(
  (ref) => _captureReceipt,
);

Future<FinanceReceipt?> _captureReceipt() async {
  final source = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? ImageSource.camera
      : ImageSource.gallery;
  final photo =
      await ImagePicker().pickImage(source: source, requestFullMetadata: false);
  if (photo == null) return null;
  final receipt = await decodeFinanceReceiptPhoto(await photo.readAsBytes());
  if (receipt == null) {
    throw const FormatException('No purchase receipt QR found');
  }
  return receipt;
}

Future<FinanceReceipt?> decodeFinanceReceiptPhoto(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(bytes),
    getTargetSize: (width, height) {
      const limit = 2400;
      if (width <= limit && height <= limit) return const ui.TargetImageSize();
      return width >= height
          ? const ui.TargetImageSize(width: limit)
          : const ui.TargetImageSize(height: limit);
    },
  );
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (rgba == null) return null;
      final pixels =
          rgba.buffer.asInt32List(rgba.offsetInBytes, rgba.lengthInBytes ~/ 4);
      return compute(_readQr, (image.width, image.height, pixels));
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

FinanceReceipt? _readQr((int, int, Int32List) photo) {
  final (width, height, pixels) = photo;
  final source = RGBLuminanceSource(width, height, pixels);
  try {
    final result = QRCodeReader().decode(
      BinaryBitmap(HybridBinarizer(source)),
      const DecodeHint(tryHarder: true),
    );
    return FinanceReceipt.tryParse(result.text);
  } on ReaderException {
    return null;
  }
}
