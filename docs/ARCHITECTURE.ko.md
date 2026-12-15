# PolyMac 아키텍처

[English](ARCHITECTURE.md) · **한국어**

## 1. 전체 구조

```
┌──────────────────────── PolyMac.app (메뉴바, LSUIElement) ─────────────────────────┐
│  PolyMacCore                                                                        │
│   ├─ ModuleRegistry   : 모듈 등록·활성화·비활성화 (설정에 따라 lazy init)          │
│   ├─ HotkeyCenter     : 전역 단축키 등록 + 충돌 감지 (Carbon RegisterEventHotKey)  │
│   ├─ EventTapHub      : CGEventTap 1개를 모든 모듈이 공유 (탭 여러 개 = 지연 증가) │
│   ├─ PermissionCenter : 접근성/화면녹화/자동화/전체디스크 상태 조회·안내           │
│   └─ Settings / Log   : UserDefaults + os.Logger (subsystem 단위)                 │
│                                                                                   │
│  상주 모듈 (in-process, 켜져 있을 때만 init)                                       │
│   ├─ WindowModule    : AXUIElement 창 조작                                         │
│   ├─ CaptureModule   : 오버레이·핀·마크업  ──→ OCRModule (첫 호출 시 lazy load)    │
│   ├─ FinderModule    : ⌘X 리매핑, 지정 폴더 보내기                                 │
│   ├─ ClipboardModule : 히스토리 저장·검색·고정 (암호화 JSON + 이미지 파일)         │
│   ├─ NormalizeModule : FSEvents 감시 → NFD 파일명 NFC 변환, 클립보드 정규화        │
│   ├─ KeyboardModule  : 키보드별 키 변경, UserKeyMapping 사용 (이벤트 탭 없음)      │
│   └─ OrganizeModule  : 같은 FSEvents 이벤트 → 사용자 규칙 엔진 → 이동/태그/휴지통   │
└───────────────────────────────────────────────────────────────────────────────────┘
        │ App Group (공유 설정)                 │ 열 때만 실행 (NSWorkspace.open)
        ▼                                       ▼
┌─ PolyMacFinderSync.appex ─┐          ┌─ PolyMacUninstaller.app ─────────────┐
│ Finder 툴바/우클릭 메뉴  │          │ 별도 프로세스, 창 닫으면 종료        │
│ (터미널 열기, 경로 복사) │          │ 스캐너 + 결과 UI, 관리자 작업은      │
│ Finder가 프로세스 관리   │          │ 인증 대화상자로 1회 권한 상승        │
└─────────────────────────┘          └────────────────────────────────────┘
```

## 2. 모듈 설계

### 2.1 왜 "동적 플러그인(.bundle) 로드"가 아닌가

macOS에서 런타임에 `.bundle`을 로드하는 플러그인 구조도 가능하지만:
- Hardened Runtime(라이브러리 검증) 환경에서 서명이 다른 번들 로드는 막히거나(`library validation`) 예외 entitlement가 필요 → 보안 약화
- 한 번 로드한 Mach-O는 언로드가 사실상 안 됨 → "끄면 메모리 0"을 달성 못함

그래서 **두 가지 방식을 섞는다**:

| 방식 | 대상 | 끄면 |
|---|---|---|
| **컴파일 포함 + lazy 활성화** | 자주 쓰는 경량 모듈 (Window, Capture, Finder, OCR) | 객체 생성 안 됨, 코드 페이지는 디스크에 있고 메모리엔 거의 안 올라옴 |
| **잠깐 쓰는 일꾼 프로세스** | 큰 모델을 읽는 일: OCR 글자·표 인식 (`OCRWorker`) | 마지막 요청 60초 뒤 일꾼이 끝나고, 모델 메모리가 시스템으로 돌아감 |
| **별도 프로세스 (on-demand)** | 무겁고 드물게 쓰는 모듈 (Uninstaller, 향후 녹화 등) | 프로세스 자체가 없음 = 진짜 0 |

### 2.2 모듈 계약

