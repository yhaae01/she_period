import '../data/cycle_repository.dart';
import '../utils/date_format_id.dart';
import 'cycle_phase.dart';
import 'encouragements.dart';

/// Data ringkas yang dikirim ke home screen widget (Android & iOS).
///
/// Semua nilai disimpan sebagai key-value sederhana lewat `home_widget`,
/// jadi kunci di [toMap] harus sama persis dengan yang dibaca kode native
/// (`ShePeriodWidgetProvider.kt` dan `ShePeriodWidget.swift`).
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.cycleDay,
    required this.cycleLength,
    required this.lateDays,
    required this.isLate,
    required this.phase,
    required this.phaseLabel,
    required this.status,
    required this.shortMessage,
    required this.message,
    required this.nextPeriodLabel,
    required this.mascot,
  });

  /// Kunci data yang dipakai bersama Dart, Android, dan iOS.
  static const keyCycleDay = 'widget_cycle_day';
  static const keyCycleLength = 'widget_cycle_length';
  static const keyLateDays = 'widget_late_days';
  static const keyIsLate = 'widget_is_late';
  static const keyPhase = 'widget_phase';
  static const keyPhaseLabel = 'widget_phase_label';
  static const keyStatus = 'widget_status';
  static const keyShortMessage = 'widget_short_message';
  static const keyMessage = 'widget_message';
  static const keyNextPeriod = 'widget_next_period';
  static const keyMascot = 'widget_mascot';

  final int cycleDay;
  final int cycleLength;
  final int lateDays;
  final bool isLate;

  /// Nama enum fase (`period`, `follicular`, `ovulation`, `luteal`, `pms`).
  final String phase;
  final String phaseLabel;

  /// "Hari ke-14 dari 28 hari" atau "Telat 5 hari".
  final String status;

  /// Satu kalimat singkat untuk widget 1x4.
  final String shortMessage;

  /// Kalimat lengkap (fase / dukungan saat telat) untuk widget 2x4.
  final String message;

  /// Tanggal prediksi haid berikutnya, sudah diformat bahasa Indonesia.
  final String nextPeriodLabel;

  /// Nama aset maskot, mis. `mascot_ovulation`.
  final String mascot;

  /// Bangun snapshot dari data siklus yang sedang aktif.
  factory HomeWidgetSnapshot.fromRepository(CycleRepository repository) {
    final now = repository.today;
    final phase = repository.phaseOf(now);
    final isLate = repository.isPeriodLate;
    final lateDays = repository.lateDays;
    final day = repository.cycleDayOf(now);
    final cycleLength = repository.cycleLength;

    // Pesan harian berganti tiap hari, sama seperti yang bisa diketuk
    // pengguna di dashboard.
    final dailyIndex =
        now.difference(DateTime(now.year)).inDays % kDailyEncouragements.length;
    final activeMessages = isLate
        ? [...kDailyEncouragements, ...kLateEncouragements]
        : kDailyEncouragements;

    return HomeWidgetSnapshot(
      cycleDay: isLate ? cycleLength : day,
      cycleLength: cycleLength,
      lateDays: lateDays,
      isLate: isLate,
      phase: phase.name,
      phaseLabel: isLate ? 'Menunggu Haid' : phase.label,
      status: isLate
          ? 'Telat $lateDays hari'
          : 'Hari ke-$day dari $cycleLength hari',
      shortMessage: personalizeEncouragement(
        activeMessages[dailyIndex % activeMessages.length],
        repository.userName,
      ),
      message: isLate ? kLateSupportNote : phase.note,
      nextPeriodLabel: formatDate(repository.predictedNextPeriodDate),
      mascot: 'mascot_${phase.name}',
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    keyCycleDay: cycleDay,
    keyCycleLength: cycleLength,
    keyLateDays: lateDays,
    keyIsLate: isLate,
    keyPhase: phase,
    keyPhaseLabel: phaseLabel,
    keyStatus: status,
    keyShortMessage: shortMessage,
    keyMessage: message,
    keyNextPeriod: nextPeriodLabel,
    keyMascot: mascot,
  };
}
