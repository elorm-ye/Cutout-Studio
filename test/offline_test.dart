import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'only general object model ships and optional updater has network permission',
    () {
      expect(File('assets/models/segmentation.tflite').existsSync(), false);
      expect(
        File('android/app/src/main/assets/u2netp.onnx').lengthSync(),
        4574861,
      );
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(manifest, contains('android:allowBackup="false"'));
      final paths = File('android/app/src/main/res/xml/update_file_paths.xml').readAsStringSync();
      expect(paths, contains('path="updates/"'));
      expect(paths, isNot(contains('<files-path')));
      for (final variant in ['main', 'debug', 'profile']) {
        final file = File('android/app/src/$variant/AndroidManifest.xml');
        if (file.existsSync()) {
          expect(
            file.readAsStringSync(),
            variant == 'main'
                ? contains('permission.INTERNET')
                : isNot(contains('permission.INTERNET')),
          );
        }
      }
    },
  );
}
