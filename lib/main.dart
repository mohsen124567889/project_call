import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:share_plus/share_plus.dart';

const apiUrl = 'https://chatbot.mohsenmosen213.workers.dev/';
const bg = Color(0xFF080B12), panel = Color(0xFF121927), panel2 = Color(0xFF1B2638);
const accent = Color(0xFF8B7CFF), cyan = Color(0xFF53D6E8), muted = Color(0xFF9AA8BC);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: bg, systemNavigationBarColor: bg,
    statusBarIconBrightness: Brightness.light, systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const MAiApp());
}

class MAiApp extends StatelessWidget {
  const MAiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ChatAI', debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: accent, surface: panel),
      useMaterial3: true, fontFamily: 'sans-serif'),
    home: const ChatPage(),
  );
}

class ChatMessage {
  final String text;
  final bool user;
  final DateTime time;
  const ChatMessage(this.text, this.user, this.time);
  Map<String, dynamic> toJson() => {'text': text, 'user': user, 'time': time.toIso8601String()};
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    j['text']?.toString() ?? '', j['user'] == true,
    DateTime.tryParse(j['time']?.toString() ?? '') ?? DateTime.now());
}

class SavedChat {
  final String id, title;
  final DateTime updated;
  final List<ChatMessage> messages;
  final bool pinned;
  const SavedChat(this.id, this.title, this.updated, this.messages, {this.pinned = false});
  SavedChat copyWith({String? title, DateTime? updated, List<ChatMessage>? messages, bool? pinned}) =>
    SavedChat(id, title ?? this.title, updated ?? this.updated, messages ?? this.messages, pinned: pinned ?? this.pinned);
  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'updated': updated.toIso8601String(), 'pinned': pinned,
    'messages': messages.map((m) => m.toJson()).toList()};
  factory SavedChat.fromJson(Map<String, dynamic> j) => SavedChat(
    j['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString(),
    j['title']?.toString() ?? 'محادثة جديدة',
    DateTime.tryParse(j['updated']?.toString() ?? '') ?? DateTime.now(),
    (j['messages'] as List? ?? []).whereType<Map>()
      .map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m))).toList(),
    pinned: j['pinned'] == true);
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController(), listScroll = ScrollController();
  final speech = stt.SpeechToText();
  final tts = FlutterTts();
  final messages = <ChatMessage>[];
  final chats = <SavedChat>[];
  int tab = 0;
  bool loading = false, listening = false, speechReady = false;
  bool voiceMode = false, autoRead = true, speaking = false;
  String currentId = DateTime.now().microsecondsSinceEpoch.toString();

  @override
  void initState() {
    super.initState();
    messages.add(ChatMessage('مرحباً بك، أنا M AI. اسألني أو تحدث معي، وسأساعدك قدر استطاعتي.', false, DateTime.now()));
    _load();
    _initVoice();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('mai_chats_v2');
      final settings = p.getString('mai_settings_v2');
      if (raw != null) {
        final data = jsonDecode(raw);
        if (data is List) {
          chats..clear()..addAll(data.whereType<Map>()
            .map((e) => SavedChat.fromJson(Map<String, dynamic>.from(e))));
        }
      }
      if (settings != null) {
        final s = jsonDecode(settings);
        if (s is Map) { voiceMode = s['voice'] == true; autoRead = s['autoRead'] != false; }
      }
      chats.sort((a, b) => b.updated.compareTo(a.updated));
      if (chats.isNotEmpty) {
        currentId = chats.first.id;
        messages..clear()..addAll(chats.first.messages);
      }
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _persist() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('mai_chats_v2', jsonEncode(chats.map((c) => c.toJson()).toList()));
      await p.setString('mai_settings_v2', jsonEncode({'voice': voiceMode, 'autoRead': autoRead}));
    } catch (_) {}
  }

  Future<void> _saveChat() async {
    if (!messages.any((m) => m.user)) return;
    final i = chats.indexWhere((c) => c.id == currentId);
    final old = i >= 0 ? chats[i] : null;
    String title = old?.title ?? 'محادثة جديدة';
    if (old == null) { for (final m in messages) { if (m.user) { title = m.text.length > 38 ? m.text.substring(0, 38) + '…' : m.text; break; } } }
    final item = SavedChat(currentId, title, DateTime.now(), List<ChatMessage>.from(messages), pinned: old?.pinned ?? false);
    if (i >= 0) { chats[i] = item; } else { chats.insert(0, item); }
    chats.sort((a, b) => (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0) != 0 ? (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0) : b.updated.compareTo(a.updated));
    if (chats.length > 60) chats.removeRange(60, chats.length);
    await _persist();
  }

  Future<void> _initVoice() async {
    try {
      speechReady = await speech.initialize(
        onStatus: (_) { if (mounted) setState(() => listening = speech.isListening); },
        onError: (_) { if (mounted) setState(() => listening = false); });
      await tts.setLanguage('ar-SA');
      await tts.setSpeechRate(0.46);
      await tts.setVolume(1);
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _listen() async {
    if (!speechReady) {
      await _initVoice();
      if (!speechReady) { _notice('تعذر تشغيل الميكروفون. تحقق من إذن التسجيل.'); return; }
    }
    if (speech.isListening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }
    await speech.listen(
      localeId: 'ar_SA',
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 12),
      listenMode: stt.ListenMode.dictation,
      partialResults: true,
      cancelOnError: false,
      onResult: (r) {
      if (!mounted) return;
      setState(() => input.text = r.recognizedWords);
      input.selection = TextSelection.fromPosition(TextPosition(offset: input.text.length));
    });
    if (mounted) setState(() => listening = true);
  }

  Future<void> _speak(String text) async {
    try {
      if (speaking) {
        await tts.stop();
        if (mounted) setState(() => speaking = false);
        return;
      }
      if (mounted) setState(() => speaking = true);
      tts.setCompletionHandler(() { if (mounted) setState(() => speaking = false); });
      tts.setCancelHandler(() { if (mounted) setState(() => speaking = false); });
      await tts.speak(text);
    } catch (_) { if (mounted) setState(() => speaking = false); }
  }

  String _extract(dynamic d) {
    if (d is String) return d;
    if (d is Map) {
      for (final k in ['reply','response','answer','message','text','output','content']) {
        final v = d[k];
        if (v is String && v.trim().isNotEmpty) return v;
        if (v is Map) { final nested = _extract(v); if (nested.isNotEmpty) return nested; }
      }
      if (d['choices'] is List && (d['choices'] as List).isNotEmpty) {
        final f = d['choices'][0];
        if (f is Map) {
          final msg = f['message'];
          if (msg is Map && msg['content'] is String) return msg['content'];
          if (f['text'] is String) return f['text'];
        }
      }
      if (d['candidates'] is List && (d['candidates'] as List).isNotEmpty) {
        final c = d['candidates'][0];
        if (c is Map && c['content'] is Map && c['content']['parts'] is List) {
          return (c['content']['parts'] as List).whereType<Map>()
            .map((x) => x['text']?.toString() ?? '').join('\n');
        }
      }
    }
    return '';
  }

  Future<void> _send([String? promptOverride]) async {
    final prompt = (promptOverride ?? input.text).trim();
    if (prompt.isEmpty || loading) return;
    input.clear();
    FocusScope.of(context).unfocus();
    final history = List<ChatMessage>.from(messages);
    setState(() { messages.add(ChatMessage(prompt, true, DateTime.now())); loading = true; });
    _scrollDown();
    try {
      final res = await http.post(Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({
          'message': prompt, 'prompt': prompt,
          'history': history.map((m) => {'role': m.user ? 'user' : 'assistant', 'content': m.text}).toList(),
        })).timeout(const Duration(seconds: 55));
      if (res.statusCode < 200 || res.statusCode >= 300) throw Exception('HTTP ' + res.statusCode.toString());
      dynamic decoded;
      try { decoded = jsonDecode(res.body); } catch (_) { decoded = res.body; }
      final answer = _extract(decoded);
      if (answer.trim().isEmpty) throw Exception('صيغة الرد من الخادم غير معروفة');
      if (mounted) {
        setState(() => messages.add(ChatMessage(answer, false, DateTime.now())));
        await _saveChat();
      }
      if (voiceMode && autoRead) await _speak(answer);
    } catch (e) {
      if (mounted) {
        setState(() => messages.add(ChatMessage('تعذر الوصول للمساعد الآن. تحقق من الإنترنت وحاول مرة أخرى.\nالتفاصيل: ' + e.toString(), false, DateTime.now())));
        await _saveChat();
      }
    } finally {
      if (mounted) { setState(() => loading = false); _scrollDown(); }
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (listScroll.hasClients) listScroll.animateTo(listScroll.position.maxScrollExtent + 140,
        duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
    });
  }

  void _notice(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(s, textAlign: TextAlign.right), backgroundColor: panel2));
  }

  Future<void> _newChat() async {
    await _saveChat(); await speech.stop(); await tts.stop();
    setState(() {
      currentId = DateTime.now().microsecondsSinceEpoch.toString();
      messages..clear()..add(ChatMessage('محادثة جديدة جاهزة. وش حاب نبدأ فيه؟', false, DateTime.now()));
      tab = 0; loading = false; listening = false;
    });
    _scrollDown();
  }

  Future<void> _openChat(SavedChat c) async {
    await _saveChat(); await speech.stop(); await tts.stop();
    setState(() { currentId = c.id; messages..clear()..addAll(c.messages); tab = 0; });
    _scrollDown();
  }

  Future<void> _deleteChat(SavedChat c) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, title: const Text('حذف المحادثة؟', textAlign: TextAlign.right),
      content: const Text('لن تتمكن من استعادة المحادثة بعد حذفها.', textAlign: TextAlign.right),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف', style: TextStyle(color: Colors.redAccent)))]));
    if (ok != true) return;
    chats.removeWhere((x) => x.id == c.id);
    if (currentId == c.id) {
      currentId = DateTime.now().microsecondsSinceEpoch.toString();
      messages..clear()..add(ChatMessage('محادثة جديدة جاهزة.', false, DateTime.now()));
    }
    await _persist();
    if (mounted) setState(() {});
  }

  Future<void> _renameChat(SavedChat c) async {
    final controller = TextEditingController(text: c.title);
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, title: const Text('تعديل عنوان المحادثة'),
      content: TextField(controller: controller, autofocus: true, maxLength: 60, textDirection: TextDirection.rtl,
        decoration: const InputDecoration(hintText: 'عنوان المحادثة')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('حفظ'))]));
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    final i = chats.indexWhere((x) => x.id == c.id);
    if (i >= 0) { chats[i] = chats[i].copyWith(title: name.trim()); await _persist(); if (mounted) setState(() {}); }
  }
  Future<void> _copyChat(SavedChat c) async {
    final body = c.messages.map((m) => '${m.user ? 'أنت' : 'ChatAI'}:\n${m.text}').join('\n\n');
    await Clipboard.setData(ClipboardData(text: '${c.title}\n\n$body')); _notice('تم نسخ المحادثة كاملة.');
  }
  Future<void> _shareChat(SavedChat c) async {
    final body = c.messages.map((m) => '${m.user ? 'أنت' : 'ChatAI'}:\n${m.text}').join('\n\n');
    await Share.share('${c.title}\n\n$body', subject: c.title);
  }
  Future<void> _togglePin(SavedChat c) async {
    final i = chats.indexWhere((x) => x.id == c.id); if (i < 0) return;
    chats[i] = chats[i].copyWith(pinned: !chats[i].pinned);
    chats.sort((a, b) => (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0) != 0 ? (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0) : b.updated.compareTo(a.updated));
    await _persist(); if (mounted) setState(() {}); _notice(c.pinned ? 'تم إلغاء التثبيت.' : 'تم تثبيت المحادثة.');
  }

  void _info(String title, String body) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      icon: const Icon(Icons.auto_awesome, color: cyan, size: 30),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(body, textAlign: TextAlign.center,
        style: const TextStyle(color: muted, height: 1.6)),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً'))]));
  }

  @override
  void dispose() {
    input.dispose(); listScroll.dispose(); speech.stop(); tts.stop(); super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: bg, elevation: 0,
      title: Row(children: [
        Container(width: 40, height: 40,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [accent, cyan]),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: .25), blurRadius: 15)]),
          child: const Center(child: Text('M', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900))),
        ),
        const SizedBox(width: 10),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ChatAI', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          Text('مساعدك الذكي', style: TextStyle(fontSize: 11, color: muted)),
        ]),
      ]),
      actions: [if (tab == 0) IconButton(tooltip: 'محادثة جديدة', onPressed: _newChat,
        icon: const Icon(Icons.add_comment_outlined, color: muted))],
    ),
    body: IndexedStack(index: tab, children: [_chatView(), _discoverView(), _historyView(), _settingsView()]),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab, backgroundColor: panel,
      indicatorColor: accent.withValues(alpha: .2),
      onDestinationSelected: (v) => setState(() => tab = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'المحادثة'),
        NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'اكتشف'),
        NavigationDestination(icon: Icon(Icons.history), selectedIcon: Icon(Icons.manage_history), label: 'السجل'),
        NavigationDestination(icon: Icon(Icons.tune), label: 'الإعدادات'),
      ]),
  );

  Widget _chatView() => Column(children: [
    Container(margin: const EdgeInsets.fromLTRB(15, 4, 15, 9), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [accent.withValues(alpha: .18), cyan.withValues(alpha: .06)]),
        border: Border.all(color: accent.withValues(alpha: .22))),
      child: Row(children: [
        const Icon(Icons.auto_awesome, color: cyan, size: 22), const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('مساحة أفكارك تبدأ هنا', style: TextStyle(fontWeight: FontWeight.w700)),
          SizedBox(height: 3), Text('اسأل، اكتب، أو تحدث مع M AI', style: TextStyle(color: muted, fontSize: 12)),
        ])),
        IconButton(onPressed: () { setState(() => voiceMode = !voiceMode); _persist();
          _notice(voiceMode ? 'وضع التحدث والاستماع مفعّل.' : 'تم إيقاف وضع الصوت.'); },
          icon: Icon(voiceMode ? Icons.graphic_eq : Icons.headphones, color: voiceMode ? cyan : Colors.white70)),
      ])),
    if (messages.length <= 1 && !loading) Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 5),
      child: Wrap(spacing: 7, runSpacing: 5, children: [
        _Quick('اشرح لي موضوعاً', Icons.school_outlined, () => _send('اشرح لي موضوعاً بطريقة مبسطة مع أمثلة.')),
        _Quick('ساعدني في الكتابة', Icons.edit_note, () => _send('ساعدني في كتابة نص مرتب واحترافي.')),
        _Quick('اكتب لي كوداً', Icons.code, () => _send('ساعدني في كتابة كود وشرح تشغيله.')),
      ])),
    Expanded(child: ListView.builder(controller: listScroll, padding: const EdgeInsets.fromLTRB(14, 3, 14, 15),
      itemCount: messages.length + (loading ? 1 : 0),
      itemBuilder: (ctx, i) {
        if (i == messages.length) return const _Typing();
        final m = messages[i];
        return _Bubble(message: m,
          onCopy: () { Clipboard.setData(ClipboardData(text: m.text)); _notice('تم نسخ النص.'); },
          onSpeak: m.user ? null : () => _speak(m.text));
      })),
    if (voiceMode) Padding(padding: const EdgeInsets.only(bottom: 6),
      child: Text(listening ? 'أستمع إليك الآن...' : 'تحدث بالعربية ثم أرسل رسالتك',
        style: const TextStyle(color: cyan, fontSize: 12))),
    SafeArea(top: false, child: Container(
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
      decoration: const BoxDecoration(color: panel, border: Border(top: BorderSide(color: Color(0xFF263246)))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        IconButton(onPressed: _listen, tooltip: 'الميكروفون',
          style: IconButton.styleFrom(backgroundColor: listening ? const Color(0xFF9E4055) : panel2, fixedSize: const Size(45, 47)),
          icon: Icon(listening ? Icons.mic : Icons.mic_none, color: Colors.white)),
        const SizedBox(width: 5),
        Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5,
          textDirection: TextDirection.rtl, decoration: InputDecoration(
            hintText: 'اكتب رسالتك هنا...', hintStyle: const TextStyle(color: muted, fontSize: 14),
            filled: true, fillColor: bg, contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none)))),
        const SizedBox(width: 5),
        IconButton(onPressed: loading ? null : () => _send(), tooltip: 'إرسال',
          style: IconButton.styleFrom(backgroundColor: accent, fixedSize: const Size(47, 47)),
          icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white)),
      ]))),
  ]);

  Widget _discoverView() => ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
    const Text('اكتشف إمكانيات ChatAI', textDirection: TextDirection.rtl,
      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
    const SizedBox(height: 6),
    const Text('الأدوات المتاحة والخدمات التي تحتاج ربطاً إضافياً.',
      textDirection: TextDirection.rtl, style: TextStyle(color: muted)),
    const SizedBox(height: 17),
    _Feature(Icons.chat_rounded, 'محادثة ذكية', 'اسأل واكتب وتابع سياق محادثتك.', true, () => setState(() => tab = 0)),
    _Feature(Icons.record_voice_over, 'التحدث والاستماع', 'إملاء صوتي عربي وقراءة الردود بصوت الجهاز.', true, () { setState(() { tab = 0; voiceMode = true; }); _persist(); }),
    _Feature(Icons.call, 'مكالمة صوتية مباشرة', 'تتطلب خدمة صوت فوري وبثاً ثنائياً.', false,
      () => _info('المكالمة الصوتية المباشرة', 'تحتاج ربط خدمة صوت لحظي (Realtime) على الخادم. لا يتم تشغيل مكالمة وهمية في هذه النسخة.')),
    _Feature(Icons.image_outlined, 'إنشاء الصور وتحليلها', 'تحتاج خدمة توليد صور ونموذجاً يدعم الصور.', false,
      () => _info('الصور والإنشاء', 'يلزم ربط خدمة توليد الصور وتحليل الصور في الخادم قبل تفعيل هذه الأداة.')),
    _Feature(Icons.attach_file, 'تحليل الملفات والمستندات', 'PDF وملفات العمل والمستندات.', false,
      () => _info('تحليل الملفات', 'يلزم رفع آمن للملفات إلى الخادم وربطه بنموذج يدعم قراءة المستندات.')),
    _Feature(Icons.travel_explore, 'البحث في الإنترنت', 'إجابات موثقة بمصادر وروابط.', false,
      () => _info('البحث في الإنترنت', 'يلزم ربط خدمة بحث ويب بالخادم وإرجاع المصادر مع الإجابة.')),
    _Feature(Icons.video_library_outlined, 'فهم الفيديو', 'تلخيص المقاطع واستخراج المعلومات.', false,
      () => _info('تحليل الفيديو', 'يلزم دعم رفع الفيديو ومعالجته وربطه بنموذج متعدد الوسائط.')),
    _Feature(Icons.psychology_alt_outlined, 'البحث والتحليل المتقدم', 'تنفيذ مهام بحثية متعددة الخطوات.', false,
      () => _info('البحث المتقدم', 'يلزم بناء سير عمل بحثي يستخدم مصادر خارجية ويتحقق من النتائج.')),
  ]);

  Widget _historyView() {
    final items = chats.where((c) => c.messages.any((m) => m.user)).toList()
      ..sort((a, b) => (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0) != 0
        ? (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0) : b.updated.compareTo(a.updated));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      Row(children: [
        const Expanded(child: Text('سجل المحادثات', textDirection: TextDirection.rtl,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
        Text(items.length.toString() + ' محادثة', style: const TextStyle(color: muted, fontSize: 12)),
      ]),
      const SizedBox(height: 15),
      if (items.isEmpty) const Padding(padding: EdgeInsets.only(top: 65),
        child: Column(children: [
          Icon(Icons.forum_outlined, size: 48, color: muted), SizedBox(height: 12),
          Text('لا توجد محادثات محفوظة بعد', style: TextStyle(color: muted)),
        ]))
      else ...items.map((c) => Card(color: panel, margin: const EdgeInsets.only(bottom: 9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17), side: BorderSide(color: c.pinned ? const Color(0xFFFFD98A).withValues(alpha: .5) : const Color(0xFF263246))),
        child: ListTile(onTap: () => _openChat(c),
          leading: CircleAvatar(backgroundColor: panel2, child: Icon(c.pinned ? Icons.push_pin : Icons.chat_bubble_outline, color: c.pinned ? const Color(0xFFFFD98A) : cyan)),
          title: Text(c.title, textDirection: TextDirection.rtl, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${c.messages.length} رسائل · ${_date(c.updated)}', textDirection: TextDirection.rtl, style: const TextStyle(color: muted, fontSize: 11)),
          trailing: PopupMenuButton<String>(color: panel2, icon: const Icon(Icons.more_vert, color: muted),
            onSelected: (v) { switch (v) { case 'rename': _renameChat(c); break; case 'pin': _togglePin(c); break; case 'copy': _copyChat(c); break; case 'share': _shareChat(c); break; case 'delete': _deleteChat(c); break; } },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'rename', child: Text('تعديل العنوان')),
              PopupMenuItem(value: 'pin', child: Text(c.pinned ? 'إلغاء التثبيت' : 'تثبيت')),
              const PopupMenuItem(value: 'copy', child: Text('نسخ المحادثة')),
              const PopupMenuItem(value: 'share', child: Text('مشاركة')),
              const PopupMenuItem(value: 'delete', child: Text('حذف', style: TextStyle(color: Colors.redAccent))),
            ]),
        ))),
    ]);
  }

  Widget _settingsView() => ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
    const Text('الإعدادات', textDirection: TextDirection.rtl,
      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
    const SizedBox(height: 16),
    _Setting(Icons.volume_up_outlined, 'قراءة الردود صوتياً',
      'تشغيل الرد بصوت الجهاز في وضع الصوت.',
      Switch(value: autoRead, activeColor: cyan, onChanged: (v) { setState(() => autoRead = v); _persist(); })),
    _Setting(Icons.graphic_eq, 'وضع التحدث والاستماع',
      'قراءة الردود بعد إرسال رسائلك الصوتية.',
      Switch(value: voiceMode, activeColor: cyan, onChanged: (v) { setState(() => voiceMode = v); _persist(); })),
    Container(margin: const EdgeInsets.only(top: 16), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF263246))),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('حول M AI', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        SizedBox(height: 8), Text('الإصدار 1.1.0', style: TextStyle(color: cyan)),
        SizedBox(height: 5),
        Text('تُحفظ المحادثات والإعدادات محلياً على جهازك. اتصال المساعد يحتاج إنترنت.',
          textAlign: TextAlign.right, style: TextStyle(color: muted, height: 1.6, fontSize: 12)),
      ])),
  ]);

  String _date(DateTime d) {
    final n = DateTime.now();
    if (d.year == n.year && d.month == n.month && d.day == n.day) {
      return d.hour.toString().padLeft(2, '0') + ':' + d.minute.toString().padLeft(2, '0');
    }
    return d.day.toString() + '/' + d.month.toString() + '/' + d.year.toString();
  }
}

