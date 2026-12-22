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

@Test func undoPutsFilesBackWithoutOverwriting() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("polymac-undo-\(UUID().uuidString)")
    let src = root.appendingPathComponent("src"), dst = root.appendingPathComponent("dst")
    for folder in [src, dst] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
    defer { try? FileManager.default.removeItem(at: root) }
    func write(_ text: String, _ url: URL) throws { try Data(text.utf8).write(to: url) }
    func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }
    for name in ["a.txt", "b.txt", "c.txt"] { try write(name, src.appendingPathComponent(name)) }
    try write("old", dst.appendingPathComponent("a.txt")) // a는 "a (2).txt"로 옮겨진다
    let moved = CutMove.perform(CutMove.plan(["a.txt", "b.txt", "c.txt"].map { src.appendingPathComponent($0) }, into: dst))
    #expect(moved.done.count == 3)

    try write("new", src.appendingPathComponent("b.txt")) // 원래 자리에 새 파일이 생김
    try FileManager.default.removeItem(at: dst.appendingPathComponent("c.txt")) // 옮긴 뒤 지움
    let undo = CutMove.perform(CutMove.undoPlan(moved.done))
    #expect(undo.moved == 2 && undo.failed == 1)
    #expect(try read(src.appendingPathComponent("a.txt")) == "a.txt") // 원래 이름으로
    #expect(try read(src.appendingPathComponent("b.txt")) == "new")
    #expect(try read(src.appendingPathComponent("b (2).txt")) == "b.txt")
    #expect(try read(dst.appendingPathComponent("a.txt")) == "old")
    #expect(CutMove.stillUndoable(moved.done, after: undo).isEmpty) // 지운 파일은 다시 권하지 않는다
}

@Test func failedUndoCanBeRetried() {
    let moves = ["a", "b"].map { CutMove.Move(from: URL(fileURLWithPath: "/src/\($0)"), to: URL(fileURLWithPath: "/dst/\($0)")) }
    let undo = CutMove.Outcome(moved: 1, failed: 1, done: [CutMove.Move(from: moves[0].to, to: moves[0].from)])
    #expect(CutMove.stillUndoable(moves, after: undo) { _ in true } == [moves[1]])
}
