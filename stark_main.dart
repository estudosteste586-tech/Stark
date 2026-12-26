import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Color(0xFF02060D),
  ));
  runApp(const StarkApp());
}

class StarkApp extends StatelessWidget {
  const StarkApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'STARK OS',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF02060D),
      fontFamily: 'monospace',
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF00D8FF),
        secondary: Color(0xFF0088FF),
        surface: Color(0xFF07111E),
      ),
    ),
    home: const StarkOsRoot(),
  );
}

class Sha256 {
  static const _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];
  static int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & 0xffffffff;
  static String hex(List<int> input) {
    final bytes = List<int>.from(input);
    final bitLen = bytes.length * 8;
    bytes.add(0x80);
    while ((bytes.length % 64) != 56) {
      bytes.add(0);
    }
    for (int i = 7; i >= 0; i--) {
      bytes.add((bitLen >> (i * 8)) & 0xff);
    }
    final h = <int>[0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19];
    for (int chunk = 0; chunk < bytes.length; chunk += 64) {
      final w = List<int>.filled(64, 0);
      for (int i = 0; i < 16; i++) {
        final j = chunk + i * 4;
        w[i] = ((bytes[j] << 24) | (bytes[j + 1] << 16) | (bytes[j + 2] << 8) | bytes[j + 3]) & 0xffffffff;
      }
      for (int i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
        final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }
      int a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7];
      for (int i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (hh + s1 + ch + _k[i] + w[i]) & 0xffffffff;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;
        hh = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }
      h[0] = (h[0] + a) & 0xffffffff;
      h[1] = (h[1] + b) & 0xffffffff;
      h[2] = (h[2] + c) & 0xffffffff;
      h[3] = (h[3] + d) & 0xffffffff;
      h[4] = (h[4] + e) & 0xffffffff;
      h[5] = (h[5] + f) & 0xffffffff;
      h[6] = (h[6] + g) & 0xffffffff;
      h[7] = (h[7] + hh) & 0xffffffff;
    }
    return h.map((x) => x.toRadixString(16).padLeft(8, '0')).join();
  }
}

class EdgeNeuralTts {
  static String _secMsGec() {
    final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final ticks = (nowSec + 11644473600) * 10000000;
    final rounded = ticks - (ticks % 3000000000);
    final s = '${rounded}6A5AA1D4EAFF4E9FB37E23D68491D6F4';
    return Sha256.hex(utf8.encode(s)).toUpperCase();
  }

  static String _xmlEscape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String buildExpressiveSsml({
    required String text,
    required String voice,
    required int expMode,
    required int pitchHz,
    required int ratePct,
  }) {
    final basePitch = pitchHz;
    final baseRate = ratePct;
    final sb = StringBuffer();
    sb.write("<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='pt-BR'><voice name='$voice'>");
    if (expMode == 2) {
      sb.write("<prosody pitch='${basePitch + 4}Hz' rate='+18%'>Ha, ha! </prosody><break time='180ms'/>");
    } else if (expMode == 3) {
      sb.write("<prosody pitch='${basePitch + 8}Hz' rate='+22%'>Certo! </prosody><break time='120ms'/>");
    }
    final sentences = text.split(RegExp(r'[.!?]\s+')).where((s) => s.trim().isNotEmpty).toList();
    for (int i = 0; i < sentences.length; i++) {
      final s = sentences[i].trim();
      int p = basePitch;
      int r = baseRate;
      if (expMode == 1) {
        p = basePitch - 4;
        r = baseRate + 8;
      } else if (expMode == 2) {
        if (s.contains('?')) {
          p = basePitch + 8;
          r = baseRate + 12;
        } else if (i % 2 == 0) {
          p = basePitch - 6;
          r = baseRate + 6;
        } else {
          p = basePitch + 2;
          r = baseRate + 14;
        }
      } else if (expMode == 3) {
        p = basePitch + 6;
        r = baseRate + 18;
      } else if (expMode == 4) {
        p = basePitch - 12;
        r = baseRate - 8;
      }
      sb.write("<prosody pitch='${p}Hz' rate='${r >= 0 ? '+' : ''}${r}%' volume='+0%'>${_xmlEscape(s)}</prosody>");
      if (expMode == 2 && s.contains('!')) {
        sb.write("<break time='200ms'/><prosody pitch='${basePitch - 8}Hz' rate='+6%'>Heh, heh... </prosody>");
      }
      if (i < sentences.length - 1) {
        final pause = expMode == 2 ? 240 : 120;
        sb.write("<break time='${pause}ms'/>");
      }
    }
    if (expMode == 2) {
      sb.write("<break time='200ms'/><prosody pitch='${basePitch - 10}Hz' rate='-5%'>Sem noção... </prosody>");
    }
    sb.write("</voice></speak>");
    return sb.toString();
  }

  static Future<Uint8List?> synthesize({required String ssml}) async {
    final secGec = _secMsGec();
    final url = 'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1?TrustedClientToken=6A5AA1D4EAFF4E9FB37E23D68491D6F4&Sec-MS-GEC=$secGec&Sec-MS-GEC-Version=1-130.0.2849.68&ConnectionId=${DateTime.now().microsecondsSinceEpoch}';
    WebSocket? ws;
    try {
      ws = await WebSocket.connect(
        url,
        headers: <String, dynamic>{
          'Pragma': 'no-cache',
          'Cache-Control': 'no-cache',
          'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36 Edg/130.0.0.0',
          'Accept-Encoding': 'gzip, deflate, br',
          'Accept-Language': 'pt-BR,pt;q=0.9,en;q=0.8',
          'Sec-MS-GEC': secGec,
          'Sec-MS-GEC-Version': '1-130.0.2849.68',
        },
      ).timeout(const Duration(seconds: 8));
      final config = 'X-Timestamp:${DateTime.now().toUtc().toIso8601String()}\r\nContent-Type:application/json; charset=utf-8\r\nPath:speech.config\r\n\r\n{"context":{"synthesis":{"audio":{"metadataoptions":{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}';
      ws.add(utf8.encode(config));
      final reqId = DateTime.now().microsecondsSinceEpoch.toString().padLeft(32, '0');
      final ssmlMsg = 'X-RequestId:$reqId\r\nContent-Type:application/ssml+xml\r\nX-Timestamp:${DateTime.now().toUtc().toIso8601String()}Z\r\nPath:ssml\r\n\r\n$ssml';
      ws.add(utf8.encode(ssmlMsg));
      final bytes = BytesBuilder();
      final completer = Completer<Uint8List?>();
      Timer? safety;
      safety = Timer(const Duration(seconds: 14), () {
        if (!completer.isCompleted) completer.complete(bytes.length > 500 ? bytes.takeBytes() : null);
      });
      ws.listen((dynamic data) {
        if (data is List<int>) {
          if (data.length < 2) return;
          final headerLen = (data[0] << 8) | data[1];
          if (data.length < 2 + headerLen) return;
          final header = utf8.decode(data.sublist(2, 2 + headerLen), allowMalformed: true);
          if (header.contains('Path:audio')) {
            bytes.add(data.sublist(2 + headerLen));
          }
        } else if (data is String) {
          if (data.contains('Path:turn.end')) {
            safety?.cancel();
            if (!completer.isCompleted) {
              completer.complete(bytes.length > 500 ? bytes.takeBytes() : null);
            }
          }
        }
      }, onError: (dynamic _) {
        safety?.cancel();
        if (!completer.isCompleted) completer.complete(bytes.length > 500 ? bytes.takeBytes() : null);
      }, onDone: () {
        safety?.cancel();
        if (!completer.isCompleted) completer.complete(bytes.length > 500 ? bytes.takeBytes() : null);
      });
      final res = await completer.future;
      await ws.close();
      return res;
    } catch (_) {
      try { await ws?.close(); } catch (_) {}
      return null;
    }
  }
}

class Telemetry {
  int battery;
  int ramUsedPct;
  int ramAvailMb;
  int ramTotalMb;
  int storageUsedPct;
  int cpuCores;
  double storageFreeGb;
  bool charging;
  String model;
  String android;

  Telemetry({
    this.battery = 0,
    this.charging = false,
    this.ramUsedPct = 0,
    this.ramAvailMb = 0,
    this.ramTotalMb = 0,
    this.storageUsedPct = 0,
    this.storageFreeGb = 0,
    this.cpuCores = 8,
    this.model = 'ANDROID',
    this.android = '13',
  });

