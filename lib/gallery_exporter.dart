import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class GalleryExporter {
  static const MethodChannel _channel = MethodChannel('com.izer.sketch/gallery');

  static Future<String> exportBoundaryToGallery(GlobalKey boundaryKey) async {
    final context = boundaryKey.currentContext;
    if (context == null) {
      throw Exception('لوحة الرسم غير جاهزة للتصدير.');
    }

    final boundary = context.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw Exception('تعذر التقاط محتوى لوحة الرسم.');
    }

    final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw Exception('فشل تحويل الرسم إلى صيغة PNG.');
    }

    final Uint8List pngBytes = byteData.buffer.asUint8List();
    final Directory tempDir = await getTemporaryDirectory();
    final String fileName = 'izer_sketch_${DateTime.now().millisecondsSinceEpoch}.png';
    final File tempFile = File('${tempDir.path}/$fileName');
    await tempFile.writeAsBytes(pngBytes, flush: true);

    if (Platform.isAndroid) {
      final String? savedUri = await _channel.invokeMethod<String>(
        'savePngToGallery',
        <String, Object>{
          'filePath': tempFile.path,
          'displayName': fileName,
        },
      );
      if (savedUri == null || savedUri.isEmpty) {
        throw Exception('لم يتم تأكيد حفظ الصورة في معرض الصور.');
      }
      return 'تم الحفظ في معرض الصور: Pictures/IZER Sketch Studio/$fileName';
    }

    return 'تم حفظ الصورة محلياً في: ${tempFile.path}';
  }
}
