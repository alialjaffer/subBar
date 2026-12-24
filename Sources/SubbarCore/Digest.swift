import Foundation
#if os(Linux)
import CLibSecret
#else
import CryptoKit
#endif

enum Digest {
    static func sha256(_ text: String) -> String {
        #if os(Linux)
        let digest = g_compute_checksum_for_string(G_CHECKSUM_SHA256, text, -1)!
        defer { g_free(digest) }
        return String(cString: digest)
        #else
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
        #endif
    }
}
