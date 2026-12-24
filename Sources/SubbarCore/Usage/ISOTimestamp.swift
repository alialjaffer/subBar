import Foundation

extension Date {
    init(isoTimestamp text: String) throws {
        self = try Date.ISO8601FormatStyle(includingFractionalSeconds: text.contains(".")).parse(text)
    }
}