```swift
public protocol PolyMacModule: AnyObject {
    static var descriptor: ModuleDescriptor { get }   // id, 이름, 필요 권한, 상주 방식
    init(context: ModuleContext)                      // 공유 서비스(단축키, 이벤트탭, 로그) 주입
    func activate() throws
    func deactivate()
}
```

- 모듈끼리 직접 참조하지 않는다. Capture → OCR 처럼 필요한 경우 `ModuleContext`의 서비스 조회로 연결 (OCR이 꺼져 있으면 OCR 버튼만 숨김).
- 각 모듈은 Swift Package의 독립 타깃 → 모듈별 단위 테스트, 빌드 경계 명확.

## 3. 자원 예산

| 항목 | 목표 | 방법 |
|---|---|---|
| 유휴 메모리 | < 40 MB | SwiftUI는 설정 창에서만, 메뉴바·오버레이는 AppKit. 캡처 버퍼는 핀 닫으면 즉시 해제 |
| 유휴 CPU | 0% | 타이머 폴링 금지. 단축키·이벤트탭·NSWorkspace 알림만 사용 |
| 이벤트탭 지연 | < 1 ms | 탭 콜백에서 키 코드 비교만, 무거운 일은 메인 큐로 비동기 |
| OCR | < 500 ms | Vision 요청을 백그라운드 큐에서, `.accurate` 기본 / 옵션으로 `.fast` |
| 클립보드 히스토리 | 감시 비용 무시 가능, 저장소 상한 기본 200 MB | `NSPasteboard.changeCount` 확인은 불가피하게 주기적(0.5s) → 폴링 금지 원칙의 유일한 예외. 팝업 UI는 열 때만 생성, 이미지는 썸네일만 메모리에 |
| 파일명 정규화 | 유휴 0% | FSEvents 콜백(지연 1s로 묶어서 처리), 감시 폴더만 |
| 자동 정리 | 유휴 0% | Normalize와 FSEvents 스트림 공유. 규칙 평가는 파일 메타데이터만 읽음, 중복 검사(해시)는 크기가 같은 파일끼리만 |

회귀 검사: CI가 PR마다 `scripts/resource-budget.sh`를 돌린다. 번들 ID만 바꾼 앱 사본(`dev.polymac.budget`, 설정·데이터 폴더·키체인 항목을 따로 써서 로컬에서 돌려도 설치된 앱의 기록을 건드리지 않음)을 띄워 30초 기다린 뒤, 쉬는 동안 메모리가 40 MB 이상이거나 60초 평균 CPU가 1% 이상이면 실패한다. 별도 프로세스에서 일꾼으로 OCR을 세 번 해 그 프로세스 메모리가 25 MB 이상 늘어도 실패한다(일꾼 없이 하면 약 150 MB). 로컬 측정(2026-11-11, 같은 Mac): 15 MB, 0.05%, +5 MB. 한도는 환경 변수(`MEMORY_LIMIT_MB`, `CPU_LIMIT_PERCENT`, `OCR_GROWTH_LIMIT_MB`)로 바꿀 수 있다. 더 깊이 볼 때는 `Instruments`(Allocations, Energy Log)를 쓴다.

### 실측 (2026-11-04, Apple M3, 16 GB, macOS 26.6.2)

위 표는 목표치다. 메모리는 phys_footprint(Activity Monitor의 "메모리"), OCR은 `scripts/ocr-bench.sh --budget`.

| 항목 | 목표 | 실측 | 판정 |
|---|---|---|---|
| 새로 켠 뒤 유휴 메모리 (2분) | < 40 MB | 23 MB | 통과 |
| 유휴 CPU (1분 평균) | 0% | 0.0% | 통과 |
| 유휴 외부 연결 | 0건 | 0건 | 통과 |
| OCR 시간 (샘플 17개 3번, 2560×1600 5개 3번) | < 500 ms | 중앙값 110~117 ms, 최대 406 ms, 첫 실행(모델 읽기) 256~355 ms | 통과 |
| 실사용 뒤 유휴 메모리 | < 40 MB | 켜고 5분 뒤 66 MB, 22시간 뒤 191 MB (최고 386 MB) | **초과** |
| OCR을 쓴 뒤 메모리 (별도 프로세스) | - | 6 MB → 174 MB, 30초 뒤 80~119 MB | OCR 모델이 남는다 |

