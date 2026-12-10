import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

const apiUrl = 'https://chatbot.mohsenmosen213.workers.dev/';
const bg = Color(0xFF080B12);
const panel = Color(0xFF121927);
const panel2 = Color(0xFF1B2638);
const accent = Color(0xFF8B7CFF);
const cyan = Color(0xFF53D6E8);
const muted = Color(0xFF9AA8BC);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: bg, systemNavigationBarColor: bg,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const MAiApp());
}

class MAiApp extends StatelessWidget {
  const MAiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'M AI', debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: accent, surface: panel),
      useMaterial3: true, fontFamily: 'sans-serif',
    ),
    home: const ChatPage(),
  );
}

class ChatMessage {
  final String text;
  final bool user;
  const ChatMessage(this.text, this.user);
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  final speech = stt.SpeechToText();
  final tts = FlutterTts();
  final messages = <ChatMessage>[
    const ChatMessage('مرحباً بك، أنا M AI. كيف أقدر أساعدك اليوم؟', false),
  ];
  bool loading = false;
  bool listening = false;
  bool speechReady = false;
  bool voiceMode = false;

  @override
  void initState() {
    super.initState();
    _initVoice();
  }

  Future<void> _initVoice() async {
    try {
      speechReady = await speech.initialize(
        onStatus: (status) { if (mounted) setState(() => listening = speech.isListening); },
        onError: (error) { if (mounted) setState(() => listening = false); },
      );
      await tts.setLanguage('ar-SA');
      await tts.setSpeechRate(0.46);
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _listen() async {
    if (!speechReady) {
      await _initVoice();
      if (!speechReady) {
        _notice('تعذر تشغيل التعرف على الصوت. تحقق من إذن الميكروفون.');
        return;
      }
    }
    if (speech.isListening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }
    await speech.listen(
      localeId: 'ar_SA',
      onResult: (result) {
        if (!mounted) return;
        setState(() => controller.text = result.recognizedWords);
        controller.selection = TextSelection.fromPosition(
          TextPosition(offset: controller.text.length));
        if (result.finalResult && voiceMode && controller.text.trim().isNotEmpty) {
          _send();
        }
      },
    );
    if (mounted) setState(() => listening = true);
  }

  Future<void> _say(String text) async {
    try {
      await tts.stop();
      await tts.speak(text);
    } catch (_) { _notice('ميزة القراءة الصوتية غير متاحة على الجهاز حالياً.'); }
  }

  String _extract(dynamic data) {
    if (data is String) return data;
    if (data is Map) {
      for (final key in ['reply', 'response', 'answer', 'message', 'text', 'output', 'content']) {
        final value = data[key];
        if (value is String && value.trim().isNotEmpty) return value;
        if (value is Map) {
          final nested = _extract(value);
          if (nested.isNotEmpty) return nested;
        }
      }
      if (data['choices'] is List && (data['choices'] as List).isNotEmpty) {
        final first = data['choices'][0];
        if (first is Map) {
          final msg = first['message'];
          if (msg is Map && msg['content'] is String) return msg['content'];
          if (first['text'] is String) return first['text'];
        }
      }
      if (data['candidates'] is List && (data['candidates'] as List).isNotEmpty) {
        final candidate = data['candidates'][0];
        if (candidate is Map) {
          final content = candidate['content'];
          if (content is Map && content['parts'] is List) {
            return (content['parts'] as List)
              .whereType<Map>().map((p) => p['text']?.toString() ?? '').join('\n');
          }
        }
      }
    }
    return '';
  }

  Future<void> _send() async {
    final prompt = controller.text.trim();
    if (prompt.isEmpty || loading) return;
    controller.clear();
    FocusScope.of(context).unfocus();
    setState(() { messages.add(ChatMessage(prompt, true)); loading = true; });
    _scrollDown();
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({
          'message': prompt,
          'prompt': prompt,
          'history': messages.take(messages.length - 1).map((m) => {
            'role': m.user ? 'user' : 'assistant', 'content': m.text,
          }).toList(),
        }),
      ).timeout(const Duration(seconds: 45));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('HTTP ' + response.statusCode.toString());
      }
      dynamic decoded;
      try { decoded = jsonDecode(response.body); } catch (_) { decoded = response.body; }
      final answer = _extract(decoded);
      if (answer.isEmpty) {
        throw Exception('صيغة الرد من الخادم غير معروفة');
      }
      if (mounted) setState(() => messages.add(ChatMessage(answer, false)));
      if (voiceMode) await _say(answer);
    } catch (e) {
      if (mounted) setState(() => messages.add(ChatMessage(
        'ما قدرت أتصل بالمساعد الآن. تأكد من اتصال الإنترنت وأن واجهة الخادم تستقبل POST بصيغة JSON.\nالتفاصيل: ' + e.toString(),
        false,
      )));
    } finally {
      if (mounted) { setState(() => loading = false); _scrollDown(); }
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(
        scroll.position.maxScrollExtent + 140,
        duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
    });
  }

  void _notice(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(value, textAlign: TextAlign.right),
      backgroundColor: panel2,
    ));
  }

  void _openVoice() {
    setState(() => voiceMode = !voiceMode);
    _notice(voiceMode ? 'وضع المحادثة الصوتية مفعّل: تحدث ثم أرسل، وسيُقرأ الرد.' : 'تم إيقاف وضع المحادثة الصوتية.');
  }

  @override
  void dispose() {
    controller.dispose(); scroll.dispose(); speech.stop(); tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: bg, elevation: 0, centerTitle: false,
      title: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [accent, cyan], begin: Alignment.topLeft, end: Alignment.bottomRight),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: .28), blurRadius: 16)],
          ),
          child: const Center(child: Text('M', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 25))),
        ),
        const SizedBox(width: 11),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('M AI', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
          Text('مساعدك الذكي', style: TextStyle(fontSize: 11, color: muted)),
        ]),
      ]),
      actions: [
        IconButton(onPressed: () => setState(() => messages
          ..clear()..add(const ChatMessage('بدأنا محادثة جديدة. كيف أقدر أساعدك؟', false))),
          icon: const Icon(Icons.add_comment_outlined, color: muted)),
        const SizedBox(width: 6),
      ],
    ),
    body: Column(children: [
      Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: [accent.withValues(alpha: .18), cyan.withValues(alpha: .07)]),
          border: Border.all(color: accent.withValues(alpha: .22)),
        ),
        child: Row(children: [
          const Icon(Icons.auto_awesome, color: cyan, size: 22),
          const SizedBox(width: 10),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مساحة أفكارك تبدأ هنا', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 3),
            Text('اسأل، اكتب، أو تحدث مع M AI', style: TextStyle(color: muted, fontSize: 12)),
          ])),
          IconButton(
            tooltip: 'وضع المحادثة الصوتية',
            onPressed: _openVoice,
            icon: Icon(voiceMode ? Icons.graphic_eq : Icons.headphones,
              color: voiceMode ? cyan : Colors.white70),
          ),
        ]),
      ),
      Expanded(child: ListView.builder(
        controller: scroll, padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
        itemCount: messages.length + (loading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == messages.length) return const _Typing();
          final m = messages[index];
          return _Bubble(message: m, onSpeak: m.user ? null : () => _say(m.text));
        },
      )),
      if (voiceMode)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(listening ? 'أستمع إليك الآن...' : 'اضغط الميكروفون وتحدث بالعربية',
            style: const TextStyle(color: cyan, fontSize: 12)),
        ),
      SafeArea(top: false, child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: const BoxDecoration(
          color: panel, border: Border(top: BorderSide(color: Color(0xFF263246))),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          IconButton(
            onPressed: _listen,
            style: IconButton.styleFrom(
              backgroundColor: listening ? const Color(0xFF9E4055) : panel2,
              fixedSize: const Size(46, 46)),
            icon: Icon(listening ? Icons.mic : Icons.mic_none, color: Colors.white),
          ),
          const SizedBox(width: 7),
          Expanded(child: TextField(
            controller: controller, minLines: 1, maxLines: 5,
            textDirection: TextDirection.rtl, textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: 'اكتب رسالتك هنا...', hintStyle: const TextStyle(color: muted, fontSize: 14),
              filled: true, fillColor: bg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
            ),
            onSubmitted: (_) => _send(),
          )),
          const SizedBox(width: 7),
          IconButton(
            onPressed: loading ? null : _send,
            style: IconButton.styleFrom(
              backgroundColor: accent, fixedSize: const Size(48, 48)),
            icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white),
          ),
        ]),
      )),
    ]),
  );
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onSpeak;
  const _Bubble({required this.message, this.onSpeak});
  @override
  Widget build(BuildContext context) {
    final user = message.user;
    return Align(
      alignment: user ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .84),
        margin: const EdgeInsets.symmetric(vertical: 7),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        decoration: BoxDecoration(
          color: user ? const Color(0xFF25233E) : panel,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(19), topRight: const Radius.circular(19),
            bottomLeft: Radius.circular(user ? 5 : 19),
            bottomRight: Radius.circular(user ? 19 : 5),
          ),
          border: Border.all(color: user ? accent.withValues(alpha: .20) : const Color(0xFF263246)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(message.text, textDirection: TextDirection.rtl,
            style: const TextStyle(fontSize: 14.5, height: 1.65, color: Colors.white)),
          if (onSpeak != null)
            Padding(padding: const EdgeInsets.only(top: 5), child: InkWell(
              onTap: onSpeak, child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.volume_up_outlined, size: 18, color: cyan),
              ),
            )),
        ]),
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
      child: const Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: cyan)),
        SizedBox(width: 10), Text('M AI يفكر...', style: TextStyle(color: muted, fontSize: 12)),
      ]),
    ),
  );
}
