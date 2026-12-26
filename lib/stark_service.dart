import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

class StarkService {
  static const _groqKey = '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';
  static const _geminiKey = '';
  static const _ttsUrl = 'http://192.168.1.100:5000/tts';

  static const _groqWhisper = 'https://api.groq.com/openai/v1/audio/transcriptions';
  static const _groqChat = 'https://api.groq.com/openai/v1/chat/completions';
  static const _geminiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
  final List<Map<String, String>> _history = [];

  static const _systemPrompt = '''Você é o STARK, assistente pessoal inspirado no Tony Stark.
Regras:
- Responda SEMPRE em português do Brasil.
- Seja direto, confiante, com sarcasmo elegante quando couber.
- Chame o usuário de "senhor" ocasionalmente.
- Respostas simples: máximo 2-3 frases. Código: completo.
- Se pedirem algo que você não sabe, admita sem drama.''';

  Future<void> init() async {
    await _tts.setLanguage('pt-BR');
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('history');
    if (saved != null) {
      _history.addAll(List<Map<String, String>>.from(jsonDecode(saved)));
    }
  }

  Future<String?> transcribe(String path) async {
    final file = File(path);
    if (!await file.exists()) return null;
    final req = http.MultipartRequest('POST', Uri.parse(_groqWhisper));
    req.headers['Authorization'] = 'Bearer $_groqKey';
    req.files.add(await http.MultipartFile.fromPath('file', path));
    req.fields['model'] = 'whisper-large-v3-turbo';
    req.fields['language'] = 'pt';
    req.fields['response_format'] = 'text';
    try {
      final res = await req.send().timeout(const Duration(seconds: 30));
      final body = await res.stream.bytesToString();
      return res.statusCode == 200 ? body : null;
    } catch (_) { return null; }
  }

  Future<String> chat(String text) async {
    _history.add({'role': 'user', 'content': text});
    if (_history.length > 20) _history.removeRange(0, _history.length - 20);

    String? reply = await _chatGroq();
    reply ??= await _chatGemini();
    reply ??= 'Sem conexão com os servidores, senhor.';

    _history.add({'role': 'assistant', 'content': reply});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('history', jsonEncode(_history));
    return reply;
  }

  Future<String?> _chatGroq() async {
    try {
      final res = await http.post(
        Uri.parse(_groqChat),
        headers: {'Authorization': 'Bearer $_groqKey', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {'role': 'system', 'content': _systemPrompt},
            ..._history,
          ],
          'temperature': 0.7,
          'max_tokens': 1024,
        }),
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        return jsonDecode(res.body)['choices'][0]['message']['content'];
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _chatGemini() async {
    if (_geminiKey.isEmpty) return null;
    try {
      final res = await http.post(
        Uri.parse('$_geminiUrl?key=$_geminiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{
            'role': 'user',
            'parts': [{'text': '$_systemPrompt\n\n${_history.map((m) => "${m['role']}: ${m['content']}").join('\n')}'}]
          }],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 1024},
        }),
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        return jsonDecode(res.body)['candidates'][0]['content']['parts'][0]['text'];
      }
    } catch (_) {}
    return null;
  }

  Future<void> speak(String text) async {
    try {
      final res = await http.post(
        Uri.parse(_ttsUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.wav');
        await file.writeAsBytes(res.bodyBytes);
        await _player.play(DeviceFileSource(file.path));
        return;
      }
    } catch (_) {}
    await _tts.speak(text);
  }

  void dispose() {
    _player.dispose();
    _tts.stop();
  }
}