**OCR 일꾼 (0.2.16).** Vision은 인식 모델을 쓴 프로세스가 끝날 때까지 놓지 않는다 — OCR 한 번에 약 +65 MB, 세 번에 +154 MB이고, 힙을 비워도(`malloc_zone_pressure_relief`) 줄지 않는다. 그래서 OCR 글자·표 인식을 일꾼에서 돌린다: 앱이 자기 실행 파일을 `--ocr-worker`로 띄우고, 이미지를 픽셀 그대로 파이프로 넘기며(디스크에 쓰지 않음), 글자를 돌려받는다. 이어서 인식할 때 모델을 다시 읽지 않도록 마지막 요청 뒤 60초는 남아 있다가 끝난다. `ko-long` 세 번으로 잰 값(2026-11-09, 같은 Mac): 부르는 프로세스가 일꾼을 쓰면 10 → 15 MB, 같은 프로세스에서 인식하면 → 164 MB. 일꾼 자신은 끝나기 전까지 152 MB. 핀의 라이브 텍스트(VisionKit `ImageAnalyzer`)는 이미 앱 밖에서 돌아(+7 MB) 그대로 둔다. 번역 모델은 시스템 서비스 `translationd`가 들고 있다.

**OCR 첫 인식 지연 (1.2.2).** Vision 인식 모델을 처음 쓸 때 macOS가 모델을 준비하는데, 첫 번째 읽기 약 17초 + 두 번째 읽기 약 16초가 걸린다(2026-12-08 측정). 준비된 뒤에는 같은 이미지가 0.1~0.2초. 새로 컴파일한 실행 파일은 매번 그랬고, 같은 인증서로 서명한 앱을 같은 자리에 다시 설치했을 때는 준비된 채였다. macOS가 언제 다시 버리는지는 앱이 알 수 없다. 전에는 두 번 읽어야 하는 캡처(영어·코드·일본어·중국어)가 30초 한도를 넘겨 한 번 실패했다. 지금은 한도가 90초이고, 1초 넘게 걸리면 "글자를 읽는 중…" 안내를 띄우며, 앱이 뜰 때마다 20초 뒤 일꾼에게 작은 600×80 이미지를 한 번 읽혀 첫 캡처 전에 모델을 준비해 둔다. 이미 준비돼 있으면 약 0.4초이고, 일꾼은 평소처럼 60초 뒤 끝난다. 새 실행 파일의 차가운 일꾼으로 처음부터 끝까지 38초 걸려 성공했다.

번역(en → ko, 모델 설치 후, 별도 프로세스): 100자 165 ms, 500자 225 ms, 2,000자 702 ms. 번역을 부른 프로세스 메모리는 +3 MB이고, 모델은 시스템 서비스 `translationd`가 들고 있다 (199 MB, PolyMac 메모리에 잡히지 않음). 모델을 받기 전 첫 실행 시간은 재지 않았다.

OCR 시간에 영역 선택과 클립보드 쓰기는 들어 있지 않다. 이벤트탭 지연은 재지 않았다.

## 4. 권한 맵

| 권한 | 필요한 모듈 | 없으면 |
|---|---|---|
| 손쉬운 사용 (Accessibility) | Window, Finder(⌘X) | 해당 기능 비활성 + 안내 |
| 화면 기록 (Screen Recording) | Capture, OCR | 캡처 불가 |
| 자동화 (Apple Events → Finder) | Finder(지정 폴더 보내기) | 보내기 기능만 비활성 |
| 파일 및 폴더 (다운로드·데스크탑·문서) | Normalize, Organize | 해당 폴더 감시 불가 → 사용자가 고른 다른 폴더만 |
| 붙여넣기 / 클립보드 접근 (향후 macOS 정책) | Clipboard | 히스토리 기록 중단 + 안내 |
| 전체 디스크 접근 | Uninstaller | `Containers` 등 일부 위치 스캔 불가 → "검사 못한 위치"로 표시 |
| 관리자 인증 (1회성) | Uninstaller (`/Library/LaunchDaemons` 등) | 해당 항목만 건너뜀 |