  factory Telemetry.fromMap(Map m) => Telemetry(
        battery: (m['battery'] ?? 0).toInt(),
        charging: (m['charging'] ?? false) as bool,
        ramUsedPct: (m['ramUsedPct'] ?? 0).toInt(),
        ramAvailMb: (m['ramAvailMb'] ?? 0).toInt(),
        ramTotalMb: (m['ramTotalMb'] ?? 0).toInt(),
        storageUsedPct: (m['storageUsedPct'] ?? 0).toInt(),
        storageFreeGb: (m['storageFreeGb'] ?? 0).toDouble(),
        cpuCores: (m['cpuCores'] ?? 8).toInt(),
        model: (m['model'] ?? 'ANDROID').toString(),
        android: (m['android'] ?? '13').toString(),
      );
}

class ChatMessage {
  final String role;
  final String text;
  final String? imagePath;
  final int ts;

  ChatMessage({required this.role, required this.text, this.imagePath, required this.ts});

  Map<String, dynamic> toJson() => {'role': role, 'text': text, 'imagePath': imagePath, 'ts': ts};

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        role: (j['role'] ?? 'assistant').toString(),
        text: (j['text'] ?? '').toString(),
        imagePath: j['imagePath']?.toString(),
        ts: (j['ts'] ?? DateTime.now().millisecondsSinceEpoch).toInt(),
      );
}

class ChatSession {
  String id;
  String title;
  List<ChatMessage> messages;

  ChatSession({required this.id, required this.title, required this.messages});

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> j) => ChatSession(
        id: j['id'].toString(),
        title: j['title'].toString(),
        messages: (j['messages'] as List).map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m as Map))).toList(),
      );
}

class Persona {
  final String id;
  final String name;
  final String tag;
  final String prompt;
  const Persona(this.id, this.name, this.tag, this.prompt);
}

class VoiceOption {
  final String id;
  final String name;
  const VoiceOption(this.id, this.name);
}

const personas = <Persona>[
  Persona('stark', 'STARK', 'IRON MAN', 'Você é o STARK, IA inspirada no Tony Stark. Responda em português do Brasil, confiante, direto, sarcástico na medida, chamando o usuário de "senhor" às vezes. Para voz, frases curtas e afiadas.'),
  Persona('jarvis', 'JARVIS', 'OS', 'Você é JARVIS, IA sofisticada, formal e extremamente eficiente. Responda em português do Brasil chamando o usuário de "senhor".'),
  Persona('dev', 'DEV', 'CODE', 'Você é engenheiro de software sênior. Responda em português do Brasil com código completo e direto.'),
  Persona('pdf', 'DOC', 'ANALYST', 'Você analisa documentos e PDFs anexados. Resuma e responda com precisão em português do Brasil.'),
  Persona('image', 'VISUAL', 'GEN', 'Você gera prompts visuais detalhados em inglês para síntese de imagem. Responda apenas o prompt em inglês.'),
  Persona('livre', 'LIVRE', 'GENERAL', 'Você é uma IA assistente completa, direta e útil. Responda em português do Brasil.'),
];

const expNames = <String>['NORMAL', 'STARK IRON MAN', 'RISADAS & IRONIA', 'EMPOLGADO', 'SUSSURRO'];

const voicesList = <VoiceOption>[
  VoiceOption('pt-BR-AntonioNeural', 'STARK BR NEURAL (Antonio)'),
  VoiceOption('pt-BR-FranciscaNeural', 'FRIDAY BR (Francisca)'),
];

class StarkOsRoot extends StatefulWidget {
  const StarkOsRoot({super.key});
  @override
  State<StarkOsRoot> createState() => _StarkOsRootState();
}

class _StarkOsRootState extends State<StarkOsRoot> with TickerProviderStateMixin {
  static const _channel = MethodChannel('com.stark/native');
  late AnimationController _rot;
  late AnimationController _pulse;
  late AnimationController _scan;
  late AnimationController _wave;
  Timer? _clockTimer;
  Timer? _telemetryTimer;

  String _storageDir = '';
  bool _ready = false;
  String _ttsStatus = '...';
  String _clockStr = '';
  Telemetry _tele = Telemetry();
  int _netPingMs = 0;
  String _activeEngine = 'POLLINATIONS (FREE)';

  String _groqKey = '';
  String _geminiKey = '';
  String _openRouterKey = '';
  String _xttsUrl = '';
  bool _useXtTsClone = false;
  bool _usePollinations = true;
  int _selectedVoice = 0;
  int _expMode = 1;
  int _pitchHz = -10;
  int _ratePct = 10;
  bool _autoListen = false;

  List<ChatSession> _sessions = <ChatSession>[];
  String _activeId = '';
  int _personaIdx = 0;

  bool _recording = false;
  bool _thinking = false;
  bool _speaking = false;
  String _statusText = 'ALL SYSTEMS OPERATIONAL';
  String? _attachedName;
  String _attachedText = '';
  String? _lastImagePath;
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _screen = 0;

  ChatSession get _session => _sessions.firstWhere((s) => s.id == _activeId, orElse: () => _sessions.first);

