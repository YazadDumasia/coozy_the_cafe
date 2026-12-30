import 'package:material_ui/material_ui.dart';

/// Dependency-free, dual-theme Material renderer for semantic policy HTML
/// stored in localization JSON (`blockquote`, `h2`/`h3`, `p`, `ul`/`ol`, `li`,
/// `hr`, `strong`/`b`, `em`/`i`, `u`, `code`, `br`).
class AiPolicyHtmlView extends StatelessWidget {
  const AiPolicyHtmlView({super.key, required this.html});

  final String html;

  static final RegExp _blockRegex = RegExp(
    r'<(blockquote|h2|h3|p|ul|ol)(?:\s[^>]*)?>([\s\S]*?)<\/\1>|<(hr)\s*/?>',
    caseSensitive: false,
  );
  static final RegExp _listItemRegex = RegExp(
    r'<li(?:\s[^>]*)?>([\s\S]*?)<\/li>',
    caseSensitive: false,
  );
  static final RegExp _inlineTokenRegex = RegExp(
    r'(<\/?(?:strong|b|em|i|u|code|br)\s*/?>)',
    caseSensitive: false,
  );

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(html);
    if (blocks.isEmpty && html.trim().isNotEmpty) {
      return _buildParagraph(context, html.trim());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildBlockWidget(context, blocks[i]),
        ],
      ],
    );
  }

  List<_HtmlBlock> _parseBlocks(String input) {
    final blocks = <_HtmlBlock>[];
    var cursor = 0;
    for (final match in _blockRegex.allMatches(input)) {
      if (match.start > cursor) {
        final trailing = input.substring(cursor, match.start).trim();
        if (trailing.isNotEmpty) {
          blocks.add(_HtmlBlock(tag: 'p', content: trailing));
        }
      }
      final hrTag = match.group(3)?.toLowerCase();
      if (hrTag == 'hr') {
        blocks.add(const _HtmlBlock(tag: 'hr', content: ''));
      } else {
        final tag = (match.group(1) ?? 'p').toLowerCase();
        final body = match.group(2) ?? '';
        blocks.add(_HtmlBlock(tag: tag, content: body));
      }
      cursor = match.end;
    }
    if (cursor < input.length) {
      final tail = input.substring(cursor).trim();
      if (tail.isNotEmpty) {
        blocks.add(_HtmlBlock(tag: 'p', content: tail));
      }
    }
    return blocks;
  }

  Widget _buildBlockWidget(BuildContext context, _HtmlBlock block) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    switch (block.tag) {
      case 'blockquote':
        final baseStyle =
            theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onErrorContainer,
              height: 1.4,
            ) ??
            TextStyle(color: colorScheme.onErrorContainer);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.errorContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.error.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  _buildInlineSpans(
                    block.content,
                    baseStyle: baseStyle,
                    colorScheme: colorScheme,
                    strongColor: colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        );

      case 'h2':
      case 'h3':
        final headingStyle =
            (block.tag == 'h2'
                    ? theme.textTheme.titleMedium
                    : theme.textTheme.titleSmall)
                ?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ) ??
            TextStyle(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            );
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text.rich(
            _buildInlineSpans(
              block.content,
              baseStyle: headingStyle,
              colorScheme: colorScheme,
            ),
          ),
        );

      case 'ul':
      case 'ol':
        final items = _listItemRegex
            .allMatches(block.content)
            .map((m) => (m.group(1) ?? '').trim())
            .where((item) => item.isNotEmpty)
            .toList();
        final itemStyle =
            theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ) ??
            TextStyle(color: colorScheme.onSurfaceVariant);
        final isOrdered = block.tag == 'ol';
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1, right: 8),
                      child: Text(
                        isOrdered ? '${i + 1}.' : '•',
                        style: itemStyle.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontFeatures: isOrdered
                              ? const [FontFeature.tabularFigures()]
                              : null,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text.rich(
                        _buildInlineSpans(
                          items[i],
                          baseStyle: itemStyle,
                          colorScheme: colorScheme,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );

      case 'hr':
        return Divider(
          height: 12,
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        );

      case 'p':
      default:
        return _buildParagraph(context, block.content);
    }
  }

  Widget _buildParagraph(BuildContext context, String rawContent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bodyStyle =
        theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          height: 1.45,
        ) ??
        TextStyle(color: colorScheme.onSurfaceVariant);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Text.rich(
        _buildInlineSpans(
          rawContent,
          baseStyle: bodyStyle,
          colorScheme: colorScheme,
        ),
      ),
    );
  }

  TextSpan _buildInlineSpans(
    String rawHtml, {
    required TextStyle baseStyle,
    required ColorScheme colorScheme,
    Color? strongColor,
  }) {
    final spans = <InlineSpan>[];
    var boldDepth = 0;
    var italicDepth = 0;
    var underlineDepth = 0;
    var codeDepth = 0;
    var cursor = 0;

    void emitText(String segment) {
      if (segment.isEmpty) return;
      final stripped = segment.replaceAll(RegExp(r'<[^>]+>'), '');
      final decoded = _decodeHtmlEntities(stripped);
      if (decoded.isEmpty) return;
      final isCode = codeDepth > 0;
      spans.add(
        TextSpan(
          text: decoded,
          style: baseStyle.copyWith(
            fontWeight: boldDepth > 0 || isCode
                ? FontWeight.w700
                : baseStyle.fontWeight,
            fontStyle: italicDepth > 0 ? FontStyle.italic : baseStyle.fontStyle,
            decoration: underlineDepth > 0
                ? TextDecoration.underline
                : baseStyle.decoration,
            fontFamily: isCode ? 'monospace' : baseStyle.fontFamily,
            color: isCode
                ? colorScheme.primary
                : (boldDepth > 0
                      ? (strongColor ?? colorScheme.onSurface)
                      : baseStyle.color),
          ),
        ),
      );
    }

    for (final match in _inlineTokenRegex.allMatches(rawHtml)) {
      if (match.start > cursor) {
        emitText(rawHtml.substring(cursor, match.start));
      }
      final rawTag = match.group(0)!.toLowerCase();
      if (rawTag.startsWith('<br')) {
        spans.add(TextSpan(text: '\n', style: baseStyle));
      } else {
        final isClosing = rawTag.startsWith('</');
        final tagName = rawTag.replaceAll(RegExp(r'[<>/\s]'), '');
        final delta = isClosing ? -1 : 1;
        switch (tagName) {
          case 'strong':
          case 'b':
            boldDepth = (boldDepth + delta).clamp(0, 16);
          case 'em':
          case 'i':
            italicDepth = (italicDepth + delta).clamp(0, 16);
          case 'u':
            underlineDepth = (underlineDepth + delta).clamp(0, 16);
          case 'code':
            codeDepth = (codeDepth + delta).clamp(0, 16);
        }
      }
      cursor = match.end;
    }

    if (cursor < rawHtml.length) {
      emitText(rawHtml.substring(cursor));
    }

    return TextSpan(style: baseStyle, children: spans);
  }

  static String _decodeHtmlEntities(String text) {
    return text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&mdash;', '—')
        .replaceAll('&ndash;', '–')
        .replaceAll('&bull;', '•');
  }
}

class _HtmlBlock {
  const _HtmlBlock({required this.tag, required this.content});

  final String tag;
  final String content;
}
