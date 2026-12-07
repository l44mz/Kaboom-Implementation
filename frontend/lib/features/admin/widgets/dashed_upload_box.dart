import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';

/// The dashed "Upload product image" box. Shows [image] once one is chosen.
class DashedUploadBox extends StatelessWidget {
  const DashedUploadBox({super.key, required this.onTap, this.image});

  final VoidCallback onTap;

  /// The chosen (or current) picture; null shows the upload hint.
  final Uint8List? image;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: (image == null ? 'Upload product image' : 'Change product image').tr,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: CustomPaint(
            painter: _DashedBorderPainter(color: AppColors.primary, radius: 16),
            child: Container(
              height: image == null ? 150 : 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(16),
              ),
              child: image == null ? const _Hint() : _Preview(image!),
            ),
          ),
        ),
      ),
    );
  }
}

/// Before a picture is chosen.
class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.file_upload_outlined,
                      size: 30, color: AppColors.secondary),
                  const SizedBox(height: 10),
                  Text('Upload product image'.tr,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('PNG, JPG or WebP, up to 5 MB'.tr,
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ],
              );
  }
}

/// The chosen picture, with a hint that tapping changes it.
class _Preview extends StatelessWidget {
  const _Preview(this.bytes);

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Center(
                  child: Text("Can't show this image".tr,
                      style: const TextStyle(color: AppColors.textMuted)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Tap to change'.tr,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;
  static const _dash = 8.0;
  static const _gap = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}