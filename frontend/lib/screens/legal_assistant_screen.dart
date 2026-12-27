import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String kBackendBaseUrl = 'http://192.168.47.137:8000';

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
    final regex = RegExp(r'\*\*(.+?)\*\*');
    int lastIndex = 0;

    for (final match in regex.allMatches(input)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: input.substring(lastIndex, match.start),
          style: style,
        ));
      }
      spans.add(TextSpan(
        text: match.group(1),
        style: style.copyWith(fontWeight: FontWeight.bold),
      ));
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

class LegalAssistantScreen extends StatefulWidget {
  const LegalAssistantScreen({super.key});

  @override
  State<LegalAssistantScreen> createState() => _LegalAssistantScreenState();
}

class _LegalAssistantScreenState extends State<LegalAssistantScreen> {
  final TextEditingController _queryController = TextEditingController();
  String _selectedLanguage = 'auto';
  String? _selectedAct;
  bool _isLoading = false;
  String _answerText = '';
  String _disclaimerText = '';
  List<Map<String, dynamic>> _citations = [];

  Future<void> _askLegalQuestion() async {
    final query = _queryController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _answerText = '';
      _citations = [];
    });

    try {
      final response = await http
          .post(
            Uri.parse('$kBackendBaseUrl/ask'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'query': query,
              'language': _selectedLanguage,
              'act_filter': _selectedAct,
              'top_k': 5,
              'history': [],
            }),
          )
          .timeout(const Duration(seconds: 35));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw Exception(data['detail'] ?? 'Request failed');
      }

      setState(() {
        _answerText = (data['answer'] ?? '').toString();
        _disclaimerText = (data['disclaimer'] ?? '').toString();
        final rawCitations = data['citations'];
        if (rawCitations is List) {
          _citations = rawCitations
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      });
    } catch (e) {
      setState(() {
        _answerText = 'Error: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Let's Know AI — BNS / BNSS / BSA"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedLanguage,
                    decoration: const InputDecoration(
                      labelText: 'Language',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'auto', child: Text('Auto')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'ta', child: Text('Tamil')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedLanguage = val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedAct,
                    decoration: const InputDecoration(
                      labelText: 'Act Filter',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('All Acts')),
                      DropdownMenuItem(value: 'BNS', child: Text('BNS 2023')),
                      DropdownMenuItem(value: 'BNSS', child: Text('BNSS 2023')),
                      DropdownMenuItem(value: 'BSA', child: Text('BSA 2023')),
                    ],
                    onChanged: (val) => setState(() => _selectedAct = val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _queryController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Ask a legal question or describe a scenario...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _askLegalQuestion,
                child: Text(_isLoading ? 'Analyzing...' : 'Ask Legal AI'),
              ),
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_answerText.isNotEmpty) ...[
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FormattedLegalText(text: _answerText),
                ),
              ),
              if (_citations.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Referenced Provisions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _citations.map((c) {
                    final label = (c['source_label'] ?? '').toString();
                    final title = (c['section_title'] ?? '').toString();
                    return Chip(
                      label: Text(title.isNotEmpty ? '$label — $title' : label),
                    );
                  }).toList(),
                ),
              ],
              if (_disclaimerText.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _disclaimerText,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
