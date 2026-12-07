import 'package:flutter/material.dart';

void main() => runApp(const MivoApp());

const _bg = Color(0xFF08090D);
const _surface = Color(0xFF141720);
const _surface2 = Color(0xFF1B202B);
const _muted = Color(0xFF9299A8);
const _yellow = Color(0xFFFFE500);
const _line = Color(0xFF252A35);

class MivoApp extends StatelessWidget {
  const MivoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mivo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _bg,
      colorScheme: const ColorScheme.dark(primary: _yellow, surface: _surface),
      fontFamily: 'Roboto',
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    ),
    home: const MivoShell(),
  );
}

class MivoShell extends StatefulWidget {
  const MivoShell({super.key});
  @override
  State<MivoShell> createState() => _MivoShellState();
}

class _MivoShellState extends State<MivoShell> {
  int index = 0;
  final pages = const [_ChatHome(), _DiscoverPage(), _CameraPage(), _StoriesPage(), _MapPage()];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: IndexedStack(index: index, children: pages)),
    bottomNavigationBar: NavigationBar(
      height: 68,
      backgroundColor: const Color(0xFF10131A),
      surfaceTintColor: Colors.transparent,
      indicatorColor: _yellow.withValues(alpha: .13),
      selectedIndex: index,
      onDestinationSelected: (v) => setState(() => index = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: 'الدردشة'),
        NavigationDestination(icon: Icon(Icons.play_circle_outline_rounded), selectedIcon: Icon(Icons.play_circle_fill_rounded), label: 'اكتشف'),
        NavigationDestination(icon: _CameraNavIcon(), selectedIcon: _CameraNavIcon(active: true), label: 'الكاميرا'),
        NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'القصص'),
        NavigationDestination(icon: Icon(Icons.public_outlined), selectedIcon: Icon(Icons.public), label: 'الخريطة'),
      ],
    ),
  );
}

class _CameraNavIcon extends StatelessWidget {
  final bool active;
  const _CameraNavIcon({this.active = false});
  @override
  Widget build(BuildContext context) => Container(
    width: 38, height: 30,
    decoration: BoxDecoration(
      color: active ? _yellow : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: _yellow, width: 2),
    ),
    child: Icon(Icons.camera_alt_rounded, size: 19, color: active ? Colors.black : _yellow),
  );
}

class _BrandMark extends StatelessWidget {
  final double size;
  const _BrandMark({this.size = 40});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      color: _yellow,
      borderRadius: BorderRadius.circular(size * .31),
      boxShadow: [BoxShadow(color: _yellow.withValues(alpha: .15), blurRadius: 14)],
    ),
    alignment: Alignment.center,
    child: Text('M', style: TextStyle(color: Colors.black, fontSize: size * .65, fontWeight: FontWeight.w900, height: 1)),
  );
}

class _Header extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onSearch;
  final VoidCallback? onAction;
  final IconData actionIcon;
  const _Header(this.title, {this.subtitle, this.onSearch, this.onAction, this.actionIcon = Icons.person_add_alt_1_rounded});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
    child: Row(children: [
      const _BrandMark(),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.4)),
        if (subtitle != null) Text(subtitle!, style: const TextStyle(color: _muted, fontSize: 11)),
      ])),
      _RoundAction(icon: Icons.search_rounded, onTap: onSearch ?? () {}),
      const SizedBox(width: 9),
      _RoundAction(icon: actionIcon, onTap: onAction ?? () {}),
    ]),
  );
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundAction({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
    color: _surface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14),
      child: SizedBox(width: 42, height: 42, child: Icon(icon, size: 20))),
  );
}

