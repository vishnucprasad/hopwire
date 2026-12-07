import 'package:flutter/painting.dart';

class JsonSyntaxColors {
  const JsonSyntaxColors({
    required this.key,
    required this.string,
    required this.number,
    required this.literal,
  });

  final Color key; // "name":
  final Color string; // "value"
  final Color number; // 42
  final Color literal; // true / false / null
}

// Regex-based JSON highlighter. It never throws on invalid JSON, which
// matters because it runs on every keystroke while the user is typing.
//
// The concatenated text of the returned spans always equals [source]
// exactly (required by TextEditingController.buildTextSpan).
abstract final class JsonHighlighter {
  static final _token = RegExp(
    r'("(?:\\.|[^"\\])*")' // 1: string
    r'|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)' // 2: number
    r'|(\btrue\b|\bfalse\b|\bnull\b)', // 3: literal
  );

  static List<TextSpan> spans(String source, JsonSyntaxColors colors) {
    final out = <TextSpan>[];
    var last = 0;

    for (final m in _token.allMatches(source)) {
      if (m.start > last) {
        out.add(TextSpan(text: source.substring(last, m.start)));
      }
      final Color color;
      if (m.group(1) != null) {
        color = _followedByColon(source, m.end) ? colors.key : colors.string;
      } else if (m.group(2) != null) {
        color = colors.number;
      } else {
        color = colors.literal;
      }
      out.add(
        TextSpan(
          text: m.group(0),
          style: TextStyle(color: color),
        ),
      );
      last = m.end;
    }
    if (last < source.length) {
      out.add(TextSpan(text: source.substring(last)));
    }
    return out;
  }

  // A string is an object key when the next non-space character is `:`.
  static bool _followedByColon(String s, int from) {
    for (var i = from; i < s.length; i++) {
      final ch = s.codeUnitAt(i);
      if (ch == 0x20 || ch == 0x09 || ch == 0x0A || ch == 0x0D) continue;
      return ch == 0x3A;
    }
    return false;
  }
}
