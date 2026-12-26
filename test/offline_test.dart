import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'only general object model ships and debug has no Internet permission',
    () {
      expect(File('assets/models/segmentation.tflite').existsSync(), false);
      expect(
        File('android/app/src/main/assets/u2netp.onnx').lengthSync(),
        4574861,
      );
      for (final variant in ['main', 'debug', 'profile']) {
        final file = File('android/app/src/$variant/AndroidManifest.xml');
        if (file.existsSync()) {
          expect(
            file.readAsStringSync(),
            isNot(contains('permission.INTERNET')),
          );
        }
      }
    },
  );
}