  @override
  void initState() {
    super.initState();
    _rot = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _scan = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 750))..repeat(reverse: true);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNativeSttResult') {
        final text = (call.arguments as String?)?.trim() ?? '';
        if (text.isNotEmpty) {
          _sendMessage(text, fromVoice: true);
        } else {
          setState(() {
            _recording = false;
            _statusText = 'ALL SYSTEMS OPERATIONAL';
          });
        }
      } else if (call.method == 'onNativeSttError') {
        setState(() {
          _recording = false;
          _statusText = 'ALL SYSTEMS OPERATIONAL';
        });
      }
      return null;
    });
    _initAll();
  }

  Future<void> _initAll() async {
    _tickClock();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tickClock());
    _refreshTelemetry();
    _telemetryTimer = Timer.periodic(const Duration(seconds: 3), (_) => _refreshTelemetry());
    try {
      _storageDir = await _channel.invokeMethod<String>('getStorageDir') ?? '';
    } catch (_) {}
    try {
      _ttsStatus = await _channel.invokeMethod<String>('getTtsStatus') ?? 'OFFLINE';
    } catch (_) {}
    await _loadState();
    _measurePing();
    if (mounted) setState(() => _ready = true);
    if (_session.messages.isEmpty) {
      _session.messages.add(ChatMessage(
        role: 'assistant',
        text: 'S.T.A.R.K. OS v3.0 online. Todos os sistemas operacionais, senhor.',
        ts: DateTime.now().millisecondsSinceEpoch,
      ));
      _saveState();
    }
  }

  void _tickClock() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    if (mounted) {
      setState(() {
        _clockStr = '${two(now.day)}/${two(now.month)}/${now.year} ${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
      });
    }
  }

  Future<void> _refreshTelemetry() async {
    try {
      final m = await _channel.invokeMethod<Map>('getTelemetry');
      if (m != null && mounted) {
        setState(() => _tele = Telemetry.fromMap(m));
      }
    } catch (_) {}
  }

  Future<void> _measurePing() async {
    final sw = Stopwatch()..start();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await client.headUrl(Uri.parse('https://text.pollinations.ai/'));
      await req.close().timeout(const Duration(seconds: 4));
      sw.stop();
      if (mounted) setState(() => _netPingMs = sw.elapsedMilliseconds);
    } catch (_) {
      sw.stop();
      if (mounted) setState(() => _netPingMs = sw.elapsedMilliseconds);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _loadState() async {
    try {
      if (_storageDir.isNotEmpty) {
        final f = File('$_storageDir/stark_v3_state.json');
        if (await f.exists()) {
          final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
          final st = Map<String, dynamic>.from((j['settings'] ?? <String, dynamic>{}) as Map);
          _groqKey = (st['groqKey'] ?? '').toString();
          _geminiKey = (st['geminiKey'] ?? '').toString();
          _openRouterKey = (st['openRouterKey'] ?? '').toString();
          _xttsUrl = (st['xttsUrl'] ?? '').toString();
          _useXtTsClone = (st['useXtTsClone'] ?? false) as bool;
          _usePollinations = (st['usePollinations'] ?? true) as bool;
          _selectedVoice = (st['selectedVoice'] ?? 0).toInt();
          _expMode = (st['expMode'] ?? 1).toInt();
          _pitchHz = (st['pitchHz'] ?? -10).toInt();
          _ratePct = (st['ratePct'] ?? 10).toInt();
          _autoListen = (st['autoListen'] ?? false) as bool;
          final raw = j['sessions'] as List?;
          if (raw != null && raw.isNotEmpty) {
            _sessions = raw.map((e) => ChatSession.fromJson(Map<String, dynamic>.from(e as Map))).toList();
            _activeId = (j['activeId'] ?? _sessions.first.id).toString();
          }
        }
      }
    } catch (_) {}
    if (_sessions.isEmpty) {
      _sessions = <ChatSession>[ChatSession(id: 's_${DateTime.now().millisecondsSinceEpoch}', title: 'Sessão Principal', messages: <ChatMessage>[])];
      _activeId = _sessions.first.id;
    }
  }

  Future<void> _saveState() async {
    if (_storageDir.isEmpty) return;
    try {
      final data = <String, dynamic>{
        'settings': <String, dynamic>{
          'groqKey': _groqKey,
          'geminiKey': _geminiKey,
          'openRouterKey': _openRouterKey,
          'xttsUrl': _xttsUrl,
          'useXtTsClone': _useXtTsClone,
          'usePollinations': _usePollinations,
          'selectedVoice': _selectedVoice,
          'expMode': _expMode,
          'pitchHz': _pitchHz,
          'ratePct': _ratePct,
          'autoListen': _autoListen,
        },
        'sessions': _sessions.map((s) => s.toJson()).toList(),
        'activeId': _activeId,
      };
      await File('$_storageDir/stark_v3_state.json').writeAsString(jsonEncode(data));
    } catch (_) {}
  }

  Future<void> _speak(String rawText) async {
    final clean = rawText.replaceAll(RegExp(r'[*#`_~]'), '').trim();
    if (clean.isEmpty) return;
    setState(() {
      _speaking = true;
      _statusText = 'SYNTHESIZING VOICE...';
    });
    bool ok = false;
    if (_useXtTsClone && _xttsUrl.trim().isNotEmpty) {
      ok = await _speakViaXtTs(clean);
    }
    if (!ok) ok = await _speakViaEdgeNeural(clean);
    if (!ok) ok = await _speakViaGoogleTts(clean);
    if (!ok) {
      try {
        await _channel.invokeMethod('speakNative', <String, dynamic>{
          'text': clean,
          'pitch': 1.0 + (_pitchHz / 100.0),
          'rate': 1.0 + (_ratePct / 100.0),
        });
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _speaking = false;
        _statusText = 'ALL SYSTEMS OPERATIONAL';
      });
    }
    if (_screen == 2 && _autoListen && mounted && !_recording && !_thinking) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!_recording && !_thinking && !_speaking) _toggleMic();
    }
  }

  Future<bool> _speakViaXtTs(String text) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await client.postUrl(Uri.parse(_xttsUrl.trim()));
      req.headers.set('Content-Type', 'application/json');
      final body = utf8.encode(jsonEncode(<String, dynamic>{'text': text, 'language': 'pt'}));
      req.contentLength = body.length;
      req.add(body);
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final bytes = await res.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
        if (bytes.length > 1000 && _storageDir.isNotEmpty) {
          final f = File('$_storageDir/xtts_${DateTime.now().millisecondsSinceEpoch}.wav');
          await f.writeAsBytes(bytes);
          final played = await _channel.invokeMethod<bool>('playAudioFile', <String, dynamic>{'path': f.path});
          return played == true;
        }
      }
    } catch (_) {} finally {
      client.close(force: true);
    }
    return false;
  }

  Future<bool> _speakViaEdgeNeural(String text) async {
    try {
      final voiceId = voicesList[_selectedVoice].id;
      final ssml = EdgeNeuralTts.buildExpressiveSsml(
        text: text,
        voice: voiceId,
        expMode: _expMode,
        pitchHz: _pitchHz,
        ratePct: _ratePct,
      );
      final mp3 = await EdgeNeuralTts.synthesize(ssml: ssml);
      if (mp3 != null && mp3.length > 800 && _storageDir.isNotEmpty) {
        final f = File('$_storageDir/edge_${DateTime.now().millisecondsSinceEpoch}.mp3');
        await f.writeAsBytes(mp3);
        final played = await _channel.invokeMethod<bool>('playAudioFile', <String, dynamic>{'path': f.path});
        return played == true;
      }
    } catch (_) {}
    return false;
  }

  Future<bool> _speakViaGoogleTts(String text) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final chunks = <String>[];
      for (int i = 0; i < text.length; i += 170) {
        chunks.add(text.substring(i, min(i + 170, text.length)));
      }
      final bytes = BytesBuilder();
      for (final c in chunks) {
        final url = Uri.parse('https://translate.google.com/translate_tts?ie=UTF-8&q=${Uri.encodeComponent(c)}&tl=pt-BR&client=tw-ob');
        final req = await client.getUrl(url);
        req.headers.set('User-Agent', 'Mozilla/5.0');
        final res = await req.close().timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          await for (final d in res) {
            bytes.add(d);
          }
        }
      }
      final data = bytes.takeBytes();
      if (data.length > 800 && _storageDir.isNotEmpty) {
        final f = File('$_storageDir/gtts_${DateTime.now().millisecondsSinceEpoch}.mp3');
        await f.writeAsBytes(data);
        final played = await _channel.invokeMethod<bool>('playAudioFile', <String, dynamic>{'path': f.path});
        return played == true;
      }
    } catch (_) {} finally {
      client.close(force: true);
    }
    return false;
  }

  Future<void> _toggleMic() async {
    if (_recording) {
      if (_groqKey.trim().isEmpty) {
        try { await _channel.invokeMethod('stopNativeStt'); } catch (_) {}
        setState(() {
          _recording = false;
          _statusText = 'ALL SYSTEMS OPERATIONAL';
        });
        return;
      }
      String? path;
      try { path = await _channel.invokeMethod<String>('stopRecord'); } catch (_) {}
      setState(() {
        _recording = false;
        _thinking = true;
        _statusText = 'NEURAL THINKING...';
      });
      if (path == null) {
        setState(() {
          _thinking = false;
          _statusText = 'ALL SYSTEMS OPERATIONAL';
        });
        return;
      }
      final text = await _transcribeWhisper(path);
      if (text != null && text.trim().isNotEmpty) {
        await _sendMessage(text.trim(), fromVoice: true);
      } else {
        setState(() {
          _thinking = false;
          _statusText = 'ALL SYSTEMS OPERATIONAL';
        });
        _addMessage('assistant', 'Não captei o áudio, senhor.');
      }
    } else {
      try {
        final ok = await _channel.invokeMethod<bool>('requestMic');
        if (ok != true) {
          _addMessage('assistant', 'Permissão de microfone necessária, senhor.');
          return;
        }
        await _channel.invokeMethod('stopSpeak');
        setState(() {
          _recording = true;
          _speaking = false;
          _statusText = 'LISTENING...';
        });
        if (_groqKey.trim().isEmpty) {
          final started = await _channel.invokeMethod<bool>('startNativeStt');
          if (started != true) {
            setState(() {
              _recording = false;
              _statusText = 'ALL SYSTEMS OPERATIONAL';
            });
          }
        } else {
          await _channel.invokeMethod('startRecord');
        }
      } catch (_) {}
    }
  }

  Future<String?> _transcribeWhisper(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    final boundary = '----StarkBoundary${DateTime.now().millisecondsSinceEpoch}';
    final client = HttpClient();
    try {
      final req = await client.postUrl(Uri.parse('https://api.groq.com/openai/v1/audio/transcriptions'));
      req.headers.set('Authorization', 'Bearer ${_groqKey.trim()}');
      req.headers.set('Content-Type', 'multipart/form-data; boundary=$boundary');
      final body = BytesBuilder();
      void addField(String name, String value) {
        body.add(utf8.encode('--$boundary\r\n'));
        body.add(utf8.encode('Content-Disposition: form-data; name="$name"\r\n\r\n'));
        body.add(utf8.encode('$value\r\n'));
      }
      addField('model', 'whisper-large-v3-turbo');
      addField('language', 'pt');
      addField('response_format', 'text');
      body.add(utf8.encode('--$boundary\r\n'));
      body.add(utf8.encode('Content-Disposition: form-data; name="file"; filename="audio.m4a"\r\n'));
      body.add(utf8.encode('Content-Type: audio/mp4\r\n\r\n'));
      body.add(bytes);
      body.add(utf8.encode('\r\n--$boundary--\r\n'));
      final finalBytes = body.takeBytes();
      req.contentLength = finalBytes.length;
      req.add(finalBytes);
      final res = await req.close().timeout(const Duration(seconds: 30));
      final resBody = await res.transform(utf8.decoder).join();
      if (res.statusCode == 200) return resBody.trim();
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _callLlm(String userText, {bool includeHistory = true}) async {
    final sys = personas[_personaIdx].prompt;
    final msgs = <Map<String, String>>[
      <String, String>{'role': 'system', 'content': sys}
    ];
    if (includeHistory) {
      final recent = _session.messages.length > 16 ? _session.messages.sublist(_session.messages.length - 16) : _session.messages;
      for (final m in recent) {
        msgs.add(<String, String>{'role': m.role, 'content': m.text});
      }
    }
    msgs.add(<String, String>{'role': 'user', 'content': userText});

    if (_groqKey.trim().isNotEmpty) {
      setState(() => _activeEngine = 'GROQ LLAMA 3.3 70B');
      final r = await _tryOpenAi('https://api.groq.com/openai/v1/chat/completions', _groqKey.trim(), 'llama-3.3-70b-versatile', msgs);
      if (r != null) return r;
      final r2 = await _tryOpenAi('https://api.groq.com/openai/v1/chat/completions', _groqKey.trim(), 'llama-3.1-8b-instant', msgs);
      if (r2 != null) return r2;
    }
    if (_geminiKey.trim().isNotEmpty) {
      setState(() => _activeEngine = 'GEMINI 2.0 FLASH');
      final g = await _tryGemini(sys, msgs);
      if (g != null) return g;
    }
    if (_openRouterKey.trim().isNotEmpty) {
      setState(() => _activeEngine = 'OPENROUTER');
      final or = await _tryOpenAi('https://openrouter.ai/api/v1/chat/completions', _openRouterKey.trim(), 'meta-llama/llama-3.3-70b-instruct:free', msgs);
      if (or != null) return or;
    }
    if (_usePollinations) {
      setState(() => _activeEngine = 'POLLINATIONS FREE');
      final p = await _tryOpenAi('https://text.pollinations.ai/openai', '', 'openai', msgs);
      if (p != null) return p;
      final p2 = await _tryPollinationsGet(sys, userText);
      if (p2 != null) return p2;
    }
    return 'Não consegui alcançar os servidores de IA. Verifique a conexão ou configure uma chave em Config.';
  }

  Future<String?> _tryOpenAi(String url, String key, String model, List<Map<String, String>> msgs) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.postUrl(Uri.parse(url));
      if (key.isNotEmpty) req.headers.set('Authorization', 'Bearer $key');
      req.headers.set('Content-Type', 'application/json');
      final body = jsonEncode(<String, dynamic>{
        'model': model,
        'messages': msgs,
        'temperature': 0.75,
        'max_tokens': 1024,
      });
      final bytes = utf8.encode(body);
      req.contentLength = bytes.length;
      req.add(bytes);
      final res = await req.close().timeout(const Duration(seconds: 22));
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode == 200) {
        final j = jsonDecode(text) as Map<String, dynamic>;
        return (j['choices'][0]['message']['content'] as String?)?.trim();
      }
    } catch (_) {} finally {
      client.close(force: true);
    }
    return null;
  }

  Future<String?> _tryPollinationsGet(String sys, String userText) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final prompt = Uri.encodeComponent('$sys\n\nUsuário: $userText');
      final req = await client.getUrl(Uri.parse('https://text.pollinations.ai/$prompt?model=openai'));
      final res = await req.close().timeout(const Duration(seconds: 22));
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode == 200 && text.trim().isNotEmpty) return text.trim();
    } catch (_) {} finally {
      client.close(force: true);
    }
    return null;
  }

  Future<String?> _tryGemini(String sys, List<Map<String, String>> msgs) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=${_geminiKey.trim()}';
      final req = await client.postUrl(Uri.parse(url));
      req.headers.set('Content-Type', 'application/json');
      final contents = msgs.where((m) => m['role'] != 'system').map((m) => <String, dynamic>{
            'role': m['role'] == 'assistant' ? 'model' : 'user',
            'parts': <Map<String, String>>[
              <String, String>{'text': m['content'] ?? ''}
            ]
          }).toList();
      final body = jsonEncode(<String, dynamic>{
        'system_instruction': <String, dynamic>{
          'parts': <Map<String, String>>[
            <String, String>{'text': sys}
          ]
        },
        'contents': contents,
        'generationConfig': <String, dynamic>{'temperature': 0.75, 'maxOutputTokens': 1024},
      });
      final bytes = utf8.encode(body);
      req.contentLength = bytes.length;
      req.add(bytes);
      final res = await req.close().timeout(const Duration(seconds: 22));
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode == 200) {
        final j = jsonDecode(text) as Map<String, dynamic>;
        return j['candidates'][0]['content']['parts'][0]['text'] as String?;
      }
    } catch (_) {} finally {
      client.close(force: true);
    }
    return null;
  }

  Future<String?> _generateImage(String prompt) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final url = Uri.parse('https://image.pollinations.ai/prompt/${Uri.encodeComponent(prompt)}?width=1024&height=1024&nologo=true&seed=${DateTime.now().millisecondsSinceEpoch}');
      final req = await client.getUrl(url);
      final res = await req.close().timeout(const Duration(seconds: 45));
      if (res.statusCode == 200) {
        final bytes = await res.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
        if (bytes.length > 1000 && _storageDir.isNotEmpty) {
          final f = File('$_storageDir/img_${DateTime.now().millisecondsSinceEpoch}.jpg');
          await f.writeAsBytes(bytes);
          return f.path;
        }
      }
    } catch (_) {} finally {
      client.close(force: true);
    }
    return null;
  }

  void _addMessage(String role, String text, {String? imagePath}) {
    setState(() {
      _session.messages.add(ChatMessage(role: role, text: text, imagePath: imagePath, ts: DateTime.now().millisecondsSinceEpoch));
      if (_session.title.startsWith('Sessão') && role == 'user' && text.isNotEmpty) {
        _session.title = text.length > 24 ? '${text.substring(0, 24)}...' : text;
      }
    });
    _saveState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _sendMessage(String rawText, {bool fromVoice = false}) async {
    if (rawText.trim().isEmpty) return;
    _msgCtrl.clear();
    final attName = _attachedName;
    final attText = _attachedText;
    setState(() {
      _attachedName = null;
      _attachedText = '';
      _thinking = true;
      _statusText = 'NEURAL THINKING...';
    });
    _addMessage('user', rawText + (attName != null ? '\n📎 $attName' : ''));
    try {
      final lower = rawText.toLowerCase().trim();
      final wantsImage = _personaIdx == 4 || lower.startsWith('/img ') || lower.startsWith('gere uma imagem') || lower.startsWith('desenhe ');
      if (wantsImage) {
        final promptRaw = rawText.replaceFirst(RegExp(r'^/img\s*', caseSensitive: false), '');
        final refined = await _callLlm('Create a detailed visual image prompt in English, output only the prompt: $promptRaw', includeHistory: false);
        final imgPrompt = (refined != null && refined.trim().isNotEmpty) ? refined.trim() : promptRaw;
        final path = await _generateImage(imgPrompt);
        if (path != null) {
          setState(() => _lastImagePath = path);
          _addMessage('assistant', 'Imagem gerada, senhor.\nPrompt: $imgPrompt', imagePath: path);
          if (!fromVoice || _screen == 2) await _speak('Imagem gerada, senhor.');
        } else {
          _addMessage('assistant', 'Falha ao gerar imagem, senhor.');
        }
        setState(() {
          _thinking = false;
          _statusText = 'ALL SYSTEMS OPERATIONAL';
        });
        return;
      }
      String prompt = rawText;
      if (attText.isNotEmpty) {
        prompt = 'Documento ($attName):\n"""\n${attText.substring(0, min(attText.length, 12000))}\n"""\n\nPedido: $rawText';
      }
      final reply = await _callLlm(prompt);
      _addMessage('assistant', reply);
      setState(() {
        _thinking = false;
        _statusText = 'ALL SYSTEMS OPERATIONAL';
      });
      await _speak(reply);
    } catch (e) {
      setState(() {
        _thinking = false;
        _statusText = 'ALL SYSTEMS OPERATIONAL';
      });
      _addMessage('assistant', 'Erro interno: $e');
    }
  }

  Future<void> _pickFile() async {
    try {
      final res = await _channel.invokeMethod<Map>('pickFile');
      if (res == null) return;
      final path = res['path'] as String;
      final name = res['name'] as String;
      final bytes = await File(path).readAsBytes();
      String text = '';
      if (name.toLowerCase().endsWith('.pdf')) {
        text = _extractPdfText(bytes);
      } else {
        text = utf8.decode(bytes, allowMalformed: true);
      }
      setState(() {
        _attachedName = name;
        _attachedText = text;
      });
      if (text.isEmpty) {
        _addMessage('assistant', 'Anexei $name, mas não encontrei texto extraível (PDF escaneado/imagem).');
      } else {
        _addMessage('assistant', 'Documento "$name" carregado (${text.length} caracteres). Digite "resuma" ou pergunte sobre ele.');
      }
    } catch (e) {
      _addMessage('assistant', 'Erro ao abrir arquivo: $e');
    }
  }

  String _extractPdfText(Uint8List bytes) {
    final sb = StringBuffer();
    try {
      final raw = latin1.decode(bytes, allowInvalid: true);
      final streamRegex = RegExp(r'stream\r?\n([\s\S]*?)\r?\nendstream');
      for (final match in streamRegex.allMatches(raw)) {
        final start = match.start + match.group(0)!.indexOf('stream') + 6;
        var end = match.end - 9;
        while (start < end && (bytes[start] == 13 || bytes[start] == 10)) {
          start++;
        }
        while (end > start && (bytes[end - 1] == 13 || bytes[end - 1] == 10)) {
          end--;
        }
        if (end <= start) continue;
        final slice = Uint8List.sublistView(bytes, start, end);
        String content;
        try {
          content = latin1.decode(zlib.decode(slice), allowInvalid: true);
        } catch (_) {
          content = latin1.decode(slice, allowInvalid: true);
        }
        final textRegex = RegExp(r'\(([^()\\]*(?:\\.[^()\\]*)*)\)\s*Tj|\[(.*?)\]\s*TJ', dotAll: true);
        for (final tm in textRegex.allMatches(content)) {
          if (tm.group(1) != null) {
            sb.write('${_unescapePdf(tm.group(1)!)} ');
          } else if (tm.group(2) != null) {
            final inner = RegExp(r'\(([^()\\]*(?:\\.[^()\\]*)*)\)').allMatches(tm.group(2)!);
            for (final im in inner) {
              sb.write(_unescapePdf(im.group(1)!));
            }
            sb.write(' ');
          }
        }
        if (sb.length > 14000) break;
      }
    } catch (_) {}
    return sb.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _unescapePdf(String s) => s
      .replaceAll(r'\(', '(')
      .replaceAll(r'\)', ')')
      .replaceAll(r'\\', '\\')
      .replaceAll(r'\n', '\n')
      .replaceAll(r'\r', '')
      .replaceAll(r'\t', ' ');

  void _newSession() {
    final id = 's_${DateTime.now().millisecondsSinceEpoch}';
    setState(() {
      _sessions.insert(0, ChatSession(id: id, title: 'Sessão ${_sessions.length + 1}', messages: <ChatMessage>[]));
      _activeId = id;
      _screen = 1;
    });
    _saveState();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _telemetryTimer?.cancel();
    _rot.dispose();
    _pulse.dispose();
    _scan.dispose();
    _wave.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(),
      body: Stack(children: [
        _buildBg(),
        SafeArea(
          child: _screen == 0 ? _buildHudHome() : (_screen == 1 ? _buildChatScreen() : _buildVoiceModeScreen()),
        ),
      ]),
    );
  }

  Widget _buildBg() {
    return AnimatedBuilder(
      animation: _scan,
      builder: (_, __) => CustomPaint(painter: HudGridPainter(_scan.value, _pulse.value), size: Size.infinite),
    );
  }

  Widget _buildHudHome() {
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.65),
          border: Border(bottom: BorderSide(color: const Color(0xFF00D8FF).withOpacity(0.35))),
        ),
        child: Row(children: [
          const Text('STARK OS Ver. 3.0', style: TextStyle(color: Color(0xFF00D8FF), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.4)),
          const SizedBox(width: 10),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _ready ? const Color(0xFF00FF88) : Colors.orange,
              boxShadow: <BoxShadow>[BoxShadow(color: _ready ? const Color(0xFF00FF88) : Colors.orange, blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 5),
          Text(_ready ? 'STATUS: ONLINE' : 'BOOTING...', style: const TextStyle(color: Color(0xFF00FF88), fontSize: 10, letterSpacing: 1)),
          const Spacer(),
          Text(_clockStr, style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 10)),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: _hudPanel(
                  title: 'SYSTEM DIAGNOSTICS',
                  child: Row(children: [
                    _ringGauge('${_tele.battery}%', _tele.battery / 100.0, '${_tele.charging ? "⚡" : ""} BATERIA'),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _barRow('RAM', _tele.ramUsedPct, '${_tele.ramAvailMb}MB LIVRE'),
                        const SizedBox(height: 6),
                        _barRow('DISCO', _tele.storageUsedPct, '${_tele.storageFreeGb}GB LIVRE'),
                        const SizedBox(height: 6),
                        Text('${_tele.cpuCores} CORES · ANDROID ${_tele.android}', style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 9)),
                      ]),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _hudPanel(
                  title: 'AI & NETWORK',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _kvRow('MOTOR', _activeEngine),
                    _kvRow('PING', _netPingMs > 0 ? '$_netPingMs ms' : 'MEDINDO...'),
                    _kvRow('TTS', _speaking ? 'FALANDO' : (_useXtTsClone ? 'XTTS CLONE' : 'NEURAL STARK BR')),
                    _kvRow('SESSÕES', '${_sessions.length} · ${_session.messages.length} MSGS'),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _thinking ? null : _toggleMic,
              child: SizedBox(
                height: 260,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: Listenable.merge(<Listenable?>[_rot, _pulse, _scan, _wave]),
                      builder: (_, __) => CustomPaint(
                        size: const Size(260, 260),
                        painter: ArcReactorHudPainter(
                          rot: _rot.value,
                          pulse: _pulse.value,
                          scan: _scan.value,
                          wave: _wave.value,
                          active: _recording || _speaking || _thinking,
                          isRec: _recording,
                          isSpeak: _speaking,
                        ),
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text(
                        'STARK',
                        style: TextStyle(
                          color: Color(0xFF00D8FF),
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 6,
                          shadows: <Shadow>[Shadow(color: Color(0xFF00D8FF), blurRadius: 16)],
                        ),
                      ),
                      const Text('JUST A RATHER VERY INTELLIGENT SYSTEM', style: TextStyle(color: Color(0xFF5BB8D6), fontSize: 7.5, letterSpacing: 1.4)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (_recording ? const Color(0xFF00FF88) : (_speaking ? const Color(0xFF00D8FF) : const Color(0xFF0088FF))).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _recording ? const Color(0xFF00FF88) : const Color(0xFF00D8FF)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(_recording ? Icons.mic : (_speaking ? Icons.graphic_eq : Icons.radar), size: 14, color: _recording ? const Color(0xFF00FF88) : const Color(0xFF00D8FF)),
                          const SizedBox(width: 5),
                          Text(_statusText, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                        ]),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF06101C).withOpacity(0.85),
                border: Border.all(color: const Color(0xFF00D8FF).withOpacity(0.4)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('SYSTEM STATUS', style: TextStyle(color: Color(0xFF7CE8FF), fontSize: 10, letterSpacing: 1.5)),
                  Text(_recording ? 'MIC: ON' : (_speaking ? 'AUDIO: TX' : 'IDLE'), style: const TextStyle(color: Color(0xFF00FF88), fontSize: 10, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 6),
                AnimatedBuilder(
                  animation: _wave,
                  builder: (_, __) => Row(
                    children: List<Widget>.generate(28, (i) {
                      final active = (_recording || _speaking) ? (sin(_wave.value * 2 * pi + i * 0.5).abs() > 0.25) : (i < 16);
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          height: active ? 10 : 5,
                          decoration: BoxDecoration(
                            color: active ? const Color(0xFF00D8FF) : const Color(0xFF0A2A40),
                            boxShadow: active ? <BoxShadow>[BoxShadow(color: const Color(0xFF00D8FF).withOpacity(0.6), blurRadius: 4)] : null,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: personas.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final p = personas[i];
                  final sel = i == _personaIdx;
                  return GestureDetector(
                    onTap: () => setState(() => _personaIdx = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? const Color(0xFF00D8FF).withOpacity(0.22) : const Color(0xFF07111E),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: sel ? const Color(0xFF00D8FF) : const Color(0xFF174060)),
                      ),
                      child: Text('${p.name} · ${p.tag}', style: TextStyle(color: sel ? Colors.white : const Color(0xFF7CE8FF), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            _hudPanel(
              title: 'VOICE SYNTHESIS & EXPRESSION',
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedVoice = (_selectedVoice + 1) % voicesList.length;
                          _saveState();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                        decoration: BoxDecoration(color: const Color(0xFF081A2B), border: Border.all(color: const Color(0xFF00D8FF)), borderRadius: BorderRadius.circular(4)),
                        child: Row(children: [
                          const Icon(Icons.record_voice_over, size: 14, color: Color(0xFF00D8FF)),
                          const SizedBox(width: 6),
                          Expanded(child: Text(voicesList[_selectedVoice].name, style: const TextStyle(color: Colors.white, fontSize: 10), overflow: TextOverflow.ellipsis)),
                          const Icon(Icons.swap_horiz, size: 14, color: Color(0xFF7CE8FF)),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _speak('Senhor, todos os sistemas estão operacionais. Ha, ha! Não é todo dia que se tem um Stark no bolso.'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(color: const Color(0xFF00D8FF), borderRadius: BorderRadius.circular(4)),
                      child: const Text('TESTAR VOZ', style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List<Widget>.generate(expNames.length, (i) {
                      final sel = i == _expMode;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _expMode = i);
                          _saveState();
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: sel ? const Color(0xFF00D8FF).withOpacity(0.25) : const Color(0xFF081524),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: sel ? const Color(0xFF00D8FF) : const Color(0xFF163852)),
                          ),
                          child: Text(expNames[i], style: TextStyle(color: sel ? Colors.white : const Color(0xFF7CE8FF), fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  Text('PITCH ${_pitchHz >= 0 ? "+" : ""}${_pitchHz}Hz', style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 9)),
                  Expanded(
                    child: Slider(
                      value: _pitchHz.toDouble(),
                      min: -20,
                      max: 16,
                      divisions: 18,
                      activeColor: const Color(0xFF00D8FF),
                      onChanged: (double v) {
                        setState(() => _pitchHz = v.round());
                        _saveState();
                      },
                    ),
                  ),
                ]),
                Row(children: [
                  Text('RITMO ${_ratePct >= 0 ? "+" : ""}${_ratePct}%', style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 9)),
                  Expanded(
                    child: Slider(
                      value: _ratePct.toDouble(),
                      min: -20,
                      max: 40,
                      divisions: 12,
                      activeColor: const Color(0xFF00D8FF),
                      onChanged: (double v) {
                        setState(() => _ratePct = v.round());
                        _saveState();
                      },
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 10),
            _hudPanel(
              title: 'COMMAND DECK · ALL MODULES FUNCTIONAL',
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.45,
                children: <Widget>[
                  _moduleTile(Icons.chat_bubble_outline, 'CHAT & TECLADO', () => setState(() => _screen = 1)),
                  _moduleTile(Icons.graphic_eq, 'MODO VOZ LIVE', () => setState(() => _screen = 2)),
                  _moduleTile(Icons.image_outlined, 'GERAR IMAGEM', _openImageDialog),
                  _moduleTile(Icons.picture_as_pdf_outlined, 'LER PDF / TXT', () {
                    setState(() => _screen = 1);
                    _pickFile();
                  }),
                  _moduleTile(Icons.history, 'CONVERSAS', () => _scaffoldKey.currentState?.openDrawer()),
                  _moduleTile(Icons.tune, 'CONFIG API / CLONE', _openSettings),
                ],
              ),
            ),
          ]),
        ),
      ),
      _buildBottomDock(),
    ]);
  }

  Widget _hudPanel({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF050E18).withOpacity(0.88),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF00D8FF).withOpacity(0.35)),
        boxShadow: <BoxShadow>[BoxShadow(color: const Color(0xFF00D8FF).withOpacity(0.08), blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 3, height: 10, color: const Color(0xFF00D8FF)),
          const SizedBox(width: 6),
          Text(title, style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        ]),
        const Divider(color: Color(0xFF122B40), height: 12),
        child,
      ]),
    );
  }

  Widget _ringGauge(String value, double pct, String label) {
    return Column(children: [
      SizedBox(
        width: 52,
        height: 52,
        child: Stack(alignment: Alignment.center, children: [
          CircularProgressIndicator(
            value: pct.clamp(0.0, 1.0).toDouble(),
            strokeWidth: 4,
            backgroundColor: const Color(0xFF0D263A),
            color: pct < 0.2 ? Colors.redAccent : const Color(0xFF00D8FF),
          ),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        ]),
      ),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 8)),
    ]);
  }

  Widget _barRow(String label, int pct, String sub) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 8.5)),
        Text('$pct%', style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.bold)),
      ]),
      const SizedBox(height: 2),
      ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: (pct / 100.0).clamp(0.0, 1.0).toDouble(),
          minHeight: 4,
          backgroundColor: const Color(0xFF0D263A),
          color: const Color(0xFF00D8FF),
        ),
      ),
      Text(sub, style: const TextStyle(color: Colors.white38, fontSize: 7.5)),
    ]);
  }

  Widget _kvRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Text('$k: ', style: const TextStyle(color: Color(0xFF5BB8D6), fontSize: 9)),
        Expanded(child: Text(v, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
      ]),
    );
  }

  Widget _moduleTile(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF071626),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFF00D8FF).withOpacity(0.45)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: const Color(0xFF00D8FF), size: 20),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }

  Widget _buildBottomDock() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.85),
        border: Border(top: BorderSide(color: const Color(0xFF00D8FF).withOpacity(0.4))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          _dockIcon(Icons.dashboard, 'HUD', _screen == 0, () => setState(() => _screen = 0)),
          _dockIcon(Icons.chat, 'CHAT', _screen == 1, () => setState(() => _screen = 1)),
          _dockIcon(Icons.graphic_eq, 'VOZ', _screen == 2, () => setState(() => _screen = 2)),
          _dockIcon(_recording ? Icons.stop_circle : Icons.mic, _recording ? 'PARAR' : 'MIC', _recording, _toggleMic),
          _dockIcon(Icons.settings, 'CFG', false, _openSettings),
        ],
      ),
    );
  }

  Widget _dockIcon(IconData icon, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 20, color: active ? const Color(0xFF00D8FF) : Colors.white54),
          Text(label, style: TextStyle(fontSize: 8.5, color: active ? const Color(0xFF00D8FF) : Colors.white54, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }

  Widget _buildChatScreen() {
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.75),
          border: Border(bottom: BorderSide(color: const Color(0xFF00D8FF).withOpacity(0.4))),
        ),
        child: Row(children: [
          IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF00D8FF)), onPressed: () => setState(() => _screen = 0)),
          Builder(
            builder: (BuildContext ctx) => IconButton(
              icon: const Icon(Icons.menu, color: Color(0xFF7CE8FF)),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
          Expanded(child: Text(_session.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12), overflow: TextOverflow.ellipsis)),
          IconButton(icon: const Icon(Icons.add_comment, color: Color(0xFF00D8FF)), onPressed: _newSession),
          IconButton(icon: const Icon(Icons.settings, color: Color(0xFF7CE8FF)), onPressed: _openSettings),
        ]),
      ),
      Container(
        height: 34,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          itemCount: personas.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (_, i) {
            final sel = i == _personaIdx;
            return GestureDetector(
              onTap: () => setState(() => _personaIdx = i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFF00D8FF).withOpacity(0.25) : const Color(0xFF07111E),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: sel ? const Color(0xFF00D8FF) : const Color(0xFF163852)),
                ),
                child: Text(personas[i].name, style: TextStyle(color: sel ? Colors.white : const Color(0xFF7CE8FF), fontSize: 9.5, fontWeight: FontWeight.bold)),
              ),
            );
          },
        ),
      ),
      Expanded(
        child: ListView.builder(
          controller: _scrollCtrl,
          padding: const EdgeInsets.all(12),
          itemCount: _session.messages.length + (_thinking ? 1 : 0),
          itemBuilder: (_, int i) {
            if (i == _session.messages.length) return _thinkingBubble();
            return _chatBubble(_session.messages[i]);
          },
        ),
      ),
      if (_attachedName != null)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF00D8FF).withOpacity(0.15),
            border: Border.all(color: const Color(0xFF00D8FF)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(children: [
            const Icon(Icons.attach_file, size: 14, color: Color(0xFF00D8FF)),
            const SizedBox(width: 6),
            Expanded(child: Text('$_attachedName (${_attachedText.length} chars)', style: const TextStyle(color: Color(0xFF00D8FF), fontSize: 10), overflow: TextOverflow.ellipsis)),
            GestureDetector(
              onTap: () => setState(() {
                _attachedName = null;
                _attachedText = '';
              }),
              child: const Icon(Icons.close, size: 14, color: Colors.white70),
            ),
          ]),
        ),
      Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.85),
          border: Border(top: BorderSide(color: const Color(0xFF00D8FF).withOpacity(0.35))),
        ),
        child: Row(children: [
          IconButton(icon: const Icon(Icons.attach_file, color: Color(0xFF7CE8FF)), onPressed: _pickFile),
          Expanded(
            child: TextField(
              controller: _msgCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Digite comando ou converse com o Stark...',
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                filled: true,
                fillColor: const Color(0xFF081524),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFF163852))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFF163852))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFF00D8FF))),
              ),
              onSubmitted: (String v) {
                if (!_thinking) _sendMessage(v);
              },
            ),
          ),
          IconButton(icon: const Icon(Icons.send, color: Color(0xFF00D8FF)), onPressed: _thinking ? null : () => _sendMessage(_msgCtrl.text)),
          GestureDetector(
            onTap: _thinking ? null : _toggleMic,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _recording ? const Color(0xFF00FF88) : const Color(0xFF0A2238),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00D8FF)),
              ),
              child: Icon(_recording ? Icons.stop : Icons.mic, color: _recording ? Colors.black : const Color(0xFF00D8FF), size: 18),
            ),
          ),
        ]),
      ),
    ]);
  }

  Widget _chatBubble(ChatMessage m) {
    final isStark = m.role == 'assistant';
    return Align(
      alignment: isStark ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(
          color: isStark ? const Color(0xFF061626).withOpacity(0.92) : const Color(0xFF0B263D).withOpacity(0.92),
          border: Border.all(color: isStark ? const Color(0xFF00D8FF).withOpacity(0.6) : const Color(0xFF0088FF).withOpacity(0.6)),
          borderRadius: BorderRadius.circular(6),
          boxShadow: <BoxShadow>[BoxShadow(color: const Color(0xFF00D8FF).withOpacity(0.1), blurRadius: 8)],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(isStark ? 'STARK' : 'SENHOR', style: TextStyle(color: isStark ? const Color(0xFF00D8FF) : const Color(0xFF7CE8FF), fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 1.4)),
            const Spacer(),
            if (isStark)
              GestureDetector(
                onTap: () => _speak(m.text),
                child: const Icon(Icons.volume_up, size: 15, color: Color(0xFF7CE8FF)),
              ),
          ]),
          const SizedBox(height: 5),
          if (m.imagePath != null && File(m.imagePath!).existsSync())
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ClipRRect(borderRadius: BorderRadius.circular(5), child: Image.file(File(m.imagePath!), fit: BoxFit.cover)),
            ),
          SelectableText(m.text, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.4)),
        ]),
      ),
    );
  }

  Widget _thinkingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: const Color(0xFF061626), border: Border.all(color: const Color(0xFF00D8FF)), borderRadius: BorderRadius.circular(6)),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF00D8FF))),
          SizedBox(width: 8),
          Text('NEURAL THINKING...', style: TextStyle(color: Color(0xFF00D8FF), fontSize: 10, letterSpacing: 1.2)),
        ]),
      ),
    );
  }

  Widget _buildVoiceModeScreen() {
    final lastStark = _session.messages.isNotEmpty ? _session.messages.last.text : 'Aguardando comando de voz, senhor.';
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(children: [
          IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF00D8FF)), onPressed: () => setState(() => _screen = 0)),
          const Text('VOICE INTERFACE LIVE', style: TextStyle(color: Color(0xFF00D8FF), fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 12)),
          const Spacer(),
          const Text('AUTO', style: TextStyle(color: Colors.white54, fontSize: 9)),
          Switch(
            value: _autoListen,
            activeColor: const Color(0xFF00D8FF),
            onChanged: (bool v) {
              setState(() => _autoListen = v);
              _saveState();
            },
          ),
        ]),
      ),
      Expanded(
        child: GestureDetector(
          onTap: _thinking ? null : _toggleMic,
          child: Center(
            child: AnimatedBuilder(
              animation: Listenable.merge(<Listenable?>[_rot, _pulse, _scan, _wave]),
              builder: (_, __) => CustomPaint(
                size: const Size(280, 280),
                painter: ArcReactorHudPainter(
                  rot: _rot.value,
                  pulse: _pulse.value,
                  scan: _scan.value,
                  wave: _wave.value,
                  active: true,
                  isRec: _recording,
                  isSpeak: _speaking,
                ),
                child: SizedBox(
                  width: 280,
                  height: 280,
                  child: Center(
                    child: Icon(
                      _recording ? Icons.mic : (_speaking ? Icons.graphic_eq : (_thinking ? Icons.hourglass_top : Icons.touch_app)),
                      size: 56,
                      color: _recording ? const Color(0xFF00FF88) : const Color(0xFF00D8FF),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(children: [
          Text(_statusText, style: const TextStyle(color: Color(0xFF00D8FF), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
          const SizedBox(height: 6),
          Text('${expNames[_expMode]} · ${_pitchHz}Hz · ${_ratePct}%', style: const TextStyle(color: Color(0xFF7CE8FF), fontSize: 10)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF06101C).withOpacity(0.85),
              border: Border.all(color: const Color(0xFF00D8FF).withOpacity(0.4)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(lastStark, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ]),
      ),
    ]);
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF040B14),
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const Icon(Icons.memory, color: Color(0xFF00D8FF)),
              const SizedBox(width: 8),
              const Text('SESSÕES STARK OS', style: TextStyle(color: Color(0xFF00D8FF), fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.add, color: Color(0xFF00D8FF)),
                onPressed: () {
                  Navigator.pop(context);
                  _newSession();
                },
              ),
            ]),
          ),
          const Divider(color: Colors.white12),
          Expanded(
            child: ListView.builder(
              itemCount: _sessions.length,
              itemBuilder: (_, int i) {
                final s = _sessions[i];
                final active = s.id == _activeId;
                return ListTile(
                  leading: Icon(Icons.chat_bubble_outline, size: 17, color: active ? const Color(0xFF00D8FF) : Colors.white54),
                  title: Text(s.title, style: TextStyle(color: active ? Colors.white : Colors.white70, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${s.messages.length} mensagens', style: const TextStyle(color: Colors.white38, fontSize: 10)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 17, color: Colors.white38),
                    onPressed: () {
                      if (_sessions.length <= 1) return;
                      setState(() {
                        _sessions.removeAt(i);
                        if (_activeId == s.id) _activeId = _sessions.first.id;
                      });
                      _saveState();
                    },
                  ),
                  onTap: () {
                    setState(() {
                      _activeId = s.id;
                      _screen = 1;
                    });
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  void _openImageDialog() {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: const Color(0xFF06111E),
        title: const Text('GERAR IMAGEM VISUAL', style: TextStyle(color: Color(0xFF00D8FF), fontSize: 14)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: const InputDecoration(
            hintText: 'Descreva a imagem...',
            hintStyle: TextStyle(color: Colors.white38),
            border: OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCELAR')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00D8FF)),
            onPressed: () {
              final p = ctrl.text.trim();
              Navigator.pop(ctx);
              if (p.isNotEmpty) {
                setState(() => _screen = 1);
                _sendMessage('/img $p');
              }
            },
            child: const Text('GERAR', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openSettings() {
    final groqCtrl = TextEditingController(text: _groqKey);
    final gemCtrl = TextEditingController(text: _geminiKey);
    final orCtrl = TextEditingController(text: _openRouterKey);
    final xttsCtrl = TextEditingController(text: _xttsUrl);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF050E18),
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(14, 14, 14, MediaQuery.of(ctx).viewInsets.bottom + 14),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('CONFIGURAÇÕES STARK OS v3.0', style: TextStyle(color: Color(0xFF00D8FF), fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const SizedBox(height: 10),
              TextField(
                controller: groqCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Groq API Key (gsk_... — salva só no celular)',
                  labelStyle: TextStyle(color: Color(0xFF7CE8FF)),
                  helperText: 'Crie nova em console.groq.com (ativa Whisper + Llama 3.3 70B)',
                  helperMaxLines: 2,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: gemCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Gemini API Key (opcional)',
                  labelStyle: TextStyle(color: Color(0xFF7CE8FF)),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: orCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'OpenRouter API Key (opcional)',
                  labelStyle: TextStyle(color: Color(0xFF7CE8FF)),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: xttsCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'URL Servidor XTTS v2 Clone (Marco Ribeiro)',
                  hintText: 'http://192.168.1.100:5000/tts',
                  hintStyle: TextStyle(color: Colors.white38),
                  labelStyle: TextStyle(color: Color(0xFF7CE8FF)),
                  border: OutlineInputBorder(),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Priorizar Voz Clonada XTTS v2', style: TextStyle(fontSize: 12)),
                subtitle: const Text('Se desligado ou offline, usa automaticamente o motor Neural Stark BR (Edge TTS grátis/ilimitado)', style: TextStyle(fontSize: 9.5, color: Colors.white54)),
                value: _useXtTsClone,
                activeColor: const Color(0xFF00D8FF),
                onChanged: (bool v) => setSheet(() => _useXtTsClone = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Fallback Gratuito Pollinations AI', style: TextStyle(fontSize: 12)),
                subtitle: const Text('Funciona sem chave nenhuma', style: TextStyle(fontSize: 9.5, color: Colors.white54)),
                value: _usePollinations,
                activeColor: const Color(0xFF00D8FF),
                onChanged: (bool v) => setSheet(() => _usePollinations = v),
              ),
              Text('Motor TTS Nativo Android: $_ttsStatus · Edge Neural: PRONTO', style: const TextStyle(fontSize: 10, color: Color(0xFF7CE8FF))),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(const ClipboardData(
                    text: '# Rode grátis no Google Colab para clonar a voz do Marco Ribeiro (XTTS v2):\n!pip install fastapi uvicorn TTS soundfile nest_asyncio pyngrok -q\n# Coloque um audio de 10s chamado marco.wav na pasta do Colab\n# Depois suba a API com /tts e cole a URL publica aqui no app',
                  ));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Script Colab XTTS v2 copiado!')),
                  );
                },
                icon: const Icon(Icons.copy, size: 15, color: Color(0xFF00D8FF)),
                label: const Text('COPIAR SCRIPT COLAB XTTS v2 (CLONE MARCO RIBEIRO)', style: TextStyle(fontSize: 10, color: Color(0xFF7CE8FF))),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      setState(() {
                        _groqKey = groqCtrl.text.trim();
                        _geminiKey = gemCtrl.text.trim();
                        _openRouterKey = orCtrl.text.trim();
                        _xttsUrl = xttsCtrl.text.trim();
                      });
                      await _saveState();
                      await _speak('Teste de voz expressiva do Stark, senhor. Ha, ha!');
                    },
                    child: const Text('TESTAR VOZ'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00D8FF)),
                    onPressed: () async {
                      setState(() {
                        _groqKey = groqCtrl.text.trim();
                        _geminiKey = gemCtrl.text.trim();
                        _openRouterKey = orCtrl.text.trim();
                        _xttsUrl = xttsCtrl.text.trim();
                      });
                      await _saveState();
                      if (mounted) Navigator.pop(ctx);
                    },
                    child: const Text('SALVAR', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class HudGridPainter extends CustomPainter {
  final double scan;
  final double pulse;
  HudGridPainter(this.scan, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = RadialGradient(colors: <Color>[
        Color.lerp(const Color(0xFF061B2E), const Color(0xFF020A14), pulse)!,
        const Color(0xFF010408),
      ], radius: 1.2).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final grid = Paint()
      ..color = const Color(0xFF00D8FF).withOpacity(0.045)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final scanY = size.height * scan;
    final scanPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Colors.transparent, const Color(0xFF00D8FF).withOpacity(0.09), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, scanY - 35, size.width, 70));
    canvas.drawRect(Rect.fromLTWH(0, scanY - 35, size.width, 70), scanPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class ArcReactorHudPainter extends CustomPainter {
  final double rot;
  final double pulse;
  final double scan;
  final double wave;
  final bool active;
  final bool isRec;
  final bool isSpeak;

  ArcReactorHudPainter({
    required this.rot,
    required this.pulse,
    required this.scan,
    required this.wave,
    required this.active,
    required this.isRec,
    required this.isSpeak,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final mainColor = isRec ? const Color(0xFF00FF88) : const Color(0xFF00D8FF);

    final tickPaint = Paint()
      ..color = mainColor.withOpacity(0.4)
      ..strokeWidth = 1.2;
    for (int i = 0; i < 72; i++) {
      final a = (i / 72) * 2 * pi + rot * 0.5;
      final r1 = 128.0;
      final r2 = i % 6 == 0 ? 120.0 : 124.0;
      canvas.drawLine(c + Offset(cos(a) * r1, sin(a) * r1), c + Offset(cos(a) * r2, sin(a) * r2), tickPaint);
    }

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = mainColor.withOpacity(0.85);
    for (int i = 0; i < 6; i++) {
      final start = rot * 2 * pi + i * (pi / 3);
      canvas.drawArc(Rect.fromCircle(center: c, radius: 112), start, 0.55, false, arcPaint);
    }

    final arc2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xFF0088FF).withOpacity(0.75);
    for (int i = 0; i < 8; i++) {
      final start = -rot * 2 * pi + i * (pi / 4);
      canvas.drawArc(Rect.fromCircle(center: c, radius: 88), start, 0.35, false, arc2);
    }

    canvas.drawCircle(
      c,
      92 + pulse * 6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = mainColor.withOpacity(0.35 + pulse * 0.35),
    );
    canvas.drawCircle(c, 68, Paint()..color = mainColor.withOpacity(0.12 + pulse * 0.08));

    final sweepAngle = scan * 2 * pi;
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: sweepAngle,
        endAngle: sweepAngle + pi / 3,
        colors: <Color>[mainColor.withOpacity(0.0), mainColor.withOpacity(0.35)],
      ).createShader(Rect.fromCircle(center: c, radius: 118));
    canvas.drawCircle(c, 118, sweepPaint);

    canvas.drawCircle(
      c,
      34,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[Colors.white.withOpacity(0.95), mainColor.withOpacity(0.75), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c, radius: 34)),
    );

    if (isSpeak || isRec) {
      final barPaint = Paint()
        ..color = mainColor.withOpacity(0.9)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      for (int i = -6; i <= 6; i++) {
        final angle = -pi / 2 + (i * 0.16);
        final amp = 10 + 22 * sin(wave * 2 * pi + i * 0.6).abs();
        final p1 = c + Offset(cos(angle) * 96, sin(angle) * 96);
        final p2 = c + Offset(cos(angle) * (96 + amp), sin(angle) * (96 + amp));
        canvas.drawLine(p1, p2, barPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
