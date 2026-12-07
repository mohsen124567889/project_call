import 'package:flutter/material.dart';

void main() => runApp(const MivoApp());

const bg = Color(0xFF090A0C);
const panel = Color(0xFF15171B);
const muted = Color(0xFF9298A3);
const yellow = Color(0xFFFFE500);

class MivoApp extends StatelessWidget {
  const MivoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mivo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: yellow, surface: panel),
      useMaterial3: true,
    ),
    home: const MivoHome(),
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

class _Chats extends StatelessWidget {
  const _Chats();
  static const people = [
    ['سارة', 'أرسل صورة', '2 د', 'S'],
    ['محمد', 'مكالمة فائتة', '15 د', 'M'],
    ['الأصدقاء', 'أحمد: وينكم؟', '32 د', 'A'],
    ['ليان', 'اضغط للمشاهدة', '1 س', 'L'],
    ['خالد', 'تم استلام الرسالة', '3 س', 'K'],
  ];
  @override
  Widget build(BuildContext context) => Column(children: [
    const TopBar('الدردشة'),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: TextField(decoration: InputDecoration(
        hintText: 'ابحث عن صديق أو محادثة',
        hintStyle: const TextStyle(color: muted),
        prefixIcon: const Icon(Icons.search, color: muted),
        filled: true, fillColor: panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      )),
    ),
    const SizedBox(height: 16),
    SizedBox(height: 92, child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      children: const [
        _StoryAvatar('قصتي', '+', add: true),
        _StoryAvatar('سارة', 'S', ring: true),
        _StoryAvatar('محمد', 'M', ring: true),
        _StoryAvatar('ليان', 'L', ring: true),
        _StoryAvatar('خالد', 'K'),
        _StoryAvatar('نورة', 'N', ring: true),
      ],
    )),
    const Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(children: [Text('الأصدقاء', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), Spacer(), Text('الأحدث', style: TextStyle(color: muted, fontSize: 12))]),
    ),
    Expanded(child: ListView.separated(
      itemCount: people.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 82, color: Color(0xFF22242A)),
      itemBuilder: (context, i) {
        final p = people[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
          leading: Avatar(p[3]),
          title: Text(p[0], style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text(p[1], style: const TextStyle(color: muted, fontSize: 13))),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(p[2], style: const TextStyle(color: muted, fontSize: 11)),
            const SizedBox(height: 8), const Icon(Icons.camera_alt_outlined, size: 20, color: yellow),
          ]),
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سيتم ربط المحادثات الحقيقية في المرحلة القادمة'))),
        );
      },
    )),
  ]);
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
