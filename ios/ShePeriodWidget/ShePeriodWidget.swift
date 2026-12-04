import SwiftUI
import WidgetKit

/// App Group yang sama dengan `HomeWidgetService.iosAppGroupId` di Dart.
/// Aktifkan capability App Groups untuk app utama & extension di Xcode.
private let appGroupId = "group.com.example.shePeriod"

/// Kunci data yang sama dengan `HomeWidgetSnapshot` (Dart).
private enum WidgetKeys {
  static let cycleDay = "widget_cycle_day"
  static let cycleLength = "widget_cycle_length"
  static let phaseLabel = "widget_phase_label"
  static let status = "widget_status"
  static let shortMessage = "widget_short_message"
  static let message = "widget_message"
  static let nextPeriod = "widget_next_period"
  static let mascot = "widget_mascot"
  static let days = "widget_days"
}

private enum Palette {
  static let cream = Color(red: 1.0, green: 0.984, blue: 0.988)
  static let blush = Color(red: 1.0, green: 0.843, blue: 0.894)
  static let deepRose = Color(red: 0.831, green: 0.341, blue: 0.494)
  static let ink = Color(red: 0.431, green: 0.267, blue: 0.325)
  static let inkSoft = Color(red: 0.667, green: 0.502, blue: 0.565)
  static let lavender = Color(red: 0.906, green: 0.867, blue: 1.0)
  static let lavenderInk = Color(red: 0.357, green: 0.294, blue: 0.541)
}

private let knownMascots: Set<String> = [
  "mascot_period",
  "mascot_follicular",
  "mascot_ovulation",
  "mascot_luteal",
  "mascot_pms",
]

private func validatedMascot(_ raw: String?) -> String {
  guard let raw, knownMascots.contains(raw) else { return "mascot_follicular" }
  return raw
}

/// Satu hari dari tabel `widget_days` yang dikirim Flutter.
///
/// Tabel ini membuat widget tetap akurat saat hari berganti walau aplikasi
/// tidak dibuka: timeline memilih entri yang tanggalnya sama dengan hari ini.
struct ShePeriodDaySnapshot {
  let dateKey: String
  let cycleDay: Int
  let phaseLabel: String
  let status: String
  let shortMessage: String
  let message: String
  let mascot: String

  init?(json: [String: Any]) {
    guard let key = json["date"] as? String, !key.isEmpty else { return nil }
    dateKey = key
    cycleDay = json["cycle_day"] as? Int ?? 1
    phaseLabel = json["phase_label"] as? String ?? "Fase Folikuler"
    status = json["status"] as? String ?? "Hari ke-1 dari 28 hari"
    shortMessage = json["short_message"] as? String ?? "Semangat ya hari ini! 💕"
    message = json["message"] as? String ?? "Jangan lupa minum air hangat ya 🍵"
    mascot = validatedMascot(json["mascot"] as? String)
  }
}

/// Pembacaan data bersama (App Group) untuk app & widget extension.
private enum WidgetStore {
  static let defaults = UserDefaults(suiteName: appGroupId)

  static let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter
  }()

  /// Sama dengan format `HomeWidgetDaySnapshot.dateKeyOf` di Dart.
  static func dateKey(_ date: Date) -> String {
    dateFormatter.string(from: date)
  }

  /// Tabel hari terkirim; kosong kalau aplikasi belum pernah sinkron.
  static func days() -> [ShePeriodDaySnapshot] {
    guard let raw = defaults?.string(forKey: WidgetKeys.days),
          let data = raw.data(using: .utf8),
          let json = try? JSONSerialization.jsonObject(with: data),
          let items = json as? [[String: Any]]
    else { return [] }
    return items.compactMap(ShePeriodDaySnapshot.init(json:))
  }
}

struct ShePeriodEntry: TimelineEntry {
  let date: Date
  let cycleDay: Int
  let cycleLength: Int
  let phaseLabel: String
  let status: String
  let shortMessage: String
  let message: String
  let nextPeriod: String?
  let mascot: String

