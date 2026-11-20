# Home Screen Widget ShePeriod

Widget layar utama untuk Android & iOS, berisi status siklus, maskot sesuai
fase, dan kalimat penyemangat yang sama dengan yang ada di aplikasi.

| Ukuran | Android | iOS (WidgetKit) | Isi |
| --- | --- | --- | --- |
| 1x4 ringkas | `SmallShePeriodWidgetProvider` | `ShePeriodCompactWidget` (`systemMedium`) | Maskot kecil, "Hari ke-N dari M", fase, satu kalimat penyemangat |
| 2x4 lengkap | `MediumShePeriodWidgetProvider` | `ShePeriodFullWidget` (`systemLarge`) | Status besar, maskot, fase, pesan lengkap/dukungan saat telat, tanggal haid berikutnya |

> iOS tidak punya keluarga widget 4x1. Widget ringkas dipetakan ke
> `systemMedium` (memanjang ke samping) dan widget lengkap ke `systemLarge`
> (lebih luas & vertikal).

## 1. Package & sinkronisasi data

`pubspec.yaml` sudah memakai:

```yaml
dependencies:
  home_widget: ^0.10.0
```

Setelah mengubah dependency jalankan:

```bash
flutter pub get
```

Alur datanya:

1. `lib/models/widget_snapshot.dart` membangun snapshot dari `CycleRepository`
   (hari siklus, fase, status telat, maskot, pesan, prediksi haid berikutnya).
2. `lib/services/home_widget_service.dart` menyimpan tiap nilai lewat
   `HomeWidget.saveWidgetData` lalu memanggil `HomeWidget.updateWidget` untuk
   kedua provider Android & kedua `kind` iOS.
3. `HomeShell` memanggil sinkronisasi:
   - saat dashboard pertama dibuka (`initState`),
   - setiap data siklus berubah (`repository.addListener`),
   - saat aplikasi kembali dari background (`AppLifecycleState.resumed`).

Tidak ada langkah tambahan di Dart. Snapshot murni bisa diuji lewat
`test/widget_snapshot_test.dart`.

## 2. Android

Semua konfigurasi sudah terpasang di repo:

```
android/app/src/main/
├── AndroidManifest.xml                       # 2 receiver appwidget
├── kotlin/com/example/she_period/widget/
│   ├── ShePeriodWidgetRenderer.kt            # isi RemoteViews dari data
│   ├── SmallShePeriodWidgetProvider.kt       # widget 1x4
│   └── MediumShePeriodWidgetProvider.kt      # widget 2x4
└── res/
    ├── layout/she_period_widget_small.xml    # layout 1x4
    ├── layout/she_period_widget_medium.xml   # layout 2x4
    ├── drawable/she_period_widget_small_bg.xml
    ├── drawable/she_period_widget_medium_bg.xml
    ├── drawable/she_period_widget_pill_bg.xml
    ├── drawable-nodpi/mascot_*.png           # maskot per fase
    ├── values/strings.xml                    # label & fallback
    └── xml/she_period_widget_*_info.xml      # AppWidgetProviderInfo
```

Cara pakai: build/install aplikasi, buka aplikasi sekali agar data siklus
tersimpan, lalu tambahkan widget "ShePeriod • Ringkas" (1x4) atau
"ShePeriod • Siklus" (2x4) dari launcher.

Catatan teknis:

- `home_widget` menyimpan data di `SharedPreferences` yang sama dengan yang
  dibaca `HomeWidgetProvider` (`widgetData`), jadi widget tetap punya data
  terakhir walau aplikasi belum dibuka setelah ponsel restart.
- `android:updatePeriodMillis="0"` — widget digambar ulang saat aplikasi
  menyinkronkan data; tidak ada polling baterai.
- Ketuk widget untuk membuka `MainActivity`.
- Maskot PNG dibuat dari painter Flutter (`CuteBunnyPainter`) agar identik
  dengan aplikasi. Untuk membuat ulang: render tiap `CyclePhase` ke PNG
  300px (`drawable-nodpi`) dan 120/240/360px (iOS `imageset`).

