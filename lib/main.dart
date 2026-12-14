import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/reason.dart';
import 'pages/emergency_rescue_page.dart';
import 'services/widget_sync_service.dart';

export 'models/reason.dart';

void main() => runApp(const WhyNotApp());

class WhyNotApp extends StatelessWidget {
  const WhyNotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'لمَ لا؟',
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F1E8),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF214B39),
          primary: const Color(0xFF214B39),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class MyApp extends WhyNotApp {
  const MyApp({super.key});
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _customReasonsKey = 'custom_reasons_v1';
  static const _doneBuiltInKey = 'done_builtin_reasons_v1';
  static const _streakStartMsKey = 'streak_start_ms_v1';
  static const _pledgeDatesKey = 'pledge_dates_v1';
  static const _victoriesCountKey = 'victories_count_v1';
  static const _pinnedReasonIdKey = 'pinned_reason_id_v1';

  int tab = 0;
  String filter = 'كل الأسباب';
  String query = '';
  final search = TextEditingController();

  final List<Reason> reasons = createBuiltInReasons();

  int _streakStartMs = DateTime.now().millisecondsSinceEpoch;
  Set<String> _pledgeDates = <String>{};
  int _victoriesCount = 0;
  String? _pinnedReasonId;
  int _heroIndex = _initialDayOfYearIndex();
  bool _heroQuranOnly = true;
  bool _isEmergencyOpen = false;

  static int _initialDayOfYearIndex() {
    final now = DateTime.now();
    return now.difference(DateTime(now.year, 1, 1)).inDays;
  }

  @override
  void initState() {
    super.initState();
    WidgetSyncService.setLaunchActionHandler(_handleLaunchAction);
    _loadPersistedData();
    _checkInitialWidgetLaunch();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _checkInitialWidgetLaunch() async {
    final action = await WidgetSyncService.getInitialLaunchAction();
    if (!mounted || action == null || action.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _handleLaunchAction(action);
    });
  }

  void _handleLaunchAction(String action) {
    if (!mounted) return;
    switch (action) {
      case 'emergency':
        _openEmergencyRescue();
      case 'pledge':
        setState(() => tab = 0);
        if (!_pledgedToday) {
          _toggleDailyPledge();
        } else {
          _showStreakDetailsSheet();
        }
      case 'mine':
        setState(() => tab = 1);
    }
  }

  String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _todayKey() => _dateKey(DateTime.now());

  bool get _pledgedToday => _pledgeDates.contains(_todayKey());

  int get _daysClean {
    final start = DateTime.fromMillisecondsSinceEpoch(_streakStartMs);
    return math.max(0, DateTime.now().difference(start).inDays);
  }

  int get _pledgeStreakCount {
    var count = 0;
    final today = DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);
    if (!_pledgeDates.contains(_dateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (_pledgeDates.contains(_dateKey(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  Reason? get _pinnedReason {
    final pinnedId = _pinnedReasonId;
    if (pinnedId == null || pinnedId.isEmpty) return null;
    for (final r in reasons) {
      if (r.custom && r.id == pinnedId) return r;
    }
    return null;
  }

  List<Reason> get _quranReasons =>
      reasons.where((r) => r.category == 'قرآن').toList();

  List<Reason> get _wakeUpReasons =>
      reasons.where((r) => r.category == 'صفعات إفاقة').toList();

  List<Reason> get _heroPool => _heroQuranOnly
      ? _quranReasons
      : reasons
          .where((r) => r.category == 'قرآن' || r.category == 'صفعات إفاقة')
          .toList();

  Reason get _currentHeroReason {
    final pool = _heroPool;
    if (pool.isEmpty) return reasons.first;
    return pool[_heroIndex % pool.length];
  }

  Future<void> _loadPersistedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawCustom = prefs.getString(_customReasonsKey);
      final doneKeys =
          (prefs.getStringList(_doneBuiltInKey) ?? const <String>[]).toSet();

      var streakStartMs = prefs.getInt(_streakStartMsKey);
      if (streakStartMs == null) {
        streakStartMs = DateTime.now().millisecondsSinceEpoch;
        await prefs.setInt(_streakStartMsKey, streakStartMs);
      }

      final pledgeDates =
          (prefs.getStringList(_pledgeDatesKey) ?? const <String>[]).toSet();
      final victories = prefs.getInt(_victoriesCountKey) ?? 0;
      final pinnedId = prefs.getString(_pinnedReasonIdKey);

      final loadedCustom = <Reason>[];
      if (rawCustom != null && rawCustom.isNotEmpty) {
        final decoded = jsonDecode(rawCustom);
        if (decoded is List) {
          var fallbackIndex = 0;
          for (final item in decoded) {
            if (item is Map) {
              final map = Map<String, dynamic>.from(item);
              final parsed = Reason.fromJson(map);
              if (parsed.title.isEmpty || parsed.body.isEmpty) continue;
              final ensuredId = parsed.id ??
                  '${DateTime.now().microsecondsSinceEpoch}_${fallbackIndex++}';
              loadedCustom.add(
                Reason(
                  id: ensuredId,
                  title: parsed.title,
                  body: parsed.body,
                  source: parsed.source,
                  category: parsed.category,
                  custom: true,
                  done: parsed.done,
                ),
              );
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        reasons.removeWhere((r) => r.custom);
        reasons.insertAll(0, loadedCustom);
        for (final r in reasons) {
          if (!r.custom) {
            r.done = doneKeys.contains(r.storageKey);
          }
        }
        _streakStartMs = streakStartMs!;
        _pledgeDates = pledgeDates;
        _victoriesCount = victories;
        _pinnedReasonId = pinnedId;
      });
      await _syncAndroidWidgets();
    } catch (_) {
      // Ignore corrupt/unreadable storage so the app still opens cleanly.
    }
  }

  Future<void> _savePersistedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final customList =
          reasons.where((r) => r.custom).map((r) => r.toJson()).toList();
      await prefs.setString(_customReasonsKey, jsonEncode(customList));

      final doneBuiltIn = reasons
          .where((r) => !r.custom && r.done)
          .map((r) => r.storageKey)
          .toList();
      await prefs.setStringList(_doneBuiltInKey, doneBuiltIn);
      await prefs.setInt(_streakStartMsKey, _streakStartMs);
      await prefs.setStringList(_pledgeDatesKey, _pledgeDates.toList()..sort());
      await prefs.setInt(_victoriesCountKey, _victoriesCount);
      if (_pinnedReasonId == null || _pinnedReasonId!.isEmpty) {
        await prefs.remove(_pinnedReasonIdKey);
      } else {
        await prefs.setString(_pinnedReasonIdKey, _pinnedReasonId!);
      }
      await _syncAndroidWidgets();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حفظ التغييرات محلياً')),
      );
    }
  }

  Future<void> _syncAndroidWidgets() async {
    final rotatingPool = reasons
        .where((r) => r.category == 'قرآن' || r.category == 'صفعات إفاقة')
        .map(
          (r) => {
            'title': r.title,
            'text': r.category == 'قرآن'
                ? '«${extractAyahText(r.body)}»'
                : r.body,
            'source': r.source,
          },
        )
        .toList();

    final quranPool = _quranReasons
        .map(
          (r) => {
            'ayah': '«${extractAyahText(r.body)}»',
            'source': r.source,
          },
        )
        .toList();

    final pinned = _pinnedReason;
    await WidgetSyncService.syncWidgets(
      rotatingItems: rotatingPool,
      quranItems: quranPool,
      streakStartMs: _streakStartMs,
      pledgedToday: _pledgedToday,
      pledgeStreakCount: _pledgeStreakCount,
      pinnedTitle: pinned?.title ?? '',
      pinnedBody: pinned?.body ?? '',
      pinnedSource: pinned?.source ?? '',
    );
  }

  Future<void> _toggleDailyPledge() async {
    final today = _todayKey();
    final newlyPledged = !_pledgeDates.contains(today);
    setState(() {
      if (newlyPledged) {
        _pledgeDates.add(today);
      } else {
        _pledgeDates.remove(today);
      }
    });
    await _savePersistedData();
    if (!mounted || !newlyPledged) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تقبّل الله ثباتك! تم تسجيل عهد اليوم.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _recordVictory() async {
    setState(() {
      _victoriesCount++;
      _pledgeDates.add(_todayKey());
    });
    await _savePersistedData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('الحمد لله على ثباتك! أُضيف انتصار جديد إلى سجلّك.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _resetStreakWithConfirm() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إعادة ضبط عداد الثبات'),
        content: const Text(
          'الصدق مع النفس بداية القوة. هل تريد إعادة ضبط عداد أيام الثبات ليبدأ من الآن؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC0392B),
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('إعادة الضبط'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _streakStartMs = DateTime.now().millisecondsSinceEpoch;
    });
    await _savePersistedData();
  }

  Future<void> _togglePinReason(Reason reason) async {
    if (!reason.custom || reason.id == null) return;
    final wasPinned = _pinnedReasonId == reason.id;
    setState(() {
      _pinnedReasonId = wasPinned ? null : reason.id;
    });
    await _savePersistedData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasPinned
              ? 'تم إلغاء تثبيت السبب من الشاشة الرئيسية.'
              : 'تم تثبيت السبب في الشاشة الرئيسية وفي ويدجت الهاتف.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openEmergencyRescue() async {
    if (_isEmergencyOpen) return;
    _isEmergencyOpen = true;
    try {
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => EmergencyRescuePage(
            wakeUpReasons: _wakeUpReasons,
            quranReasons: _quranReasons,
            onVictory: _recordVictory,
          ),
        ),
      );
    } finally {
      _isEmergencyOpen = false;
    }
  }

  void _showStreakDetailsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFF5F1E8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'سجل الثبات وعهد اليوم',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF17251E),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      value: '$_daysClean',
                      label: 'يوم ثبات',
                      accent: const Color(0xFF214B39),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBox(
                      value: '$_pledgeStreakCount',
                      label: 'أيام عهد متتالية',
                      accent: const Color(0xFF8C6B36),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBox(
                      value: '$_victoriesCount',
                      label: 'انتصار على الرغبة',
                      accent: const Color(0xFF2D6A45),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SevenDayPledgeStrip(
                pledgeDates: _pledgeDates,
                victoriesCount: _victoriesCount,
                dateKeyBuilder: _dateKey,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _toggleDailyPledge();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF214B39),
                      ),
                      icon: Icon(
                        _pledgedToday
                            ? Icons.check_circle
                            : Icons.verified_outlined,
                      ),
                      label: Text(
                        _pledgedToday ? 'تم عهد اليوم ✓' : 'تجديد عهد اليوم',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _resetStreakWithConfirm();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC0392B),
                      side: const BorderSide(color: Color(0xFFE0B4AE)),
                    ),
                    child: const Text('إعادة ضبط'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWidgetsGuideSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF5F1E8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ويدجات الشاشة الرئيسية (Galaxy A50)',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF17251E),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'اضغط مطولاً على شاشة هاتفك الرئيسية ← اختر «الأدوات / Widgets» ← ابحث عن «لمَ لا؟» واختر أياً من الويدجات الخمسة:',
                  style: TextStyle(color: Color(0xFF536058), fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 14),
                const _GuideItem(
                  title: '١. آية وتذكير متجدد (4×2)',
                  subtitle: 'بطاقة زمردية تعرض آية أو صفعة إفاقة مع زر تحديث يدوي.',
                ),
                const _GuideItem(
                  title: '٢. شريط آية مختصر (4×1)',
                  subtitle: 'شريط قرآني هادئ ومختصر يحفظ خصوصيتك على الشاشة.',
                ),
                const _GuideItem(
                  title: '٣. زر «قف الآن» للإنقاذ (2×2)',
                  subtitle: 'يفتح مباشرة شاشة الطوارئ ومؤقت ركوب موجة الرغبة.',
                ),
                const _GuideItem(
                  title: '٤. عداد الثبات وعهد اليوم (2×2)',
                  subtitle: 'يعرض أيام ثباتك وحالة عهد اليوم أمام عينيك دائماً.',
                ),
                const _GuideItem(
                  title: '٥. سببي المثبّت (4×2)',
                  subtitle: 'يعرض السبب الذي ثبّته من قائمة «أسبابي».',
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await _syncAndroidWidgets();
                      if (!sheetContext.mounted) return;
                      Navigator.pop(sheetContext);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تمت مزامنة ويدجات الشاشة الرئيسية')),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF214B39),
                    ),
                    icon: const Icon(Icons.sync),
                    label: const Text('تحديث ومزامنة الويدجات الآن'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Reason> get visible => reasons.where((r) {
        final matchesCategory = filter == 'كل الأسباب' || r.category == filter;
        final matchesQuery = query.isEmpty ||
            '${r.title} ${r.body} ${r.source}'
                .toLowerCase()
                .contains(query.toLowerCase());
        return matchesCategory && matchesQuery;
      }).toList();

  InputDecoration dec(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );

  Future<void> addReason() async {
    final result = await _showReasonSheet();
    if (!mounted || result == null) return;

    setState(() {
      reasons.insert(
        0,
        Reason(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: result.title,
          body: result.body,
          source: 'أسبابك الخاصة',
          category: 'أسبابي',
          custom: true,
        ),
      );
    });
    await _savePersistedData();
  }

  Future<void> _editReason(Reason existing) async {
    final result = await _showReasonSheet(
      initialTitle: existing.title,
      initialBody: existing.body,
    );
    if (!mounted || result == null) return;

    final index = reasons.indexOf(existing);
    if (index == -1) return;

    setState(() {
      reasons[index] = Reason(
        id: existing.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        title: result.title,
        body: result.body,
        source: existing.source,
        category: existing.category,
        custom: true,
        done: existing.done,
      );
    });
    await _savePersistedData();
  }

  Future<void> _deleteReason(Reason reason) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف التذكير'),
        content: const Text('هل أنت متأكد من حذف هذا التذكير؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC0392B),
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() {
      if (reason.id != null && reason.id == _pinnedReasonId) {
        _pinnedReasonId = null;
      }
      reasons.remove(reason);
    });
    await _savePersistedData();
  }

  Future<({String title, String body})?> _showReasonSheet({
    String? initialTitle,
    String? initialBody,
  }) {
    return showModalBottomSheet<({String title, String body})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF5F1E8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReasonFormSheet(
        initialTitle: initialTitle,
        initialBody: initialBody,
        inputDecorationBuilder: dec,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = [
      'كل الأسباب',
      'صفعات إفاقة',
      'قرآن',
      'حديث',
      'علم',
      'حكمة',
      'تزكية',
      'أسبابي',
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'لمَ لا؟',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 26,
            color: Color(0xFF17251E),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _showWidgetsGuideSheet,
            tooltip: 'ويدجات الشاشة الرئيسية',
            icon: const Icon(Icons.widgets_outlined, color: Color(0xFF17251E)),
          ),
        ],
      ),
      body: IndexedStack(
        index: tab,
        children: [
          _explore(context, cats),
          _mine(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addReason,
        backgroundColor: const Color(0xFFE8C47A),
        foregroundColor: const Color(0xFF17251E),
        icon: const Icon(Icons.add),
        label: const Text(
          'أضف سببك الخاص',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'استكشف',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            selectedIcon: Icon(Icons.bookmark),
            label: 'أسبابي',
          ),
        ],
      ),
    );
  }

  Widget _explore(BuildContext context, List<String> cats) {
    final heroReason = _currentHeroReason;
    final pinned = _pinnedReason;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
        children: [
          _DailyHeroCard(
            reason: heroReason,
            quranOnly: _heroQuranOnly,
            onShuffle: () => setState(() => _heroIndex++),
            onToggleMode: () => setState(() {
              _heroQuranOnly = !_heroQuranOnly;
              _heroIndex = 0;
            }),
          ),
          const SizedBox(height: 10),
          _QuickWidgetsRow(
            daysClean: _daysClean,
            pledgedToday: _pledgedToday,
            onEmergencyTap: _openEmergencyRescue,
            onPledgeTap: _toggleDailyPledge,
            onStreakTap: _showStreakDetailsSheet,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: search,
            onChanged: (v) => setState(() => query = v),
            decoration: dec('ابحث في الأسباب والتذكيرات...', Icons.search),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cats.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(cats[i]),
                selected: filter == cats[i],
                onSelected: (_) => setState(() => filter = cats[i]),
                selectedColor: const Color(0xFF214B39),
                labelStyle: TextStyle(
                  color: filter == cats[i] ? Colors.white : const Color(0xFF536058),
                  fontWeight:
                      filter == cats[i] ? FontWeight.bold : FontWeight.normal,
                ),
                side: BorderSide.none,
              ),
            ),
          ),
          if (pinned != null) ...[
            const SizedBox(height: 14),
            _PinnedReasonCard(
              reason: pinned,
              onUnpin: () => _togglePinReason(pinned),
            ),
          ],
          if (filter == 'كل الأسباب' && query.isEmpty) ...[
            const SizedBox(height: 12),
            _SevenDayPledgeStrip(
              pledgeDates: _pledgeDates,
              victoriesCount: _victoriesCount,
              dateKeyBuilder: _dateKey,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                filter,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Color(0xFF17251E),
                ),
              ),
              Text(
                '${visible.length} سبب',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF8C6B36),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...visible.map(_card),
        ],
      ),
    );
  }

  Widget _card(Reason r) {
    final isWakeUp = r.category == 'صفعات إفاقة';
    final isPinned = r.custom && r.id != null && r.id == _pinnedReasonId;
    final iconColor = r.done
        ? const Color(0xFF2D6A45)
        : (isWakeUp ? const Color(0xFFC0392B) : const Color(0xFFAA7A2D));
    final iconData = r.done
        ? Icons.check_circle
        : (isWakeUp ? Icons.bolt_rounded : Icons.lightbulb_outline);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isWakeUp && !r.done
            ? const BorderSide(color: Color(0xFFF0CBC5), width: 1.2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() => r.done = !r.done);
          _savePersistedData();
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                iconData,
                color: iconColor,
                size: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isWakeUp && !r.done
                            ? const Color(0xFF8A1E14)
                            : const Color(0xFF17251E),
                        decoration: r.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      r.body,
                      style: const TextStyle(
                        height: 1.48,
                        fontSize: 14,
                        color: Color(0xFF3B4841),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isWakeUp
                                  ? const Color(0xFFFCEBE8)
                                  : const Color(0xFFF5F1E8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              r.source,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isWakeUp
                                    ? const Color(0xFFC0392B)
                                    : const Color(0xFF8C6B36),
                              ),
                            ),
                          ),
                        ),
                        if (r.custom) ...[
                          const Spacer(),
                          IconButton(
                            onPressed: () => _togglePinReason(r),
                            tooltip:
                                isPinned ? 'إلغاء التثبيت' : 'تثبيت السبب',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: Icon(
                              isPinned
                                  ? Icons.push_pin
                                  : Icons.push_pin_outlined,
                              size: 20,
                              color: isPinned
                                  ? const Color(0xFF214B39)
                                  : const Color(0xFF536058),
                            ),
                          ),
                          const SizedBox(width: 2),
                          IconButton(
                            onPressed: () => _editReason(r),
                            tooltip: 'تعديل',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 20,
                              color: Color(0xFF536058),
                            ),
                          ),
                          const SizedBox(width: 2),
                          IconButton(
                            onPressed: () => _deleteReason(r),
                            tooltip: 'حذف',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: Color(0xFFC0392B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mine() {
    final customReasons = reasons.where((r) => r.custom).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
        children: [
          const Text(
            'أسبابك الخاصة',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Color(0xFF17251E),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'التذكيرات التي دونتها لنفسك لتثبيتك وإلهامك. اضغط أيقونة الدبوس لتثبيت أي سبب على الشاشة الرئيسية.',
            style: TextStyle(color: Color(0xFF657067), fontSize: 14),
          ),
          const SizedBox(height: 24),
          if (customReasons.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.bookmark_add_outlined,
                    size: 48,
                    color: Color(0xFFAA7A2D),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'لم تقم بإضافة أسباب بعد',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF17251E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'اضغط على زر الإضافة لتدوين أسبابك وخواطرك الشخصية.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF657067)),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: addReason,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF214B39),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('أضف أول تذكير لك'),
                  ),
                ],
              ),
            )
          else
            ...customReasons.map(_card),
        ],
      ),
    );
  }
}

