import Foundation
import SubbarCore

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: subbar-statusline <Claude Code folder>\n".utf8))
    exit(64)
}

let install = ClaudeCodeInstall(location: CommandLine.arguments[1])
do {
    let input = try FileHandle.standardInput.readToEnd() ?? Data()
    print(try install.record(input))
} catch {
    FileHandle.standardError.write(Data("subbar-statusline: \(error.localizedDescription)\n".utf8))
    exit(1)
}
