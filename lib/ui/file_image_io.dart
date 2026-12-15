import 'dart:io';

import 'package:flutter/material.dart';

Widget fileImage(String path, {double? width, double? height, BoxFit fit = BoxFit.contain}) =>
    Image.file(File(path), width: width, height: height, fit: fit);
