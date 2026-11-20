import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'data/cycle_repository.dart';
import 'models/cycle_phase.dart';
import 'models/log_options.dart';
import 'theme/pink_theme.dart';
import 'utils/date_format_id.dart';
import 'widgets/bounce_tap.dart';
import 'widgets/cycle_ring.dart';
import 'widgets/lottie_mascot.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.repository});

  final CycleRepository repository;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int? _moodIndex;
  String? _quickEmoji;
  final Set<int> _symptomIndexes = <int>{};
  final TextEditingController _noteController = TextEditingController();
  final math.Random _random = math.Random();
  Timer? _mascotBounceTimer;
  int? _mascotMessageIndex;
  bool _mascotIsBouncing = false;

  static const _mascotMessages = [
    'Semangat ya hari ini! 💕',
    'Jangan lupa minum air hangat ya, Putri! 🍵',
    'Lagi PMS ya? Istirahat yang cukup ya, cantik ✨',
    'Peluk jauh untuk Putri! 🤗',
    'Kamu hebat sudah melewati hari ini 🐰💗',
  ];

  /// Pesan tambahan saat haid telat, supaya tetap menenangkan.
  static const _lateMascotMessages = [
    'Aku temani nunggu tamu bulanan ya 🐰',
    'Telat itu sering kok, jangan panik dulu ya 💗',
    'Tarik napas pelan-pelan, tubuhmu sedang bekerja 🌸',
  ];

  static const _lateNote =
      'Tidak apa-apa kalau tamu bulananmu datang agak telat. Siklus bisa '
      'bergeser karena stres, tidur kurang, atau hormon. Tetap santai ya, '
      'aku temani 🌸';

  int get _day => widget.repository.cycleDayOf(widget.repository.today);
  int get _cycleLength => widget.repository.cycleLength;
  int get _lateDays => widget.repository.lateDays;
  bool get _isLate => _lateDays > 0;

  List<String> get _activeMascotMessages =>
      _isLate ? [..._mascotMessages, ..._lateMascotMessages] : _mascotMessages;

  @override
  void initState() {
    super.initState();
    final note = widget.repository.noteOf(widget.repository.today);
    if (note != null) {
      _moodIndex = note.mood;
      _quickEmoji = note.quickEmoji;
      _symptomIndexes.addAll(note.symptoms);
      _noteController.text = note.text;
    }
  }

  @override
  void dispose() {
    _mascotBounceTimer?.cancel();
    _noteController.dispose();
    super.dispose();
  }

  static const _weekday = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const _month = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String get _todayLabel {
    final now = DateTime.now();
    return '${_weekday[now.weekday - 1]}, ${now.day} '
        '${_month[now.month - 1]} ${now.year}';
  }

  CyclePhase get _phase => widget.repository.phaseOf(widget.repository.today);

  void _onMascotTap() {
    final messages = _activeMascotMessages;
    final choices = List<int>.generate(messages.length, (index) => index)
      ..remove(_mascotMessageIndex);
    final nextIndex = choices[_random.nextInt(choices.length)];

    _mascotBounceTimer?.cancel();
    setState(() {
      _mascotMessageIndex = nextIndex;
      _mascotIsBouncing = true;
    });
    _mascotBounceTimer = Timer(const Duration(milliseconds: 260), () {
      if (mounted) setState(() => _mascotIsBouncing = false);
    });
  }

  /// Aksi cepat: catat hari ini sebagai hari pertama haid (siklus baru).
  ///
  /// Repository langsung menggeser HPHT sehingga hitungan "telat" reset
  /// dan hari ini menjadi hari ke-1 siklus baru.
  void _logPeriodStartToday() {
    widget.repository.markPeriodStart(widget.repository.today);
    _mascotMessageIndex = null;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Siklus baru dimulai 🌸 Istirahat yang cukup ya, Cantik!',
          ),
        ),
      );
  }

  void _toggleSymptom(int index) {
    setState(() {
      if (!_symptomIndexes.remove(index)) _symptomIndexes.add(index);
    });
  }

  void _saveToday() {
    final mood = _moodIndex == null ? null : kMoods[_moodIndex!];
    final symptoms = _symptomIndexes.map((i) => kSymptoms[i].label).join(', ');
    widget.repository.setNote(
      widget.repository.today,
      DayNote(
        mood: _moodIndex,
        symptoms: _symptomIndexes.toList()..sort(),
        text: _noteController.text.trim(),
        quickEmoji: _quickEmoji,
      ),
    );
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            mood == null &&
                    symptoms.isEmpty &&
                    _noteController.text.trim().isEmpty &&
                    _quickEmoji == null
                ? 'Belum ada catatan nih, isi dulu ya 💗'
                : 'Tersimpan! ${mood?.emoji ?? _quickEmoji ?? '💗'}'
                      '${symptoms.isEmpty ? '' : ' • $symptoms'} 💗',
          ),
        ),
      );
  }

  Widget _buildDashboard(BuildContext context) {
    final phase = _phase;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Stack(
        children: [
          // latar gradien pink lembut -> lavender
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFF6FA),
                    PinkPalette.softBabyPink,
                    Color(0xFFF7F1FF),
                  ],
                ),
              ),
            ),
          ),
          // hiasan lucu di pojok layar
          const Positioned(
            top: 46,
            left: 18,
            child: Text('🌸', style: TextStyle(fontSize: 20)),
          ),
          const Positioned(
            top: 96,
            right: 26,
            child: Text('✨', style: TextStyle(fontSize: 18)),
          ),
          const Positioned(
            bottom: 40,
            left: 30,
            child: Text('💗', style: TextStyle(fontSize: 16)),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(textTheme, phase),
                  if (_isLate) ...[
                    const SizedBox(height: 14),
                    _buildLateCard(textTheme),
                  ],
                  const SizedBox(height: 18),
                  _buildMascotCard(textTheme, phase),
                  const SizedBox(height: 18),
                  _buildRingCard(textTheme, phase),
                  const SizedBox(height: 18),
                  _buildPredictionCard(textTheme),
                  const SizedBox(height: 24),
                  _sectionTitle('Sapaan mood hari ini 💭'),
                  const SizedBox(height: 12),
                  _buildMoodPicker(textTheme),
                  const SizedBox(height: 24),
                  _sectionTitle('Lagi ngerasain apa? 🩰'),
                  const SizedBox(height: 12),
                  _buildSymptomPicker(textTheme),
                  const SizedBox(height: 18),
                  _buildFreeNoteField(textTheme),
                  const SizedBox(height: 18),
                  _buildQuickEmojiPicker(textTheme),
                  const SizedBox(height: 18),
                  _buildHydrationTip(textTheme, phase),
                  const SizedBox(height: 20),
                  _buildSaveButton(),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Dibuat dengan 💗 untuk Cantik',
                      style: textTheme.bodySmall?.copyWith(
                        color: PinkPalette.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- header

  Widget _buildHeader(TextTheme textTheme, CyclePhase phase) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _todayLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: PinkPalette.inkSoft,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isLate
                    ? 'Halo Cantik, tenang ya. Kita tunggu bareng 🕊️'
                    : phase.greeting,
                style: textTheme.headlineSmall?.copyWith(
                  color: PinkPalette.ink,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: PinkPalette.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: PinkPalette.dustyRose.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Text('💗', style: TextStyle(fontSize: 24)),
        ),
      ],
    );
  }

  // ---------------------------------------------------- status telat haid

  Widget _buildLateCard(TextTheme textTheme) {
    final lateDays = _lateDays;

    return Container(
      key: const Key('late-status-card'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: cuteCardDecoration(
        color: PinkPalette.cream,
        glowColor: PinkPalette.lavenderDeep,
        glowOpacity: 0.32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: PinkPalette.lavender,
                  shape: BoxShape.circle,
                ),
                child: const Text('🕰️', style: TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Telat $lateDays hari',
                      style: textTheme.titleMedium?.copyWith(
                        color: PinkPalette.deepRose,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Haid belum tercatat di siklus baru',
                      style: textTheme.bodySmall?.copyWith(
                        color: PinkPalette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Siklus bisa bergeser karena stres, tidur kurang, atau hormon. '
            'Tetap santai ya 🌸',
            style: textTheme.bodyMedium?.copyWith(
              color: PinkPalette.ink,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          BounceTap(
            minScale: 0.94,
            onTap: _logPeriodStartToday,
            child: Container(
              key: const Key('log-period-start-button'),
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PinkPalette.blush,
                borderRadius: BorderRadius.circular(kCuteRadius),
                border: Border.all(
                  color: PinkPalette.rose.withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                'Mulai Haid Hari Ini 🌸',
                style: textTheme.labelLarge?.copyWith(
                  color: PinkPalette.deepRose,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- maskot

  Widget _buildMascotCard(TextTheme textTheme, CyclePhase phase) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: cuteCardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Temanmu hari ini',
                      style: textTheme.labelSmall?.copyWith(
                        color: PinkPalette.inkSoft,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isLate ? 'Telat $_lateDays hari' : phase.label,
                      style: textTheme.titleMedium?.copyWith(
                        color: PinkPalette.deepRose,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.elasticOut,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Container(
                  key: ValueKey<String>(_isLate ? 'late' : phase.name),
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: PinkPalette.lavender,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _isLate ? '🕰️' : phase.accessory,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 165,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: const BoxDecoration(
                    color: PinkPalette.softBabyPink,
                    shape: BoxShape.circle,
                  ),
                ),
                GestureDetector(
                  key: const Key('dashboard-mascot'),
                  onTap: _onMascotTap,
                  child: Semantics(
                    button: true,
                    label: 'Kelinci ShePeriod, ketuk untuk pesan penyemangat',
                    child: AnimatedScale(
                      scale: _mascotIsBouncing ? 1.12 : 1,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.elasticOut,
                      child: LottieMascot(phase: phase, size: 150),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_mascotMessageIndex != null) ...[
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(scale: animation, child: child),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: PinkPalette.softBabyPink,
                  borderRadius: BorderRadius.circular(kCuteRadius),
                  border: Border.all(color: PinkPalette.blush),
                ),
                child: Text(
                  _activeMascotMessages[_mascotMessageIndex! %
                          _activeMascotMessages.length]
                      .replaceAll(
                    'Putri',
                    widget.repository.userName.isEmpty
                        ? 'Putri'
                        : widget.repository.userName,
                  ),
                  key: const Key('mascot-message'),
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: PinkPalette.deepRose,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            _isLate ? _lateNote : phase.note,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: PinkPalette.inkSoft,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ ring card

  Widget _buildRingCard(TextTheme textTheme, CyclePhase phase) {
    final lateDays = _lateDays;
    final isLate = lateDays > 0;
    final daysLeft = widget.repository.daysUntilNextPeriod;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      decoration: cuteCardDecoration(color: PinkPalette.cream),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _pill('💗', 'Siklus $_cycleLength hari', textTheme),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: isLate
                    ? _pill('🕰️', 'Telat $lateDays hari', textTheme)
                    : _pill('📅', '$daysLeft hari lagi', textTheme),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 250,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                OrbitingEmojis(
                  radius: 116,
                  emojis: const ['🌸', '💧', '🍓', '🧸'],
                ),
                CycleRing(
                  day: isLate ? _cycleLength : _day,
                  length: _cycleLength,
                  phaseLabel: isLate ? 'Menunggu Haid' : phase.label,
                ),
              ],
            ),
          ),
          Text(
            isLate
                ? 'Siklus $_cycleLength hari sudah selesai • telat $lateDays hari'
                : 'Hari ke-$_day dari $_cycleLength hari • ${phase.label}',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: PinkPalette.inkSoft,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String emoji, String label, TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: PinkPalette.softBabyPink,
        borderRadius: BorderRadius.circular(kCuteRadius),
        border: Border.all(color: PinkPalette.blush),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$emoji $label',
          style: textTheme.labelMedium?.copyWith(
            color: PinkPalette.deepRose,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------- judul

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: PinkPalette.ink,
      ),
    );
  }

  // ---------------------------------------------------------------- mood

  Widget _buildMoodPicker(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: cuteCardDecoration(),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              for (var i = 0; i < kMoods.length; i++)
                BounceTap(
                  minScale: 0.82,
                  onTap: () => setState(() => _moodIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _moodIndex == i
                          ? PinkPalette.rose
                          : PinkPalette.softBabyPink,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _moodIndex == i
                            ? PinkPalette.deepRose
                            : PinkPalette.blush,
                        width: 2,
                      ),
                      boxShadow: _moodIndex == i
                          ? [
                              BoxShadow(
                                color: PinkPalette.rose.withValues(alpha: 0.45),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      kMoods[i].emoji,
                      style: TextStyle(
                        fontSize: 24,
                        color: _moodIndex == i ? PinkPalette.white : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              _moodIndex == null
                  ? 'Pilih mood kamu dulu ya 💕'
                  : 'Mood hari ini: ${kMoods[_moodIndex!].label} '
                        '${kMoods[_moodIndex!].emoji}',
              key: ValueKey<int?>(_moodIndex),
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: PinkPalette.deepRose,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- gejala

  Widget _buildSymptomPicker(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: cuteCardDecoration(),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < kSymptoms.length; i++)
            BounceTap(
              minScale: 0.88,
              onTap: () => _toggleSymptom(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _symptomIndexes.contains(i)
                      ? PinkPalette.blush
                      : PinkPalette.softBabyPink,
                  borderRadius: BorderRadius.circular(kCuteRadius),
                  border: Border.all(
                    color: _symptomIndexes.contains(i)
                        ? PinkPalette.rose
                        : PinkPalette.blush,
                  ),
                ),
                child: Text(
                  '${kSymptoms[i].emoji} ${kSymptoms[i].label}'
                  '${_symptomIndexes.contains(i) ? ' 💗' : ''}',
                  style: textTheme.labelLarge?.copyWith(
                    color: _symptomIndexes.contains(i)
                        ? PinkPalette.deepRose
                        : PinkPalette.inkSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFreeNoteField(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cuteCardDecoration(),
      child: TextField(
        controller: _noteController,
        minLines: 2,
        maxLines: 4,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Catatan harian',
          hintText: 'Contoh: Kram ringan, minum air hangat 💗',
          prefixIcon: const Icon(Icons.edit_note_rounded),
          filled: true,
          fillColor: PinkPalette.softBabyPink,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kCuteRadius),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickEmojiPicker(TextTheme textTheme) {
    const emojis = ['😊', '🥱', '🍫', '⚡'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cuteCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mood cepat',
            style: textTheme.titleSmall?.copyWith(
              color: PinkPalette.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            children: [
              for (final emoji in emojis)
                ChoiceChip(
                  label: Text(emoji, style: const TextStyle(fontSize: 20)),
                  selected: _quickEmoji == emoji,
                  selectedColor: PinkPalette.blush,
                  backgroundColor: PinkPalette.softBabyPink,
                  onSelected: (_) => setState(() {
                    _quickEmoji = _quickEmoji == emoji ? null : emoji;
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- prediksi siklus

  Widget _buildPredictionCard(TextTheme textTheme) {
    final repo = widget.repository;
    final prediction = repo.predictions;
    final daysLeft = repo.daysUntilNextPeriod;

    final rows = <({String emoji, String title, String value})>[
      (
        emoji: '🩸',
        title: 'Haid terakhir (HPHT)',
        value: formatFullDate(prediction.startDate),
      ),
      (
        emoji: '🌡️',
        title: 'Perkiraan selesai haid',
        value:
            '${formatDate(prediction.periodEndDate)} '
            '(${prediction.periodLength} hari)',
      ),
      (
        emoji: '✨',
        title: 'Perkiraan hari ovulasi',
        value: formatFullDate(prediction.ovulationDay),
      ),
      (
        emoji: '🌸',
        title: 'Perkiraan masa subur',
        value: formatDateRange(
          prediction.fertileWindowStart,
          prediction.fertileWindowEnd,
        ),
      ),
      (
        emoji: '🌙',
        title: 'Prediksi haid berikutnya',
        value:
            '${formatFullDate(prediction.nextPeriodStart)} '
            '(${_isLate ? 'telat $_lateDays hari' : '$daysLeft hari lagi'})',
      ),
      (
        emoji: '📅',
        title: 'Prediksi haid setelahnya',
        value: formatFullDate(prediction.followingPeriodStart),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cuteCardDecoration(
        color: PinkPalette.cream,
        glowColor: PinkPalette.lavenderDeep,
        glowOpacity: 0.3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Perkiraan Otomatis ✨',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: PinkPalette.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Dihitung otomatis dari HPHT — ubah tanggalnya lewat tab '
            'Kalender ya 📅',
            style: textTheme.bodySmall?.copyWith(color: PinkPalette.inkSoft),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 18,
                color: PinkPalette.blush.withValues(alpha: 0.7),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rows[i].emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rows[i].title,
                        style: textTheme.labelSmall?.copyWith(
                          color: PinkPalette.inkSoft,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rows[i].value,
                        style: textTheme.bodyMedium?.copyWith(
                          color: PinkPalette.deepRose,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------------ hidrasi

  Widget _buildHydrationTip(TextTheme textTheme, CyclePhase phase) {
    final needed = phase.needsHydration;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cuteCardDecoration(
        color: needed ? PinkPalette.peach : PinkPalette.lavender,
        glowColor: needed ? Color(0xFFF5B48A) : PinkPalette.lavenderDeep,
        glowOpacity: 0.35,
      ),
      child: Row(
        children: [
          Text(needed ? '💧' : '🍵', style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  needed ? 'Waktunya hidrasi!' : 'Tetap hangat ya',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: PinkPalette.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  needed
                      ? 'Minum air putih 8 gelas hari ini biar segar terus 💦'
                      : 'Teh hangat + pelukan bikin hari jadi lebih ringan 🍵',
                  style: textTheme.bodySmall?.copyWith(
                    color: PinkPalette.ink,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- CTA

  Widget _buildSaveButton() {
    return BounceTap(
      minScale: 0.94,
      onTap: _saveToday,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [PinkPalette.rose, PinkPalette.deepRose],
          ),
          borderRadius: BorderRadius.circular(kCuteRadius),
          boxShadow: [
            BoxShadow(
              color: PinkPalette.rose.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: const Text(
          'Catat Hari Ini 💗',
          style: TextStyle(
            color: PinkPalette.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) => _buildDashboard(context),
    );
  }
}
