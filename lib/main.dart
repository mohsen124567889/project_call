import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _startMivo();
}

Future<void> _startMivo() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const MivoApp());
  } catch (error, stackTrace) {
    debugPrint('Mivo startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(MivoStartupError(
      error: error,
      onRetry: _startMivo,
    ));
  }
}

class MivoStartupError extends StatefulWidget {
  final Object error;
  final Future<void> Function() onRetry;

  const MivoStartupError({
    required this.error,
    required this.onRetry,
    super.key,
  });

  @override
  State<MivoStartupError> createState() => _MivoStartupErrorState();
}

class _MivoStartupErrorState extends State<MivoStartupError> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await widget.onRetry();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: yellow, surface: panel),
      useMaterial3: true,
    ),
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: yellow,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'M',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'تعذر تشغيل Mivo',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'لم تكتمل تهيئة خدمات التطبيق. تحقق من اتصال الإنترنت ثم أعد المحاولة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, height: 1.7),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: panel,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SelectableText(
                      widget.error.toString(),
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                        color: Color(0xFFFFA0A0),
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _retrying ? null : _retry,
                    style: FilledButton.styleFrom(
                      backgroundColor: yellow,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: _retrying
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Text(
                            'إعادة المحاولة',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

const bg = Color(0xFF090A0C);
const panel = Color(0xFF15171B);
const muted = Color(0xFF9298A3);
const yellow = Color(0xFF9B7BFF);

class MivoApp extends StatelessWidget {
  const MivoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mivo Social',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: yellow, surface: panel),
      useMaterial3: true,
    ),
    home: const AuthGate(),
  );
}



class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: yellow)),
          );
        }
        if (snapshot.data == null) return const AuthScreen();
        return const MivoHome();
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      final auth = FirebaseAuth.instance;
      if (_creating) {
        final credential = await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        final user = credential.user!;
        await user.updateDisplayName(_name.text.trim());
        try {
          await FirebaseFirestore.instance.collection('mivo_users').doc(user.uid).set({
            'uid': user.uid,
            'displayName': _name.text.trim(),
            'photoURL': null,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } on FirebaseException {
          if (mounted) {
            setState(() {
              _error = 'تم إنشاء الحساب، لكن تعذر حفظ الملف الشخصي. يلزم نشر قواعد mivo_users في Firestore.';
            });
          }
        }
      } else {
        await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _authMessage(e.code));
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر إكمال العملية. تحقق من اتصال الإنترنت وحاول مجدداً.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _authMessage(String code) {
    switch (code) {
      case 'invalid-email': return 'البريد الإلكتروني غير صحيح.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential': return 'بيانات الدخول غير صحيحة.';
      case 'email-already-in-use': return 'هذا البريد مسجل مسبقاً.';
      case 'weak-password': return 'كلمة المرور ضعيفة؛ استخدم 6 أحرف على الأقل.';
      case 'network-request-failed': return 'تحقق من اتصال الإنترنت.';
      case 'too-many-requests': return 'محاولات كثيرة. انتظر قليلاً ثم حاول.';
      default: return 'حدث خطأ أثناء تسجيل الدخول. (' + code + ')';
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: muted),
    filled: true,
    fillColor: panel,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withValues(alpha: .05))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: yellow)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 76, height: 76,
                      decoration: BoxDecoration(color: yellow, borderRadius: BorderRadius.circular(25)),
                      child: const Center(child: Text('M', style: TextStyle(color: Colors.black, fontSize: 48, fontWeight: FontWeight.w900))),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text('مرحباً بك في Mivo Social', textAlign: TextAlign.center, style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(_creating ? 'أنشئ حسابك وابدأ التواصل مع أصدقائك' : 'سجّل دخولك للمتابعة', textAlign: TextAlign.center, style: const TextStyle(color: muted)),
                  const SizedBox(height: 30),
                  if (_creating) ...[
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration('الاسم الظاهر', Icons.person_outline),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'اكتب اسماً من حرفين على الأقل' : null,
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: _decoration('البريد الإلكتروني', Icons.email_outlined),
                    validator: (v) => (v == null || !v.contains('@')) ? 'أدخل بريداً إلكترونياً صحيحاً' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    obscureText: _hidePassword,
                    onFieldSubmitted: (_) => _busy ? null : _submit(),
                    decoration: _decoration('كلمة المرور', Icons.lock_outline).copyWith(
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _hidePassword = !_hidePassword),
                        icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: muted),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6) ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFF7777), height: 1.5)),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    style: FilledButton.styleFrom(backgroundColor: yellow, foregroundColor: Colors.black, minimumSize: const Size.fromHeight(54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: _busy
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                      : Text(_creating ? 'إنشاء الحساب' : 'تسجيل الدخول', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _busy ? null : () => setState(() { _creating = !_creating; _error = null; }),
                    child: Text(_creating ? 'لديك حساب؟ سجّل الدخول' : 'مستخدم جديد؟ أنشئ حساباً', style: const TextStyle(color: yellow, fontWeight: FontWeight.w700)),
                  ),
                  if (!_creating)
                    TextButton(
                      onPressed: _busy ? null : () async {
                        if (_email.text.trim().isEmpty || !_email.text.contains('@')) {
                          setState(() => _error = 'اكتب بريدك الإلكتروني أولاً لاستعادة كلمة المرور.');
                          return;
                        }
                        try {
                          await FirebaseAuth.instance.sendPasswordResetEmail(email: _email.text.trim());
                          if (mounted) setState(() => _error = 'أرسلنا رابط استعادة كلمة المرور إلى بريدك.');
                        } on FirebaseAuthException catch (e) {
                          if (mounted) setState(() => _error = _authMessage(e.code));
                        }
                      },
                      child: const Text('نسيت كلمة المرور؟', style: TextStyle(color: muted)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class MivoHome extends StatefulWidget {
  const MivoHome({super.key});
  @override
  State<MivoHome> createState() => _MivoHomeState();
}

class _MivoHomeState extends State<MivoHome> {
  int tab = 2;
  final pages = const [_Chats(), _MapPage(), _CameraPage(), _Stories(), _Discover()];
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: pages[tab]),
    bottomNavigationBar: NavigationBar(
      height: 66,
      backgroundColor: const Color(0xFF101114),
      indicatorColor: yellow.withValues(alpha: .14),
      selectedIndex: tab,
      onDestinationSelected: (v) => setState(() => tab = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'الدردشة'),
        NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'الخريطة'),
        NavigationDestination(icon: Icon(Icons.camera_alt_outlined), selectedIcon: Icon(Icons.camera_alt), label: 'الكاميرا'),
        NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'القصص'),
        NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle), label: 'اكتشف'),
      ],
    ),
  );
}

