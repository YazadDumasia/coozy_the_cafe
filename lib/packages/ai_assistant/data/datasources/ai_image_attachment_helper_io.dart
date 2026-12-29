import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'ai_image_attachment_helper.dart';

class _IoAiImageAttachmentHelper implements AiImageAttachmentHelper {
  static const int _maxAttachmentBytes = 8 * 1024 * 1024;
  static const int _targetMaxDimension = 1024;
  static const String _attachmentsFolder = 'ai_attachments';

  @override
  Future<PreparedAiImageAttachment> prepareAndPersist(
    Uint8List rawBytes, {
    String? fileName,
  }) async {
    if (rawBytes.isEmpty) {
      throw const FormatException('Selected image is empty.');
    }

    Uint8List processed = rawBytes;
    var mimeType = _detectMimeType(rawBytes, fileName: fileName);

    // Resize/compress large photos for on-device LiteRT-LM memory stability.
    if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
      try {
        final compressed = await FlutterImageCompress.compressWithList(
          rawBytes,
          minWidth: _targetMaxDimension,
          minHeight: _targetMaxDimension,
          quality: 84,
          format: CompressFormat.jpeg,
        );
        if (compressed.isNotEmpty && compressed.length <= rawBytes.length) {
          processed = compressed;
          mimeType = 'image/jpeg';
        }
      } on MissingPluginException {
        // Keep raw bytes on unsupported desktop targets.
      } on UnimplementedError {
        // Keep raw bytes on unsupported targets.
      } catch (_) {
        // Fall back to original bytes if compression fails on an image variant.
      }
    }

    if (processed.length > _maxAttachmentBytes) {
      throw const FormatException(
        'Image exceeds the 8 MB limit for local AI processing.',
      );
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(docsDir.path, _attachmentsFolder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final ext = mimeType == 'image/png' ? '.png' : '.jpg';
    final filePath = p.join(targetDir.path, '${const Uuid().v4()}$ext');
    await File(filePath).writeAsBytes(processed, flush: true);

    return PreparedAiImageAttachment(
      bytes: processed,
      mimeType: mimeType,
      persistedPath: filePath,
    );
  }

  @override
  Future<Uint8List?> readBytes(String imagePath) async {
    final trimmed = imagePath.trim();
    if (trimmed.isEmpty) return null;
    final file = File(trimmed);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<void> clearAllAttachments() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final targetDir = Directory(p.join(docsDir.path, _attachmentsFolder));
      if (await targetDir.exists()) {
        await targetDir.delete(recursive: true);
      }
    } catch (_) {}
  }

  static String _detectMimeType(Uint8List bytes, {String? fileName}) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    final lower = (fileName ?? '').toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    return 'image/jpeg';
  }
}

AiImageAttachmentHelper createPlatformAiImageAttachmentHelper() =>
    _IoAiImageAttachmentHelper();
