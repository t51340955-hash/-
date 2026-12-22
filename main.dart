import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:adhan_dart/adhan_dart.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AdhkarApp());
}

class AdhkarApp extends StatefulWidget {
  const AdhkarApp({super.key});
  @override
  State<AdhkarApp> createState() => _AdhkarAppState();
}

class _AdhkarAppState extends State<AdhkarApp> {
  bool dark = true;
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'أذكار الصباح والمساء',
        theme: ThemeData(
          useMaterial3: true,
          brightness: dark ? Brightness.dark : Brightness.light,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFD5B56D),
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
          scaffoldBackgroundColor:
              dark ? const Color(0xFF101B32) : const Color(0xFFF7F5EF),
        ),
        home: HomePage(
          dark: dark,
          onTheme: () => setState(() => dark = !dark),
        ),
      );
}

class Dhikr {
  final String id;
  final String text;
  final int repetitions;
  final String source;
  const Dhikr(this.id, this.text, this.repetitions, this.source);
}

// Qur'anic surahs: Al-Ikhlas, Al-Falaq and An-Nas.
// Additional adhkar are intentionally held back until their full wording,
// repetition counts and hadith grading are checked against a chosen edition.
const morning = <Dhikr>[
  Dhikr('ikhlas', 'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ', 3, 'سورة الإخلاص، القرآن الكريم'),
  Dhikr('falaq', 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ', 3, 'سورة الفلق، القرآن الكريم'),
  Dhikr('nas', 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ', 3, 'سورة الناس، القرآن الكريم'),
];
const evening = morning;

class HomePage extends StatefulWidget {
  final bool dark;
  final VoidCallback onTheme;
  const HomePage({super.key, required this.dark, required this.onTheme});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('أذكار الصباح والمساء',
              style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'تغيير المظهر',
              onPressed: widget.onTheme,
              icon: Icon(widget.dark ? Icons.light_mode : Icons.dark_mode),
            )
          ],
        ),
        body: SafeArea(
          child: IndexedStack(index: index, children: const [
            DhikrPage(title: 'أذكار الصباح', subtitle: 'ابدأ يومك بذكر الله', items: morning, keyPrefix: 'morning'),
            DhikrPage(title: 'أذكار المساء', subtitle: 'اختم يومك بذكر الله', items: evening, keyPrefix: 'evening'),
            PrayerPage(),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) => setState(() => index = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), label: 'الصباح'),
            NavigationDestination(icon: Icon(Icons.nightlight_outlined), label: 'المساء'),
            NavigationDestination(icon: Icon(Icons.mosque_outlined), label: 'الصلاة'),
          ],
        ),
      );
}

class DhikrPage extends StatefulWidget {
  final String title, subtitle, keyPrefix;
  final List<Dhikr> items;
  const DhikrPage({super.key, required this.title, required this.subtitle, required this.items, required this.keyPrefix});
  @override
  State<DhikrPage> createState() => _DhikrPageState();
}

class _DhikrPageState extends State<DhikrPage> {
  final Map<String, int> remaining = {};
  bool loaded = false;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final d in widget.items) {
      remaining[d.id] = prefs.getInt('${widget.keyPrefix}_${d.id}') ?? d.repetitions;
    }
    if (mounted) setState(() => loaded = true);
  }
  Future<void> _tap(Dhikr d) async {
    final current = remaining[d.id] ?? d.repetitions;
    if (current == 0) return;
    setState(() => remaining[d.id] = current - 1);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('${widget.keyPrefix}_${d.id}', current - 1);
  }
  Future<void> _reset() async {
    final prefs = await SharedPreferences.getInstance();
    for (final d in widget.items) {
      remaining[d.id] = d.repetitions;
      await prefs.setInt('${widget.keyPrefix}_${d.id}', d.repetitions);
    }
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(colors: [Theme.of(context).colorScheme.primaryContainer, Theme.of(context).colorScheme.surfaceContainerHighest]),
            ),
            child: Column(children: [
              Icon(widget.title.contains('الصباح') ? Icons.wb_twilight : Icons.nightlight_round, size: 34),
              const SizedBox(height: 8),
              Text(widget.title, style: Theme.of(context).textTheme.headlineSmall),
              Text(widget.subtitle),
            ]),
          ),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: loaded ? _reset : null, icon: const Icon(Icons.refresh), label: const Text('إعادة العدادات'))),
          if (!loaded) const Center(child: CircularProgressIndicator()) else ...widget.items.map((d) {
            final n = remaining[d.id] ?? d.repetitions;
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(d.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 2.0)),
                  const SizedBox(height: 12),
                  Text(d.source, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  Text('المتبقي: $n', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: n == 0 ? null : () => _tap(d),
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                    child: Text(n == 0 ? 'اكتمل الذكر' : 'اضغط للتسبيح  •  $n'),
                  ),
                ]),
              ),
            );
          }),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text('هذه بداية مختصرة تضم السور الثلاث. ستضاف بقية الأذكار بعد مراجعة نصوصها ومصادرها وتكراراتها.', textAlign: TextAlign.center),
          ),
        ],
      );
}

