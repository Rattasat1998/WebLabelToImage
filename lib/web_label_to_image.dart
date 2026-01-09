
import 'web_label_to_image_platform_interface.dart';

class WebLabelToImage {

  static Future<List<String>> convert({
    required String uri,
    double duration = 2000,
    String? executablePath,
    int scale = 3,
    required String paperTypeName, // paperang, thermal, etc.
    required List<String> orderIds,
  }) {
    return WebLabelToImagePlatform.instance.convert(
      uri: uri,
      duration: duration,
      executablePath: executablePath,
      scale: scale,
      paperTypeName: paperTypeName,
      orderIds: orderIds,
    );
  }

}
