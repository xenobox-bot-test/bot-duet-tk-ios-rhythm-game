import SwiftUI
import WidgetKit

@main
struct RhythmDodgeWidgets: WidgetBundle {
    var body: some Widget {
        DailyWidget()
        WeeklyWidget()
        PickWidget()
    }
}
