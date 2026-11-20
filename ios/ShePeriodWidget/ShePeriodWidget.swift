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

  /// Baca data yang disimpan Flutter lewat `home_widget`.
  static func load() -> ShePeriodEntry {
    let defaults = UserDefaults(suiteName: appGroupId)

    let day = defaults?.integer(forKey: WidgetKeys.cycleDay) ?? 0
    let length = defaults?.integer(forKey: WidgetKeys.cycleLength) ?? 0
    let rawMascot = defaults?.string(forKey: WidgetKeys.mascot) ?? ""
    let mascot = knownMascots.contains(rawMascot) ? rawMascot : "mascot_follicular"

    return ShePeriodEntry(
      date: Date(),
      cycleDay: day > 0 ? day : 1,
      cycleLength: length > 0 ? length : 28,
      phaseLabel: defaults?.string(forKey: WidgetKeys.phaseLabel) ?? "Fase Folikuler",
      status: defaults?.string(forKey: WidgetKeys.status)
        ?? "Hari ke-1 dari 28 hari",
      shortMessage: defaults?.string(forKey: WidgetKeys.shortMessage)
        ?? "Semangat ya hari ini! 💕",
      message: defaults?.string(forKey: WidgetKeys.message)
        ?? "Jangan lupa minum air hangat ya 🍵",
      nextPeriod: defaults?.string(forKey: WidgetKeys.nextPeriod),
      mascot: mascot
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
    let entry = ShePeriodEntry.load()
    // Segarkan lagi setelah tengah malam supaya sapaan & tanggal ikut baru.
    let nextRefresh = Calendar.current.nextDate(
      after: Date(),
      matching: DateComponents(hour: 0, minute: 10),
      matchingPolicy: .nextTime
    ) ?? Date().addingTimeInterval(6 * 60 * 60)

    completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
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