  static let placeholder = ShePeriodEntry(
    date: Date(),
    cycleDay: 14,
    cycleLength: 28,
    phaseLabel: "Fase Folikuler",
    status: "Hari ke-14 dari 28 hari",
    shortMessage: "Semangat ya hari ini! 💕",
    message: "Energi mulai naik nih, waktu yang enak buat jalan-jalan 🌸",
    nextPeriod: "20 Desember 2026",
    mascot: "mascot_follicular"
  )

  /// Gabungkan entri tabel harian (paling akurat) dengan nilai terakhir
  /// yang ditulis Flutter sebagai fallback.
  static func make(
    at date: Date,
    day: ShePeriodDaySnapshot?,
    defaults: UserDefaults?
  ) -> ShePeriodEntry {
    let storedDay = defaults?.integer(forKey: WidgetKeys.cycleDay) ?? 0
    let storedLength = defaults?.integer(forKey: WidgetKeys.cycleLength) ?? 0

    return ShePeriodEntry(
      date: date,
      cycleDay: day?.cycleDay ?? (storedDay > 0 ? storedDay : 1),
      cycleLength: storedLength > 0 ? storedLength : 28,
      phaseLabel: day?.phaseLabel
        ?? defaults?.string(forKey: WidgetKeys.phaseLabel) ?? "Fase Folikuler",
      status: day?.status
        ?? defaults?.string(forKey: WidgetKeys.status) ?? "Hari ke-1 dari 28 hari",
      shortMessage: day?.shortMessage
        ?? defaults?.string(forKey: WidgetKeys.shortMessage)
        ?? "Semangat ya hari ini! 💕",
      message: day?.message
        ?? defaults?.string(forKey: WidgetKeys.message)
        ?? "Jangan lupa minum air hangat ya 🍵",
      nextPeriod: defaults?.string(forKey: WidgetKeys.nextPeriod),
      mascot: day?.mascot
        ?? validatedMascot(defaults?.string(forKey: WidgetKeys.mascot))
    )
  }

  /// Baca data hari ini dari App Group.
  static func load() -> ShePeriodEntry {
    let now = Date()
    let key = WidgetStore.dateKey(now)
    return make(
      at: now,
      day: WidgetStore.days().first { $0.dateKey == key },
      defaults: WidgetStore.defaults
    )
  }
}

struct ShePeriodTimelineProvider: TimelineProvider {
  func placeholder(in context: Context) -> ShePeriodEntry {
    .placeholder
  }

  func getSnapshot(
    in context: Context,
    completion: @escaping (ShePeriodEntry) -> Void
  ) {
    completion(context.isPreview ? .placeholder : .load())
  }

  func getTimeline(
    in context: Context,
    completion: @escaping (Timeline<ShePeriodEntry>) -> Void
  ) {
    let defaults = WidgetStore.defaults
    let days = WidgetStore.days()
    let calendar = Calendar.current
    let now = Date()
    let startOfToday = calendar.startOfDay(for: now)

    var entries: [ShePeriodEntry] = [
      ShePeriodEntry.make(
        at: now,
        day: days.first { $0.dateKey == WidgetStore.dateKey(now) },
        defaults: defaults
      ),
    ]

    // Entri untuk 7 hari berikutnya (pukul 00:10) supaya widget berganti hari
    // sendiri tanpa menunggu aplikasi dibuka. Membuka aplikasi tetap memuat
    // ulang timeline lewat `HomeWidget.updateWidget`.
    for offset in 1...7 {
      guard let midnight = calendar.date(
        byAdding: .day,
        value: offset,
        to: startOfToday
      ),
        midnight > now
      else { continue }
      let entryDate = midnight.addingTimeInterval(10 * 60)
      entries.append(
        ShePeriodEntry.make(
          at: entryDate,
          day: days.first { $0.dateKey == WidgetStore.dateKey(entryDate) },
          defaults: defaults
        )
      )
    }

    completion(Timeline(entries: entries, policy: .atEnd))
  }
}

