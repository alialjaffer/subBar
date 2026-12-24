import SubbarWidgetUI
import SwiftUI
import WidgetKit

@main
struct SubbarWidgetBundle: WidgetBundle {
    var body: some Widget {
        ChargesWidget()
        LimitsWidget()
    }
}
