import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const totalPages = 611; // আপনার পৃষ্ঠার সংখ্যা অনুযায়ী বদলান
const pageRatio = 1080 / 1760; // পৃষ্ঠার ছবির প্রস্থ / উচ্চতা

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final prefs = await SharedPreferences.getInstance();
  runApp(MaterialApp(debugShowCheckedModeBanner: false, home: Reader(prefs)));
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
  late int page = (widget.prefs.getInt('page') ?? 1).clamp(1, totalPages);
  int? base; // উল্টানোর সময় শুরুর পৃষ্ঠা
  bool land = false;

  @override
  void dispose() {
    turn.dispose();
    super.dispose();
  }

  Future<void> go(int dir) async {
    if (turn.isAnimating) return;
    final step = land ? 2 : 1;
    // দুই পৃষ্ঠার ভিউতে ডান পাশে সবসময় বিজোড় পৃষ্ঠা
    final current = land && page.isEven ? page - 1 : page;
    final target = current + dir * step;
    if (target < 1 || target > totalPages) return;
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
      child: Image.asset('assets/pages/$name.webp',
          fit: BoxFit.fill,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => Center(
              child: Text('পৃষ্ঠা $n', style: const TextStyle(fontSize: 28)))),
    );
  }

  // মাঝের বাঁধাইয়ের ছায়া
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
    // বাম পাশ = p+1, ডান পাশ = p
    Widget left = shaded(base == null ? p + 1 : p + 3, spineRight: true);
    Widget right = shaded(p, spineRight: false);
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
    final l = half(left, leftLeaf), r = half(right, rightLeaf);
    return Row(textDirection: TextDirection.ltr, children: [l, r]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(builder: (context, box) {
        land = box.maxWidth > box.maxHeight;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          // ফাঁকা জায়গার বাম অর্ধেক = পরের পৃষ্ঠা, ডান অর্ধেক = আগের পৃষ্ঠা
          onTapUp: (d) => go(d.localPosition.dx < box.maxWidth / 2 ? 1 : -1),
          // আরবি বইয়ের মতো: ডানে সোয়াইপ করলে পরের পৃষ্ঠা
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 100) go(v > 0 ? 1 : -1);
          },
          child: Center(
            child: AspectRatio(
              aspectRatio: land ? pageRatio * 2 : pageRatio,
              child: GestureDetector(
                onTap: () {}, // পৃষ্ঠায় স্পর্শ করলে উল্টাবে না
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)]),
                  child: AnimatedBuilder(
                      animation: turn,
                      builder: (_, __) => land ? spread() : single()),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
