import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<void> downloadViews(Uint8List bytes, String name) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'image/png')],
      fileNameOverrides: [name],
    ),
  );
}
