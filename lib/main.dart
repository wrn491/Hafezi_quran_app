import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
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
  int? to; // যে পৃষ্ঠায় উল্টানো হচ্ছে
  int dir = 1; // 1 = সামনে, -1 = পেছনে
  bool dragging = false;
  bool settling = false;
  double startX = 0;
  bool land = false;
  bool bars = false;
  bool zoomed = false;
  int fingers = 1;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable(); // পড়ার সময় স্ক্রিন বন্ধ হবে না
  }

  @override
  void dispose() {
    WakelockPlus.disable();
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
    if (to != null) return;
    resetZoom();
    setState(() => page = n);
    widget.prefs.setInt('page', n);
  }

  // আড়াআড়ি জোড়া: 0 = কভার (১) একা, তারপর (২,৩), (৪,৫) ... শেষে ৬১২ একা
  int? rightOf(int k) => k == 0 ? null : 2 * k;
  int? leftOf(int k) => 2 * k + 1 > totalPages ? null : 2 * k + 1;

  bool begin(int d) {
    if (to != null) return false;
    int target;
    if (land) {
      final k = page ~/ 2 + d;
      if (k < 0 || k > totalPages ~/ 2) return false;
      target = rightOf(k) ?? 1;
    } else {
      target = page + d;
      if (target < 1 || target > totalPages) return false;
    }
    resetZoom();
    turn.value = 0;
    setState(() {
      dir = d;
      to = target;
    });
    return true;
  }

  // done = true হলে পাতা উল্টে যাবে, না হলে আগের জায়গায় ফিরবে
  Future<void> settle(bool done) async {
    final target = to;
    if (target == null || settling) return;
    settling = true;
    await turn.animateTo(done ? 1 : 0, curve: Curves.easeOut);
    if (!mounted) return;
    setState(() {
      if (done) page = target;
      to = null;
      settling = false;
    });
    if (done) widget.prefs.setInt('page', target);
  }

  void go(int d) {
    if (begin(d)) settle(true);
  }

  void dragUpdate(ScaleUpdateDetails d, double width) {
    fingers = max(fingers, d.pointerCount);
    if (fingers > 1 || zoom.value.getMaxScaleOnAxis() > 1.05) {
      if (dragging) {
        dragging = false;
        settle(false);
      }
      return;
    }
    final dx = d.focalPoint.dx - startX;
    if (!dragging && dx.abs() > 8) dragging = begin(dx > 0 ? 1 : -1);
    if (dragging) turn.value = (dx * dir / (width * 0.7)).clamp(0.0, 1.0);
  }

  void dragEnd(ScaleEndDetails d) {
    final z = zoom.value.getMaxScaleOnAxis() > 1.05;
    setState(() => zoomed = z);
    final v = d.velocity.pixelsPerSecond.dx;
    if (dragging) {
      dragging = false;
      final speed = v * dir;
      settle(speed > 200 || (turn.value > 0.4 && speed > -200));
    } else if (fingers == 1 && !z && v.abs() > 200) {
      go(v > 0 ? 1 : -1);
    }
  }

  // শুধু কোরআনের পৃষ্ঠার ডার্ক মোড, অ্যাপের থিম থেকে আলাদা
  void toggleDark() {
    setState(() => dark = !dark);
    widget.prefs.setBool('dark', dark);
  }

  void toggleMark(int n) {
    setState(() {
      if (!marks.remove('$n')) marks.add('$n');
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
      ColoredBox(color: Color.fromRGBO(0, 0, 0, shade)),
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
    final next = to;
    if (next == null) return shaded(page, spineRight: true);
    final t = turn.value;
    final front = dir > 0 ? page : next; // যে পাতাটি নড়ছে
    final lift = dir > 0 ? t : 1 - t;
    return Stack(fit: StackFit.expand, children: [
      shaded(dir > 0 ? next : page,
          spineRight: true, shade: (1 - lift) * 0.25),
      if (lift < 1)
        leaf(shaded(front, spineRight: true, shade: lift * 0.35),
            -lift * pi / 2, Alignment.centerRight),
    ]);
  }

  Widget spread() {
    return LayoutBuilder(builder: (context, box) {
      final half = box.maxWidth / 2;
      final a = page ~/ 2;
      final next = to;
      final b = next == null ? a : next ~/ 2;
      final t = next == null ? 0.0 : turn.value;
      final forward = dir > 0;

      // একটি মাত্র পৃষ্ঠা থাকলে (বন্ধ কোরআন) সেটি মাঝখানে আসে
      double offset(int k) => rightOf(k) == null
          ? half / 2
          : leftOf(k) == null
              ? -half / 2
              : 0;

      Widget place(int? n, bool onLeft, [Widget? child]) => Positioned(
          left: onLeft ? 0 : half,
          top: 0,
          bottom: 0,
          width: half,
          child: n == null
              ? const SizedBox()
              : child ?? shaded(n, spineRight: onLeft));

      Widget? moving;
      if (next != null) {
        final first = t < 0.5; // অর্ধেক পর্যন্ত সামনের পিঠ, তারপর পেছনের
        final onLeft = first == forward;
        final k = first ? a : b;
        final n = onLeft ? leftOf(k) : rightOf(k);
        final angle = (first ? t : 1 - t) * pi;
        if (n != null) {
          moving = place(
              n,
              onLeft,
              leaf(
                  shaded(n, spineRight: onLeft, shade: sin(t * pi) * 0.3),
                  onLeft ? -angle : angle,
                  onLeft ? Alignment.centerRight : Alignment.centerLeft));
        }
      }

      final underLeft = leftOf(forward ? b : a);
      final underRight = rightOf(forward ? a : b);
      return Transform.translate(
        offset: Offset(offset(a) + (offset(b) - offset(a)) * t, 0),
        child: Stack(clipBehavior: Clip.none, children: [
          place(underRight, false),
          place(underLeft, true),
          if (moving != null) moving,
        ]),
      );
    });
  }

  Widget markButton(int n) => TextButton.icon(
      onPressed: () => toggleMark(n),
      icon: Icon(
          marks.contains('$n')
              ? Icons.bookmark_added
              : Icons.bookmark_add_outlined,
          color: Colors.white),
      label: Text('$n', style: const TextStyle(color: Colors.white)));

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
          final k = page ~/ 2;
          final shown = land
              ? [rightOf(k), leftOf(k)].whereType<int>().toList()
              : [page];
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
                onInteractionStart: (d) {
                  fingers = d.pointerCount;
                  startX = d.focalPoint.dx;
                },
                onInteractionUpdate: (d) => dragUpdate(d, box.maxWidth),
                onInteractionEnd: dragEnd,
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
                    button(dark ? Icons.light_mode : Icons.dark_mode,
                        toggleDark),
                    // আড়াআড়িতে দুই পৃষ্ঠার জন্য দুটি বুকমার্ক বাটন
                    for (final n in shown.reversed) markButton(n),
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
                        Chip(label: Text(shown.join('-'))),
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