## 3. iOS (WidgetKit)

File sumber sudah disiapkan di `ios/ShePeriodWidget/`:

```
ShePeriodWidget/
├── ShePeriodWidgetBundle.swift     # @main WidgetBundle
├── ShePeriodWidget.swift           # timeline provider + view compact/full
├── Info.plist                      # NSExtension widgetkit-extension
├── ShePeriodWidget.entitlements    # App Group extension
└── Assets.xcassets/                # mascot_period ... mascot_pms
```

`ios/Runner/Runner.entitlements` juga sudah berisi App Group yang sama.

Karena target extension harus dibuat lewat Xcode, langkah berikut dilakukan
sekali secara manual:

1. Buka `ios/Runner.xcworkspace` di Xcode.
2. **File → New → Target… → Widget Extension**, nama `ShePeriodWidget`,
   matikan "Include Configuration Intent", minimum deployment iOS 15.
   Jika Xcode membuat folder baru, ganti file Swift/Info.plist hasil generate
   dengan file di `ios/ShePeriodWidget/`.
3. Tambahkan `ShePeriodWidget/Assets.xcassets` ke target extension
   (Target Membership hanya extension, bukan Runner).
4. Pilih target **Runner** → Signing & Capabilities → **+ Capability →
   App Groups** → tambahkan `group.com.example.shePeriod`. Ulangi untuk target
   **ShePeriodWidget**. Pastikan `Runner.entitlements` terpasang sebagai
   Code Signing Entitlements milik target Runner (dan file
   `ShePeriodWidget.entitlements` untuk extension).
5. Pastikan `ShePeriodWidgetBundle.swift` menjadi satu-satunya file dengan
   `@main` di extension; jangan menambahkan `@main` di file lain.
6. Jalankan `pod install` (dari `ios/`) lalu build & run aplikasi ke perangkat
   atau simulator. Buka aplikasi sekali supaya data tersimpan, lalu tambahkan
   widget ShePeriod dari layar utama.
7. Nama `kind` harus tetap:
   - `ShePeriodCompactWidget` (systemMedium)
   - `ShePeriodFullWidget` (systemLarge)

Keduanya cocok dengan `HomeWidgetService.iosCompactKind` / `iosFullKind`.
App Group harus sama dengan `HomeWidgetService.iosAppGroupId`; kalau bundle ID
atau grup diganti, ubah di tiga tempat: `home_widget_service.dart`,
`ShePeriodWidget.swift`, dan kedua file `.entitlements`.

Widget iOS memakai `Timeline` yang di-reload saat aplikasi menyinkronkan data,
plus refresh otomatis setelah tengah malam agar tanggal tetap segar.

## 4. Kunci data antar platform

| Key | Tipe | Contoh |
| --- | --- | --- |
| `widget_cycle_day` | int | `14` |
| `widget_cycle_length` | int | `28` |
| `widget_late_days` | int | `0` |
| `widget_is_late` | bool | `false` |
| `widget_phase` | string | `follicular` |
| `widget_phase_label` | string | `Fase Folikuler` / `Menunggu Haid` |
| `widget_status` | string | `Hari ke-14 dari 28 hari` / `Telat 3 hari` |
| `widget_short_message` | string | `Semangat ya hari ini! 💕` |
| `widget_message` | string | pesan fase / dukungan saat telat |
| `widget_next_period` | string | `20 Desember 2026` |
| `widget_mascot` | string | `mascot_follicular` |

Semua nilai punya fallback di native, jadi widget tetap tampil manis sebelum
aplikasi pernah dibuka.

## 5. Verifikasi

```bash
flutter analyze
flutter test
flutter build apk --debug
```

Build APK memvalidasi manifest, resource XML, dan kompilasi Kotlin widget.
Kompilasi extension iOS perlu dilakukan di Xcode setelah langkah target di atas.