class _Avatar extends StatelessWidget {
  final String name;
  final double size;
  final bool online;
  final bool ring;
  final int tone;
  const _Avatar(this.name, {this.size = 52, this.online = false, this.ring = false, this.tone = 0});
  static const colors = [
    [Color(0xFF5D4CE6), Color(0xFFB36BEE)],
    [Color(0xFF087E8B), Color(0xFF35B6A5)],
    [Color(0xFFB84D69), Color(0xFFE99A72)],
    [Color(0xFF3156A5), Color(0xFF64A6DC)],
    [Color(0xFF88652B), Color(0xFFD9B65E)],
  ];
  @override
  Widget build(BuildContext context) {
    final palette = colors[tone % colors.length];
    return Stack(children: [
      Container(
        width: size, height: size,
        padding: EdgeInsets.all(ring ? 3 : 0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: ring ? const LinearGradient(colors: [_yellow, Color(0xFFFF9F43)]) : null,
        ),
        child: Container(
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: palette), border: Border.all(color: _bg, width: ring ? 1 : 0)),
          alignment: Alignment.center,
          child: Text(name.isEmpty ? '?' : name.characters.first, style: TextStyle(fontSize: size * .38, fontWeight: FontWeight.w900, color: Colors.white)),
        ),
      ),
      if (online) Positioned(right: 0, bottom: 1, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: const Color(0xFF35D07F), shape: BoxShape.circle, border: Border.all(color: _bg, width: 2)))),
    ]);
  }
}

class _ChatHome extends StatefulWidget {
  const _ChatHome();
  @override
  State<_ChatHome> createState() => _ChatHomeState();
}

class _ChatHomeState extends State<_ChatHome> {
  final search = TextEditingController();
  final people = <_Person>[
    _Person('سارة', 'أرسلت صورة', 'الآن', 0, true, true),
    _Person('محمد', 'صوتية · 0:12', '2 د', 1, true, false),
    _Person('ليان', 'اضغط للمشاهدة', '15 د', 2, false, true),
    _Person('خالد', 'تمام، أشوفك بعدين', '32 د', 3, true, false),
    _Person('نورة', 'تفاعلت مع قصتك', '1 س', 4, false, true),
    _Person('أحمد', 'مكالمة فائتة', '3 س', 0, false, false),
  ];
  @override
  Widget build(BuildContext context) {
    final filtered = people.where((p) => p.name.contains(search.text)).toList();
    return Column(children: [
      _Header('Mivo', subtitle: 'لحظاتك مع أصدقائك', onAction: _addFriend, onSearch: () => FocusScope.of(context).requestFocus(FocusNode())),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: TextField(
        controller: search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'ابحث عن صديق أو محادثة',
          hintStyle: const TextStyle(color: _muted, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded, color: _muted, size: 20),
          filled: true, fillColor: _surface,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      )),
      const SizedBox(height: 18),
      SizedBox(height: 104, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
        _StoryBubble('قصتي', '+', add: true, onTap: _addStory),
        _StoryBubble('سارة', 'س', ring: true, tone: 0),
        _StoryBubble('محمد', 'م', ring: true, tone: 1),
        _StoryBubble('ليان', 'ل', ring: true, tone: 2),
        _StoryBubble('خالد', 'خ', tone: 3),
        _StoryBubble('نورة', 'ن', ring: true, tone: 4),
        _StoryBubble('أحمد', 'أ', tone: 0),
      ])),
      Padding(padding: const EdgeInsets.fromLTRB(20, 5, 20, 11), child: Row(children: [
        const Text('الرسائل', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const Spacer(),
        Text('${filtered.length} محادثات', style: const TextStyle(color: _muted, fontSize: 11)),
      ])),
      Expanded(child: filtered.isEmpty
        ? const Center(child: Text('ما لقينا نتائج', style: TextStyle(color: _muted)))
        : ListView.separated(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 88, color: _line),
          itemBuilder: (context, i) {
            final p = filtered[i];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 19, vertical: 5),
              leading: _Avatar(p.name, size: 54, online: p.online, tone: p.tone, ring: p.unread),
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Row(children: [
                if (p.snap) const Padding(padding: EdgeInsets.only(left: 5), child: Icon(Icons.camera_alt_rounded, color: _yellow, size: 14)),
                Expanded(child: Text(p.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.unread ? Colors.white : _muted, fontSize: 12))),
              ])),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(p.time, style: const TextStyle(color: _muted, fontSize: 10)),
                const SizedBox(height: 8),
                if (p.unread) Container(width: 7, height: 7, decoration: const BoxDecoration(color: _yellow, shape: BoxShape.circle))
                else const Icon(Icons.chevron_left_rounded, color: _muted, size: 18),
              ]),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _ChatDetail(person: p))),
            );
          },
        )),
    ]);
  }

  void _addFriend() => showModalBottomSheet(context: context, backgroundColor: _surface, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))), builder: (ctx) => Padding(
    padding: EdgeInsets.fromLTRB(22, 24, 22, MediaQuery.of(ctx).viewInsets.bottom + 26),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('إضافة أصدقاء', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('ابحث عن أصدقائك باستخدام اسم المستخدم', style: TextStyle(color: _muted, fontSize: 13)),
      const SizedBox(height: 18),
      const TextField(decoration: InputDecoration(hintText: '@username', filled: true, fillColor: _surface2, border: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(14))))),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('تم'))),
    ]),
  ));

  void _addStory() => _showInfo(context, 'إضافة قصة', 'سيتم تفعيل رفع الصور والفيديو بعد ربط التخزين والكاميرا.');
}

