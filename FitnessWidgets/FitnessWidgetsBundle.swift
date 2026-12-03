import WidgetKit
import SwiftUI

@main
struct FitnessWidgetsBundle: WidgetBundle {
    var body: some Widget {
        WaterActivityWidget()
        WorkoutActivityWidget()
        QuickLogWidget()
    }
}
