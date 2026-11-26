import 'package:material_ui/material_ui.dart';

// Compiled once at startup instead of on every call.
final _boldDouble = RegExp(r'\*\*(.+?)\*\*');
final _boldSingle = RegExp(r'\*(.+?)\*');
final _italicDouble = RegExp(r'__(.+?)__');
final _italicSingle = RegExp(r'_(.+?)_');
final _inlineMarkdown = RegExp(r'\*\*(.+?)\*\*|__(.+?)__|_(.+?)_');

/// Strips inline Markdown formatting markers from text for plain preview display.
/// Handles: **bold**, *italic*, __bold__, _italic_
String stripMarkdown(String text) {
  return text
      .replaceAllMapped(_boldDouble, (m) => m.group(1)!)
      .replaceAllMapped(_boldSingle, (m) => m.group(1)!)
      .replaceAllMapped(_italicDouble, (m) => m.group(1)!)
      .replaceAllMapped(_italicSingle, (m) => m.group(1)!);
}

/// Strips markdown AND replaces newlines with spaces so the text flows
/// continuously in list tile previews.
String flattenContent(String text) {
  return stripMarkdown(text).replaceAll('\n', ' ');
}

/// Parses inline Markdown formatting markers into a [TextSpan] tree suitable
/// for [RichText].
///
/// Supported markers:
/// - `**text**` → bold
/// - `__text__` → italic
/// - `_text_`   → italic
///
/// Double-underscore is tried before single-underscore so the longer delimiter
/// wins at shared boundaries.
///
/// Unmatched markers are left as-is in the output. Newlines are preserved.
TextSpan parseInlineMarkdown(String text, {TextStyle? baseStyle}) {
  final spans = <InlineSpan>[];

  int lastEnd = 0;
  for (final match in _inlineMarkdown.allMatches(text)) {
    // Add any plain text before this match.
    if (match.start > lastEnd) {
      spans.add(
        TextSpan(text: text.substring(lastEnd, match.start), style: baseStyle),
      );
    }

    if (match.group(1) != null) {
      // **bold**
      spans.add(
        TextSpan(
          text: match.group(1),
          style: (baseStyle ?? const TextStyle()).copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else if (match.group(2) != null) {
      // __italic__
      spans.add(
        TextSpan(
          text: match.group(2),
          style: (baseStyle ?? const TextStyle()).copyWith(
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    } else if (match.group(3) != null) {
      // _italic_
      spans.add(
        TextSpan(
          text: match.group(3),
          style: (baseStyle ?? const TextStyle()).copyWith(
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    lastEnd = match.end;
  }

  // Add any remaining text after the last match.
  if (lastEnd < text.length) {
    spans.add(TextSpan(text: text.substring(lastEnd), style: baseStyle));
  }

  return TextSpan(
    children: spans.isNotEmpty ? spans : null,
    text: spans.isEmpty ? text : null,
    style: spans.isEmpty ? baseStyle : null,
  );
}
