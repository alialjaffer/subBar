import Foundation

public enum HomeCurrency {
    private static let systemZoneTable = URL(filePath: "/usr/share/zoneinfo/zone.tab")

    public static func detect(timeZone: TimeZone = .current, locale: Locale = .current) -> String {
        let table = (try? String(contentsOf: systemZoneTable, encoding: .utf8)) ?? ""
        return detect(timeZone: timeZone, locale: locale, zoneTable: table)
    }

    static func detect(timeZone: TimeZone, locale: Locale, zoneTable: String) -> String {
        region(of: timeZone, in: zoneTable).flatMap(currency(ofRegion:))
            ?? locale.currency?.identifier ?? "USD"
    }

    private static func region(of timeZone: TimeZone, in zoneTable: String) -> String? {
        for line in zoneTable.split(separator: "\n") where !line.hasPrefix("#") {
            let columns = line.split(separator: "\t")
            if columns.count >= 3, columns[2] == timeZone.identifier { return String(columns[0]) }
        }
        return nil
    }

    private static func currency(ofRegion region: String) -> String? {
        Locale(identifier: "en_\(region)").currency?.identifier
    }
}
