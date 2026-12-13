import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

const _callApi = 'https://chatbot.mohsenmosen213.workers.dev/';
const _callBg = Color(0xFF080B12), _callPanel = Color(0xFF121927);
const _callAccent = Color(0xFF8B7CFF), _callCyan = Color(0xFF53D6E8);
const _callMuted = Color(0xFF9AA8BC);

class VoiceCallScreen extends StatefulWidget {
  final List<Map<String, String>> history;
  final void Function(String userText, String assistantText) onTranscript;
  const VoiceCallScreen({super.key, required this.history, required this.onTranscript});

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  Timer? _clock;
  int _seconds = 0;
  bool _ready = false, _micMuted = false, _speakerMuted = false;
  bool _listening = false, _busy = false, _writeTranscript = true;
  String _status = 'جاري الاتصال مع Chat AI';

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    _connect();
  }

  Future<void> _connect() async {
    try {
      _ready = await _speech.initialize(
        onStatus: (s) { if (mounted) setState(() => _listening = _speech.isListening); },
        onError: (_) { if (mounted) setState(() { _listening = false; _status = 'تعذر تشغيل الميكروفون'; }); },
      );
      await _tts.setLanguage('ar-SA');
      await _tts.setSpeechRate(0.46);
      await _tts.setVolume(_speakerMuted ? 0 : 1);
      if (!mounted) return;
      setState(() => _status = _ready ? 'متصل — تحدث الآن' : 'اسمح باستخدام الميكروفون للبدء');
      if (_ready && !_micMuted) _startListening();
    } catch (_) {
      if (mounted) setState(() => _status = 'تعذر بدء المكالمة');
    }
  }

  Future<void> _startListening() async {
    if (!_ready || _micMuted || _busy || !mounted) return;
    try {
      await _speech.listen(
        localeId: 'ar_SA',
        listenMode: stt.ListenMode.dictation,
        onResult: (result) {
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            _handleSpeech(result.recognizedWords.trim());
          }
        },
      );
      if (mounted) setState(() => _listening = true);
    } catch (_) {
      if (mounted) setState(() => _status = 'لم أتمكن من تشغيل الميكروفون');
    }
  }

  Future<void> _handleSpeech(String words) async {
    if (_busy || !mounted) return;
    setState(() { _busy = true; _listening = false; _status = 'أرسل كلامك إلى Chat AI...'; });
    await _speech.stop();
    String answer = '';
    try {
      final response = await http.post(Uri.parse(_callApi),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({
          'message': words,
          'prompt': words,
          'history': widget.history,
        })).timeout(const Duration(seconds: 55));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('HTTP ${response.statusCode}');
      }
      dynamic data;
      try { data = jsonDecode(response.body); } catch (_) { data = response.body; }
      answer = _extractAnswer(data);
      if (answer.trim().isEmpty) throw Exception('empty response');
      if (_writeTranscript) widget.onTranscript(words, answer);
      await _tts.setVolume(_speakerMuted ? 0 : 1);
      if (!_speakerMuted) {
        setState(() => _status = 'Chat AI يتحدث إليك...');
        await _tts.speak(answer);
      }
    } catch (_) {
      if (mounted) setState(() => _status = 'تعذر الحصول على رد. تحقق من اتصال الإنترنت.');
    } finally {
      if (mounted) {
        setState(() { _busy = false; _status = 'متصل — تحدث الآن'; });
        if (!_micMuted) _startListening();
      }
    }
  }

  String _extractAnswer(dynamic data) {
    if (data is String) return data;
    if (data is Map) {
      for (final key in ['reply','response','answer','message','text','output','content']) {
        final value = data[key];
        if (value is String && value.trim().isNotEmpty) return value;
        if (value is Map) {
          final nested = _extractAnswer(value);
          if (nested.isNotEmpty) return nested;
        }
      }
      if (data['choices'] is List && (data['choices'] as List).isNotEmpty) {
        final first = (data['choices'] as List).first;
        if (first is Map && first['message'] is Map) {
          return (first['message'] as Map)['content']?.toString() ?? '';
        }
      }
      if (data['candidates'] is List && (data['candidates'] as List).isNotEmpty) {
        final candidate = (data['candidates'] as List).first;
        if (candidate is Map && candidate['content'] is Map &&
            candidate['content']['parts'] is List) {
          return (candidate['content']['parts'] as List)
              .whereType<Map>().map((p) => p['text']?.toString() ?? '').join('\n');
        }
      }
    }
    return '';
  }

  String get _time {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '${m}:${s}';
  }

  Future<void> _toggleMic() async {
    if (_micMuted) {
      setState(() { _micMuted = false; _status = 'متصل — تحدث الآن'; });
      _startListening();
    } else {
      await _speech.stop();
      setState(() { _micMuted = true; _listening = false; _status = 'الميكروفون مكتوم'; });
    }
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _speakerMuted = !_speakerMuted);
    await _tts.setVolume(_speakerMuted ? 0 : 1);
    if (_speakerMuted) await _tts.stop();
  }

  void _showOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _callPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 42, height: 4, decoration: BoxDecoration(
              color: Colors.white24, borderRadius: BorderRadius.circular(8))),
            const SizedBox(height: 20),
            const Align(alignment: Alignment.centerRight,
              child: Text('خيارات المكالمة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
            const SizedBox(height: 12),
            SwitchListTile(
              value: _writeTranscript,
              activeColor: _callCyan,
              contentPadding: EdgeInsets.zero,
              title: const Text('السماح بكتابة المحادثة في الدردشة', textAlign: TextAlign.right,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: const Text('إضافة كلامك وردود Chat AI إلى سجل المحادثة',
                textAlign: TextAlign.right, style: TextStyle(color: _callMuted, fontSize: 11)),
              onChanged: (v) {
                setState(() => _writeTranscript = v);
                update(() {});
              },
            ),
          ]),
        ),
      )),
    );
  }

  @override
  void dispose() {
    _clock?.cancel();
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _callBg,
    appBar: AppBar(
      backgroundColor: _callBg, elevation: 0,
      leading: IconButton(
        tooltip: 'إنهاء المكالمة',
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70, size: 30)),
      centerTitle: true,
      title: const Text('مكالمة صوتية', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
    ),
    body: SafeArea(child: Column(children: [
      const Spacer(flex: 3),
      Container(
        width: 142, height: 142,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(42),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [_callAccent, Color(0xFF5748B8), _callCyan]),
          boxShadow: [BoxShadow(color: _callAccent.withValues(alpha: .28), blurRadius: 38, spreadRadius: 4)],
        ),
        child: const Center(child: Text('M', style: TextStyle(
          fontSize: 76, fontWeight: FontWeight.w900, color: Colors.white, height: 1))),
      ),
      const SizedBox(height: 30),
      const Text('Chat AI', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
      const SizedBox(height: 9),
      Text(_status, textAlign: TextAlign.center,
        style: const TextStyle(color: _callMuted, fontSize: 14)),
      const SizedBox(height: 16),
      Text(_time, style: const TextStyle(
        color: Colors.white, fontSize: 25, fontWeight: FontWeight.w300, letterSpacing: 3,
        fontFeatures: [FontFeature.tabularFigures()])),
      const Spacer(flex: 3),
      if (_listening && !_busy)
        const Padding(padding: EdgeInsets.only(bottom: 20),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.graphic_eq_rounded, color: _callCyan, size: 22),
            SizedBox(width: 8), Text('أستمع إليك', style: TextStyle(color: _callCyan, fontSize: 12)),
          ])),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _CallControl(icon: _speakerMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            label: 'الصوت', active: _speakerMuted, onTap: _toggleSpeaker),
          _CallControl(icon: _micMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            label: 'الميكروفون', active: _micMuted, onTap: _toggleMic),
          _CallControl(icon: Icons.more_horiz_rounded, label: 'خيارات',
            onTap: _showOptions),
        ]),
      ),
      const SizedBox(height: 34),
      GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 68, height: 68,
          decoration: const BoxDecoration(color: Color(0xFFE34D62), shape: BoxShape.circle),
          child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 30),
        ),
      ),
      const SizedBox(height: 12),
      const Text('إنهاء المكالمة', style: TextStyle(color: _callMuted, fontSize: 12)),
      const Spacer(flex: 2),
    ])),
  );
}

class _CallControl extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _CallControl({required this.icon, required this.label, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(22),
    child: SizedBox(width: 82, child: Column(children: [
      Container(width: 58, height: 58,
        decoration: BoxDecoration(
          color: active ? _callAccent.withValues(alpha: .25) : const Color(0xFF1A2434),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: active ? _callAccent : const Color(0xFF2A3548))),
        child: Icon(icon, color: active ? _callCyan : Colors.white, size: 24)),
      const SizedBox(height: 8),
      Text(label, style: const TextStyle(color: _callMuted, fontSize: 11)),
    ])),
  );
}
