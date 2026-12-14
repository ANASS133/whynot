import 'dart:async';

import 'package:flutter/material.dart';

import '../models/reason.dart';

/// Focused emergency rescue screen with wake-up reminders and a 3-minute urge-surfing timer.
class EmergencyRescuePage extends StatefulWidget {
  const EmergencyRescuePage({
    super.key,
    required this.wakeUpReasons,
    required this.quranReasons,
    required this.onVictory,
  });

  final List<Reason> wakeUpReasons;
  final List<Reason> quranReasons;
  final VoidCallback onVictory;

  @override
  State<EmergencyRescuePage> createState() => _EmergencyRescuePageState();
}

class _EmergencyRescuePageState extends State<EmergencyRescuePage> {
  static const int _initialSeconds = 180;

  late int _wakeIndex;
  late int _quranIndex;
  int _remainingSeconds = _initialSeconds;
  bool _running = false;
  Timer? _timer;

  final List<bool> _checks = [false, false, false, false];
  static const _groundingSteps = [
    'أبعد الهاتف أو أغلق الشاشة فوراً',
    'قف من مكانك وغادر الغرفة الآن',
    'توضأ بماء بارد أو استغفر الله ١٠ مرات',
    'استحضر أن الله يراك وأن هذه الرغبة موجة وتزول',
  ];

  @override
  void initState() {
    super.initState();
    final seed = DateTime.now().minute + DateTime.now().second;
    _wakeIndex =
        widget.wakeUpReasons.isEmpty ? 0 : seed % widget.wakeUpReasons.length;
    _quranIndex =
        widget.quranReasons.isEmpty ? 0 : seed % widget.quranReasons.length;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    if (_remainingSeconds <= 0) {
      setState(() => _remainingSeconds = _initialSeconds);
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _running = false;
        });
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _remainingSeconds = _initialSeconds;
    });
  }

  void _shuffleReminders() {
    setState(() {
      if (widget.wakeUpReasons.isNotEmpty) {
        _wakeIndex = (_wakeIndex + 1) % widget.wakeUpReasons.length;
      }
      if (widget.quranReasons.isNotEmpty) {
        _quranIndex = (_quranIndex + 1) % widget.quranReasons.length;
      }
    });
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _breathingCue() {
    if (_remainingSeconds == 0) {
      return 'انكسرت الموجة! لقد ثبتّ وانتصرت بإذن الله.';
    }
    if (!_running) {
      return 'اضغط ابدأ لركوب موجة الرغبة ٣ دقائق حتى تتلاشى.';
    }
    final phase = (_initialSeconds - _remainingSeconds) % 12;
    if (phase < 4) return 'شهيق عميق وهادئ (٤ ثوانٍ)...';
    if (phase < 7) return 'احبس النفس واستعذ بالله من الشيطان...';
    return 'زفير بطيء — الموجة تنخفض الآن...';
  }

  @override
  Widget build(BuildContext context) {
    final wakeReason = widget.wakeUpReasons.isEmpty
        ? null
        : widget.wakeUpReasons[_wakeIndex];
    final quranReason =
        widget.quranReasons.isEmpty ? null : widget.quranReasons[_quranIndex];
    final progress = 1 - (_remainingSeconds / _initialSeconds);

    return Scaffold(
      backgroundColor: const Color(0xFF13291E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'قف الآن — لحظة حسم',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21),
        ),
        actions: [
          IconButton(
            onPressed: _shuffleReminders,
            tooltip: 'تذكير آخر',
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFFE8C47A)),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF8A1E14), Color(0xFF5E120B)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE8C47A), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bolt_rounded,
                          color: Color(0xFFE8C47A), size: 22),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          wakeReason?.title ?? 'أفق واستحِ من الله الآن',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    wakeReason?.body ??
                        '«أَلَمْ يَعْلَم بِأَنَّ اللَّهَ يَرَىٰ» — أغلق الشاشة الآن واخرج منتصراً.',
                    style: const TextStyle(
                      color: Color(0xFFFCEBE8),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            if (quranReason != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B3B2B),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF2E5C45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '«${extractAyahText(quranReason.body)}»',
                      style: const TextStyle(
                        color: Color(0xFFE8C47A),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      quranReason.source,
                      style: const TextStyle(
                        color: Color(0xFFD4E3D8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1B3B2B),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFF2E5C45)),
              ),
              child: Column(
                children: [
                  const Text(
                    'مؤقت ركوب موجة الرغبة',
                    style: TextStyle(
                      color: Color(0xFFD4E3D8),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _formatDuration(_remainingSeconds),
                    style: const TextStyle(
                      color: Color(0xFFE8C47A),
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: const Color(0xFF13291E),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Color(0xFFE8C47A)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _breathingCue(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _toggleTimer,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFE8C47A),
                            foregroundColor: const Color(0xFF17251E),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: Icon(
                            _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            _running ? 'إيقاف مؤقت' : 'ابدأ المؤقت',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _resetTimer,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD4E3D8),
                          side: const BorderSide(color: Color(0xFF3E6F56)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        child: const Text('إعادة'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Material(
              color: const Color(0xFFF5F1E8),
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'خطوات الإنقاذ السريعة',
                      style: TextStyle(
                        color: Color(0xFF17251E),
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < _groundingSteps.length; i++)
                      CheckboxListTile(
                        value: _checks[i],
                        onChanged: (val) =>
                            setState(() => _checks[i] = val ?? false),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: const Color(0xFF214B39),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          _groundingSteps[i],
                          style: TextStyle(
                            color: const Color(0xFF17251E),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            decoration:
                                _checks[i] ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () {
                  widget.onVictory();
                  Navigator.pop(context, true);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2D6A45),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.verified_rounded),
                label: const Text(
                  'تغلبت على الرغبة — الحمد لله',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
