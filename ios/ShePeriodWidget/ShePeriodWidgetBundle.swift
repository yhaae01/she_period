import SwiftUI
import WidgetKit

@main
struct ShePeriodWidgetBundle: WidgetBundle {
  var body: some Widget {
    ShePeriodCompactWidget()
    ShePeriodFullWidget()
  }
}
