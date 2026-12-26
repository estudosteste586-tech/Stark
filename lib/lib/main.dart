import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'stark_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.black,
  ));
  runApp(const StarkApp());
}

class StarkApp extends StatelessWidget {
  const StarkApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'STARK',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0A0A0F),
      fontFamily: 'monospace',
    ),
    home: const StarkHome(),
  );
}

class StarkHome extends StatefulWidget {
  const StarkHome({super.key});
  @override
  State<StarkHome> createState() => _StarkHomeState();
}

class _StarkHomeState extends State<StarkHome> with SingleTickerProviderStateMixin {
  final StarkService _stark = StarkService();
  final AudioRecorder _recorder = AudioRecorder();
  late AnimationController _pulse;
  final List<ChatMsg> _messages = [];
  final ScrollController _scroll = ScrollController();
  bool _recording = false, _thinking = false, _speaking = false, _ready = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _boot();
  }

  Future<void> _boot() async {
    await _stark.init();
    await Permission.microphone.request();
    if (mounted) setState(() => _ready = true);
    _add('Stark', 'Stark online. Pronto para você, senhor.', isStark: true);
    await _stark.speak('Stark online. Pronto para você, senhor.');
  }

  Future<void> _toggle() async {
    if (_recording) {
      final path = await _recorder.stop();
      setState(() { _recording = false; _thinking = true; });
      if (path == null) { setState(() => _thinking = false); return; }
      final text = await _stark.transcribe(path);
      if (text != null && text.trim().isNotEmpty) {
        _add('Você', text.trim());
        final reply = await _stark.chat(text.trim());
        _add('Stark', reply, isStark: true);
        if (mounted) setState(() { _thinking = false; _speaking = true; });
        await _stark.speak(reply);
        if (mounted) setState(() => _speaking = false);
      } else {
        if (mounted) setState(() => _thinking = false);
        _add('Stark', 'Não entendi, tente de novo.', isStark: true);
      }
    } else {
      if (!await _recorder.hasPermission()) return;
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      setState(() => _recording = true);
    }
  }

  void _add(String author, String text, {bool isStark = false}) {
    setState(() => _messages.add(ChatMsg(author, text, isStark)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _pulse.dispose(); _recorder.dispose(); _stark.dispose(); _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter, radius: 1.4,
            colors: [Color(0xFF2A0808), Color(0xFF000000)],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            _header(),
            Expanded(child: _ready ? _list() : const Center(child: CircularProgressIndicator(color: Colors.red))),
            _micHud(),
          ]),
        ),
      ),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.red.withOpacity(0.3)))),
    child: Row(children: [
      AnimatedBuilder(animation: _pulse, builder: (_, __) => Container(
        width: 12, height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.red.withOpacity(0.5 + _pulse.value * 0.5),
          boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.7), blurRadius: 12)],
        ),
      )),
      const SizedBox(width: 12),
      const Text('S.T.A.R.K.', style: TextStyle(color: Color(0xFFFF4444), fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 3)),
      const Spacer(),
      Text('v1.0', style: TextStyle(color: Colors.red.withOpacity(0.5), fontSize: 12)),
    ]),
  );

  Widget _list() => ListView.builder(
    controller: _scroll,
    padding: const EdgeInsets.all(16),
    itemCount: _messages.length + (_thinking ? 1 : 0),
    itemBuilder: (_, i) {
      if (i == _messages.length) return _bubble('Stark', '...', isStark: true);
      final m = _messages[i];
      return _bubble(m.author, m.text, isStark: m.isStark);
    },
  );

  Widget _bubble(String a, String t, {bool isStark = false}) => Align(
    alignment: isStark ? Alignment.centerLeft : Alignment.centerRight,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
      decoration: BoxDecoration(
        color: isStark ? Colors.red.withOpacity(0.08) : Colors.cyan.withOpacity(0.08),
        border: Border.all(color: isStark ? Colors.red.withOpacity(0.5) : Colors.cyan.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(a.toUpperCase(), style: TextStyle(
          color: isStark ? Colors.red : Colors.cyan,
          fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        const SizedBox(height: 4),
        Text(t, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
      ]),
    ),
  );

  Widget _micHud() => Container(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(children: [
      if (_speaking) const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text('🔊 STARK FALANDO', style: TextStyle(color: Colors.red, fontSize: 11, letterSpacing: 2)),
      ),
      GestureDetector(
        onTap: _thinking ? null : _toggle,
        child: AnimatedBuilder(animation: _pulse, builder: (_, __) {
          final glow = _recording ? 1.0 : (0.3 + _pulse.value * 0.4);
          return Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black,
              border: Border.all(color: Colors.red, width: 2),
              boxShadow: [BoxShadow(color: Colors.red.withOpacity(glow * 0.6),
                blurRadius: _recording ? 30 : 15, spreadRadius: _recording ? 4 : 0)],
            ),
            child: Center(child: Icon(
              _recording ? Icons.stop : (_thinking ? Icons.hourglass_top : Icons.mic),
              color: Colors.red, size: 36)),
          );
        }),
      ),
      const SizedBox(height: 12),
      Text(
        _recording ? 'GRAVANDO...' : (_thinking ? 'PROCESSANDO...' : 'TOQUE PARA FALAR'),
        style: TextStyle(color: Colors.red.withOpacity(0.8), fontSize: 11, letterSpacing: 2)),
    ]),
  );
}

class ChatMsg {
  final String author, text;
  final bool isStark;
  ChatMsg(this.author, this.text, this.isStark);
}
