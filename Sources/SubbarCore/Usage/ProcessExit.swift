import Foundation

extension Process {
    var exitStatus: Int32? {
        guard isRunning else { return terminationStatus }
        #if os(Linux)
        var info = siginfo_t()
        guard waitid(P_PID, id_t(processIdentifier), &info, WEXITED | WNOHANG | WNOWAIT) == 0,
              info._sifields._sigchld.si_pid == processIdentifier
        else { return nil }
        return info._sifields._sigchld.si_status
        #else
        return nil
        #endif
    }
}
