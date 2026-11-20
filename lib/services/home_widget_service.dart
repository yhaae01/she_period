import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../data/cycle_repository.dart';
import '../models/widget_snapshot.dart';

/// Menyinkronkan data siklus ke home screen widget Android & iOS.
///
/// Pemanggilan plugin dibungkus try/catch supaya aman di environment tanpa
/// plugin (widget test / web / desktop) — widget tidak boleh membuat app
/// crash.
class HomeWidgetService {
  HomeWidgetService._();

  static final HomeWidgetService instance = HomeWidgetService._();

  /// App Group yang dipakai app utama & WidgetKit extension (iOS).
  /// Harus sama dengan entitlement di Xcode.
  static const iosAppGroupId = 'group.com.example.shePeriod';

  /// Nama provider Android (class AppWidgetProvider).
  static const androidSmallProvider =
      'com.example.she_period.widget.SmallShePeriodWidgetProvider';
  static const androidMediumProvider =
      'com.example.she_period.widget.MediumShePeriodWidgetProvider';

  /// `kind` WidgetKit untuk kedua ukuran.
  static const iosCompactKind = 'ShePeriodCompactWidget';
  static const iosFullKind = 'ShePeriodFullWidget';

  bool _appGroupReady = false;
  bool _syncing = false;
  bool _pending = false;

  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on MissingPluginException {
      // plugin tidak tersedia (widget test / platform tanpa dukungan)
    } on PlatformException {
      // platform menolak permintaan, mis. widget belum dipasang
    } catch (error) {
      final text = error.toString();
      if (text.startsWith('LateInitializationError') ||
          error is UnimplementedError) {
        return;
      }
      rethrow;
    }
  }

  /// Kirim snapshot terbaru lalu minta kedua widget digambar ulang.
  ///
  /// Aman dipanggil berulang (mis. onboarding memicu beberapa perubahan data).
  /// Jika sinkronisasi masih berjalan, permintaan berikutnya diantrekan supaya
  /// data terakhir tidak pernah tertinggal.
  Future<void> sync(CycleRepository repository) async {
    if (_syncing) {
      _pending = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _pending = false;
        await _push(repository);
      } while (_pending);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _push(CycleRepository repository) async {
    await _guard(() async {
      if (!_appGroupReady) {
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await HomeWidget.setAppGroupId(iosAppGroupId);
        }
        _appGroupReady = true;
      }

      final snapshot = HomeWidgetSnapshot.fromRepository(repository);
      for (final entry in snapshot.toMap().entries) {
        await HomeWidget.saveWidgetData<Object?>(entry.key, entry.value);
      }

      // 1x4 (ringkas) dan 2x4 (lengkap).
      await HomeWidget.updateWidget(
        qualifiedAndroidName: androidSmallProvider,
        iOSName: iosCompactKind,
      );
      await HomeWidget.updateWidget(
        qualifiedAndroidName: androidMediumProvider,
        iOSName: iosFullKind,
      );
    });
  }
}