class TopBar extends StatelessWidget {
  final String title;
  const TopBar(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
    child: Row(children: [
      Container(
        width: 38, height: 38,
        decoration: BoxDecoration(color: yellow, borderRadius: BorderRadius.circular(13)),
        child: const Center(child: Text('M', style: TextStyle(color: Colors.black, fontSize: 25, fontWeight: FontWeight.w900))),
      ),
      const SizedBox(width: 11),
      Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const Spacer(),
      IconButton(onPressed: () {}, icon: const Icon(Icons.search), style: IconButton.styleFrom(backgroundColor: panel)),
      IconButton(onPressed: () {}, icon: const Icon(Icons.person_add_alt_1), style: IconButton.styleFrom(backgroundColor: panel)),
      IconButton(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout), style: IconButton.styleFrom(backgroundColor: panel)),
    ]),
  );
}

class Avatar extends StatelessWidget {
  final String letter;
  final double size;
  const Avatar(this.letter, {this.size = 50, super.key});
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: const Color(0xFF292D35),
    child: Text(letter, style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * .38)),
  );
}

class _Chats extends StatefulWidget {
  const _Chats();
  @override
  State<_Chats> createState() => _ChatsState();
}

class _ChatsState extends State<_Chats> {
  final _search = TextEditingController();
  String _term = '';
  bool _working = false;
  String? _notice;
  User get _me => FirebaseAuth.instance.currentUser!;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _sendRequest(DocumentSnapshot<Map<String, dynamic>> person) async {
    final data = person.data() ?? {};
    final otherId = person.id;
    if (otherId == _me.uid) return;
    setState(() { _working = true; _notice = null; });
    try {
      final id = '${_me.uid}_$otherId';
      await FirebaseFirestore.instance.collection('mivo_friend_requests').doc(id).set({
        'fromUid': _me.uid, 'toUid': otherId,
        'fromName': _me.displayName ?? 'مستخدم Mivo',
        'toName': data['displayName'] ?? 'مستخدم Mivo',
        'status': 'pending', 'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) setState(() => _notice = 'تم إرسال طلب الصداقة.');
    } on FirebaseException catch (e) {
      if (mounted) setState(() => _notice = e.code == 'permission-denied'
        ? 'قواعد Firestore الخاصة بـ Mivo تحتاج إلى النشر.' : 'تعذر إرسال الطلب. حاول مرة أخرى.');
    } finally { if (mounted) setState(() => _working = false); }
  }

  Future<void> _respond(DocumentSnapshot<Map<String, dynamic>> request, bool accept) async {
    final data = request.data() ?? {};
    final fromUid = data['fromUid'] as String?;
    if (fromUid == null) return;
    setState(() { _working = true; _notice = null; });
    try {
      final db = FirebaseFirestore.instance;
      final myProfile = await db.collection('mivo_users').doc(_me.uid).get();
      final theirProfile = await db.collection('mivo_users').doc(fromUid).get();
      final myData = myProfile.data() ?? {}, theirData = theirProfile.data() ?? {};
      final batch = db.batch();
      batch.update(request.reference, {'status': accept ? 'accepted' : 'rejected', 'respondedAt': FieldValue.serverTimestamp()});
      if (accept) {
        batch.set(db.collection('mivo_friends').doc(_me.uid).collection('contacts').doc(fromUid), {
          'uid': fromUid, 'displayName': theirData['displayName'] ?? data['fromName'] ?? 'مستخدم Mivo',
          'photoURL': theirData['photoURL'], 'createdAt': FieldValue.serverTimestamp(),
        });
        batch.set(db.collection('mivo_friends').doc(fromUid).collection('contacts').doc(_me.uid), {
          'uid': _me.uid, 'displayName': myData['displayName'] ?? _me.displayName ?? 'مستخدم Mivo',
          'photoURL': myData['photoURL'], 'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      if (mounted) setState(() => _notice = accept ? 'أصبحتما صديقين في Mivo Social.' : 'تم رفض الطلب.');
    } on FirebaseException {
      if (mounted) setState(() => _notice = 'تعذر تحديث الطلب. تحقق من قواعد Firestore.');
    } finally { if (mounted) setState(() => _working = false); }
  }

  Widget _heading(String title, {String? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
    child: Row(children: [Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), const Spacer(),
      if (trailing != null) Text(trailing, style: const TextStyle(color: muted, fontSize: 12))]),
  );

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance, uid = _me.uid;
    return Column(children: [
      const TopBar('Mivo'),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: TextField(
        controller: _search, onChanged: (v) => setState(() => _term = v.trim()),
        decoration: InputDecoration(hintText: 'ابحث عن مستخدمين بالاسم', hintStyle: const TextStyle(color: muted),
          prefixIcon: const Icon(Icons.search, color: muted), filled: true, fillColor: panel,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
      )),
      if (_notice != null) Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
        child: Text(_notice!, style: const TextStyle(color: yellow, fontSize: 12))),
      if (_term.isNotEmpty) ...[
        _heading('نتائج البحث'),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('mivo_users').orderBy('displayName')
            .startAt([_term]).endAt(['$_term\uf8ff']).limit(25).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('تعذر البحث. تحقق من قواعد Firestore.', style: TextStyle(color: muted)));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: yellow));
            final people = snapshot.data!.docs.where((d) => d.id != uid).toList();
            if (people.isEmpty) return const Center(child: Text('لا توجد نتائج بهذا الاسم.', style: TextStyle(color: muted)));
            return ListView.separated(itemCount: people.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 82, color: Color(0xFF22242A)),
              itemBuilder: (context, i) {
                final p = people[i], name = (p.data()['displayName'] ?? 'مستخدم Mivo').toString();
                return ListTile(leading: Avatar(name.isEmpty ? 'M' : name.characters.first.toUpperCase()),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('عضو في Mivo Social', style: TextStyle(color: muted, fontSize: 12)),
                  trailing: IconButton(onPressed: _working ? null : () => _sendRequest(p),
                    icon: const Icon(Icons.person_add_alt_1, color: yellow), tooltip: 'إرسال طلب صداقة'));
              });
          },
        )),
      ] else ...[
        _heading('طلبات الصداقة الواردة'),
        SizedBox(height: 155, child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('mivo_friend_requests').where('toUid', isEqualTo: uid).limit(40).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('طلبات الصداقة غير متاحة حتى الآن.', style: TextStyle(color: muted, fontSize: 12)));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: yellow));
            final requests = snapshot.data!.docs.where((r) => r.data()['status'] == 'pending').toList();
            if (requests.isEmpty) return const Center(child: Text('لا توجد طلبات جديدة.', style: TextStyle(color: muted)));
            return ListView.builder(itemCount: requests.length, itemBuilder: (context, i) {
              final r = requests[i], d = r.data(), name = (d['fromName'] ?? 'مستخدم Mivo').toString();
              return ListTile(dense: true, leading: Avatar(name.isEmpty ? 'M' : name.characters.first.toUpperCase(), size: 42),
                title: Text(name), trailing: Wrap(spacing: 2, children: [
                  IconButton(onPressed: _working ? null : () => _respond(r, true), icon: const Icon(Icons.check_circle, color: Colors.greenAccent)),
                  IconButton(onPressed: _working ? null : () => _respond(r, false), icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent)),
                ]));
            });
          },
        )),
        _heading('أصدقاؤك', trailing: 'حسابات حقيقية'),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('mivo_friends').doc(uid).collection('contacts').orderBy('displayName').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('تعذر تحميل الأصدقاء.', style: TextStyle(color: muted)));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: yellow));
            final friends = snapshot.data!.docs;
            if (friends.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(24),
              child: Text('ابحث عن أصدقائك بالاسم وأرسل لهم طلب صداقة ليظهروا هنا.', textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.6))));
            return ListView.separated(itemCount: friends.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 82, color: Color(0xFF22242A)),
              itemBuilder: (context, i) {
                final f = friends[i].data(), name = (f['displayName'] ?? 'مستخدم Mivo').toString();
                return ListTile(leading: Avatar(name.isEmpty ? 'M' : name.characters.first.toUpperCase()),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('صديقك على Mivo Social', style: TextStyle(color: muted, fontSize: 12)),
                  trailing: const Icon(Icons.chat_bubble_outline, color: yellow));
              });
          },
        )),
      ],
    ]);
  }
}

