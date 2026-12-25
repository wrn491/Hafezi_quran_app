import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home.dart';

int totalPages = 612;
const pageRatio = 1859 / 2999;
const green = Color(0xFF2E7D32);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final prefs = await SharedPreferences.getInstance();
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: green),
      home: Home(prefs)));
}

String label(int n) {
  if (n < 3 || n > 611) return '$n';
  final juz = n < 23 ? 1 : n >= 587 ? 30 : min((n + 17) ~/ 20, 29);
  final start = juz == 1 ? 3 : juz == 30 ? 587 : 20 * juz - 17;
  return '$n ($juz:${n - start + 1})';
}

class Reader extends StatefulWidget {
  const Reader(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> with SingleTickerProviderStateMixin {
  late final turn = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600));
  final zoom = TransformationController();
  late int page = (widget.prefs.getInt('page') ?? 1).clamp(1, totalPages);
  late bool dark = widget.prefs.getBool('dark') ?? false;
  late List<String> marks = widget.prefs.getStringList('marks') ?? [];
  int? base;
  bool land = false;
  bool bars = false;
  bool zoomed = false;
  int fingers = 1;

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    turn.dispose();
    zoom.dispose();
    super.dispose();
  }

  void toggleBars() {
    setState(() => bars = !bars);
    SystemChrome.setEnabledSystemUIMode(
        bars ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  void resetZoom() {
    zoom.value = Matrix4.identity();
    setState(() => zoomed = false);
  }

  void jump(int n) {
    if (turn.isAnimating) return;
    resetZoom();
    setState(() => page = n);
    widget.prefs.setInt('page', n);
  }

  Future<void> go(int dir) async {
    if (turn.isAnimating) return;
    final current = land && page.isEven ? page - 1 : page;
    final target = current + dir * (land ? 2 : 1);
    if (target < 1 || target > totalPages) return;
    resetZoom();
    setState(() {
      base = dir > 0 ? current : target;
      turn.value = dir > 0 ? 0 : 1;
    });
    await (dir > 0 ? turn.forward() : turn.reverse());
    if (!mounted) return;
    setState(() {
      page = target;
      base = null;
    });
    widget.prefs.setInt('page', page);
  }

  void toggleMark() {
    setState(() {
      if (!marks.remove('$page')) marks.add('$page');
    });
    widget.prefs.setStringList('marks', marks);
  }

  Widget sheet(int n) {
    if (n > totalPages) return const ColoredBox(color: Colors.white);
    final name = n.toString().padLeft(3, '0');
    return ColoredBox(
      color: Colors.white,
      child: Image.asset('assets/pages/$name.webp',
          fit: BoxFit.fill,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => Center(child: Text('$n'))),
    );
  }

  Widget shaded(int n, {required bool spineRight, double shade = 0}) {
    return Stack(fit: StackFit.expand, children: [
      sheet(n),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: spineRight ? Alignment.centerRight : Alignment.centerLeft,
            end: spineRight ? Alignment.centerLeft : Alignment.centerRight,
            colors: const [Color(0x33000000), Color(0x00000000)],
            stops: const [0, 0.12],
          ),
        ),
      ),
      ColoredBox(color: Colors.black.withOpacity(shade)),
    ]);
  }

  Widget leaf(Widget child, double angle, Alignment hinge) => Transform(
        alignment: hinge,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0006)
          ..rotateY(angle),
        child: child,
      );

  Widget single() {
    final p = base;
    if (p == null) return shaded(page, spineRight: true);
    final t = Curves.easeInOut.transform(turn.value);
    return Stack(fit: StackFit.expand, children: [
      shaded(p + 1, spineRight: true),
      if (t < 1)
        leaf(shaded(p, spineRight: true, shade: t * 0.3), -t * pi / 2,
            Alignment.centerRight),
    ]);
  }

  Widget spread() {
    final p = base ?? (page.isEven ? page - 1 : page);
    final t = base == null ? 0.0 : Curves.easeInOut.transform(turn.value);
    final s = sin(t * pi) * 0.25;
    Widget? leftLeaf, rightLeaf;
    if (base != null && t < 0.5) {
      leftLeaf = leaf(shaded(p + 1, spineRight: true, shade: s), -t * pi,
          Alignment.centerRight);
    } else if (base != null) {
      rightLeaf = leaf(shaded(p + 2, spineRight: false, shade: s),
          (1 - t) * pi, Alignment.centerLeft);
    }
    Widget half(Widget under, Widget? top) => Expanded(
        child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [under, if (top != null) top]));
    return Row(textDirection: TextDirection.ltr, children: [
      half(shaded(base == null ? p + 1 : p + 3, spineRight: true), leftLeaf),
      half(shaded(p, spineRight: false), rightLeaf),
    ]);
  }

  Widget button(IconData icon, VoidCallback tap) => IconButton(
      onPressed: tap, icon: Icon(icon, color: Colors.white, size: 30));

  @override
  Widget build(BuildContext context) {
    const barColor = Color(0xEE1B3A20);
    final pad = MediaQuery.of(context).viewPadding;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: dark ? Colors.black : Colors.white,
        body: LayoutBuilder(builder: (context, box) {
          land = box.maxWidth > box.maxHeight;
          final book = Center(
            child: AspectRatio(
              aspectRatio: land ? pageRatio * 2 : pageRatio,
              child: AnimatedBuilder(
                  animation: turn,
                  builder: (_, __) => land ? spread() : single()),
            ),
          );
          return Stack(children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: toggleBars,
              onDoubleTap: zoomed ? resetZoom : null,
              child: InteractiveViewer(
                transformationController: zoom,
                minScale: 1,
                maxScale: 4,
                onInteractionStart: (d) => fingers = d.pointerCount,
                onInteractionUpdate: (d) =>
                    fingers = max(fingers, d.pointerCount),
                onInteractionEnd: (d) {
                  final z = zoom.value.getMaxScaleOnAxis() > 1.05;
                  setState(() => zoomed = z);
                  final v = d.velocity.pixelsPerSecond.dx;
                  if (fingers == 1 && !z && v.abs() > 200) go(v > 0 ? 1 : -1);
                },
                child: SizedBox(
                  width: box.maxWidth,
                  height: box.maxHeight,
                  child: dark
                      ? ColorFiltered(
                          colorFilter: const ColorFilter.matrix(<double>[
                            -1, 0, 0, 0, 255,
                            0, -1, 0, 0, 255,
                            0, 0, -1, 0, 255,
                            0, 0, 0, 1, 0,
                          ]),
                          child: book)
                      : book,
                ),
              ),
            ),
            if (bars)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  color: barColor,
                  padding: EdgeInsets.only(top: pad.top),
                  child: Row(children: [
                    button(Icons.arrow_back, () => Navigator.pop(context)),
                    const Expanded(
                        child: Text('Hafezi Quran',
                            style: TextStyle(
                                color: Colors.white, fontSize: 20))),
                    button(dark ? Icons.light_mode : Icons.dark_mode, () {
                      setState(() => dark = !dark);
                      widget.prefs.setBool('dark', dark);
                    }),
                    button(
                        marks.contains('$page')
                            ? Icons.bookmark_added
                            : Icons.bookmark_add_outlined,
                        toggleMark),
                  ]),
                ),
              ),
            if (bars)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  color: barColor,
                  padding: EdgeInsets.only(bottom: pad.bottom),
                  child: Row(
                      textDirection: TextDirection.ltr,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        button(Icons.keyboard_double_arrow_left,
                            () => jump(totalPages)),
                        button(Icons.chevron_left, () => go(1)),
                        Chip(label: Text('$page')),
                        button(Icons.chevron_right, () => go(-1)),
                        button(Icons.keyboard_double_arrow_right,
                            () => jump(1)),
                      ]),
                ),
              ),
          ]);
        }),
      ),
    );
  }
}

class Saved extends StatefulWidget {
  const Saved(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<Saved> createState() => _SavedState();
}

class _SavedState extends State<Saved> {
  @override
  Widget build(BuildContext context) {
    ModalRoute.of(context);
    final marks = widget.prefs.getStringList('marks') ?? [];
    marks.sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    if (marks.isEmpty) return const Center(child: Text('কোনো বুকমার্ক নেই'));
    return ListView(children: [
      for (final m in marks)
        ListTile(
          leading: const Icon(Icons.bookmark, color: green),
          title: Text('পৃষ্ঠা ${label(int.parse(m))}'),
          trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                marks.remove(m);
                await widget.prefs.setStringList('marks', marks);
                if (mounted) setState(() {});
              }),
          onTap: () async {
            await widget.prefs.setInt('page', int.parse(m));
            if (!context.mounted) return;
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => Reader(widget.prefs)));
            if (mounted) setState(() {});
          },
        ),
    ]);
  }
}
