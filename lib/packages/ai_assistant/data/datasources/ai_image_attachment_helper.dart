import 'dart:typed_data';

import 'ai_image_attachment_helper_stub.dart'
    if (dart.library.io) 'ai_image_attachment_helper_io.dart';

/// Prepared image attachment ready for local multimodal LLM processing.
class PreparedAiImageAttachment {
  const PreparedAiImageAttachment({
    required this.bytes,
    required this.mimeType,
    this.persistedPath,
  });

  final Uint8List bytes;
  final String mimeType;
  final String? persistedPath;
}

abstract interface class AiImageAttachmentHelper {
  Future<PreparedAiImageAttachment> prepareAndPersist(
    Uint8List rawBytes, {
    String? fileName,
  });

  Future<Uint8List?> readBytes(String imagePath);

  Future<void> clearAllAttachments();
}

AiImageAttachmentHelper createAiImageAttachmentHelper() =>
    createPlatformAiImageAttachmentHelper();
