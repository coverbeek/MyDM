import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class OllamaService {
  String baseUrl;
  String model;

  OllamaService({
    this.baseUrl = 'http://localhost:11434',
    this.model = 'llama3',
  });

  Future<bool> isConnected() async {
    try {
      final res =
          await http.get(Uri.parse('$baseUrl/')).timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> getAvailableModels() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/tags'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final models = data['models'] as List<dynamic>? ?? [];
        return models.map((m) => m['name'] as String).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Non-streaming request with forced JSON output (for structured extraction).
  Future<Map<String, dynamic>> chatJson(
      List<Map<String, String>> messages) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': model,
              'messages': messages,
              'stream': false,
              'format': 'json',
            }),
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final content =
            (data['message'] as Map?)?['content'] as String? ?? '{}';
        final parsed = jsonDecode(content);
        if (parsed is Map<String, dynamic>) return parsed;
      }
    } catch (_) {}
    return {};
  }

  /// Non-streaming plain-text call — used for background tasks like log summarisation.
  Future<String> chatText(
    List<Map<String, String>> messages, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'model': model, 'messages': messages, 'stream': false}),
          )
          .timeout(timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return (data['message'] as Map?)?['content'] as String? ?? '';
      }
    } catch (_) {}
    return '';
  }

  Stream<String> chat(List<Map<String, String>> messages) async* {
    final client = http.Client();
    try {
      final req = http.Request('POST', Uri.parse('$baseUrl/api/chat'));
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode({'model': model, 'messages': messages, 'stream': true});

      final res = await client.send(req);
      await for (final line in res.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        if (line.isEmpty) continue;
        try {
          final json = jsonDecode(line) as Map<String, dynamic>;
          if (json['done'] == true) break;
          final content =
              (json['message'] as Map<String, dynamic>?)?['content'] as String? ?? '';
          if (content.isNotEmpty) yield content;
        } catch (_) {
          continue;
        }
      }
    } finally {
      client.close();
    }
  }
}
