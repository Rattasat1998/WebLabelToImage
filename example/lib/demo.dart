import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:web_label_to_image/web_label_to_image.dart';
import 'package:web_label_to_image_example/preview_label.dart';

class LabelDemo extends StatefulWidget {
  const LabelDemo({super.key});

  @override
  State<LabelDemo> createState() => _LabelDemoState();
}

class _LabelDemoState extends State<LabelDemo> {
  String _platformVersion = 'Unknown';
  final _webLabelToImagePlugin = WebLabelToImage();
  List<String> images = <String>[];

  List<String> orderIds = <String>[];

  Map<String, List<String>> ids = {
    "1 Label": ['34191788'],
    "2 Labels": ['34191788', '34191374'],
    "3 Labels": ['34191788', '34191374', '34166186'],
  };

  @override
  void initState() {
    super.initState();
    orderIds = ids.values.first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Web Label to Image Demo')),
      body: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text('Platform Version: $_platformVersion\n'),
            Text('Web Label to Image Plugin Example\n'),
            Text('Convert web label to image for Paperang printer.\n'),
            Container(
              margin: const EdgeInsets.all(8),
              child: Column(
                children: ids.entries.map((entry) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 16,
                          color: orderIds == entry.value
                              ? Colors.blue
                              : Colors.black,
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            orderIds = entry.value;
                          });
                        },
                        child: const Text('Select'),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onPressed: () async {
                EasyLoading.show(
                  status: 'Converting...',
                  maskType: EasyLoadingMaskType.black,
                  dismissOnTap: false,
                );

                try {
                  images = await WebLabelToImage.convert(
                    uri: 'https://app.iship.cloud/print/paperang?order=',
                    duration: 3000,
                    scale: 3,
                    paperTypeName: 'paperang',
                    orderIds: orderIds,
                  );
                } catch (e) {
                  EasyLoading.showError('Conversion Failed: $e');
                  return;
                }

                EasyLoading.showSuccess('Conversion Successful!');
                await Future.delayed(const Duration(milliseconds: 500));
                if (context.mounted) {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PreviewLabel(
                        images: images.map((e) => File(e)).toList(),
                      ),
                    ),
                  );
                }
              },
              child: const Text('Convert Web Label to Image'),
            ),
          ],
        ),
      ),
    );
  }
}
