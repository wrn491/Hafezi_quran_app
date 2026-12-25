import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home.dart';

int totalPages = 611;
final juzStart = <int, int>{}; // পারা -> শুরুর পৃষ্ঠা
const pageRatio = 1080 / 1760;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  try {
    final text = await rootBundle.loadString('assets/pages/juz.txt');
    for (final line in text.trim().split('\n')) {
      final a = line.trim().split(' ').map(int.parse).toList();
      if (a[0] == 0) {
        totalPages = a[1];
      } else {
        juzStart[a[0]] = a[1];
      }
    }
  } catch (_) {}
  final prefs = await SharedPreferences.getInstance();
  runApp(MaterialApp(debugShowCheckedModeBanner: false, home: Home(prefs)));
}

String label(int n) {
  if (n < 3 || n > 611) return '$n';
  var juz = n < 23 ? 1 : (n + 17) ~/ 20;
  if (juz > 30 || (juz == 30 && n < 587)) juz = n < 587 ? 29 : 30;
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
  int? base;
  bool land = false;
  int fingers = 1;

  bool get zoomed => zoom.value.getMaxScaleOnAxis() > 1.05;

  @override
  void dispose() {
    turn.dispose();
    zoom.dispose();
    super.dispose();
  }

  Future<void> go(int dir) async {
    if (turn.isAnimating) return;
    final current = land && page.isEven ? page - 1 : page;
    final target = current + dir * (land ? 2 : 1);
    if (target < 1 || target > totalPages) return;
    zoom.value = Matrix4.identity();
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

  Widget sheet(int n) {
    if (n > totalPages) return const ColoredBox(color: Colors.white);
    final name = n.toString().padLeft(3, '0');
    return ColoredBox(
      color: Colors.white,
      child: LayoutBuilder(
        builder: (_, box) => Stack(fit: StackFit.expand, children: [
          Image.asset('assets/pages/$name.webp',
              fit: BoxFit.fill,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => Center(
                  child: Text(n == 1 ? 'القرآن الكريم' : 'পৃষ্ঠা $n',
                      style: TextStyle(fontSize: box.maxWidth * 0.1)))),
          if (n > 1)
            Align(
              alignment: const Alignment(0, -0.975),
              child: Text(label(n),
                  style: TextStyle(
                      fontSize: box.maxWidth * 0.032,
                      fontWeight: FontWeight.bold,
                      color: Colors.black)),
            ),
        ]),
      ),
    );
  }

  Widget shaded(int n, {required bool spineRight, double dark = 0}) {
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
      ColoredBox(color: Colors.black.withOpacity(dark)),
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
        leaf(shaded(p, spineRight: true, dark: t * 0.3), -t * pi / 2,
            Alignment.centerRight),
    ]);
  }

  Widget spread() {
    final p = base ?? (page.isEven ? page - 1 : page);
    final t = base == null ? 0.0 : Curves.easeInOut.transform(turn.value);
    final shade = sin(t * pi) * 0.25;
    Widget? leftLeaf, rightLeaf;
    if (base != null && t < 0.5) {
      leftLeaf = leaf(shaded(p + 1, spineRight: true, dark: shade), -t * pi,
          Alignment.centerRight);
    } else if (base != null) {
      rightLeaf = leaf(shaded(p + 2, spineRight: false, dark: shade),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(builder: (context, box) {
        land = box.maxWidth > box.maxHeight;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => go(d.localPosition.dx < box.maxWidth / 2 ? 1 : -1),
          child: InteractiveViewer(
            transformationController: zoom,
            minScale: 1,
            maxScale: 4,
            onInteractionStart: (d) => fingers = d.pointerCount,
            onInteractionUpdate: (d) => fingers = max(fingers, d.pointerCount),
            onInteractionEnd: (d) {
              final v = d.velocity.pixelsPerSecond.dx;
              if (fingers == 1 && !zoomed && v.abs() > 300) go(v > 0 ? 1 : -1);
            },
            child: SizedBox(
              width: box.maxWidth,
              height: box.maxHeight,
              child: Center(
                child: AspectRatio(
                  aspectRatio: land ? pageRatio * 2 : pageRatio,
                  child: GestureDetector(
                    onTap: () {},
                    onDoubleTap: () => zoom.value = Matrix4.identity(),
                    child: AnimatedBuilder(
                        animation: turn,
                        builder: (_, __) => land ? spread() : single()),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
