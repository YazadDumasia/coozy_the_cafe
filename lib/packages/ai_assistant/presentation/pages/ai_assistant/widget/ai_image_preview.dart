import 'package:flutter/widgets.dart';

import 'ai_image_preview_stub.dart'
    if (dart.library.io) 'ai_image_preview_io.dart';

Widget buildAiImageFilePreview({
  required String imagePath,
  required double maxWidth,
  required double maxHeight,
}) => buildPlatformAiImageFilePreview(
  imagePath: imagePath,
  maxWidth: maxWidth,
  maxHeight: maxHeight,
);
