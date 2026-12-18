import 'package:path/path.dart' as p;

/// Cross-platform path canonicalization, containment, and filename sanitization.
class PathSecurityHelper {
  PathSecurityHelper._();

  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');
  static final RegExp _unsafeFileChars = RegExp(r'[<>:"/\\|?*\x00-\x1F\x7F]');

  /// Strips directory components and unsafe characters, returning a safe file basename.
  ///
  /// Throws [ArgumentError] if the resulting filename is empty or a dot-directory.
  static String sanitizeFilename(
    String rawFilename, {
    String fallbackName = 'file',
  }) {
    final trimmed = rawFilename.trim();
    if (trimmed.isEmpty || _controlChars.hasMatch(trimmed)) {
      throw ArgumentError.value(rawFilename, 'rawFilename', 'Invalid filename');
    }
    // Split across both POSIX and Windows separators regardless of host platform.
    final lastSegment = trimmed.split(RegExp(r'[/\\]+')).last;
    final cleaned = lastSegment.replaceAll(_unsafeFileChars, '_').trim();
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
      if (fallbackName.isEmpty || fallbackName == '.' || fallbackName == '..') {
        throw ArgumentError.value(
          rawFilename,
          'rawFilename',
          'Filename resolves to an unsafe path segment',
        );
      }
      return fallbackName;
    }
    return cleaned;
  }

  /// Resolves [relativeFileName] inside [baseDirectory] and enforces containment.
  ///
  /// Rejects absolute paths, traversal segments (`..`), NUL/control characters,
  /// and any path escaping [baseDirectory].
  static String resolveContainedPath({
    required String baseDirectory,
    required String relativeFileName,
  }) {
    final trimmed = relativeFileName.trim();
    if (trimmed.isEmpty || _controlChars.hasMatch(trimmed)) {
      throw ArgumentError.value(
        relativeFileName,
        'relativeFileName',
        'Invalid file path',
      );
    }
    if (p.isAbsolute(trimmed) ||
        trimmed.startsWith('/') ||
        trimmed.startsWith(r'\')) {
      throw ArgumentError.value(
        relativeFileName,
        'relativeFileName',
        'Absolute paths are not permitted',
      );
    }

    final canonicalBase = p.canonicalize(baseDirectory);
    final candidate = p.canonicalize(p.join(canonicalBase, trimmed));
    if (!p.isWithin(canonicalBase, candidate)) {
      throw ArgumentError.value(
        relativeFileName,
        'relativeFileName',
        'Path escapes target directory',
      );
    }
    return candidate;
  }

  /// Returns `true` if [targetPath] resolves strictly inside [baseDirectory].
  static bool isPathWithinDirectory({
    required String baseDirectory,
    required String targetPath,
  }) {
    if (targetPath.trim().isEmpty || _controlChars.hasMatch(targetPath)) {
      return false;
    }
    final canonicalBase = p.canonicalize(baseDirectory);
    final canonicalTarget = p.canonicalize(targetPath);
    return p.isWithin(canonicalBase, canonicalTarget);
  }
}
