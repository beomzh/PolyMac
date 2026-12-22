import Foundation

/// 잘라낸 파일을 PolyMac이 직접 옮긴다 (mv와 같다).
/// Finder의 "여기로 항목 이동"(⌥⌘V)은 Google Drive·OneDrive 같은 클라우드 폴더가 끼면 경고음만 내고 거부한다.
/// 그럴 때만 쓰고, 일반 폴더끼리는 ⌘Z로 되돌릴 수 있는 Finder의 이동을 그대로 쓴다.
enum CutMove {
    struct Move: Equatable {
        let from: URL
        let to: URL
    }

    struct Plan: Equatable {
        var moves: [Move] = []
        /// 이미 그 폴더에 있거나, 폴더를 자기 안으로 옮기려는 것
        var skipped = 0
    }

    struct Outcome: Equatable {
        var moved = 0
        var failed = 0
        var skipped = 0
        /// 실제로 옮긴 것 (되돌리기용)
        var done: [Move] = []
        /// 첫 번째 실패 이유 (알림에만 보이고 로그에는 남기지 않는다)
        var firstError: String?
        /// 첫 번째 실패의 오류 코드 (예: NSCocoaErrorDomain 513 / POSIX 1). 이름이 없어 로그에 남겨도 된다.
        var firstErrorCode: String?
    }

    /// 클라우드 저장소(File Provider: Google Drive, OneDrive, Dropbox 등, iCloud Drive) 안인지
    static func isCloud(_ url: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> Bool {
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        let roots = ["Library/CloudStorage", "Library/Mobile Documents"].map {
            home.appendingPathComponent($0).standardizedFileURL.resolvingSymlinksInPath().path + "/"
        }
        return roots.contains { path.hasPrefix($0) }
    }

    /// Finder가 거부하는 이동이라 직접 옮겨야 하는지
    static func needsOwnMove(_ sources: [URL], into folder: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> Bool {
        isCloud(folder, home: home) || sources.contains { isCloud($0, home: home) }
    }

    /// 옮길 자리. 같은 이름이 있으면 "이름 (2).확장자" (docs/SECURITY.md 4: 덮어쓰지 않는다).
    static func plan(_ sources: [URL], into folder: URL, exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }) -> Plan {
        var plan = Plan()
        let target = folder.standardizedFileURL
        var taken = Set<String>()
        for source in sources.map(\.standardizedFileURL) {
            let parent = source.deletingLastPathComponent().standardizedFileURL
            if parent.path == target.path || Array(target.pathComponents.prefix(source.pathComponents.count)) == source.pathComponents {
                plan.skipped += 1
                continue
            }
            let candidate = freeURL(source.lastPathComponent, in: target) { exists($0) || taken.contains($0.path) }
            taken.insert(candidate.path)
            plan.moves.append(Move(from: source, to: candidate))
        }
        return plan
    }

    /// folder 안에서 비어 있는 이름. 차 있으면 "이름 (2).확장자"부터 센다.
    private static func freeURL(_ name: String, in folder: URL, taken: (URL) -> Bool) -> URL {
        let ext = (name as NSString).pathExtension
        let base = ext.isEmpty ? name : String(name.dropLast(ext.count + 1))
        var candidate = folder.appendingPathComponent(name)
        var number = 2
        while taken(candidate) {
            candidate = folder.appendingPathComponent("\(base) (\(number))" + (ext.isEmpty ? "" : ".\(ext)"))
            number += 1
        }
        return candidate
    }

    /// 옮긴 것을 원래 폴더로 되돌리는 계획. 원래 자리에 그새 다른 파일이 생겼으면 덮어쓰지 않고 "이름 (2)"로.
    static func undoPlan(_ done: [Move], exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }) -> Plan {
        var plan = Plan()
        var taken = Set<String>()
        for move in done {
            let back = freeURL(move.from.lastPathComponent, in: move.from.deletingLastPathComponent()) { exists($0) || taken.contains($0.path) }
            taken.insert(back.path)
            plan.moves.append(Move(from: move.to, to: back))
        }
        return plan
    }

    /// 되돌리지 못했지만 옮긴 자리에 아직 있어 다시 해 볼 수 있는 것
    static func stillUndoable(_ done: [Move], after undo: Outcome, exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }) -> [Move] {
        let restored = Set(undo.done.map(\.from.path))
        return done.filter { !restored.contains($0.to.path) && exists($0.to) }
    }

    /// 계획대로 옮긴다. 다른 디스크로 옮기면 복사 후 지우므로 오래 걸릴 수 있어 메인 스레드에서 부르지 않는다.
    static func perform(_ plan: Plan, fileManager: FileManager = .default) -> Outcome {
        var outcome = Outcome(skipped: plan.skipped)
        for move in plan.moves {
            do {
                try fileManager.moveItem(at: move.from, to: move.to)
                outcome.moved += 1
                outcome.done.append(move)
            } catch {
                outcome.failed += 1
                if outcome.firstError == nil {
                    outcome.firstError = error.localizedDescription
                    let ns = error as NSError
                    let underlying = (ns.userInfo[NSUnderlyingErrorKey] as? NSError).map { " / \($0.domain) \($0.code)" } ?? ""
                    outcome.firstErrorCode = "\(ns.domain) \(ns.code)\(underlying)"
                }
            }
        }
        return outcome
    }
}
