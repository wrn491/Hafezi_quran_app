import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart';

// নাম|শুরুর সূরা-আয়াত|শেষ সূরা-আয়াত
const juzData = '''
آلم|الفاتحة (1:1)|البقرة (2:141)
سَيَقُولُ|البقرة (2:142)|البقرة (2:252)
تِلْكَ الرُّسُلُ|البقرة (2:253)|آل عمران (3:92)
لَنْ تَنَالُوا|آل عمران (3:93)|النساء (4:23)
وَالْمُحْصَنَاتُ|النساء (4:24)|النساء (4:147)
لَا يُحِبُّ اللَّهُ|النساء (4:148)|المائدة (5:81)
وَإِذَا سَمِعُوا|المائدة (5:82)|الأنعام (6:110)
وَلَوْ أَنَّنَا|الأنعام (6:111)|الأعراف (7:87)
قَالَ الْمَلَأُ|الأعراف (7:88)|الأنفال (8:40)
وَاعْلَمُوا|الأنفال (8:41)|التوبة (9:92)
يَعْتَذِرُونَ|التوبة (9:93)|هود (11:5)
وَمَا مِنْ دَابَّةٍ|هود (11:6)|يوسف (12:52)
وَمَا أُبَرِّئُ|يوسف (12:53)|ابراهيم (14:52)
رُبَمَا|الحجر (15:1)|النحل (16:128)
سُبْحَانَ الَّذِي|الإسراء (17:1)|الكهف (18:74)
قَالَ أَلَمْ|الكهف (18:75)|طه (20:135)
اقْتَرَبَ لِلنَّاسِ|الأنبياء (21:1)|الحج (22:78)
قَدْ أَفْلَحَ|المؤمنون (23:1)|الفرقان (25:20)
وَقَالَ الَّذِينَ|الفرقان (25:21)|النمل (27:55)
أَمَّنْ خَلَقَ|النمل (27:56)|العنكبوت (29:45)
اتْلُ مَا أُوحِيَ|العنكبوت (29:46)|الأحزاب (33:30)
وَمَنْ يَقْنُتْ|الأحزاب (33:31)|يس (36:27)
وَمَا لِيَ|يس (36:28)|الزمر (39:31)
فَمَنْ أَظْلَمُ|الزمر (39:32)|فصلت (41:46)
إِلَيْهِ يُرَدُّ|فصلت (41:47)|الجاثية (45:37)
حم|الأحقاف (46:1)|الذاريات (51:30)
قَالَ فَمَا خَطْبُكُمْ|الذاريات (51:31)|الحديد (57:29)
قَدْ سَمِعَ اللَّهُ|المجادلة (58:1)|التحريم (66:12)
تَبَارَكَ الَّذِي|الملك (67:1)|المرسلات (77:50)
عَمَّ|النبإ (78:1)|الناس (114:6)''';

// পৃষ্ঠা,নাম,m=মক্কী d=মাদানী,আয়াত
const suraData =
    '2,الفاتحة,m,7;3,البقرة,d,286;51,آل عمران,d,200;78,النساء,d,176;107,المائدة,d,120;129,الأنعام,m,165;152,الأعراف,m,206;178,الأنفال,d,75;188,التوبة,d,129;209,يونس,m,109;222,هود,m,123;236,يوسف,m,111;250,الرعد,d,43;256,ابراهيم,m,52;262,الحجر,m,99;268,النحل,m,128;283,الإسراء,m,111;294,الكهف,m,110;306,مريم,m,98;313,طه,m,135;'
    '323,الأنبياء,m,112;332,الحج,d,78;343,المؤمنون,m,118;351,النور,d,64;360,الفرقان,m,77;367,الشعراء,m,227;377,النمل,m,93;386,القصص,m,88;397,العنكبوت,m,69;405,الروم,m,60;412,لقمان,m,34;416,السجدة,m,30;419,الأحزاب,d,73;429,سبإ,m,54;435,فاطر,m,45;441,يس,m,83;446,الصافات,m,182;453,ص,m,88;459,الزمر,m,75;468,غافر,m,85;'
    '478,فصلت,m,54;484,الشورى,m,53;490,الزخرف,m,89;496,الدخان,m,59;499,الجاثية,m,37;503,الأحقاف,m,35;507,محمد,d,38;512,الفتح,d,29;516,الحجرات,d,18;519,ق,m,45;521,الذاريات,m,60;524,الطور,m,49;527,النجم,m,62;529,القمر,m,55;532,الرحمن,d,78;535,الواقعة,m,96;538,الحديد,d,29;543,المجادلة,d,22;546,الحشر,d,24;550,الممتحنة,d,13;'
    '552,الصف,d,14;554,الجمعة,d,11;555,المنافقون,d,11;557,التغابن,d,18;559,الطلاق,d,12;561,التحريم,d,12;563,الملك,m,30;565,القلم,m,52;568,الحاقة,m,52;570,المعارج,m,44;572,نوح,m,28;574,الجن,m,28;577,المزمل,m,20;579,المدثر,m,56;581,القيامة,m,40;583,الإنسان,d,31;585,المرسلات,m,50;587,النبإ,m,40;588,النازعات,m,46;590,عبس,m,42;'
    '591,التكوير,m,29;592,الانفطار,m,19;593,المطففين,m,36;594,الانشقاق,m,25;595,البروج,m,22;596,الطارق,m,17;597,الأعلى,m,19;598,الغاشية,m,26;599,الفجر,m,30;600,البلد,m,20;601,الشمس,m,15;602,الليل,m,21;603,الضحى,m,11;603,الشرح,m,8;604,التين,m,8;604,العلق,m,19;605,القدر,m,5;605,البينة,d,8;606,الزلزلة,d,8;606,العاديات,m,11;'
    '607,القارعة,m,11;607,التكاثر,m,8;607,العصر,m,3;608,الهمزة,m,9;608,الفيل,m,5;608,قريش,m,4;609,الماعون,m,7;609,الكوثر,m,3;609,الكافرون,m,6;610,النصر,d,3;610,المسد,m,5;610,الإخلاص,m,4;611,الفلق,m,5;611,الناس,m,6';

