import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:web_label_to_image/web_label_to_image.dart';
import 'package:web_label_to_image_example/demo.dart';
import 'package:web_label_to_image_example/preview_label.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(builder: EasyLoading.init(), home: LabelDemo());
  }
}
