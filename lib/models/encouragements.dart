/// Kalimat penyemangat yang dipakai maskot di dashboard **dan** home screen
/// widget, supaya keduanya selalu menampilkan pesan yang sama.
library;

const List<String> kDailyEncouragements = [
  'Semangat ya hari ini! 💕',
  'Jangan lupa minum air hangat ya, Putri! 🍵',
  'Lagi PMS ya? Istirahat yang cukup ya, cantik ✨',
  'Peluk jauh untuk Putri! 🤗',
  'Kamu hebat sudah melewati hari ini 🐰💗',
];

/// Pesan tambahan saat haid telat, supaya tetap menenangkan.
const List<String> kLateEncouragements = [
  'Aku temani nunggu tamu bulanan ya 🐰',
  'Telat itu sering kok, jangan panik dulu ya 💗',
  'Tarik napas pelan-pelan, tubuhmu sedang bekerja 🌸',
];

/// Pesan dukungan panjang saat haid telat (dipakai dashboard & widget 2x4).
const String kLateSupportNote =
    'Tidak apa-apa kalau tamu bulananmu datang agak telat. Siklus bisa '
    'bergeser karena stres, tidur kurang, atau hormon. Tetap santai ya, '
    'aku temani 🌸';

/// Ganti nama contoh "Putri" dengan nama pengguna.
String personalizeEncouragement(String message, String userName) =>
    message.replaceAll('Putri', userName.isEmpty ? 'Cantik' : userName);
