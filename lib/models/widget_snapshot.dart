import 'dart:convert';

import '../data/cycle_repository.dart';
import '../utils/date_format_id.dart';
import 'cycle_phase.dart';
import 'encouragements.dart';

/// Data home screen widget untuk **satu tanggal**.
///
/// Flutter mengirim hari ini plus beberapa hari ke depan sebagai tabel, lalu
/// kode native (Android/iOS) memilih entri yang tanggalnya sama dengan hari
/// ini. Dengan begitu "haid ke berapa", fase, maskot, dan penyemangat tetap
/// benar saat hari berganti walau aplikasi tidak sedang dibuka (Flutter tidak
/// berjalan ketika sistem me-refresh widget).
class HomeWidgetDaySnapshot {
  const HomeWidgetDaySnapshot({
    required this.date,
    required this.cycleDay,
    required this.isLate,
    required this.lateDays,
    required this.phase,
    required this.phaseLabel,
    required this.status,
    required this.shortMessage,
    required this.message,
    required this.mascot,
  });

  /// Tanggal `yyyy-MM-dd` waktu lokal (format yang dibaca native).
  final String date;

  final int cycleDay;
  final bool isLate;
  final int lateDays;

  /// Nama enum fase (`period`, `follicular`, `ovulation`, `luteal`, `pms`).
  final String phase;
  final String phaseLabel;

  /// "Hari ke-14 dari 28 hari" atau "Telat 5 hari".
  final String status;

  /// Satu kalimat singkat untuk widget 1x4.
  final String shortMessage;

  /// Kalimat lengkap (fase / dukungan saat telat) untuk widget 2x4.
  final String message;

  /// Nama aset maskot, mis. `mascot_ovulation`.
  final String mascot;

  /// [date] dibulatkan ke awal hari lalu diformat `yyyy-MM-dd`.
  static String dateKeyOf(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static List<String> _messagesFor(bool isLate) => isLate
      ? [...kDailyEncouragements, ...kLateEncouragements]
      : kDailyEncouragements;

  /// Indeks rotasi harian (sama dengan sapaan harian di dashboard).
  static int rotationIndex(DateTime date, int length) =>
      date.difference(DateTime(date.year)).inDays % length;

  /// Hitung seluruh nilai widget untuk [date] dari data siklus tersimpan.
  ///
  /// Tanggal selalu dinormalisasi ke `DateTime(y, m, d)` dan hari siklus
  /// dihitung ulang dari HPHT tersimpan, jadi nilai basi tidak pernah ikut
  /// terkirim ke widget.
  ///
  /// [selectedEncouragement] diisi kalau pengguna sudah memilih kalimat
  /// penyemangat hari ini (mengetuk maskot), supaya widget menampilkan kalimat
  /// yang sama dengan aplikasi.
  factory HomeWidgetDaySnapshot.forDate(
    CycleRepository repository,
    DateTime date, {
    int? selectedEncouragement,
  }) {
    final day = DateTime(date.year, date.month, date.day);
    final lateDays = repository.predictions.lateDaysAsOf(day);
    final isLate = lateDays > 0;
    final phase = repository.phaseOf(day);
    final cycleDay = repository.cycleDayOf(day);
    final cycleLength = repository.cycleLength;

    final messages = _messagesFor(isLate);
    final index = selectedEncouragement != null
        ? selectedEncouragement % messages.length
        : rotationIndex(day, messages.length);

    return HomeWidgetDaySnapshot(
      date: dateKeyOf(day),
      // Saat telat, progres siklus dianggap penuh (sama seperti ring dashboard).
      cycleDay: isLate ? cycleLength : cycleDay,
      isLate: isLate,
      lateDays: lateDays,
      phase: phase.name,
      phaseLabel: isLate ? 'Menunggu Haid' : phase.label,
      status: isLate
          ? 'Telat $lateDays hari'
          : 'Hari ke-$cycleDay dari $cycleLength hari',
      shortMessage: personalizeEncouragement(
        messages[index],
        repository.userName,
      ),
      message: isLate ? kLateSupportNote : phase.note,
      mascot: 'mascot_${phase.name}',
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'date': date,
    'cycle_day': cycleDay,
    'is_late': isLate,
    'late_days': lateDays,
    'phase': phase,
    'phase_label': phaseLabel,
    'status': status,
    'short_message': shortMessage,
    'message': message,
    'mascot': mascot,
  };
}

/// Data ringkas yang dikirim ke home screen widget (Android & iOS).
///
/// Semua nilai disimpan sebagai key-value sederhana lewat `home_widget`,
/// jadi kunci di [toMap] harus sama persis dengan yang dibaca kode native
/// (`ShePeriodWidgetRenderer.kt` dan `ShePeriodWidget.swift`).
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
    required this.today,
    required this.days,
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

  /// Tanggal HPHT yang dipakai snapshot (referensi hitung ulang native).
  static const keyPeriodStart = 'widget_period_start';

  /// Tanggal snapshot dibuat (`yyyy-MM-dd`), untuk diagnosa & fallback.
  static const keySnapshotDate = 'widget_snapshot_date';

  /// Tabel JSON [days] untuk pergantian hari tanpa membuka aplikasi.
  static const keyDays = 'widget_days';

  /// Berapa hari ke depan yang ikut dikirim ke widget.
  static const forecastDays = 60;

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

  /// Tanggal sinkronisasi (sudah dinormalisasi ke awal hari).
  final DateTime today;

  /// Hari ini + [forecastDays] - 1 hari ke depan, dihitung sekali saat sync.
  final List<HomeWidgetDaySnapshot> days;

  /// Bangun snapshot dari data siklus yang sedang aktif.
  factory HomeWidgetSnapshot.fromRepository(CycleRepository repository) {
    // `repository.today` selalu DateTime(y, m, d) — bukan nilai tersimpan.
    final today = repository.today;
    final selected = repository.encouragementIndex;
    final days = List<HomeWidgetDaySnapshot>.generate(
      forecastDays,
      (offset) => HomeWidgetDaySnapshot.forDate(
        repository,
        today.add(Duration(days: offset)),
        selectedEncouragement: offset == 0 ? selected : null,
      ),
      growable: false,
    );
    final current = days.first;

    return HomeWidgetSnapshot(
      cycleDay: current.cycleDay,
      cycleLength: repository.cycleLength,
      lateDays: current.lateDays,
      isLate: current.isLate,
      phase: current.phase,
      phaseLabel: current.phaseLabel,
      status: current.status,
      shortMessage: current.shortMessage,
      message: current.message,
      nextPeriodLabel: formatDate(repository.predictedNextPeriodDate),
      mascot: current.mascot,
      today: today,
      days: days,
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
    keyPeriodStart: HomeWidgetDaySnapshot.dateKeyOf(today),
    keySnapshotDate: HomeWidgetDaySnapshot.dateKeyOf(today),
    keyDays: jsonEncode(days.map((day) => day.toJson()).toList()),
  };
}
