import 'dart:typed_data';

import 'package:get/get.dart';

/// A picture the admin chose for a product, before it is uploaded.
class PickedImage {
  const PickedImage({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;

  /// The server refuses images bigger than this.
  static const maxBytes = 5 * 1024 * 1024;

  /// The file types the server accepts (and the picker shows).
  static const extensions = ['png', 'jpg', 'jpeg', 'webp'];

  /// "sparky.PNG" → "image/png". null when the server would refuse the type.
  static String? contentTypeFor(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final ext = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => null,
    };
  }

  String? get contentType => contentTypeFor(fileName);

  /// Why this picture can't be uploaded, or null when it's fine.
  String? get problem {
    if (contentType == null) return 'Pick a PNG, JPG or WebP image.'.tr;
    if (bytes.isEmpty) return 'That image is empty.'.tr;
    if (bytes.length > maxBytes) return 'The image must be 5 MB or less.'.tr;
    return null;
  }
}