class _Quick extends StatelessWidget {
  final String label; final IconData icon; final VoidCallback onTap;
  const _Quick(this.label, this.icon, this.onTap);
  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon, size: 16, color: cyan), label: Text(label, style: const TextStyle(fontSize: 11)),
    backgroundColor: panel, side: const BorderSide(color: Color(0xFF2A3548)), onPressed: onTap);
}

class _Feature extends StatelessWidget {
  final IconData icon; final String title, subtitle; final bool active; final VoidCallback onTap;
  const _Feature(this.icon, this.title, this.subtitle, this.active, this.onTap);
  @override
  Widget build(BuildContext context) => Card(
    color: panel, margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: Color(0xFF263246))),
    child: ListTile(onTap: onTap, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      leading: Container(width: 44, height: 44,
        decoration: BoxDecoration(color: accent.withValues(alpha: .13), borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: cyan)),
      title: Text(title, textDirection: TextDirection.rtl, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Padding(padding: const EdgeInsets.only(top: 4),
        child: Text(subtitle, textDirection: TextDirection.rtl,
          style: const TextStyle(color: muted, fontSize: 11, height: 1.4))),
      trailing: Icon(active ? Icons.check_circle : Icons.lock_outline,
        color: active ? const Color(0xFF54D6A0) : muted, size: 19)));
}

