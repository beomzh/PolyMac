import Foundation
import Testing
@testable import FinderModule

private let home = URL(fileURLWithPath: "/Users/test")

@Test func cloudFoldersNeedOwnMove() {
    let downloads = home.appendingPathComponent("Downloads/a.pdf")
    let drive = home.appendingPathComponent("Library/CloudStorage/GoogleDrive-x/My Drive/Work", isDirectory: true)
    let icloud = home.appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs/a.pdf")
    #expect(CutMove.needsOwnMove([downloads], into: drive, home: home))
    #expect(CutMove.needsOwnMove([icloud], into: home.appendingPathComponent("Desktop"), home: home)) // 클라우드에서 꺼낼 때도
    #expect(!CutMove.needsOwnMove([downloads], into: home.appendingPathComponent("Documents"), home: home)) // 일반 폴더끼리는 Finder
    #expect(!CutMove.isCloud(home.appendingPathComponent("Library/CloudStorageX/a"), home: home))
}

@Test func planKeepsBothNamesAndSkipsSameFolder() {
    let folder = URL(fileURLWithPath: "/dst", isDirectory: true)
    let existing: Set<String> = ["/dst/a.pdf", "/dst/a (2).pdf", "/dst/notes"]
    let plan = CutMove.plan([
        URL(fileURLWithPath: "/src/a.pdf"), URL(fileURLWithPath: "/other/a.pdf"), URL(fileURLWithPath: "/src/notes"),
        URL(fileURLWithPath: "/dst/b.txt"), // 이미 그 폴더
        URL(fileURLWithPath: "/"), // 자기 안으로
    ], into: folder) { existing.contains($0.path) }
    #expect(plan.moves.map(\.to.path) == ["/dst/a (3).pdf", "/dst/a (4).pdf", "/dst/notes (2)"])
    #expect(plan.skipped == 2)
}

@Test func performMovesFilesLikeMv() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("polymac-cut-\(UUID().uuidString)")
    let src = root.appendingPathComponent("src"), dst = root.appendingPathComponent("dst")
    try FileManager.default.createDirectory(at: src.appendingPathComponent("folder"), withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: dst, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    try Data("1".utf8).write(to: src.appendingPathComponent("a.txt"))
    try Data("old".utf8).write(to: dst.appendingPathComponent("a.txt"))
    let plan = CutMove.plan([src.appendingPathComponent("a.txt"), src.appendingPathComponent("folder"), src.appendingPathComponent("gone.txt")], into: dst)
    let outcome = CutMove.perform(plan)
    #expect(outcome.moved == 2 && outcome.failed == 1 && outcome.firstError != nil)
    #expect(try String(contentsOf: dst.appendingPathComponent("a (2).txt"), encoding: .utf8) == "1")
    #expect(try String(contentsOf: dst.appendingPathComponent("a.txt"), encoding: .utf8) == "old") // 덮어쓰지 않는다
    #expect(FileManager.default.fileExists(atPath: dst.appendingPathComponent("folder").path))
    #expect(!FileManager.default.fileExists(atPath: src.appendingPathComponent("a.txt").path))
}

@MainActor @Test func moveMessageSaysWhatHappened() {
    #expect(FinderModule.moveMessage(CutMove.Outcome(moved: 3)).contains("3"))
    #expect(FinderModule.moveMessage(CutMove.Outcome(moved: 1, failed: 2, firstError: "denied")).contains("denied"))
    #expect(FinderModule.moveMessage(CutMove.Outcome(skipped: 1)) != FinderModule.moveMessage(CutMove.Outcome(moved: 1)))
}

@MainActor @Test func readOnlyMessageNamesMyDrive() {
    #expect(FinderModule.readOnlyMessage.contains("Drive"))
}
