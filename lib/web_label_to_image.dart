
import 'web_label_to_image_platform_interface.dart';

class WebLabelToImage {

  static Future<List<String>> convert({
    required String uri,
    double duration = 2000,
    String? executablePath,
    int scale = 3,
    Map<String, dynamic> args = const {},
    required String paperTypeName, // paperang, thermal, etc.
    required List<String> orderIds,
    required int edgePaddingLeft,
    required int edgePaddingRight,
    required int edgePadding,
  }) {
    return WebLabelToImagePlatform.instance.convert(
      uri: uri,
      duration: duration,
      executablePath: executablePath,
      scale: scale,
      args: args,
      paperTypeName: paperTypeName,
      orderIds: orderIds,
      edgePaddingLeft: edgePaddingLeft,
      edgePaddingRight: edgePaddingRight,
      edgePadding: edgePadding,
    );
  }

}
