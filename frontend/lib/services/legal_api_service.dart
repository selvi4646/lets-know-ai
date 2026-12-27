import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class LegalApiService {
  final String baseUrl;

  LegalApiService(String rawBaseUrl)
      : baseUrl = rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Future<int?> checkHealth() async {
    final res = await http
        .get(Uri.parse('$baseUrl/health'))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as dynamic;
      return (data['indexed_chunks'] as num?)?.toInt() ?? 0;
    }
    return null;
  }

  Future<dynamic> askQuestion({
    required String query,
    required String language,
    required dynamic actFilter,
    required dynamic history,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/ask'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'query': query,
        'language': language,
        'act_filter': actFilter,
        'top_k': 5,
        'history': history,
      }),
    );

    final data = jsonDecode(res.body) as dynamic;
    if (res.statusCode != 200) {
      throw Exception('Error ${res.statusCode}: ${data['detail'] ?? res.body}');
    }
    return data;
  }

  Future<dynamic> draftComplaint({
    required String incidentDetails,
    required String complainantName,
    required String complainantAddress,
    required String respondentDetails,
    required String incidentDate,
    required String incidentLocation,
    required String language,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/draft-complaint'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'incident_details': incidentDetails,
        'complainant_name':
            complainantName.isEmpty ? '[Complainant Name]' : complainantName,
        'complainant_address': complainantAddress.isEmpty
            ? '[Complainant Address]'
            : complainantAddress,
        'respondent_details': respondentDetails.isEmpty
            ? '[Accused / Respondent Details]'
            : respondentDetails,
        'incident_date':
            incidentDate.isEmpty ? '[Date of Incident]' : incidentDate,
        'incident_location': incidentLocation.isEmpty
            ? '[Location of Incident]'
            : incidentLocation,
        'language': language,
        'top_k': 6,
      }),
    );

    final data = jsonDecode(res.body) as dynamic;
    if (res.statusCode != 200) {
      throw Exception('Error ${res.statusCode}: ${data['detail'] ?? res.body}');
    }
    return data;
  }

  Future<String> exportPdf({
    required String title,
    required String content,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/export-pdf'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title, 'content': content}),
    );

    if (res.statusCode != 200) {
      throw Exception('PDF export failed (${res.statusCode})');
    }

    final Uint8List bytes = res.bodyBytes;
    final safeName =
        '${title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')}.pdf';

    Directory? targetDir;
    if (Platform.isAndroid) {
      final downloadsDir = Directory('/storage/emulated/0/Download');
      if (await downloadsDir.exists()) {
        targetDir = downloadsDir;
      } else {
        targetDir = await getExternalStorageDirectory();
      }
    }
    targetDir ??= await getApplicationDocumentsDirectory();

    final file = File('${targetDir.path}/$safeName');
    await file.writeAsBytes(bytes, flush: true);

    return 'PDF saved to ${file.path}';
  }
}