class _Person {
  final String name, preview, time;
  final int tone;
  final bool online, unread, snap;
  const _Person(this.name, this.preview, this.time, this.tone, this.online, this.unread, {this.snap = true});
}

class _StoryBubble extends StatelessWidget {
  final String name, letter;
  final bool ring, add;
  final int tone;
  final VoidCallback? onTap;
  const _StoryBubble(this.name, this.letter, {this.ring = false, this.add = false, this.tone = 0, this.onTap});
  @override
  Widget build(BuildContext context) => SizedBox(width: 76, child: GestureDetector(
    onTap: onTap,
    child: Column(children: [
      Stack(children: [
        if (add) Container(width: 64, height: 64, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _line, width: 1.5)), child: const Center(child: Icon(Icons.add_rounded, color: _yellow, size: 29)))
        else _Avatar(name, size: 64, ring: ring, tone: tone),
      ]),
      const SizedBox(height: 7),
      Text(name, style: const TextStyle(fontSize: 11, color: Colors.white70), maxLines: 1, overflow: TextOverflow.ellipsis),
    ]),
  ));
}

class _ChatDetail extends StatefulWidget {
  final _Person person;
  const _ChatDetail({required this.person});
  @override
  State<_ChatDetail> createState() => _ChatDetailState();
}

class _ChatDetailState extends State<_ChatDetail> {
  final input = TextEditingController();
  final messages = <String>['هلا والله 👋', 'كيف يومك؟'];
  @override
  void dispose() { input.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: _bg, surfaceTintColor: Colors.transparent,
      titleSpacing: 0,
      title: Row(children: [
        _Avatar(widget.person.name, size: 38, online: widget.person.online, tone: widget.person.tone),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.person.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          Text(widget.person.online ? 'متصل الآن' : 'غير متصل', style: const TextStyle(color: _muted, fontSize: 10)),
        ]),
      ]),
      actions: [IconButton(onPressed: () => _showInfo(context, 'المكالمات', 'سيتم تفعيل المكالمات بعد إعداد خدمة الاتصال.'), icon: const Icon(Icons.call_outlined)), IconButton(onPressed: () => _showInfo(context, 'مكالمة فيديو', 'سيتم تفعيل مكالمات الفيديو بعد إعداد خدمة الاتصال.'), icon: const Icon(Icons.videocam_outlined))],
    ),
    body: Column(children: [
      const Divider(color: _line, height: 1),
      Expanded(child: ListView.builder(reverse: true, padding: const EdgeInsets.all(16), itemCount: messages.length, itemBuilder: (_, i) {
        final message = messages[messages.length - 1 - i];
        final mine = i == 0 && messages.length > 2;
        return Align(alignment: mine ? Alignment.centerLeft : Alignment.centerRight, child: Container(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          constraints: const BoxConstraints(maxWidth: 280),
          decoration: BoxDecoration(color: mine ? _yellow : _surface2, borderRadius: BorderRadius.circular(18)),
          child: Text(message, style: TextStyle(color: mine ? Colors.black : Colors.white, fontSize: 14)),
        ));
      })),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 10), child: Row(children: [
        IconButton(onPressed: () => _showInfo(context, 'المرفقات', 'سيتم تفعيل الصور والملفات بعد ربط التخزين.'), icon: const Icon(Icons.add_circle_outline, color: _yellow)),
        Expanded(child: TextField(controller: input, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: InputDecoration(hintText: 'اكتب رسالة...', filled: true, fillColor: _surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12)))),
        const SizedBox(width: 7),
        IconButton(onPressed: send, style: IconButton.styleFrom(backgroundColor: _yellow, foregroundColor: Colors.black), icon: const Icon(Icons.send_rounded)),
      ]))),
    ]),
  );
  void send() { final value = input.text.trim(); if (value.isEmpty) return; setState(() { messages.add(value); input.clear(); }); }
}