**원칙**: 권한은 모듈을 처음 켤 때 요청, 앱 첫 실행 때 한꺼번에 요구하지 않는다.

## 5. 기술 선택

| 영역 | 선택 | 이유 |
|---|---|---|
| 언어 | Swift 6 (strict concurrency) | 시스템 API 접근성, 저자원 |
| UI | AppKit(오버레이·핀·메뉴바) + SwiftUI(설정·Uninstaller) | 오버레이는 AppKit이 지연·메모리 유리 |
| 캡처 | ScreenCaptureKit | 구 API deprecated |
| OCR | Vision (+ VisionKit 라이브 텍스트) | 온디바이스, 한국어, 무료 |
| 단축키 | Carbon `RegisterEventHotKey` | 권한 불필요, 가장 가벼움 (KeyboardShortcuts 라이브러리 검토) |
| 자동 업데이트 | Sparkle 2 | 오픈소스 앱 표준 |
| 배포 | 고정 인증서 서명 + Hardened Runtime + GitHub Releases(zip·sha256), 공증 없음 | App Store 불가(샌드박스), 유료 개발자 프로그램 미가입 — 받은 zip은 처음 한 번 `xattr`로 다운로드 표시를 지워야 함(자체 서명이라 "손상됨"으로 막힘), Homebrew cask는 자동 |
| 최소 OS | macOS 14 | ScreenCaptureKit 스크린샷 API. 표 인식 등은 `if #available(macOS 26, *)` |

## 5-1. 모듈별 사용 기술

기능에는 외부 라이브러리를 쓰지 않는다 (의존성은 업데이트용 Sparkle 하나). 모두 macOS에 들어 있는 Apple 프레임워크다.

| 모듈 | 핵심 기술 | 하는 일 |
|---|---|---|
| Core | Carbon `RegisterEventHotKey`, AppKit `NSPanel`, FSEvents, `os.Logger`, ServiceManagement | 전역 단축키, 안내 토스트, 폴더 감시, 로그, 로그인 시 실행 |
| Window | Accessibility (`AXUIElement`) | 앞 창의 위치·크기 읽기/바꾸기 |
| Capture | ScreenCaptureKit (`SCScreenshotManager`), Core Graphics, `CGWindowListCopyWindowInfo` | 화면 캡처, 창 위치(창 자동 감지), 돋보기·표시 그리기 |
| OCR | **Vision** `VNRecognizeTextRequest` + `VNDetectBarcodesRequest` | 글자·QR 인식 (아래) |
| Clipboard | `NSPasteboard`, CryptoKit(SHA-256), ImageIO, SwiftUI, `NSTextView` | 기록, 중복 판정, 썸네일, 창, 긴 글 미리보기 |
| Finder | Quartz Event Tap(`CGEvent.tapCreate`), Accessibility, `osascript`(AppleScript) | ⌘X 잘라내기, Finder 현재 폴더·선택 항목 |
| Normalize | Foundation(`precomposedStringWithCanonicalMapping`), POSIX `rename(2)`, FSEvents | 자소분리(NFD) → NFC |
| Organize | UniformTypeIdentifiers, Spotlight `MDItem`(받은 사이트·마지막 사용), POSIX `rename`·`copyfile` | 규칙 판정·실행 |
| Uninstaller | Security(코드 서명 팀 ID), `MDItem`, `libproc`(`proc_pidpath`), `lsof`, `launchctl`, Finder AppleScript, `NSWorkspace.recycle` | 잔여물 찾기, 사용 중 확인, 휴지통 이동 |

