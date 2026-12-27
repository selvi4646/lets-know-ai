import 'package:flutter/material.dart';

class FormattedLegalText extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;

  const FormattedLegalText({
    super.key,
    required this.text,
    this.baseStyle,
  });

  List<InlineSpan> _parseBoldSpans(String input, TextStyle style) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*', dotAll: true);
    int lastIndex = 0;

    for (final match in regex.allMatches(input)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: input.substring(lastIndex, match.start),
          style: style,
        ));
      }

      final boldContent = match.group(1) ?? '';
      if (boldContent.isNotEmpty) {
        spans.add(TextSpan(
          text: boldContent,
          style: style.copyWith(
            fontWeight: FontWeight.w700,
            color: style.color ?? Colors.black,
          ),
        ));
      }

      lastIndex = match.end;
    }

    if (lastIndex < input.length) {
      spans.add(TextSpan(
        text: input.substring(lastIndex),
        style: style,
      ));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final defaultStyle = baseStyle ??
        const TextStyle(
          fontSize: 15,
          height: 1.45,
          color: Colors.black87,
        );

    final lines = text.split('\n');
    final widgets = <Widget>[];

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      if (line.startsWith('## ')) {
        final titleText = line.substring(3).replaceAll('**', '').trim();
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text(
            titleText,
            style: defaultStyle.copyWith(
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ));
      } else if (line.startsWith('### ')) {
        final subText = line.substring(4).replaceAll('**', '').trim();
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(
            subText,
            style: defaultStyle.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ));
      } else {
        final displayLine =
            line.startsWith('- ') ? '• ${line.substring(2)}' : line;
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: RichText(
            text: TextSpan(
              children: _parseBoldSpans(displayLine, defaultStyle),
            ),
          ),
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
}