class _Setting extends StatelessWidget {
  final IconData icon; final String title, subtitle; final Widget trailing;
  const _Setting(this.icon, this.title, this.subtitle, this.trailing);
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFF263246))),
    child: Row(children: [
      Icon(icon, color: cyan), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(title, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 3), Text(subtitle, textAlign: TextAlign.right,
          style: const TextStyle(color: muted, fontSize: 11)),
      ])),
      trailing,
    ]));
}

class _Bubble extends StatelessWidget {
  final ChatMessage message; final VoidCallback? onSpeak; final VoidCallback onCopy;
  const _Bubble({required this.message, this.onSpeak, required this.onCopy});
  @override
  Widget build(BuildContext context) {
    final user = message.user;
    return Align(alignment: user ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .86),
        margin: const EdgeInsets.symmetric(vertical: 7), padding: const EdgeInsets.fromLTRB(14, 12, 14, 9),
        decoration: BoxDecoration(color: user ? const Color(0xFF25233E) : panel,
          borderRadius: BorderRadius.only(topLeft: const Radius.circular(19), topRight: const Radius.circular(19),
            bottomLeft: Radius.circular(user ? 5 : 19), bottomRight: Radius.circular(user ? 19 : 5)),
          border: Border.all(color: user ? accent.withValues(alpha: .2) : const Color(0xFF263246))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Directionality(textDirection: TextDirection.rtl, child: MarkdownBody(data: message.text, selectable: true,
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(fontSize: 14.5, height: 1.7, color: Color(0xFFF4F1FF)),
              h1: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Color(0xFFFFD98A)),
              h2: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFE5D6FF)),
              h3: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFFE5D6FF)),
              code: const TextStyle(fontFamily: 'monospace', color: Color(0xFF9DE6F0), backgroundColor: Color(0xFF202C3D)),
              codeblockDecoration: BoxDecoration(color: const Color(0xFF080D16), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF35435A))),
              blockquote: const TextStyle(color: Color(0xFFB8C5D8)), listBullet: const TextStyle(color: Color(0xFFFFD98A)),
              a: const TextStyle(color: Color(0xFF80DDF0), decoration: TextDecoration.underline),
              strong: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ))),
          if (!user) Padding(padding: const EdgeInsets.only(top: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              InkWell(onTap: onCopy, child: const Padding(padding: EdgeInsets.all(4),
                child: Icon(Icons.copy_rounded, size: 16, color: muted))),
              const SizedBox(width: 9),
              InkWell(onTap: onSpeak, child: const Padding(padding: EdgeInsets.all(4),
                child: Icon(Icons.volume_up_outlined, size: 18, color: cyan))),
            ])),
        ])));
  }
}

class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.centerRight,
    child: Container(margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
      child: const Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: cyan)),
        SizedBox(width: 10), Text('M AI يفكر...', style: TextStyle(color: muted, fontSize: 12)),
      ])));
}