int juzPage(int j) => j == 1 ? 3 : j == 30 ? 587 : 20 * j - 17;

int? number(String s) => int.tryParse(s.trim().replaceAllMapped(
    RegExp('[০-৯]'), (m) => '${m[0]!.codeUnitAt(0) - 0x09E6}'));

class Home extends StatefulWidget {
  const Home(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final juz = TextEditingController();
  final page = TextEditingController();
  late int mode = widget.prefs.getInt('theme') ?? 0;
  late bool en = widget.prefs.getBool('english') ?? false;

  String t(String bn, String english) => en ? english : bn;

  ThemeData get theme => ThemeData(
      colorSchemeSeed: green,
      brightness: mode == 0 ? Brightness.light : Brightness.dark,
      scaffoldBackgroundColor: const [
        Color(0xFFF7F5EE),
        Color(0xFF151A16),
        Colors.black
      ][mode]);

  Color get cardColor =>
      const [Colors.white, Color(0xFF222923), Color(0xFF0B0B0B)][mode];

  Color get accent => mode == 0 ? green : const Color(0xFF81C784);

  Future<void> open([int? target]) async {
    FocusScope.of(context).unfocus();
    if (target != null) await widget.prefs.setInt('page', target);
    if (!mounted) return;
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => Reader(widget.prefs)));
    // রিডারে থিম বা বুকমার্ক বদলালে হোমে সাথে সাথে দেখায়
    if (mounted) setState(() => mode = widget.prefs.getInt('theme') ?? 0);
  }

  void jump() {
    final j = number(juz.text);
    final p = page.text.trim().isEmpty ? 1 : number(page.text);
    final max = j == 29 ? 24 : j == 30 ? 25 : 20;
    if (j == null || j < 1 || j > 30 || p == null || p < 1 || p > max) {
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('পারা বা পৃষ্ঠা নাম্বার ঠিক নেই',
              'Invalid juz or page number'))));
      return;
    }
    open(juzPage(j) + p - 1);
  }

  Future<void> about() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (c) => Theme(
        data: theme,
        child: AlertDialog(
          title: const Text('Hafezi Quran'),
          content: Text(
              '${t('ভার্সন', 'Version')}: ${info.version} (${info.buildNumber})\n\n'
              '${t('এটি একটি ওপেন সোর্স অ্যাপ। ভালো লাগলে GitHub-এ একটি স্টার ⭐ দিয়ে উৎসাহ দিন।', 'This is an open source app. If you like it, please give it a star ⭐ on GitHub.')}'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(t('বন্ধ করুন', 'Close'))),
            FilledButton(
                onPressed: () => launchUrl(
                    Uri.parse('https://github.com/wrn491/Hafezi_quran_app'),
                    mode: LaunchMode.externalApplication),
                child: const Text('GitHub')),
          ],
        ),
      ),
    );
  }

  void settings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(builder: (_, refresh) {
        void change(VoidCallback f) {
          setState(f);
          refresh(() {});
          widget.prefs.setInt('theme', mode);
          if (mode > 0) widget.prefs.setInt('darkTheme', mode);
          widget.prefs.setBool('english', en);
        }

        return Theme(
          data: theme,
          child: Material(
            color: cardColor,
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(t('অ্যাপের থিম', 'App theme')),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(value: 0, label: Text(t('লাইট', 'Light'))),
                      ButtonSegment(value: 1, label: Text(t('ডার্ক', 'Dark'))),
                      const ButtonSegment(value: 2, label: Text('AMOLED')),
                    ],
                    selected: {mode},
                    onSelectionChanged: (s) => change(() => mode = s.first),
                  ),
                  const SizedBox(height: 20),
                  Text(t('ভাষা', 'Language')),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('বাংলা')),
                      ButtonSegment(value: true, label: Text('English')),
                    ],
                    selected: {en},
                    onSelectionChanged: (s) => change(() => en = s.first),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(t('অ্যাপ সম্পর্কে', 'About')),
                    onTap: about,
                  ),
                ]),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget input(TextEditingController c, String hint) => Expanded(
        child: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => jump(),
          decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              hintText: hint,
              filled: true,
              fillColor: cardColor,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
        ),
      );

  Widget card(String title, String sub, VoidCallback tap, [int? no]) => Card(
        color: cardColor,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        child: ListTile(
          onTap: tap,
          leading: no == null ? null : CircleAvatar(child: Text('$no')),
          title: Text(title,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 27,
                  fontWeight: FontWeight.bold)),
          subtitle: Text(sub,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'Amiri', fontSize: 15)),
        ),
      );

  // উপরের স্থির অংশ
  Widget header() => Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // সেটিংস বোতাম আয়াতের পাশেই, আলাদা সারি লাগে না
          Row(children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('لَّا يَمَسُّهُ إِلَّا الْمُطَهَّرُونَ',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: accent)),
              ),
            ),
            IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: settings,
                icon: Icon(Icons.settings, color: accent)),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            input(juz, t('পারা নাম্বার', 'Juz')),
            const SizedBox(width: 10),
            input(page, t('পৃষ্ঠা নাম্বার', 'Page')),
          ]),
          const SizedBox(height: 6),
          // খোঁজার বোতাম: ঘরগুলোর ঠিক নিচে, ভরাট রঙে
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: jump,
                icon: const Icon(Icons.search),
                label: Text(t('পৃষ্ঠায় যান', 'Go to page'))),
          ),
          // শেষ পড়া: আলাদা ধরনের বোতাম, কোন পৃষ্ঠা তা লেখা থাকে
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () => open(),
                icon: const Icon(Icons.history),
                label: Text(
                    '${t('শেষ পড়া চালিয়ে যান', 'Continue last read')}  •  ${label(widget.prefs.getInt('page') ?? 1)}')),
          ),
          TabBar(labelColor: accent, tabs: [
            Tab(height: 38, text: t('পারা', 'Juz')),
            Tab(height: 38, text: t('সূরা', 'Surah')),
            Tab(height: 38, text: t('সেভ', 'Saved')),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final juzList = juzData.trim().split('\n');
    final suras = suraData.split(';');
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    final lists = TabBarView(children: [
      ListView.builder(
          itemCount: juzList.length,
          itemBuilder: (_, i) {
            final a = juzList[i].split('|');
            return card(a[0], '${a[1]} - ${a[2]}',
                () => open(i == 0 ? 2 : juzPage(i + 1)), i + 1);
          }),
      ListView.builder(
          itemCount: suras.length,
          itemBuilder: (_, i) {
            final a = suras[i].split(',');
            final type = a[2] == 'm' ? 'مكية' : 'مدنية';
            return card(a[1], '$type : ${a[3]} آيات',
                () => open(int.parse(a[0])));
          }),
      SavedList(widget.prefs, en, open),
    ]);
    return Theme(
      data: theme,
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          resizeToAvoidBottomInset: !portrait,
          body: SafeArea(
            // খাড়া অবস্থায় মাথার অংশ স্থির; আড়াআড়িতে জায়গা কম, তাই স্ক্রল হয়
            child: portrait
                ? Column(children: [
                    // ছায়াসহ স্থির অংশ, তালিকা এর নিচ দিয়ে যায়
                    Material(
                        color: theme.scaffoldBackgroundColor,
                        elevation: 3,
                        child: header()),
                    Expanded(child: lists),
                  ])
                : NestedScrollView(
                    headerSliverBuilder: (_, __) =>
                        [SliverToBoxAdapter(child: header())],
                    body: lists),
          ),
        ),
      ),
    );
  }
}

class SavedList extends StatefulWidget {
  const SavedList(this.prefs, this.en, this.onOpen, {super.key});
  final SharedPreferences prefs;
  final bool en;
  final void Function(int page) onOpen;
  @override
  State<SavedList> createState() => _SavedListState();
}

class _SavedListState extends State<SavedList> {
  @override
  Widget build(BuildContext context) {
    final marks = [...?widget.prefs.getStringList('marks')];
    marks.sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    if (marks.isEmpty) {
      return Center(
          child: Text(widget.en ? 'No bookmarks' : 'কোনো বুকমার্ক নেই'));
    }
    return ListView(children: [
      for (final m in marks)
        ListTile(
          leading: const Icon(Icons.bookmark, color: green),
          title:
              Text('${widget.en ? 'Page' : 'পৃষ্ঠা'} ${label(int.parse(m))}'),
          trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                marks.remove(m);
                await widget.prefs.setStringList('marks', marks);
                if (mounted) setState(() {});
              }),
          onTap: () => widget.onOpen(int.parse(m)),
        ),
    ]);
  }
}