private extension View {
  @ViewBuilder
  func shePeriodBackground<Background: View>(_ background: Background) -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      containerBackground(for: .widget) {
        background
      }
    } else {
      self.background(background)
    }
  }
}

// MARK: - 1x4 ringkas (iOS: systemMedium)

struct ShePeriodCompactView: View {
  let entry: ShePeriodEntry

  var body: some View {
    HStack(spacing: 12) {
      Image(entry.mascot)
        .resizable()
        .scaledToFit()
        .frame(width: 46, height: 46)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 3) {
        Text(entry.status)
          .font(.system(size: 17, weight: .bold, design: .rounded))
          .foregroundColor(Palette.deepRose)
          .lineLimit(1)
          .minimumScaleFactor(0.8)

        Text(entry.shortMessage)
          .font(.system(size: 12, weight: .medium, design: .rounded))
          .foregroundColor(Palette.inkSoft)
          .lineLimit(1)
      }

      Spacer(minLength: 0)

      Text(entry.phaseLabel)
        .font(.system(size: 10, weight: .semibold, design: .rounded))
        .foregroundColor(Palette.lavenderInk)
        .lineLimit(1)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(Palette.lavender))
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
    .shePeriodBackground(Palette.cream)
  }
}

// MARK: - 2x4 lengkap (iOS: systemLarge)

struct ShePeriodFullView: View {
  let entry: ShePeriodEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .center, spacing: 12) {
        Image(entry.mascot)
          .resizable()
          .scaledToFit()
          .frame(width: 64, height: 64)
          .accessibilityHidden(true)

        VStack(alignment: .leading, spacing: 5) {
          Text(entry.status)
            .font(.system(size: 24, weight: .bold, design: .rounded))
            .foregroundColor(Palette.deepRose)
            .lineLimit(2)
            .minimumScaleFactor(0.75)

          Text(entry.phaseLabel)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundColor(Palette.lavenderInk)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Capsule().fill(Palette.lavender))
        }

        Spacer(minLength: 0)
      }

      Text(entry.message)
        .font(.system(size: 14, weight: .regular, design: .rounded))
        .foregroundColor(Palette.ink)
        .lineLimit(5)
        .fixedSize(horizontal: false, vertical: true)

      Spacer(minLength: 0)

      HStack(spacing: 6) {
        Image(systemName: "moon.stars.fill")
          .font(.system(size: 11))
          .foregroundColor(Palette.deepRose)

        Text(nextPeriodLabel)
          .font(.system(size: 11, weight: .medium, design: .rounded))
          .foregroundColor(Palette.inkSoft)
          .lineLimit(1)
      }
    }
    .padding(18)
    .shePeriodBackground(
      LinearGradient(
        colors: [Palette.cream, Palette.blush.opacity(0.55)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
    )
  }

  private var nextPeriodLabel: String {
    guard let next = entry.nextPeriod, !next.isEmpty else {
      return "Haid berikutnya segera datang 🌙"
    }
    return "Haid berikutnya • \(next)"
  }
}

// MARK: - Widget

struct ShePeriodCompactWidget: Widget {
  /// Harus sama dengan `HomeWidgetService.iosCompactKind` di Dart.
  static let kind = "ShePeriodCompactWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: Self.kind, provider: ShePeriodTimelineProvider()) {
      entry in
      ShePeriodCompactView(entry: entry)
    }
    .configurationDisplayName("ShePeriod Ringkas")
    .description("Hari siklus, maskot kecil, dan penyemangat singkat.")
    .supportedFamilies([.systemMedium])
  }
}

struct ShePeriodFullWidget: Widget {
  /// Harus sama dengan `HomeWidgetService.iosFullKind` di Dart.
  static let kind = "ShePeriodFullWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: Self.kind, provider: ShePeriodTimelineProvider()) {
      entry in
      ShePeriodFullView(entry: entry)
    }
    .configurationDisplayName("ShePeriod Siklus")
    .description("Status siklus lengkap, maskot, dan penyemangat harian.")
    .supportedFamilies([.systemLarge])
  }
}
