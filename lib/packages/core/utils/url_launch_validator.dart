/// Validates untrusted URLs and phone numbers before invoking external launchers.
class UrlLaunchValidator {
  UrlLaunchValidator._();

  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');
  static final RegExp _telChars = RegExp(r'^[+0-9#*()\-\.\s]{3,24}$');

  /// Returns a validated HTTP/HTTPS [Uri] without embedded userinfo, or `null`.
  static Uri? parseSafeExternalHttpUri(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty || _controlChars.hasMatch(trimmed)) {
      return null;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return null;
    if (!uri.hasAuthority || uri.host.trim().isEmpty) return null;
    if (uri.userInfo.isNotEmpty) return null;

    return uri;
  }

  /// Returns a validated `tel:` [Uri] if [rawPhone] is a safe dialable string.
  static Uri? parseSafeTelUri(String? rawPhone) {
    if (rawPhone == null) return null;
    final trimmed = rawPhone.trim();
    if (trimmed.isEmpty || _controlChars.hasMatch(trimmed)) {
      return null;
    }
    if (!_telChars.hasMatch(trimmed)) {
      return null;
    }
    final digitCount = trimmed.replaceAll(RegExp(r'[^0-9]'), '').length;
    if (digitCount < 3) {
      return null;
    }
    return Uri(scheme: 'tel', path: trimmed);
  }
}
