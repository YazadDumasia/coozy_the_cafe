import 'dart:typed_data';

import 'ai_image_attachment_helper.dart';

class _StubAiImageAttachmentHelper implements AiImageAttachmentHelper {
  @override
  Future<PreparedAiImageAttachment> prepareAndPersist(
    Uint8List rawBytes, {
    String? fileName,
  }) async {
    throw UnsupportedError('Image processing is not supported on Web.');
  }

  @override
  Future<Uint8List?> readBytes(String imagePath) async => null;

  @override
  Future<void> clearAllAttachments() async {}
}

AiImageAttachmentHelper createPlatformAiImageAttachmentHelper() =>
    _StubAiImageAttachmentHelper();
