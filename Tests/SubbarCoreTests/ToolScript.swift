import Foundation

enum ToolScript {
    static func write(_ script: String, to file: URL) throws {
        let writer = Process()
        writer.executableURL = URL(filePath: "/bin/sh")
        writer.arguments = ["-c", #"printf '%s' "$1" > "$0" && chmod 755 "$0""#, file.path, "#!/bin/bash\n" + script]
        try writer.run()
        writer.waitUntilExit()
        guard writer.terminationStatus == 0 else { throw CocoaError(.fileWriteUnknown) }
    }
}
