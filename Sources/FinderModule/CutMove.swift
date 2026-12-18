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
            let name = source.lastPathComponent
            let ext = source.pathExtension
            let base = ext.isEmpty ? name : String(name.dropLast(ext.count + 1))
            var candidate = target.appendingPathComponent(name)
            var number = 2
            while exists(candidate) || taken.contains(candidate.path) {
                let numbered = "\(base) (\(number))" + (ext.isEmpty ? "" : ".\(ext)")
                candidate = target.appendingPathComponent(numbered)
                number += 1
            }
            taken.insert(candidate.path)
            plan.moves.append(Move(from: source, to: candidate))
        }
        return plan
    }

    /// 계획대로 옮긴다. 다른 디스크로 옮기면 복사 후 지우므로 오래 걸릴 수 있어 메인 스레드에서 부르지 않는다.
    static func perform(_ plan: Plan, fileManager: FileManager = .default) -> Outcome {
        var outcome = Outcome(skipped: plan.skipped)
        for move in plan.moves {
            do {
                try fileManager.moveItem(at: move.from, to: move.to)
                outcome.moved += 1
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