class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});
  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  Position? position;
  Map<String, DateTime>? times;
  String? error;
  bool busy = false;
  String method = 'egyptian';
  String madhab = 'shafi';

  Future<void> _loadTimes() async {
    setState(() { busy = true; error = null; });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('فعّل خدمة الموقع GPS من إعدادات الهاتف.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('لم يتم منح إذن الموقع. يمكنك تفعيله من إعدادات التطبيق.');
      }
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
      final coords = Coordinates(p.latitude, p.longitude);
      final params = method == 'egyptian' ? CalculationMethodParameters.egyptian() : CalculationMethodParameters.muslimWorldLeague();
      params.madhab = madhab == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
      final pt = PrayerTimes(coordinates: coords, date: DateTime.now(), calculationParameters: params, precision: true);
      setState(() {
        position = p;
        times = {
          'الفجر': pt.fajr.toLocal(),
          'الشروق': pt.sunrise.toLocal(),
          'الظهر': pt.dhuhr.toLocal(),
          'العصر': pt.asr.toLocal(),
          'المغرب': pt.maghrib.toLocal(),
          'العشاء': pt.isha.toLocal(),
        };
      });
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _fmt(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final s = d.second.toString().padLeft(2, '0');
    return '$h:$m:$s ${d.hour >= 12 ? 'م' : 'ص'}';
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
      const Icon(Icons.location_searching, size: 36),
      const SizedBox(height: 8),
      const Text('مواقيت الصلاة حسب GPS', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('يتم الحساب فلكياً من إحداثيات الهاتف والتاريخ وطريقة الحساب المختارة.', textAlign: TextAlign.center),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(value: method, decoration: const InputDecoration(labelText: 'طريقة الحساب'), items: const [DropdownMenuItem(value: 'egyptian', child: Text('الهيئة المصرية العامة للمساحة')), DropdownMenuItem(value: 'mwl', child: Text('رابطة العالم الإسلامي'))], onChanged: (v) { if (v != null) setState(() => method = v); }),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: madhab, decoration: const InputDecoration(labelText: 'حساب العصر'), items: const [DropdownMenuItem(value: 'shafi', child: Text('شافعي / مالكي / حنبلي')), DropdownMenuItem(value: 'hanafi', child: Text('حنفي'))], onChanged: (v) { if (v != null) setState(() => madhab = v); }),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: busy ? null : _loadTimes, icon: const Icon(Icons.my_location), label: Text(busy ? 'جارٍ تحديد الموقع والحساب...' : 'تحديد موقعي وحساب المواقيت')),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error), textAlign: TextAlign.center)),
      if (position != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text('الإحداثيات: ${position!.latitude.toStringAsFixed(4)}, ${position!.longitude.toStringAsFixed(4)}', style: Theme.of(context).textTheme.bodySmall)),
    ]))),
    if (times != null) ...[
      const SizedBox(height: 12),
      ...times!.entries.map((e) => Card(child: ListTile(leading: const Icon(Icons.access_time), title: Text(e.key), trailing: Text(_fmt(e.value), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))))),
      const Padding(padding: EdgeInsets.all(8), child: Text('هذه أوقات محسوبة وفق الطريقة المحددة وليست اعتماداً رسمياً من مسجدك. قارنها بجدول المسجد المحلي واضبط الطريقة قبل الاعتماد عليها.', textAlign: TextAlign.center)),
    ] else const Padding(padding: EdgeInsets.all(12), child: Text('اضغط على زر تحديد موقعي لعرض المواقيت.', textAlign: TextAlign.center)),
    const SizedBox(height: 8),
    const Text('تنبيهات الصلاة لم تُفعّل بعد في هذه النسخة؛ يلزم إعداد واختبار جدولة الإشعارات على الجهاز قبل الاعتماد عليها.', textAlign: TextAlign.center),
  ]);
}
