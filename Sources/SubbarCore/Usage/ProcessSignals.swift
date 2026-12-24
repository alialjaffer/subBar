import Foundation

enum ProcessSignals {
    static func ignoreBrokenPipes(on writer: FileHandle) {
        #if os(Linux)
        signal(SIGPIPE, SIG_IGN)
        #else
        _ = fcntl(writer.fileDescriptor, F_SETNOSIGPIPE, 1)
        #endif
    }

    static func withDefaultMask<Value>(_ spawn: () throws -> Value) rethrows -> Value {
        #if os(Linux)
        var all = sigset_t()
        var previous = sigset_t()
        sigfillset(&all)
        pthread_sigmask(SIG_UNBLOCK, &all, &previous)
        defer { pthread_sigmask(SIG_SETMASK, &previous, nil) }
        #endif
        return try spawn()
    }
}
