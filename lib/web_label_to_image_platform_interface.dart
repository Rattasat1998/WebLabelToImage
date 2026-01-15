import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'web_label_to_image_method_channel.dart';

abstract class WebLabelToImagePlatform extends PlatformInterface {
  /// Constructs a WebLabelToImagePlatform.
  WebLabelToImagePlatform() : super(token: _token);

  static final Object _token = Object();

  static WebLabelToImagePlatform _instance = MethodChannelWebLabelToImage();

  /// The default instance of [WebLabelToImagePlatform] to use.
  ///
  /// Defaults to [MethodChannelWebLabelToImage].
  static WebLabelToImagePlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [WebLabelToImagePlatform] when
  /// they register themselves.
  static set instance(WebLabelToImagePlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<List<String>>  convert({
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
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
