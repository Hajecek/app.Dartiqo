import XCTest
@testable import Dartiqo

/// Souběžné požadavky, když server neodpovídá: výměna relace nesmí shodit aplikaci.
final class APIConnectionTests: XCTestCase {
    func testParallelFailuresDoNotCrashOnReplacedSession() async {
        // Na portu 1 nic neposlouchá: každý požadavek hned selže a relace se vymění.
        let request = URLRequest(url: URL(string: "http://127.0.0.1:1/")!)
        let failures = await withTaskGroup(of: URLError.Code?.self) { group in
            for _ in 0..<400 {
                group.addTask {
                    do {
                        _ = try await APIConnection.shared.data(for: request)
                        return nil
                    } catch { return (error as? URLError)?.code }
                }
            }
            var codes: [URLError.Code?] = []
            for await code in group { codes.append(code) }
            return codes
        }
        XCTAssertEqual(failures.count, 400)
        // Výměna relace kvůli jednomu požadavku nesmí zrušit ostatní.
        XCTAssertFalse(failures.contains(.cancelled))
        XCTAssertFalse(failures.contains(nil))
    }
}