class _DailyHeroCard extends StatelessWidget {
  const _DailyHeroCard({
    required this.reason,
    required this.quranOnly,
    required this.onShuffle,
    required this.onToggleMode,
  });

  final Reason reason;
  final bool quranOnly;
  final VoidCallback onShuffle;
  final VoidCallback onToggleMode;

  @override
  Widget build(BuildContext context) {
    final displayBody = reason.category == 'قرآن'
        ? '«${extractAyahText(reason.body)}»'
        : reason.body;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1B3B2B),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x331B3B2B),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: onToggleMode,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF28553F),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    quranOnly ? 'آية اليوم' : 'تذكير متجدد',
                    style: const TextStyle(
                      color: Color(0xFFE8C47A),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${reason.source} • تذكير',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFBBD1C2),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: onShuffle,
                tooltip: 'تبديل التذكير',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: Color(0xFFE8C47A),
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            displayBody,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.38,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickWidgetsRow extends StatelessWidget {
  const _QuickWidgetsRow({
    required this.daysClean,
    required this.pledgedToday,
    required this.onEmergencyTap,
    required this.onPledgeTap,
    required this.onStreakTap,
  });

  final int daysClean;
  final bool pledgedToday;
  final VoidCallback onEmergencyTap;
  final VoidCallback onPledgeTap;
  final VoidCallback onStreakTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Material(
            color: const Color(0xFF8A1E14),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onEmergencyTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      color: Color(0xFFE8C47A),
                      size: 26,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'قف الآن',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'إنقاذ ٣ دقائق',
                            style: TextStyle(
                              color: Color(0xFFF6D4CE),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onStreakTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$daysClean يوم ثبات',
                            style: const TextStyle(
                              color: Color(0xFF17251E),
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                          const Text(
                            'اضغط للتفاصيل',
                            style: TextStyle(
                              color: Color(0xFF657067),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: onPledgeTap,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: pledgedToday
                              ? const Color(0xFF2D6A45)
                              : const Color(0xFFE8C47A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          pledgedToday ? 'تم عهد اليوم' : 'عهد اليوم',
                          style: TextStyle(
                            color: pledgedToday
                                ? Colors.white
                                : const Color(0xFF17251E),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinnedReasonCard extends StatelessWidget {
  const _PinnedReasonCard({
    required this.reason,
    required this.onUnpin,
  });

  final Reason reason;
  final VoidCallback onUnpin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF214B39), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.push_pin, color: Color(0xFF214B39), size: 18),
              const SizedBox(width: 6),
              const Text(
                'سببي المثبّت',
                style: TextStyle(
                  color: Color(0xFF214B39),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onUnpin,
                tooltip: 'إزالة التثبيت',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.close, size: 18, color: Color(0xFF657067)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            reason.title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17251E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            reason.body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Color(0xFF3B4841),
            ),
          ),
        ],
      ),
    );
  }
}

class _SevenDayPledgeStrip extends StatelessWidget {
  const _SevenDayPledgeStrip({
    required this.pledgeDates,
    required this.victoriesCount,
    required this.dateKeyBuilder,
  });

  final Set<String> pledgeDates;
  final int victoriesCount;
  final String Function(DateTime) dateKeyBuilder;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 6 - i)),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Text(
            'آخر ٧ أيام',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17251E),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final day in days)
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: pledgeDates.contains(dateKeyBuilder(day))
                          ? const Color(0xFF2D6A45)
                          : const Color(0xFFE7E2D6),
                    ),
                    child: Icon(
                      pledgeDates.contains(dateKeyBuilder(day))
                          ? Icons.check
                          : Icons.circle_outlined,
                      size: 12,
                      color: pledgeDates.contains(dateKeyBuilder(day))
                          ? Colors.white
                          : const Color(0xFF9EA59E),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F1E8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$victoriesCount انتصار',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Color(0xFF8C6B36),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.value,
    required this.label,
    required this.accent,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF536058),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideItem extends StatelessWidget {
  const _GuideItem({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: Color(0xFF17251E),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF536058),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonFormSheet extends StatefulWidget {
  const _ReasonFormSheet({
    this.initialTitle,
    this.initialBody,
    required this.inputDecorationBuilder,
  });

  final String? initialTitle;
  final String? initialBody;
  final InputDecoration Function(String hint, IconData icon)
      inputDecorationBuilder;

  bool get isEditing => initialTitle != null;

  @override
  State<_ReasonFormSheet> createState() => _ReasonFormSheetState();
}

class _ReasonFormSheetState extends State<_ReasonFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _bodyController = TextEditingController(text: widget.initialBody ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      (
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        22,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isEditing ? 'تعديل التذكير' : 'أضف سبباً خاصاً بك',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF17251E),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'اكتب التذكير الصادق الذي تحتاجه في لحظات الضعف والتشتت.',
                style: TextStyle(color: Color(0xFF657067), fontSize: 14),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _titleController,
                decoration: widget.inputDecorationBuilder(
                  'عنوان التذكير',
                  Icons.edit_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'يرجى إدخال عنوان التذكير';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bodyController,
                maxLines: 4,
                decoration: widget.inputDecorationBuilder(
                  'نص التذكير أو السبب',
                  Icons.notes_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'يرجى إدخال نص التذكير أو السبب';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF214B39),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _submit,
                  child: Text(
                    widget.isEditing ? 'حفظ التعديلات' : 'حفظ التذكير',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
