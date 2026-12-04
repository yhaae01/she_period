import 'dart:async';

import 'package:flutter/material.dart';

import 'data/cycle_repository.dart';
import 'dashboard_page.dart';
import 'pages/calendar_page.dart';
import 'pages/settings_page.dart';
import 'services/home_widget_service.dart';
import 'services/notification_service.dart';
import 'theme/pink_theme.dart';

/// Navigasi utama: Beranda (dashboard) & Kalender.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.repository});

  final CycleRepository repository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;
  Timer? _dayChangeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.repository.addListener(_syncWidgetAndReminders);
    _syncWidgetAndReminders();
    _scheduleDayChangeRefresh();
  }

  @override
  void dispose() {
    _dayChangeTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.repository.removeListener(_syncWidgetAndReminders);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Saat app kembali ke foreground, segarkan UI & widget: hari siklus bisa
      // berubah (atau haid sudah telat) sejak aplikasi terakhir aktif. Timer
      // dipasang ulang karena bisa saja terlewat saat app di background.
      _syncWidgetAndReminders();
      setState(() {});
      _scheduleDayChangeRefresh();
    }
  }

  /// Satu titik pemicu untuk semua perubahan data siklus: haid mulai/selesai,
  /// catatan harian, kalimat penyemangat, dan pengaturan siklus. Setiap
  /// perubahan langsung menulis ulang widget 1x4 & 2x4.
  void _syncWidgetAndReminders() {
    NotificationService.instance.syncFrom(widget.repository);
    syncHomeWidgetData(widget.repository);
  }

  /// Segarkan UI tepat setelah tengah malam selagi aplikasi terbuka, supaya
  /// dashboard tidak menampilkan "hari ke berapa" kemarin sampai aplikasi
  /// dibuka ulang. Hari siklus dihitung dari `DateTime.now()`, jadi cukup
  /// membangun ulang widget tree (anak [IndexedStack] ikut di-build ulang).
  void _scheduleDayChangeRefresh() {
    _dayChangeTimer?.cancel();
    final now = DateTime.now();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _dayChangeTimer = Timer(
      nextDay.difference(now) + const Duration(seconds: 1),
      _handleDayChange,
    );
  }

  void _handleDayChange() {
    if (!mounted) return;
    // Tulis widget untuk tanggal baru, lalu segarkan dashboard/kalender.
    _syncWidgetAndReminders();
    setState(() {});
    _scheduleDayChangeRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardPage(repository: widget.repository),
          CalendarPage(repository: widget.repository),
          SettingsPage(repository: widget.repository),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        backgroundColor: PinkPalette.white,
        indicatorColor: PinkPalette.blush,
        elevation: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.favorite_border, color: PinkPalette.dustyRose),
            selectedIcon: Icon(Icons.favorite, color: PinkPalette.deepRose),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.calendar_month_outlined,
              color: PinkPalette.dustyRose,
            ),
            selectedIcon: Icon(
              Icons.calendar_month,
              color: PinkPalette.deepRose,
            ),
            label: 'Kalender',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined, color: PinkPalette.dustyRose),
            selectedIcon: Icon(Icons.settings, color: PinkPalette.deepRose),
            label: 'Atur',
          ),
        ],
      ),
    );
  }
}