class _StoryAvatar extends StatelessWidget {
  final String label, letter;
  final bool ring, add;
  const _StoryAvatar(this.label, this.letter, {this.ring = false, this.add = false});
  @override
  Widget build(BuildContext context) => SizedBox(width: 76, child: Column(children: [
    Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring ? yellow : const Color(0xFF383B42), width: ring ? 2.5 : 1)),
      child: CircleAvatar(radius: 26, backgroundColor: add ? yellow : const Color(0xFF292D35),
        child: Text(letter, style: TextStyle(color: add ? Colors.black : Colors.white, fontWeight: FontWeight.w800))),
    ),
    const SizedBox(height: 5),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
  ]));
}

class _CameraPage extends StatelessWidget {
  const _CameraPage();
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
    const ColoredBox(color: Color(0xFF050506)),
    const Positioned(top: 18, left: 20, right: 20, child: Row(children: [
      Text('MIVO CAMERA', style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.w800)),
      Spacer(), Icon(Icons.flash_off), SizedBox(width: 22), Icon(Icons.cameraswitch_outlined),
    ])),
    Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.camera_alt_outlined, size: 76, color: Colors.white.withValues(alpha: .25)),
      const SizedBox(height: 16),
      const Text('كاميرتك تبدأ هنا', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 7),
      const Text('سيتم تفعيل التصوير والفلاتر في مرحلة الكاميرا', style: TextStyle(color: muted, fontSize: 12)),
    ])),
    Positioned(bottom: 34, left: 0, right: 0, child: Center(child: Container(
      width: 76, height: 76, padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
      child: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
    ))),
  ]);
}

