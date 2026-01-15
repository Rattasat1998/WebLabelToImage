import 'dart:io';

import 'package:dio/dio.dart';
import 'package:easy_logger/easy_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
// ignore: depend_on_referenced_packages
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'web_label_to_image_platform_interface.dart';

/// An implementation of [WebLabelToImagePlatform] that uses method channels.
class MethodChannelWebLabelToImage extends WebLabelToImagePlatform {

  static final int _thermalTargetWidth = 576;
  static final int _paperangTargetWidth = 384;
  static final int _trimMarginPx = 6;
  static final int _whiteThreshold = 245;
  static final int _alphaThreshold = 8;


  /// The method channel used to interact with the native platform.
  @visibleForTesting
  static final methodChannel = const MethodChannel('web_label_to_image');

  @pragma('vm:entry-point')
  Uint8List resizeToTargetJpg(Map<String, dynamic> args) {
    final bytes = args['bytes'] as Uint8List;
    final targetWidth = args['targetWidth'] as int? ?? _thermalTargetWidth;
    return _resizeAndTrim(bytes, targetWidth);
  }

  Uint8List _resizeAndTrim(Uint8List bytes, int targetWidth) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('decodeImage failed');
    }
    final trimmed = _trimWhitespace(decoded);
    final resized = img.copyResize(trimmed, width: targetWidth);
    return Uint8List.fromList(img.encodeJpg(resized, quality: 90));
  }

  int _resolveTargetWidth(String paperSize) {
    if (paperSize.contains('paperang')) {
      return _paperangTargetWidth;
    }
    return _thermalTargetWidth;
  }

  img.Image _trimWhitespace(img.Image image) {
    var newHeight = image.height;
    for (var y = image.height - 1; y >= 0; y--) {
      var rowHasContent = false;
      for (var x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final a = pixel.a.toInt();
        if (a <= _alphaThreshold) {
          continue;
        }
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        if (r < _whiteThreshold || g < _whiteThreshold || b < _whiteThreshold) {
          rowHasContent = true;
          break;
        }
      }
      if (rowHasContent) {
        newHeight = y + 1 + _trimMarginPx;
        if (newHeight > image.height) {
          newHeight = image.height;
        }
        break;
      }
    }

    if (newHeight < 1) {
      newHeight = 1;
    }
    if (newHeight >= image.height) {
      return image;
    }
    return img.copyCrop(image, x: 0, y: 0, width: image.width, height: newHeight);
  }


  @override
  Future<List<String>> convert({
    required String uri,
    double duration = 2000,
    String? executablePath,
    int scale = 3,
    required String paperTypeName, // paperang, thermal, etc.
    Map<String, dynamic> args = const {},
    required List<String> orderIds,
    required int edgePaddingLeft,
    required int edgePaddingRight,
    required int edgePadding,
  }) async {
    Uint8List result = Uint8List.fromList([]);
    final images = <String>[];
    final bytesList = <Uint8List>[];
    final targetWidth = _resolveTargetWidth(paperTypeName);
    final captureWidth = targetWidth.toDouble();


    for (final orderId in orderIds) {

      final url = '$uri$orderId';

      try {
        var response = await Dio().get(url);
        final String content = response.data.toString();
        result = await _contentToImage(
          content: content,
          duration: duration,
          executablePath: executablePath,
          scale: scale,
          args: {
            'width': captureWidth,
            'edge_padding_left': edgePaddingLeft,
            'edge_padding_right': edgePaddingRight,
            'edge_padding': edgePadding,
          },
        );


      } on Exception catch (e) {
        EasyLogger().error("[method:webUriToImage]: $e");
        throw Exception("Error: $e");
      }
      bytesList.add(result);
    }

    // 2) ประมวลผลภาพใน isolate
    final tmpDir = await getTemporaryDirectory();
    for (final rawBytes in bytesList) {
      final processed = await compute(resizeToTargetJpg, {
        'bytes': rawBytes,
        'targetWidth': targetWidth,
      });
      final outPath = path.join(
        tmpDir.path,
        'order_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      await File(outPath).writeAsBytes(processed);
      images.add(outPath);

      await Future<void>.delayed(const Duration(milliseconds: 1));
    }

    return images;


  }

  static Future<Uint8List> _contentToImage({
    required String content,
    double duration = 2000,
    String? executablePath,
    int scale = 3,
    Map<String, dynamic> args = const {},
  }) async {
    final Map<String, dynamic> arguments = {
      'content': content,
      'duration': duration,
      'scale': scale,
    };

    ///
    if (args.isNotEmpty) {
      arguments.addAll(args);
    }
    Uint8List results = Uint8List.fromList([]);

    try {
      /// mobile method
      EasyLogger().info("Mobile support (Custom)");
      results = await (methodChannel.invokeMethod('contentToImage', arguments));

    } on Exception catch (e) {
      EasyLogger().error("[method:contentToImage]: $e");
      throw Exception("Error: $e");
    }
    EasyLogger().error("Image converted successfully -> $results");
    return results;
  }

}
