import 'package:flutter/material.dart';

/// The browser build cannot open local files, so show a placeholder.
Widget fileImage(String path, {double? width, double? height, BoxFit fit = BoxFit.contain}) =>
    Icon(Icons.image_not_supported_outlined, size: width ?? 40, color: Colors.grey);
