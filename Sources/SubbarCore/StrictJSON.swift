import Foundation

enum StrictJSON {
    static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) throws -> Value {
        guard !hasTrailingComma(data) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: [], debugDescription: "The JSON has a trailing comma"))
        }
        return try JSONDecoder().decode(type, from: data)
    }

    private static func hasTrailingComma(_ data: Data) -> Bool {
        var isInString = false
        var isEscaped = false
        var previous: UInt8 = 0
        for byte in data {
            if isInString {
                if isEscaped {
                    isEscaped = false
                } else if byte == UInt8(ascii: "\\") {
                    isEscaped = true
                } else if byte == UInt8(ascii: "\"") {
                    isInString = false
                }
                continue
            }
            switch byte {
            case UInt8(ascii: " "), UInt8(ascii: "\n"), UInt8(ascii: "\r"), UInt8(ascii: "\t"):
                continue
            case UInt8(ascii: "]"), UInt8(ascii: "}"):
                if previous == UInt8(ascii: ",") { return true }
            case UInt8(ascii: "\""):
                isInString = true
            default:
                break
            }
            previous = byte
        }
        return false
    }
}