class _CameraPage extends StatelessWidget {
  const _CameraPage();
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
    const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF151923), Color(0xFF050609)]))),
    Positioned(top: 17, left: 20, right: 20, child: Row(children: [
      const _BrandMark(size: 36),
      const SizedBox(width: 10),
      const Text('MIVO CAMERA', style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.w900)),
      const Spacer(),
      _RoundAction(icon: Icons.flash_off_rounded, onTap: () => _showInfo(context, 'الفلاش', 'يعمل الفلاش عند تفعيل الكاميرا.')),
      const SizedBox(width: 8),
      _RoundAction(icon: Icons.cameraswitch_rounded, onTap: () => _showInfo(context, 'تبديل الكاميرا', 'سيتم تفعيل الكاميرا الأمامية والخلفية بعد إضافة صلاحيات التصوير.')),
    ])),
    Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 116, height: 116, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .04), border: Border.all(color: Colors.white.withValues(alpha: .12))), child: const Icon(Icons.camera_alt_rounded, size: 52, color: _yellow)),
      const SizedBox(height: 18),
      const Text('التقط لحظتك', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('كاميرا Mivo', style: TextStyle(color: _muted, fontSize: 13)),
    ])),
    Positioned(bottom: 30, left: 0, right: 0, child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      const Icon(Icons.photo_library_outlined, size: 27, color: Colors.white70),
      Container(width: 78, height: 78, padding: const EdgeInsets.all(5), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)), child: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
      const Icon(Icons.auto_awesome_outlined, size: 27, color: Colors.white70),
    ])),
  ]);
}

class _DiscoverPage extends StatelessWidget {
  const _DiscoverPage();
  @override
  Widget build(BuildContext context) => Column(children: [
    const _Header('اكتشف', subtitle: 'محتوى وأفكار من مجتمع Mivo'),
    Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(height: 190, decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [Color(0xFF393078), Color(0xFF141720)])), child: const Padding(padding: EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [Icon(Icons.auto_awesome, color: _yellow, size: 30), SizedBox(height: 12), Text('اكتشف لحظات جديدة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), Text('تابع ما يشاركه مجتمعك', style: TextStyle(color: Colors.white70))]))),
      const SizedBox(height: 16),
      const _EmptyPanel(icon: Icons.video_library_outlined, title: 'مساحة اكتشف', text: 'سيظهر هنا المحتوى العام بعد تجهيز النشر والمراجعة.'),
    ])),
  ]);
}

class _StoriesPage extends StatelessWidget {
  const _StoriesPage();
  @override
  Widget build(BuildContext context) => Column(children: [
    const _Header('القصص', subtitle: 'لحظات تختفي بعد 24 ساعة', actionIcon: Icons.add_rounded, onAction: null),
    const Expanded(child: _EmptyPanel(icon: Icons.auto_awesome_rounded, title: 'قصص أصدقائك', text: 'ستظهر القصص هنا بعد ربط حسابات الأصدقاء والتخزين.')),
  ]);
}

class _MapPage extends StatelessWidget {
  const _MapPage();
  @override
  Widget build(BuildContext context) => Column(children: [
    const _Header('الخريطة', subtitle: 'مشاركة الموقع اختيارية'),
    const Expanded(child: _EmptyPanel(icon: Icons.public_rounded, title: 'خريطة Mivo', text: 'لن تتم مشاركة موقعك إلا بعد موافقتك الصريحة وتفعيل خدمة الموقع.')),
  ]);
}

class _EmptyPanel extends StatelessWidget {
  final IconData icon;
  final String title, text;
  const _EmptyPanel({required this.icon, required this.title, required this.text});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 82, height: 82, decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(26)), child: Icon(icon, size: 39, color: _yellow)),
    const SizedBox(height: 18),
    Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
    const SizedBox(height: 8),
    Text(text, textAlign: TextAlign.center, style: const TextStyle(color: _muted, height: 1.6, fontSize: 13)),
  ])));
}

void _showInfo(BuildContext context, String title, String message) => showDialog<void>(context: context, builder: (ctx) => AlertDialog(
  backgroundColor: _surface,
  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
  content: Text(message, style: const TextStyle(color: _muted, height: 1.5)),
  actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسنًا'))],
));
