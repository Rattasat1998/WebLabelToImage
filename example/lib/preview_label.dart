import 'dart:io';

import 'package:flutter/material.dart';

class PreviewLabel extends StatelessWidget {
  final List<File> images;
  const PreviewLabel({super.key, required this.images});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview Label Images')),
      body: Container(
        margin: const EdgeInsets.all(8),
        child: ListView.builder(
          itemCount: images.length,
          itemBuilder: (context, index) {
            final image = images[index];
            return Column(
              children: [Image.file(image), const SizedBox(height: 20)],
            );
          },
        ),
      ),
    );
  }
}