**OCR 자세히** — Apple **Vision** 프레임워크의 `VNRecognizeTextRequest`를 쓴다.
- macOS에 들어 있는 신경망 글자 인식 모델로 **기기 안에서만** 돈다 (네트워크·추가 다운로드 없음). 사진 앱의 "라이브 텍스트"와 같은 계열이다.
- 설정: 인식 수준 `.accurate`(정확도 우선), 언어 `["ko-KR", "en-US"]`(한국어 우선), 언어 보정 켬
- 같은 이미지에 `VNDetectBarcodesRequest`를 함께 돌려 QR·바코드 내용을 먼저 넣는다
- 결과는 줄 단위로 합치고 NFC로 정규화해 클립보드에 넣는다
- TRex 등 다른 macOS OCR 앱도 같은 Vision 엔진을 쓴다. 차이는 엔진이 아니라 캡처 흐름·후처리다
- 성능: 일반 화면 영역 기준 첫 실행 약 0.9초(모델 적재 포함), 이후 더 빠름

## 6. 저장소 구조

```
polymac/
├─ Package.swift              # 모듈 코어 (SwiftPM) — swift build / swift test
├─ Sources/
│  ├─ PolyMacL10n/            # 화면 문구 언어 고르기 L("한국어", "English"), 일본어·중국어는 영어 문구를 키로 한 번역표 — 의존성 없음
│  ├─ PolyMacCore/              # 모듈 계약, 레지스트리, 공유 서비스
│  ├─ WindowModule/
│  ├─ CaptureModule/
│  ├─ OCRModule/
│  ├─ FinderModule/
│  ├─ ClipboardModule/
│  ├─ NormalizeModule/        # NFD → NFC 변환 로직 (순수 함수 + 이름 변경)
│  ├─ OrganizeModule/         # 규칙 모델(Codable), 규칙 엔진(순수 함수), 프리셋
│  ├─ KeyboardModule/         # 키 목록, 키보드별 저장, UserKeyMapping 적용, MacBook 키보드 모양
│  └─ UninstallerCore/        # 스캐너 로직 (UI 없는 순수 로직 → 테스트 용이)
├─ Tests/
├─ App/                       # (예정) Xcode 프로젝트: PolyMac.app, PolyMacFinderSync.appex, PolyMacUninstaller.app
└─ docs/
```

Xcode 프로젝트는 **앱 번들·확장·서명**만 담당하고, 로직은 전부 SwiftPM 패키지에 둔다. → CLI 환경에서도 로직 빌드·테스트 가능.

## 6-1. 화면 언어

- 문구는 쓰는 자리에 두 언어를 함께 적는다: `L("저장했습니다", "Saved")`. 번역 키 파일을 따로 두지 않아 빠진 번역이 생기지 않고, `\(n)` 보간도 그대로 쓴다.
- 언어 설정(`app.language`: system / ko / en)은 환경 설정 › 언어에서 바꾼다. "시스템"은 macOS 첫 번째 언어가 한국어일 때만 한국어, 그 밖에는 영어.
- 바꾸면 켜진 기능을 다시 올려(deactivate → activate) 단축키 이름·메뉴 항목·창이 새 언어로 만들어진다. 그래서 문구를 `static let`에 담아 두지 않는다 (처음 언어로 굳어 버림).
- macOS가 권한을 물을 때의 문구(Info.plist)는 `App/en.lproj/InfoPlist.strings`. 이것만은 macOS 언어를 따른다.
- 새 기능을 만들 때: 사용자에게 보이는 모든 문구를 `L(…)`로 쓴다. 로그(`logger`)는 번역하지 않는다.

## 7. 로깅

`os.Logger(subsystem: "dev.polymac", category: <모듈 id>)`. 권한 거부, 이벤트탭 비활성화(시스템이 타임아웃으로 끄는 경우), 비공개 API 로드 실패는 반드시 `error`/`fault`로 남긴다.

```bash
log stream --predicate 'subsystem == "dev.polymac"'
```
