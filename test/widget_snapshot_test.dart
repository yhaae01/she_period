import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:she_period/data/cycle_repository.dart';
import 'package:she_period/models/widget_snapshot.dart';

void main() {
  test('snapshot widget berisi hari siklus, fase, maskot, & pesan', () async {
    SharedPreferences.setMockInitialValues({'onboarding_done': true});
    final repository = await CycleRepository.load();

    final snapshot = HomeWidgetSnapshot.fromRepository(repository);

    expect(snapshot.cycleDay, 14);
    expect(snapshot.cycleLength, 28);
    expect(snapshot.isLate, isFalse);
    expect(snapshot.status, 'Hari ke-14 dari 28 hari');
    expect(snapshot.phase, 'follicular');
    expect(snapshot.phaseLabel, 'Fase Folikuler');
    expect(snapshot.mascot, 'mascot_follicular');
    expect(snapshot.message, contains('Energi mulai naik'));
    expect(snapshot.shortMessage, isNotEmpty);
    expect(snapshot.shortMessage, isNot(contains('Putri')));
    expect(snapshot.nextPeriodLabel, contains('2026'));

    final map = snapshot.toMap();
    expect(map[HomeWidgetSnapshot.keyCycleDay], 14);
    expect(map[HomeWidgetSnapshot.keyCycleLength], 28);
    expect(map[HomeWidgetSnapshot.keyIsLate], isFalse);
    expect(map[HomeWidgetSnapshot.keyStatus], 'Hari ke-14 dari 28 hari');
    expect(map[HomeWidgetSnapshot.keyMascot], 'mascot_follicular');
  });

  test(
    'snapshot widget saat telat menampilkan status & pesan lembut',
    () async {
      final now = DateTime.now();
      final lateHpht = DateTime(now.year, now.month, now.day - 33);
      SharedPreferences.setMockInitialValues({
        'onboarding_done': true,
        'period_start': lateHpht.toIso8601String(),
        'cycle_length': 28,
      });
      final repository = await CycleRepository.load();

      final snapshot = HomeWidgetSnapshot.fromRepository(repository);

      expect(snapshot.isLate, isTrue);
      expect(snapshot.lateDays, repository.lateDays);
      expect(snapshot.status, 'Telat ${repository.lateDays} hari');
      expect(snapshot.phaseLabel, 'Menunggu Haid');
      expect(snapshot.cycleDay, 28);
      expect(snapshot.message, contains('Tetap santai ya'));
    },
  );
}