class _MapPage extends StatelessWidget {
  const _MapPage();
  @override
  Widget build(BuildContext context) => Column(children: [
    const TopBar('الخريطة'),
    Expanded(child: Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF171B20), borderRadius: BorderRadius.circular(26)),
      child: const Center(child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.public, size: 64, color: yellow),
          SizedBox(height: 15),
          Text('خريطة Mivo', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('مشاركة الموقع ستكون اختيارية وبموافقة المستخدم', textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.6)),
        ]),
      )),
    )),
  ]);
}

class _Stories extends StatelessWidget {
  const _Stories();
  @override
  Widget build(BuildContext context) => const Column(children: [
    TopBar('القصص'),
    Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.auto_awesome, size: 60, color: yellow),
      SizedBox(height: 14),
      Text('قصص أصدقائك', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      SizedBox(height: 8),
      Text('ستظهر القصص الجديدة هنا لمدة 24 ساعة', style: TextStyle(color: muted)),
    ]))),
  ]);
}

class _Discover extends StatelessWidget {
  const _Discover();
  @override
  Widget build(BuildContext context) => const Column(children: [
    TopBar('اكتشف'),
    Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.play_circle_outline, size: 64, color: yellow),
      SizedBox(height: 14),
      Text('اكتشف محتوى جديد', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      SizedBox(height: 8),
      Text('مقاطع قصيرة من مجتمع Mivo', style: TextStyle(color: muted)),
    ]))),
  ]);
}
