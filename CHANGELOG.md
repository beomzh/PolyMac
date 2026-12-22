# CHANGELOG

Development history, one entry per commit. For user-facing summaries see GitHub Releases; the rules are in docs/RELEASING.md. Entries before 0.2.15 are in Korean.

[2026-12-22 10:30]
- [Added] - Tests/FinderModuleTests/UndoMoveTests.swift: press the real Undo button and menu item in a temporary folder, and check the same move cannot be undone twice
- [Changed] - Sources/FinderModule/FinderModule.swift `moveDirectly`: split out of `moveCut` so the move and its notice can be tested without Finder or a cloud folder

[2026-12-22 10:29]
- [Changed] - GitHub: pushed `feat/undo-cloud-moves` and opened PR #64 (undo for cloud moves, 1.3.5)

[2026-12-22 10:26]
- [Added] - Sources/FinderModule/FinderModule.swift `undo`, `undoLastMove`: an Undo button on the notice and a menu item put back files PolyMac moved into or out of a cloud folder, since Finder's ⌘Z does not know about them
- [Added] - Sources/FinderModule/CutMove.swift `undoPlan`, `stillUndoable`: restore original names without overwriting, and keep items that failed so undo can be retried
- [Added] - Tests/FinderModuleTests/CutMoveTests.swift: undo with name clashes, deleted items and retries
- [Changed] - README.md, README.ko.md, docs/SECURITY.md, docs/SECURITY.ko.md, Sources/PolyMacL10n, VERSION: document undo, translations, 1.3.5

[2026-12-18 12:15]
- [Fixed] - Sources/PolyMacCore/Toast.swift `show`: notices that wrap to a second line were cut off, because tail truncation made the label measure one line; labels now wrap, truncate only the last allowed line, and are measured at the width they are placed
- [Added] - Tests/PolyMacCoreTests/ToastLayoutTests.swift: a two-line notice at 240pt shows every line

[2026-12-18 12:10]
- [Fixed] - Sources/FinderModule/FinderModule.swift `moveCut`, `readOnlyMessage`: pasting at the top of a Google Drive account folder, which is read-only, now says so and points to My Drive instead of a bare "could not move"
- [Changed] - Sources/FinderModule/CutMove.swift `Outcome.firstErrorCode`: log the error domain and code of a failed move (no file names)
- [Changed] - README.md, README.ko.md, Sources/PolyMacL10n: document the read-only Drive root, translations

[2026-12-18 11:18]
- [Changed] - GitHub: pushed `fix/cut-into-cloud-folders` and opened PR #63 (cut and paste with cloud folders, 1.3.4)

[2026-12-18 11:14]
- [Fixed] - Sources/FinderModule/CutMove.swift (new), Sources/FinderModule/FinderModule.swift `moveCut`: pasting cut files into or out of a cloud folder (Google Drive, OneDrive, Dropbox, iCloud Drive) did nothing, because Finder refuses Move Item Here (⌥⌘V) there with a beep; PolyMac now moves them itself, naming a clash "name (2)" instead of overwriting, and Finder still does local moves so ⌘Z works
- [Changed] - Sources/FinderModule/FinderKeyTap.swift `sendMoveKey`: the paste key hands the cut files to the module, which checks Finder's insertion location first
- [Added] - Tests/FinderModuleTests/CutMoveTests.swift: cloud detection, name clashes, moving like mv, messages
- [Changed] - README.md, README.ko.md, docs/CONCEPT.md, docs/CONCEPT.ko.md, docs/SECURITY.md, docs/SECURITY.ko.md, VERSION: document cloud folders and that paste reads file locations without logging them, 1.3.4

[2026-12-15 16:14]
- [Changed] - GitHub: pushed `feat/text-styles` and opened PR #62 (text styles, ellipses, number and arrow resizing, WASD, 1.3.3)

[2026-12-15 16:10]
- [Added] - Sources/PolyMacCore/AnnotationTextEditor.swift `arrowEnd`, `moveEnd`: drag either end of a selected arrow to change its length or direction, right after drawing it or later with the tool off
- [Added] - Tests/PolyMacCoreTests/SelectionViewTests.swift: moving either end, undo, drawing the next arrow
- [Changed] - README.md, README.ko.md: document arrow handles

[2026-12-15 16:02]
- [Added] - Sources/PolyMacCore/KeyInput.swift `moveStep`: W A S D move the capture area or the selected mark by 1px (⇧ 10px), like the arrow keys, in captures and pins
- [Changed] - Sources/PolyMacCore/SelectionView.swift: the arrow tool moves from `A` to `C`, because `A` now moves left; `C` still copies the color under the cursor before an area is selected
- [Fixed] - Sources/PolyMacCore/Annotation.swift `drawNumber`: the digit 1 looked shifted to the right in its circle; numbers are now centered by the font's own spacing
- [Added] - Tests/PolyMacCoreTests/SelectionViewTests.swift, AnnotationTests.swift: movement keys, both uses of `C`, the position of 1
- [Changed] - README.md, README.ko.md: document the keys

[2026-12-15 15:49]
- [Added] - Sources/PolyMacCore/AnnotationTextEditor.swift `numberResized`, Sources/PolyMacCore/Annotation.swift `numberRadius`, `nextNumberMark`: drag a corner to resize a number stamp around its center; the next number gets the same size
- [Changed] - Sources/PolyMacCore/Annotation.swift `staysSelected`, `editsMarks`: a number you just placed stays selected, and clicking a number with the number tool selects it instead of stacking another
- [Added] - Tests/PolyMacCoreTests/SelectionViewTests.swift: resizing numbers, the next size, undo
- [Changed] - README.md, README.ko.md: document resizing numbers

[2026-12-15 15:46]
- [Added] - Sources/PolyMacCore/Annotation.swift `AnnotationTool.ellipse`, `squared`: an ellipse tool (`O`); hold ⇧ to draw a circle or a square
- [Added] - Sources/PolyMacCore/AnnotationTextEditor.swift `hit`, `boxResized`: an ellipse is picked by its outline, then moved, resized, recolored and deleted like a rectangle; ⇧ on a corner handle keeps the sides equal
- [Changed] - Sources/PolyMacCore/SelectionView.swift, Sources/CaptureModule/PinPanel.swift: the `O` key and shortcut hint in captures, ⇧ in captures and pins
- [Added] - Tests/PolyMacCoreTests/SelectionViewTests.swift, AnnotationTextEditorTests.swift: drawing, circles, hit area, resizing
- [Changed] - README.md, README.ko.md, docs/ROADMAP.md, docs/ROADMAP.ko.md: document the ellipse tool

[2026-12-15 15:35]
- [Added] - Sources/PolyMacCore/AnnotationTextLayout.swift `OutlinedLayoutManager`, `AnnotationTextLayout`: draw the outline behind the letters, so it no longer eats into their color and strokes; the input field and the final text share it
- [Changed] - Sources/PolyMacCore/AnnotationTextEditor.swift `AnnotationTextInput`, `TypingHint`: font and size apply to the selected characters only, selected text keeps its color, and the typing hint is larger
- [Changed] - Sources/PolyMacCore/AnnotationTextStyle.swift `AnnotationTextSpan`, `AnnotationTextTarget`: partial size and font; a partial change is not remembered for the next text
- [Changed] - Sources/PolyMacCore/Annotation.swift `AnnotationRenderer.fitLineHeights`, `textFont`: line height follows the largest letter, bold uses the heaviest suitable face, and the toolbar keeps its right margin
- [Changed] - Sources/PolyMacCore/SelectionView.swift `placeHints`: larger shortcut hints, moved to a corner that does not cover the capture or the toolbar when there is one
- [Added] - Tests/PolyMacCoreTests/SelectionViewTests.swift: partial size and font, outline color, bold faces

[2026-12-15 15:21]
- [Added] - Sources/PolyMacCore/AnnotationTextStyle.swift `AnnotationTextSpan`, `AnnotationTextStyle`, `AnnotationTextBar`, `AnnotationFonts`: bold, strikethrough and color for part of a text, font and size for the whole text (the last font and size are remembered), and a second toolbar row for them
- [Changed] - Sources/PolyMacCore/AnnotationTextEditor.swift `AnnotationTextInput`: styles the selected characters while typing (⌘B, ⌘⇧X, ⌘1-8, ⌘+ and ⌘−); pasted text keeps no formatting
- [Changed] - Sources/PolyMacCore/Annotation.swift `AnnotationRenderer.drawText`: draws with TextKit, like the input field, because CTLineDraw does not draw strikethrough
- [Changed] - Sources/PolyMacCore/SelectionView.swift, Sources/CaptureModule/PinPanel.swift: connect the text row in captures and pin markup
- [Added] - Tests/PolyMacCoreTests/SelectionViewTests.swift: partial styles, font and size, undo, the text row
- [Changed] - README.md, README.ko.md, VERSION: document text styles, 1.3.3

[2026-12-15 15:07]
- [Changed] - CHANGELOG.md: record the PR #61 (feat/recolor-marks) push

[2026-12-15 14:58]
- [Added] - Sources/PolyMacCore/AnnotationTextEditor.swift `recolor`, `ColorKeyTextView`: picking a color changes the text being typed (also ⌘1-8) or the selected mark; before, it only applied to marks drawn later
- [Added] - Sources/PolyMacCore/AnnotationTextEditor.swift `hit`, Sources/PolyMacCore/Annotation.swift `bounds`, `distanceToLine`, `staysSelected`: arrows, pen strokes and numbers can be selected with no tool; an arrow stays selected after drawing
- [Changed] - Sources/PolyMacCore/Annotation.swift `AnnotationToolbar.onColor`: a color applied to a mark no longer turns on the box tool
- [Fixed] - Sources/PolyMacCore/SelectionView.swift `stepBack`, Sources/PolyMacCore/RegionCapture.swift `escape`: Esc with a tool on or a mark selected closed the whole capture, because the key monitor took it first; it now turns that off, and the next Esc closes
- [Changed] - Sources/CaptureModule/PinPanel.swift: the same recoloring in pin markup
- [Added] - Tests/PolyMacCoreTests/SelectionViewTests.swift, AnnotationTextEditorTests.swift: Esc, recoloring and selecting through real key and mouse events
- [Changed] - README.md, README.ko.md, docs/SECURITY.md, docs/SECURITY.ko.md, VERSION: document the above, 1.3.2

[2026-12-15 14:38]
- [Changed] - CHANGELOG.md: record the PR #60 (chore/1.3.0-release) push

[2026-12-15 14:38]
- [Changed] - packaging/homebrew/polymac.rb: version 1.3.0 and the sha256 of PolyMac-1.3.0.zip (pushed to beomzh/homebrew-tap)
- [Changed] - VERSION: 1.3.1, the first PATCH after the 1.3.0 release; the next tag is 1.4.0

## 1.3.0 (2026-12-15)
[2026-12-15 14:32]
- [Changed] - CHANGELOG.md: record the PR #59 (chore/1.3.0-release-prep) push

[2026-12-15 14:31]
- [Changed] - VERSION: 1.3.0, released with the changes of 1.2.1 to 1.2.5 (key remapping, Settings redesign, color modes, Help search, App Uninstaller tab, first OCR fix)
- [Changed] - README.md, README.ko.md, README.ja.md, README.zh-Hans.md, README.zh-Hant.md: current version 1.3.0

[2026-12-15 14:19]
- [Changed] - CHANGELOG.md: record the second PR #58 (feat/settings-redesign) push

[2026-12-15 14:12]
- [Fixed] - Sources/PolyMacApp/SettingsStyle.swift `SettingsHeader`: the tab description asked for the height of one character per line, so the Auto-Organize tab was taller than the window and its top, the sidebar and the Save row were cut off
- [Changed] - Sources/PolyMacApp/Settings.swift `SettingsView`, Sources/OrganizeModule/OrganizeEditor.swift: the smallest Settings window now fits every tab
- [Added] - Tests/PolyMacAppTests/SettingsLayoutTests.swift: every tab fits the smallest window
- [Fixed] - Sources/PolyMacL10n/L10n.swift `override`: task-local, so tests that fix the language no longer change it for tests running at the same time (failed CI once)

[2026-12-15 14:09]
- [Changed] - CHANGELOG.md: record the PR #58 (feat/settings-redesign) push

[2026-12-15 14:00]
- [Changed] - Sources/PolyMacApp/Settings.swift, SettingsStyle.swift `SettingsGroup`, `IconTile`, `SettingsHeader`: Settings looked plain; the sidebar and the feature list are grouped with one icon color per group, and each tab has a title area
- [Added] - Sources/PolyMacCore/AppTheme.swift `AppTheme`, Sources/PolyMacApp/Appearance.swift `AppearancePane`: choose the system setting, Light (white), Gray (the macOS default), Dark or Custom colors for PolyMac windows
- [Changed] - Sources/UninstallerModule/UninstallerView.swift, Sources/PolyMacApp/Onboarding.swift, Sources/PolyMacCore/SystemSupport.swift `bringToFront`: the uninstaller and welcome windows follow the chosen colors
- [Added] - Sources/PolyMacApp/HelpSearch.swift `HelpTopic`, `HelpSearch`, AppDelegate.swift: a Help menu whose search finds settings and opens their tab
- [Added] - Tests/PolyMacCoreTests/AppThemeTests.swift: saved choice, backgrounds and readable text
- [Added] - Tests/PolyMacAppTests/PolyMacAppTests.swift: groups and help search
- [Changed] - Sources/PolyMacL10n/Catalog+ja, +zhHans, +zhHant: 38 new strings each
- [Changed] - README.md, README.ko.md: appearance, Help search
- [Changed] - VERSION: 1.2.5

[2026-12-15 13:27]
- [Changed] - CHANGELOG.md: record the PR #57 (feat/uninstaller-settings-tab) push

[2026-12-15 13:21]
- [Added] - Sources/PolyMacApp/Settings.swift `UninstallerPane`: an App Uninstaller tab in Settings; the feature had only an on/off switch there and was hard to find
- [Fixed] - Sources/PolyMacApp/Settings.swift `SettingsView.select`: switching tabs changed the model during a view update, which SwiftUI logged as undefined behavior
- [Changed] - Sources/UninstallerModule/UninstallerModule.swift `openWindow(leftovers:)`, Sources/PolyMacApp/AppDelegate.swift: open the uninstaller window on the app list or the leftovers tab
- [Changed] - Sources/PolyMacL10n/Catalog+ja, +zhHans, +zhHant: 7 new strings each
- [Changed] - README.md, README.ko.md: where to open App Uninstaller
- [Changed] - VERSION: 1.2.4

[2026-12-15 11:26]
- [Changed] - CHANGELOG.md: record the second PR #56 (feat/keyboard-remap) push

[2026-12-15 11:24]
- [Fixed] - Sources/PolyMacApp/AppDelegate.swift `applicationShouldHandleReopen`: opening PolyMac from Spotlight, Finder or Launchpad while it runs did nothing when no window was open; it now opens Settings
- [Changed] - README.md, README.ko.md: opening PolyMac again

[2026-12-15 11:15]
- [Changed] - CHANGELOG.md: record the PR #56 (feat/keyboard-remap) push

[2026-12-15 11:13]
- [Added] - Sources/KeyboardModule: change one key into another for all keyboards or per keyboard through `UserKeyMapping`; restored when turned off or on quit, reapplied on wake and reconnect (off by default)
- [Added] - Sources/PolyMacApp/KeyboardPane.swift `KeyboardPane`: Keyboard tab with a clickable MacBook keyboard; keys that aren't in the picture can be typed (F17, Home, 0x6C)
- [Fixed] - Sources/PolyMacCore/HotkeyCenter.swift `KeyCombo.keyNames`: function key names were numbered in key code order, so F1 was shown as F19 and F3 as F7; saved shortcuts were always correct
- [Changed] - Sources/PolyMacApp/AppDelegate.swift, Settings.swift, Package.swift: register the module and its tab
- [Added] - Sources/PolyMacL10n/Catalog+ja.swift, Catalog+zhHans.swift, Catalog+zhHant.swift: 41 strings for the Keyboard tab
- [Added] - Tests/KeyboardModuleTests, Tests/PolyMacCoreTests/KeyComboNameTests.swift: key lookup, layout, storage, merging and function key names
- [Changed] - README (5 languages), docs/ARCHITECTURE, docs/SECURITY: key remapping
- [Changed] - VERSION: 1.2.3

[2026-12-08 09:57]
- [Changed] - CHANGELOG.md: record the PR #55 (fix/ocr-cold-start) push

[2026-12-08 09:57]
- [Fixed] - Sources/OCRModule/OCRWorker.swift `timeoutSeconds`: 30 s to 90 s, because the first OCR after macOS prepares the Vision models takes about 33 s and failed once
- [Added] - Sources/OCRModule/OCRWorker.swift `warmUp(_:)`: read a small image in the worker and discard the text
- [Added] - Sources/OCRModule/OCRWarmUp.swift: 20 s after each launch, have the worker read a small image so the models are ready before the first capture (skipped for measurement copies)
- [Added] - Sources/OCRModule/TextRecognizer.swift `OCRRunner.withProgress`: show "Reading text…" when text, table or translate recognition takes over 1 s, and close only that notice when done
- [Changed] - Sources/OCRModule/TextTranslator.swift `recognizeAndTranslate`, Sources/OCRModule/OCRModule.swift `activate`: use the progress notice and schedule the warm-up
- [Added] - Sources/PolyMacL10n/Catalog+ja.swift, Catalog+zhHans.swift, Catalog+zhHant.swift: "Reading text…"
- [Added] - Tests/OCRModuleTests/OCRWarmUpTests.swift: the warm-up image is readable text
- [Changed] - docs/ARCHITECTURE.md, docs/ARCHITECTURE.ko.md: OCR cold start measurements and the fix
- [Changed] - VERSION: 1.2.2

[2026-11-30 15:55]
- [Changed] - CHANGELOG.md: record the PR #54 (chore/1.2.0-release) push

[2026-11-30 15:55]
- [Changed] - packaging/homebrew/polymac.rb: version 1.2.0 and the sha256 of PolyMac-1.2.0.zip (pushed to beomzh/homebrew-tap)
- [Changed] - VERSION: 1.2.1, the first PATCH after the 1.2.0 release; the next tag is 1.3.0

## 1.2.0 (2026-11-30)
[2026-11-30 15:49]
- [Changed] - CHANGELOG.md: record the PR #53 (chore/1.2.0-release-prep) push

[2026-11-30 15:49]
- [Changed] - VERSION: 1.2.0, released with the changes of 1.1.1 to 1.1.4 (Japanese and Chinese, OCR and translation of Japanese and Chinese, editing boxes after drawing)
- [Changed] - README.md, README.ko.md, README.ja.md, README.zh-Hans.md, README.zh-Hant.md: current version line now 1.2.0

[2026-11-30 15:35]
- [Changed] - CHANGELOG.md: record the PR #52 (feat/edit-shapes) push

[2026-11-30 15:35]
- [Added] - Sources/PolyMacCore/AnnotationTextEditor.swift `BoxHandle`, `hit`, `boxResized`: rectangles and mosaics can be selected, moved, resized from eight handles and deleted after drawing, the same way as text; a rectangle is picked by its border so dragging inside it still moves the capture area, a mosaic by its inside
- [Changed] - Sources/PolyMacCore/SelectionView.swift, Sources/CaptureModule/PinPanel.swift: a box you just drew stays selected so its handles show at once; with the rectangle or mosaic tool held, clicking an existing one of the same kind grabs it instead of drawing a new one
- [Changed] - Sources/PolyMacCore/Annotation.swift `AnnotationTool.title`, Sources/PolyMacL10n/Catalog+ja.swift, Catalog+zhHans.swift, Catalog+zhHant.swift: rectangle and mosaic tooltips explain moving, resizing and deleting
- [Added] - Tests/PolyMacCoreTests/AnnotationTextEditorTests.swift: box handles, border and inside hit tests, resize with undo, move and delete
- [Changed] - README.md, README.ko.md: the capture toolbar row for boxes
- [Changed] - VERSION: 1.1.4

[2026-11-30 14:40]
- [Changed] - CHANGELOG.md: record the PR #51 (fix/ja-zh-ocr-translate) push

[2026-11-30 14:38]
- [Fixed] - Sources/OCRModule/TextRecognizer.swift `clearlyKorean`, `prefersSecondPass`: Japanese and Chinese captures were read as Korean and translated as Korean, because the Korean-first pass returns a few stray Hangul letters for them and any Hangul skipped the Japanese/Chinese pass; now the second pass is skipped only for clearly Korean text and wins when it has more kana and Han than the first pass has Hangul
- [Fixed] - Sources/OCRModule/TextTranslator.swift `TranslationDirection.source`: Traditional Chinese was detected as Japanese and mixed Traditional text as Simplified; kana now decides Japanese, and the script is chosen between Simplified and Traditional from the Han characters only
- [Added] - scripts/make-ocr-samples.swift, Tests/OCRSamples: ja-mixed, ja-news, zh-hans-mixed, zh-hant-mixed samples (Japanese and Chinese mixed with English, and a Mincho font)
- [Added] - Tests/OCRModuleTests/TranslationDirectionTests.swift `detectsJapaneseAndChinese`: Japanese, Simplified and Traditional source detection, also with English words mixed in
- [Changed] - Tests/OCRModuleTests/OCRWorkerTests.swift: the worker test uses a clearly Korean sample so it doesn't wait on loading the Japanese/Chinese model
- [Changed] - docs/OCR-BENCH.md, docs/OCR-BENCH.ko.md: the stray-Hangul finding and the new numbers
- [Changed] - VERSION: 1.1.3

[2026-11-27 13:48]
- [Changed] - CHANGELOG.md: record the PR #50 (feat/ja-zh-languages) push

[2026-11-27 13:47]
- [Added] - Sources/PolyMacL10n/L10n.swift `AppLanguage`, `LString`, `L10n.matching`: Japanese, Simplified Chinese and Traditional Chinese display languages; the English literal is the catalog key (interpolations become {0}, {1}), so the 817 L("한국어", "English") call sites stay as they are, and "Use system language" now follows the first macOS language among the five
- [Added] - Sources/PolyMacL10n/Catalog+ja.swift, Catalog+zhHans.swift, Catalog+zhHant.swift: translations of all 756 on-screen strings
- [Added] - scripts/check-l10n.py: fails on a missing, empty or unused translation; run by scripts/test.sh
- [Changed] - Sources/PolyMacCore/PolyMacModule.swift `ModuleDescriptor`: module names and summaries go through `L10n.text` so they are translated too
- [Changed] - Sources/PolyMacApp/Settings.swift `LanguagePane`: 日本語, 简体中文 and 繁體中文 choices
- [Added] - App/ja.lproj, App/zh-Hans.lproj, App/zh-Hant.lproj, App/Info.plist, scripts/build-app.sh: permission prompts, Shortcuts actions and Finder service names in Japanese and Chinese
- [Changed] - Sources/OCRModule/TextRecognizer.swift `OCROptions.fallbackLanguages`: when the Korean-first pass finds no Hangul, read again with Japanese and Chinese detected automatically, because Vision reads only with the first language's model; Korean and English results are unchanged
- [Changed] - Sources/CaptureModule/PinPanel.swift: Live Text on pins also reads Japanese and Chinese
- [Changed] - Sources/OCRModule/TextTranslator.swift `TranslationDirection.preferred`: keeps zh-Hans or zh-Hant instead of plain zh
- [Added] - scripts/make-ocr-samples.swift, Tests/OCRSamples: ja-body, zh-hans-body, zh-hant-body samples; Sources/OCRBench/main.swift: ko-en-only config and warm-up for the second pass
- [Added] - Tests/PolyMacL10nTests, Tests/OCRModuleTests/TranslationDirectionTests.swift: language matching, catalog lookup with placeholders, English fallback, Chinese script
- [Added] - README.ja.md, README.zh-Hans.md, README.zh-Hant.md: Japanese and Chinese summary READMEs, linked from README.md and README.ko.md; scripts/check-docs.sh checks their version and links
- [Changed] - README.md, README.ko.md, CONTRIBUTING.md, CONTRIBUTING.ko.md, docs/OCR-BENCH.md, docs/OCR-BENCH.ko.md, docs/ARCHITECTURE.md, docs/ARCHITECTURE.ko.md: new languages, the translation rule and the two-pass OCR measurements
- [Changed] - VERSION: 1.1.2

[2026-11-16 17:39]
- [Changed] - CHANGELOG.md: record the PR #49 (chore/1.1.0-release) push

[2026-11-16 17:39]
- [Changed] - packaging/homebrew/polymac.rb: version 1.1.0 and the sha256 of PolyMac-1.1.0.zip (pushed to beomzh/homebrew-tap)
- [Changed] - VERSION: 1.1.1, the first PATCH after the 1.1.0 release; the next tag is 1.2.0

## 1.1.0 (2026-11-16)
[2026-11-16 17:33]
- [Changed] - CHANGELOG.md: record the PR #48 (chore/1.1.0-release-prep) push

[2026-11-16 17:33]
- [Changed] - VERSION: 1.1.0, the first MINOR release under the new rule (tag and release at each MINOR)
- [Changed] - README.md, README.ko.md: current version line now 1.1.0

[2026-11-16 17:16]
- [Changed] - CHANGELOG.md: record the PR #47 (chore/maintenance-1.0.4) push

[2026-11-16 17:16]
- [Changed] - scripts/fetch-sparkle.sh: Sparkle 2.10.1 (bug fixes only, including an update installing too early from an NFC path) with the checksum from its Package.swift; license text unchanged
- [Changed] - THIRD_PARTY_NOTICES.md, THIRD_PARTY_NOTICES.ko.md, docs/SECURITY.md, docs/SECURITY.ko.md: Sparkle version and checksum 2.10.1
- [Added] - Tests/UninstallerModuleTests/UninstallerModelTests.swift: app search with decomposed Korean, group selection, Spotlight line parsing, size and newest modification, reading app info; first tests for UninstallerModule
- [Added] - Tests/PolyMacAppTests/PolyMacAppTests.swift: permission state mapping, lost-permission memory, Settings tabs having their own titles and icons and opening by name; first tests for the app target
- [Added] - Package.swift: UninstallerModuleTests and PolyMacAppTests targets
- [Changed] - VERSION: 1.0.4

[2026-11-12 14:35]
- [Changed] - CHANGELOG.md: record the PR #46 (feat/clipboard-paste-setting) push

[2026-11-12 14:35]
- [Added] - Sources/PolyMacApp/Settings.swift `WindowPane`, `OCRPane`: Window Layout tab (snap by dragging to edges) and Text Recognition tab (line breaks, table format, allow Shortcuts & URLs), which before were only in the menu bar menu
- [Added] - Sources/PolyMacApp/Settings.swift `NormalizePane`: the "Also fix decomposed Korean in copied text" toggle
- [Added] - Sources/FinderModule/FinderAppsPane.swift: the "Show pending cut at the bottom of the screen" toggle
- [Changed] - Sources/WindowModule/WindowModule.swift `syncEdgeSnap`, Sources/NormalizeModule/NormalizeModule.swift `syncClipboardFix`, Sources/FinderModule/FinderModule.swift: apply these settings at once when they change in Settings; the menu toggles use the same path
- [Changed] - Sources/OCRModule, Sources/PolyMacCore/URLActions.swift: setting keys and option titles are public so Settings and the menu share them
- [Changed] - README.md, README.ko.md: mention the Settings tab for each of these options

[2026-11-12 14:20]
- [Changed] - CHANGELOG.md: record the PR #46 (feat/clipboard-paste-setting) push

[2026-11-12 14:20]
- [Added] - Sources/PolyMacApp/Settings.swift `ClipboardPane`: items kept, keep period and the apps not to record from are in Settings › Clipboard too (Add App… picks any app, each can be removed), not only in the menu bar menu
- [Changed] - Sources/ClipboardModule/ClipboardModule.swift `limitsMayHaveChanged`: when the items kept or the keep period change in Settings, old items are removed right away, as when changed from the menu; the keys, choices and `retentionTitle` are public so both places share them
- [Changed] - Sources/ClipboardModule/ClipboardPanel.swift `AppInfo`: public so Settings shows app names and icons
- [Changed] - README.md, README.ko.md: these clipboard options are also in Settings › Clipboard

[2026-11-12 13:57]
- [Changed] - CHANGELOG.md: record the PR #46 (feat/clipboard-paste-setting) push

[2026-11-12 13:57]
- [Added] - Sources/PolyMacApp/Settings.swift `ClipboardPane`: a Clipboard tab in Settings with the Paste When Chosen toggle, which before was only in the menu bar menu; it explains what ↩︎ and ⇧↩︎ do and warns when Accessibility permission is missing
- [Changed] - Sources/ClipboardModule/ClipboardModule.swift `pasteOnChooseKey`: now public so Settings and the menu share one value
- [Changed] - README.md, README.ko.md: Paste When Chosen is also in Settings › Clipboard
- [Changed] - VERSION: 1.0.3

[2026-11-12 13:44]
- [Changed] - CHANGELOG.md: record the PR #45 (feat/clipboard-paste-on-choose) push

[2026-11-12 13:43]
- [Added] - Sources/ClipboardModule/ClipboardModule.swift `togglePasteOnChoose`: menu item Clipboard History › Paste When Chosen (`clipboard.pasteOnChoose`, off by default) so choosing an item can paste it straight into the app in front instead of only copying it
- [Added] - Sources/ClipboardModule/ClipboardPanel.swift `ChooseAction`: ↩︎, double-click and ⌘1–9 follow the setting and ⇧ does the opposite; the hint line at the bottom of the window shows the current meaning of ↩︎ and ⇧↩︎
- [Added] - Tests/ClipboardModuleTests/ChooseActionTests.swift: copy or paste for both setting values, with and without ⇧
- [Changed] - README.md, README.ko.md: document Paste When Chosen
- [Changed] - VERSION: 1.0.2

[2026-11-11 17:54]
- [Changed] - CHANGELOG.md: record the PR #44 (chore/1.0.0-release) push

[2026-11-11 17:54]
- [Changed] - packaging/homebrew/polymac.rb: version 1.0.0 and the sha256 of PolyMac-1.0.0.zip (pushed to beomzh/homebrew-tap)
- [Changed] - VERSION: 1.0.1, the first PATCH after the 1.0.0 release; the next tag is 1.1.0

## 1.0.0 (2026-11-11)
[2026-11-11 17:48]
- [Changed] - CHANGELOG.md: record the PR #43 (chore/1.0.0-release-prep) push

[2026-11-11 17:48]
- [Changed] - VERSION: 1.0.0, the first stable release (every 1.0.0 ROADMAP item is done)
- [Changed] - docs/RELEASING.md, docs/RELEASING.ko.md: from 1.0.0 every PR bumps PATCH with no tag, and tags and releases happen only at each new MINOR (1.1.0, 1.2.0, ...); urgent fixes wait for the next MINOR unless released as an exception
- [Changed] - docs/ROADMAP.md, docs/ROADMAP.ko.md: mark the 1.0.0 stage as released
- [Changed] - README.md, README.ko.md: current version line now 1.0.0

[2026-11-11 10:54]
- [Changed] - CHANGELOG.md: record the PR #42 (feat/resource-budget-ci) push

[2026-11-11 10:53]
- [Added] - scripts/resource-budget.sh: launch a copy of the app as dev.polymac.budget and fail if idle memory >= 40 MB, 60 s average idle CPU >= 1%, or the caller grows >= 25 MB after 3 OCRs through the worker; writes a table to the CI run summary and cleans up its settings, data folder and keychain entry
- [Added] - .github/workflows/ci.yml: run scripts/resource-budget.sh on every PR; job timeout 40 minutes
- [Added] - Sources/OCRBench/WorkerMemory.swift `runWorkerMemory`: `--worker-memory <PolyMac binary>` measures the calling process's memory around 3 worker OCRs, in its own process so other tests can't skew it
- [Added] - Sources/PolyMacCore/SystemSupport.swift `AppIdentity`: dev.polymac.* builds other than dev.polymac.app use their own data folder and keychain service, so a measurement copy never touches the installed app's data
- [Changed] - Sources/PolyMacCore/SealedFiles.swift `KeychainKey`: keychain service from `AppIdentity.keychainService` (unchanged "dev.polymac" for the real app)
- [Changed] - Sources/OCRModule/OCRWorker.swift: `init(executable:)` is public for the bench tool
- [Added] - Tests/PolyMacCoreTests/AppPathsTests.swift: only other dev.polymac.* builds get separate data
- [Changed] - docs/ARCHITECTURE.md, docs/ARCHITECTURE.ko.md, docs/ROADMAP.md, docs/ROADMAP.ko.md, CONTRIBUTING.md, CONTRIBUTING.ko.md: describe the budget check, roadmap item done
- [Changed] - VERSION: 0.2.20

[2026-11-11 09:46]
- [Changed] - CHANGELOG.md: record the PR #41 (chore/0.2.18-release) push

[2026-11-11 09:45]
- [Changed] - packaging/homebrew/polymac.rb: version 0.2.18 and its sha256
- [Changed] - README.md, README.ko.md: current version 0.2.18
- [Changed] - CHANGELOG.md: add the 0.2.18 version line
- [Changed] - VERSION: 0.2.19

## 0.2.18 (2026-11-11)
[2026-11-09 21:40]
- [Changed] - CHANGELOG.md: record the PR #40 (fix/license-build-number) push

[2026-11-09 21:39]
- [Fixed] - scripts/build-app.sh: ship `LICENSE.txt` and `THIRD_PARTY_NOTICES.md` in `Contents/Resources`; release zips had no license text although Sparkle (MIT) and its bsdiff code (BSD) require the notice with binary copies
- [Added] - scripts/package-release.sh: refuse to package an app without the two license files
- [Added] - App/Info.plist: `NSHumanReadableCopyright` with the license and where the notices are
- [Added] - scripts/build-number.sh: build number from VERSION (major*1,000,000 + minor*1,000 + patch, pre-release one less); the commit count let feature-branch builds outnumber the next release so Sparkle hid it, and gave 1 in shallow clones
- [Changed] - scripts/build-app.sh: use scripts/build-number.sh for `CFBundleVersion`
- [Added] - scripts/test.sh: build number checks, including that it stays above the last commit-count build (43)
- [Fixed] - Sources/WindowModule/WindowModule.swift `frame(of:)`: check the AX value types before casting so an app returning something else cannot crash PolyMac
- [Changed] - docs/RELEASING.md, docs/RELEASING.ko.md, THIRD_PARTY_NOTICES.md, THIRD_PARTY_NOTICES.ko.md: describe the build number and the bundled notices
- [Changed] - VERSION: 0.2.18

[2026-11-09 21:32]
- [Changed] - CHANGELOG.md: record the PR #39 (chore/ci) push

[2026-11-09 21:32]
- [Fixed] - Sources/OCRModule/TextTranslator.swift `TranslationTaskView`: drop `await` on the synchronous `done` calls (compiler warning that failed the CI release-build step); same change as PR #38
- [Fixed] - Sources/CaptureModule/PinPanel.swift: `case 123...126 where` so the condition covers all four arrow keys, not only the last (compiler warning); same change as PR #38

[2026-11-09 21:25]
- [Changed] - CHANGELOG.md: record the PR #39 (chore/ci) push

[2026-11-09 21:25]
- [Fixed] - scripts/check-docs.sh: brace `$pairs` and `$en` before Korean text; bash 3.2 in a UTF-8 locale read the following character as part of the name and CI failed with "unbound variable"
- [Fixed] - scripts/package-release.sh: same fix for `$VERSION` in the missing-tag message

[2026-11-09 21:18]
- [Changed] - CHANGELOG.md: record the PR #39 (chore/ci) push

[2026-11-09 21:18]
- [Added] - .github/workflows/ci.yml: CI on every PR and push to main (macOS 26 runner) — scripts/test.sh (docs check + unit tests) and a release build that fails on compiler warnings
- [Changed] - CONTRIBUTING.md, CONTRIBUTING.ko.md: describe CI and require its `test` check in branch protection
- [Changed] - VERSION: 0.2.17

[2026-11-09 21:25]
- [Changed] - CHANGELOG.md: record the PR #38 (fix/ocr-worker-memory) push

[2026-11-09 21:25]
- [Fixed] - Sources/OCRModule/OCRWorker.swift `recognizeText`/`recognizeTables`: fall back to in-process recognition when the worker cannot be launched, instead of failing OCR
- [Fixed] - Sources/OCRModule/OCRWorker.swift `exchange`: a 30 s timeout no longer retries the same image (which could take another 30 s); poll retries on EINTR
- [Added] - Tests/OCRModuleTests/OCRWorkerTests.swift: launch-failure fallback test; POLYMAC_WORKER runs the worker tests against another binary, such as the installed signed app

[2026-11-09 21:17]
- [Changed] - CHANGELOG.md: record the PR #38 (fix/ocr-worker-memory) push

[2026-11-09 21:17]
- [Fixed] - Sources/OCRModule/OCRWorker.swift: OCR text and table recognition run in a short-lived `--ocr-worker` child process that exits 60 s after its last request, because Vision keeps its model in the calling process (+154 MB after three OCRs) with no way to unload it
- [Changed] - Sources/OCRModule/TextRecognizer.swift `OCRRunner`, Sources/OCRModule/TextTranslator.swift, Sources/PolyMacApp/Intents.swift: recognize through `OCRWorker.shared` (falls back to in-process outside an app bundle)
- [Changed] - Sources/PolyMacApp/main.swift: start as the OCR worker when launched with `--ocr-worker`
- [Added] - Tests/OCRModuleTests/OCRWorkerTests.swift: frame and pixel round trips, a real worker process matching in-process text and tables, relaunch after the worker is killed
- [Fixed] - Sources/CaptureModule/PinPanel.swift `keyDown`: the `where` only applied to the up arrow, so left/right/down were swallowed on pins even with no text selected
- [Changed] - Sources/OCRModule/TextTranslator.swift: removed unneeded `await` (compiler warning)
- [Changed] - docs/ARCHITECTURE.md, docs/ARCHITECTURE.ko.md, docs/SECURITY.md, docs/SECURITY.ko.md: describe the OCR worker and its measurements
- [Changed] - VERSION: 0.2.16

[2026-11-09 20:56]
- [Changed] - docs/*.md: reworded literal translations (SECURITY intro and headings, CONCEPT tagline and goals, ROADMAP, REFERENCES, UNINSTALLER, OCR-BENCH, RELEASING tables)
- [Changed] - docs/SECURITY.md, docs/CONCEPT.md, docs/ROADMAP.md: menu names match the app's English strings (Fix Korean Filenames, Pause Recording, Clear History (keeps pinned))
- [Fixed] - docs/ARCHITECTURE.md: rebuilt the overview diagram so every line fits its box
- [Fixed] - docs/ARCHITECTURE.md, docs/ARCHITECTURE.ko.md: clipboard storage is encrypted JSON, not SQLite

[2026-11-09 20:26]
- [Changed] - CHANGELOG.md: record the PR #37 (docs/english-docs) push

[2026-11-09 20:25]
- [Added] - CONTRIBUTING.ko.md, THIRD_PARTY_NOTICES.ko.md, App/README.ko.md, docs/*.ko.md: Korean copies of every document, with a language switch line and links to the other Korean documents
- [Changed] - CONTRIBUTING.md, THIRD_PARTY_NOTICES.md, App/README.md, docs/*.md: now in English, so every document has an English default like the README
- [Changed] - README.ko.md: links to docs and CONTRIBUTING point to the Korean versions
- [Changed] - README.md: OCR-BENCH table link uses the English anchor
- [Changed] - scripts/check-readme.sh -> scripts/check-docs.sh: checks every NAME.md / NAME.ko.md pair (headings, bash blocks, linked files with .ko.md matched to .md, language links) plus the README version
- [Changed] - scripts/test.sh: runs check-docs.sh
- [Changed] - CONTRIBUTING.md, CONTRIBUTING.ko.md: "Documents in two languages" rule replaces the README-only rule; CHANGELOG entries in English from 0.2.15
- [Changed] - docs/RELEASING.md, docs/RELEASING.ko.md: CHANGELOG language note, `--notes-file notes.md` in the example
- [Fixed] - docs/ARCHITECTURE.ko.md: dependency note said zero dependencies; Sparkle is the one dependency
- [Changed] - .github/pull_request_template.md: checklist item for updating both language versions
- [Changed] - CHANGELOG.md: header in English
- [Changed] - VERSION: 0.2.15

[2026-11-09 17:58]
- [Changed] - CHANGELOG.md: PR #36 (chore/0.2.13-release) push 기록

[2026-11-09 17:57]
- [Changed] - packaging/homebrew/polymac.rb: 0.2.13 version·sha256
- [Changed] - README.md, README.ko.md: 현재 버전 0.2.13
- [Changed] - CHANGELOG.md: 0.2.13 버전 줄
- [Changed] - VERSION: 0.2.14

## 0.2.13 (2026-11-09)
[2026-11-09 17:51]
- [Changed] - CHANGELOG.md: PR #35 (fix/cask-postflight-steps) push 기록

[2026-11-09 17:50]
- [Fixed] - packaging/homebrew/polymac.rb: Homebrew 7에서 deprecated 경고가 나는 `postflight` 블록을 `postflight_steps`의 `run`으로 교체 (동작 동일, 임시 폴더에서 quarantine 제거 확인)
- [Changed] - packaging/homebrew/polymac.rb: brew style 지적 반영 — desc 80자 미만, `depends_on macos: :sonoma`
- [Changed] - docs/RELEASING.md, docs/SECURITY.md: postflight 표기를 `postflight_steps`로
- [Changed] - VERSION: 0.2.13

[2026-11-09 15:40]
- [Fixed] - README.md, README.ko.md: 앞 커밋에서 빠진 현재 버전 0.2.11 표기

[2026-11-09 15:40]
- [Changed] - CHANGELOG.md: PR #34 (chore/0.2.11-release) push 기록

[2026-11-09 15:39]
- [Changed] - packaging/homebrew/polymac.rb: 0.2.11 version·sha256
- [Changed] - README.md, README.ko.md: 현재 버전 0.2.11
- [Changed] - VERSION: 0.2.12

## 0.2.11 (2026-11-09)
[2026-11-09 15:33]
- [Changed] - CHANGELOG.md: PR #33 (fix/0.2.11-clipboard-pin) push 기록

[2026-11-09 15:33]
- [Fixed] - Sources/ClipboardModule/ClipboardPanel.swift `handle`: ⌘P가 기록과 패널 목록을 따로 뒤집어 화면의 고정 표시가 실제와 반대로 보이던 문제. 여러 개를 고정해도 다음 복사 때 풀린 것처럼 보이고 해제도 거꾸로 동작했다. 고정은 기록 쪽에서만 바꾸고 패널은 그 결과를 받는다
- [Changed] - Sources/ClipboardModule/ClipboardPanel.swift `ClipboardPanelModel.togglePin`: 두 번 뒤집는 원인이라 삭제
- [Added] - Tests/ClipboardModuleTests/ClipboardPinTests.swift: ⌘P 키로 여러 개 고정, 새 복사 뒤 유지, 다시 눌러 해제 (수정 전 실패 확인)
- [Changed] - VERSION: 0.2.11

[2026-11-09 14:48]
- [Changed] - CHANGELOG.md: PR #32 (docs/readme-english) push 기록

[2026-11-09 14:47]
- [Changed] - CONTRIBUTING.md: 커밋 메시지와 PR 제목·설명을 영어로 쓰는 규칙 (CHANGELOG는 한국어 유지)
- [Changed] - .github/pull_request_template.md: PR 템플릿을 영어로, 두 README 함께 고치기 항목 추가

[2026-11-09 14:42]
- [Changed] - CHANGELOG.md: PR #32 (docs/readme-english) push 기록

[2026-11-09 14:42]
- [Changed] - README.md: 기본 README를 영어로 바꿈. 메뉴·버튼 이름은 앱의 영어 표시와 맞추고 한국어판 링크를 둠
- [Added] - README.ko.md: 기존 한국어 README를 옮기고 영어판 링크와 빌드마다 뜨는 키체인 암호 창 안내를 더함
- [Added] - scripts/check-readme.sh: 두 README의 제목 구조, bash 명령, 저장소 안 링크, 현재 버전이 같은지 검사해 한쪽만 고치는 것을 막음
- [Changed] - scripts/test.sh: 테스트 전에 README 검사 실행
- [Changed] - CONTRIBUTING.md: README는 두 언어로 함께 고친다는 규칙
- [Changed] - docs/RELEASING.md: 릴리스 때 두 README의 현재 버전 줄을 함께 바꿈
- [Changed] - VERSION: 0.2.10

[2026-11-06 11:24]
- [Changed] - CHANGELOG.md: PR #31 (chore/0.2.8-release) push 기록

[2026-11-06 11:24]
- [Changed] - packaging/homebrew/polymac.rb: 0.2.8 version·sha256
- [Changed] - README.md: 현재 버전 0.2.8
- [Changed] - VERSION: 0.2.9

## 0.2.8 (2026-11-06)
[2026-11-06 09:40]
- [Changed] - CHANGELOG.md: PR #30 (fix/0.2.8-clipboard-panel-position) push 기록

[2026-11-06 09:40]
- [Fixed] - Sources/ClipboardModule/ClipboardPanel.swift `makePanel`: 패널이 내용에 맞춰 코드 값보다 커져(781x548) 화면 아래쪽에서 열면 하단이 Dock에 가리거나 화면 밖으로 나가던 문제를 고침. 창 크기를 코드가 정하고 내용이 제목 표시줄 자리까지 채운다
- [Fixed] - Sources/ClipboardModule/ClipboardPanel.swift `onTogglePreview`: 화면 오른쪽 끝에서 미리보기를 펼치면 밖으로 나가지 않게 왼쪽으로 민다
- [Added] - Sources/ClipboardModule/PanelPlacement.swift: 패널 위치 계산을 창과 분리해 테스트할 수 있게 함
- [Added] - Tests/ClipboardModuleTests/PanelPlacementTests.swift: 화면 네 모서리, Dock 유무, 실제 패널 크기, 검색창 클릭 회귀 테스트
- [Changed] - VERSION: 0.2.8

[2026-11-04 14:48]
- [Changed] - CHANGELOG.md: PR #29 (feat/0.2.7-capture-table) push 기록

[2026-11-04 14:47]
- [Added] - Sources/PolyMacCore/Annotation.swift `AnnotationToolbar`, Sources/PolyMacCore/RegionCapture.swift `CaptureAction.table`: 캡처 도구 막대의 표 추출 단추
- [Added] - Sources/PolyMacCore/SelectionView.swift `keyDown`: G 키와 키 안내
- [Added] - Sources/CaptureModule/CaptureModule.swift `finish`: 캡처 영역 표 추출, 그린 표시를 뺀 원본으로
- [Changed] - README.md: 캡처 표 추출 안내
- [Changed] - VERSION: 0.2.7

[2026-11-04 13:24]
- [Changed] - CHANGELOG.md: PR #28 (feat/0.2.6-translation) 줄바꿈 수정 push 기록

[2026-11-04 13:23]
- [Fixed] - Sources/OCRModule/TranslationText.swift `TranslationText`: 줄 단위로 나눠 번역하고 줄바꿈·빈 줄·들여쓰기·목록 기호를 되붙임 — Apple 번역이 줄바꿈을 빈 줄로 늘리고 들여쓰기를 지웠다
- [Fixed] - Sources/OCRModule/TextTranslator.swift `TranslationDirection.source`: 한글 비율을 먼저 봄 — 웹 주소가 섞인 한글을 영어로, 한영 혼합을 프랑스어로 판단했다
- [Fixed] - Sources/OCRModule/LineJoiner.swift `startsNewParagraph`: 목록 항목과 일찍 끝난 줄은 새 문단 — 문단으로 잇기에서 목록·제목이 한 줄로 합쳐졌다
- [Added] - Sources/OCRBench/Translate.swift `runTranslate`: 인식 → 번역 결과 확인 (`scripts/ocr-bench.sh --translate`)
- [Added] - Tests/OCRModuleTests/TranslationTextTests.swift, Tests/OCRModuleTests/TranslationDirectionTests.swift: 줄 구조·혼합 언어 테스트
- [Changed] - README.md: 번역의 줄 처리 안내

[2026-11-04 13:18]
- [Changed] - CHANGELOG.md: PR #28 (feat/0.2.6-translation) 결과 창 push 기록

[2026-11-04 13:18]
- [Added] - Sources/OCRModule/TranslationResultPanel.swift `TranslationResultPanel`: 번역과 원문을 보여 주는 결과 창, 복사는 누를 때만 — 번역을 보기 전에 클립보드를 덮어쓰고 있었다
- [Changed] - Sources/OCRModule/TextTranslator.swift `OCRRunner.translate`: 자동 복사 제거, 결과 창에 표시, 걸린 시간 로그를 notice로
- [Changed] - Sources/OCRModule/OCRModule.swift, Sources/CaptureModule/CaptureModule.swift, Sources/PolyMacCore/Annotation.swift, Sources/PolyMacCore/SelectionView.swift: 문구와 호출 변경
- [Added] - Tests/OCRModuleTests/TranslationResultPanelTests.swift: 결과 창이 클립보드를 건드리지 않는지 테스트
- [Changed] - README.md, docs/ARCHITECTURE.md: 결과 창 사용법, 번역 실측값

[2026-11-04 13:13]
- [Changed] - CHANGELOG.md: PR #28 (feat/0.2.6-translation) 추가 push 기록

[2026-11-04 13:13]
- [Added] - Sources/PolyMacCore/AnnotationTextEditor.swift `AnnotationTextEditor`: 글자 표시 고르기·옮기기·크기 조절·고쳐 쓰기·지우기·되돌리기, 놓일 자리 미리 보기 — 넣은 글자를 고칠 방법이 없었다
- [Changed] - Sources/PolyMacCore/AnnotationTextEditor.swift `AnnotationTextInput`: NSTextView로 바꿔 확정 뒤 모양과 같은 자리에 표시, ⇧↩ 줄바꿈, 키 안내
- [Changed] - Sources/PolyMacCore/Annotation.swift `Annotation.fontSize`, `AnnotationRenderer.textBounds`: 글자별 크기와 영역, 입력 칸과 같은 기준선
- [Added] - Sources/PolyMacCore/Annotation.swift `AnnotationToolbar`, Sources/PolyMacCore/RegionCapture.swift `CaptureAction.translate`: 캡처 도구 막대의 번역 단추와 L 키
- [Changed] - Sources/PolyMacCore/SelectionView.swift, Sources/CaptureModule/PinPanel.swift: 글자 편집 연결, I자 커서, ⌘Z가 옮기기·크기 조절도 되돌림
- [Added] - Sources/CaptureModule/CaptureModule.swift `finish`: 캡처 영역 번역
- [Added] - Tests/PolyMacCoreTests/AnnotationTextEditorTests.swift: 위치·크기·되돌리기와 입력 칸·결과 픽셀 위치 비교 테스트
- [Changed] - README.md: 글자 사용법과 캡처 번역 키

[2026-11-04 12:56]
- [Changed] - CHANGELOG.md: PR #28 (feat/0.2.6-translation) push 기록

[2026-11-04 12:56]
- [Added] - Sources/OCRModule/TextTranslator.swift `TextTranslator`, `TranslationDirection`: Apple Translation 온디바이스 번역 (macOS 15+), 언어 방향 자동 선택, 모델이 없으면 macOS 내려받기 창
- [Added] - Sources/OCRModule/OCRModule.swift `translateRegion`, `translateClipboard`: `⌃⇧7` 영역 선택 → 번역, 메뉴의 클립보드 글 번역
- [Added] - Tests/OCRModuleTests/TranslationDirectionTests.swift: 언어 판별과 번역 방향 테스트
- [Added] - Sources/OCRBench/Budget.swift `runBudget`: OCR 지연·메모리 측정 (`scripts/ocr-bench.sh --budget`) — 자원 예산에 실측값이 없었다
- [Changed] - docs/ARCHITECTURE.md: 자원 예산 실측표, 사용 뒤 메모리는 목표 초과
- [Changed] - docs/SECURITY.md: 번역과 언어 모델 내려받기 안내
- [Changed] - README.md, docs/ROADMAP.md: 번역 안내, 후보에서 제외
- [Changed] - VERSION: 0.2.6

[2026-11-04 12:38]
- [Changed] - CHANGELOG.md: PR #27 (chore/0.2.5-release-0.2.4-followup) push 기록

[2026-11-04 12:38]
- [Changed] - packaging/homebrew/polymac.rb: 0.2.4 version·sha256 (tap 저장소와 같게)
- [Changed] - docs/RELEASING.md: 태그 규칙을 사용자에게 내보낼 때만으로 변경, 릴리즈 노트는 마지막 릴리즈 이후 전체를 적음
- [Changed] - README.md: 현재 버전 0.2.4, `brew upgrade`는 이름을 붙여야 한다는 안내 (auto_updates cask는 그냥 upgrade에서 건너뜀)
- [Changed] - VERSION: 0.2.5

## 0.2.4 (2026-11-04)
[2026-11-03 14:04]
- [Changed] - CHANGELOG.md: PR #26 (feat/0.2.4-clipboard-search-highlight) push 기록

[2026-11-03 14:04]
- [Added] - Sources/ClipboardModule/SearchHighlight.swift `SearchHighlight`: 검색 단어 분해·일치 범위(대소문자, 풀어진 한글 무시)·일치 근처부터 보이는 한 줄 요약 — 검색해도 어디가 맞았는지 보이지 않았다
- [Changed] - Sources/ClipboardModule/ClipboardPanel.swift `ClipboardRow.oneLine`: 일치 글자 굵게·노란 배경, 검색 중엔 일치 근처부터 보이고 뒤를 자름
- [Changed] - Sources/ClipboardModule/ClipboardPanel.swift `PreviewTextView`: 검색어 배경 강조, 첫 일치로 스크롤, 검색어만 바뀌어도 다시 강조
- [Changed] - Sources/ClipboardModule/ClipboardPanel.swift `refilter()`: 단어 분해를 SearchHighlight와 공유
- [Added] - Tests/ClipboardModuleTests/SearchHighlightTests.swift: 정규화·대소문자·겹침 합치기·요약 테스트
- [Changed] - README.md: 검색 강조와 긴 텍스트 검색 범위 안내
- [Changed] - VERSION: 0.2.4

[2026-11-02 13:28]
- [Changed] - CHANGELOG.md: PR #25 (feat/0.2.3-pin-resize) push 기록

[2026-11-02 13:26]
- [Added] - Sources/CaptureModule/PinResize.swift `PinResize`: 핀 가장자리·모서리 끌기 크기 계산(비율 유지, 반대쪽 고정, 20%~500%)과 크기 조절 커서
- [Added] - Sources/CaptureModule/PinPanel.swift `PinCanvasView`: 가장자리 띠에서 끌면 크기 조절, 추적 영역으로 커서 변경, 트랙패드 핀치 확대 — 스크롤 외에 크기를 바꿀 방법이 없었다
- [Changed] - Sources/CaptureModule/PinPanel.swift `PinPanel.zoom(times:)`, `resize(from:edges:dx:dy:)`: 스크롤·핀치·끌기가 같은 배율 범위를 쓰게 정리, 크기 조절 끝에 로그
- [Added] - Tests/CaptureModuleTests/PinResizeTests.swift: 가장자리 판정, 반대쪽 고정, 모서리, 배율 제한 테스트
- [Changed] - README.md: 핀 크기 조절 방법 안내
- [Changed] - VERSION: 0.2.3

[2026-11-02 13:22]
- [Changed] - PR #24 push: 단추·손상됨·rpath 수정 (01794f1)

[2026-11-02 13:20]
- [Fixed] - Sources/PolyMacCore/Toast.swift: 알림의 링크 단추가 눌리지 않던 문제 — 앞으로 나오지 않는 알림 창에서 일반 단추는 첫 클릭을 창 선택에 써 버려 FirstClickButton으로
- [Changed] - Sources/PolyMacCore/Annotation.swift `FirstClickButton`: 알림에서도 쓰게 모듈 안 공개
- [Added] - Sources/OCRModule/TextRecognizer.swift `linkActions`: 인식 결과의 글자 수·링크 수 로그 (단추 문제 진단용)
- [Fixed] - scripts/build-app.sh: Xcode 빌드가 넣는 툴체인 경로 rpath(/Applications/Xcode.app/…)를 실행 파일에서 지움 — 받는 Mac에는 없는 앱 밖 경로
- [Fixed] - packaging/homebrew/polymac.rb: 다른 Mac에서 "손상됨"으로 휴지통에 보내지던 문제 — postflight에서 quarantine 제거 (자체 서명 인증서를 받는 Mac이 믿지 않아서, 사용자 결정)
- [Fixed] - README.md, docs/RELEASING.md, docs/ARCHITECTURE.md: 받은 zip의 첫 실행 안내를 "그래도 열기"에서 xattr로 (손상됨 창에는 그래도 열기가 없음)
- [Changed] - docs/SECURITY.md: 다른 Mac 첫 실행 판정과 cask의 quarantine 제거 결정·영향, rpath 규칙

[2026-11-02 13:14]
- [Changed] - PR #24 push: feat/0.2.2-ocr-finish (2817229)

[2026-11-02 13:12]
- [Added] - Sources/OCRModule/LineJoiner.swift `indentation`, `isWide`: "보이는 줄 그대로"에서 줄 상자 왼쪽 위치로 줄 앞 들여쓰기를 되살림 (Vision이 버리는 공백)
- [Added] - Sources/OCRModule/TextRecognizer.swift `OCROptions.preserveIndent`, `OCRRunner.linkActions`: 들여쓰기 보존(기본 켬, 측정으로 결정), 결과의 웹 주소마다 알림 열기 단추
- [Added] - Sources/OCRModule/LinkDetector.swift `LinkDetector`: 글 속 http·https 주소 찾기 (저절로 열지 않음 — QR 피싱 방지)
- [Changed] - Sources/PolyMacCore/Toast.swift `Toast.Action`, `hide`: 알림 아래 단추 (단추가 있을 때만 클릭을 받고 6초 이상 표시), 사라지는 도중 새 알림이 뜨면 지우지 않음
- [Added] - Sources/CaptureModule/PinPanel.swift `beginTextSelection`, `endTextSelection`: 핀 우클릭 › 텍스트 선택 — 라이브 텍스트(VisionKit, 기기 안)로 글자 일부를 골라 ⌘C
- [Added] - scripts/make-ocr-samples.swift, Tests/OCRSamples: code-indent, yaml-indent, ko-list 샘플
- [Added] - Sources/OCRBench/main.swift `layout`: 공백·들여쓰기까지 비교하는 오류율(layout CER), no-indent 설정
- [Added] - Tests/OCRModuleTests/LineJoinerTests.swift, LinkDetectorTests.swift: 들여쓰기·흔들림·나란한 줄, 링크 찾기·스킴·개수 제한
- [Changed] - docs/OCR-BENCH.md: 새 샘플·layout 지표·2026-11-02 결과와 결정
- [Changed] - docs/ROADMAP.md, README.md, docs/SECURITY.md: 공백 보존·URL 감지·라이브 텍스트 완료, 링크는 누를 때만 연다
- [Changed] - VERSION: 0.2.2

[2026-11-02 12:55]
- [Changed] - PR #23 push: chore/0.2.1-homebrew-tap (09fbc23)

[2026-11-02 12:53]
- [Changed] - packaging/homebrew/polymac.rb: 0.2.0 zip의 sha256, 설치 명령에 brew trust 단계 (beomzh/homebrew-tap에 올린 것과 같은 내용)
- [Changed] - README.md: Homebrew 설치를 tap → trust → install 세 단계로 (Homebrew 7은 믿지 않은 tap의 cask를 거절)
- [Changed] - docs/RELEASING.md: tap 저장소 링크와 brew trust 안내
- [Changed] - VERSION: 0.2.1

## 0.2.0 (2026-11-02)
[2026-11-02 12:49]
- [Changed] - PR #22 push: 공개 키 커밋 (55e003d)

[2026-11-02 12:48]
- [Added] - App/sparkle-public-key.txt: Sparkle EdDSA 공개 키 (비밀 키는 배포자 키체인) — 이 파일이 있어 빌드에 업데이트 확인이 켜짐

[2026-11-02 12:45]
- [Changed] - PR #22 push: feat/0.2.0-shortcuts-updates (6f22810)

[2026-11-02 12:42]
- [Added] - Sources/PolyMacApp/Intents.swift `ExtractTextIntent`, `ExtractTableIntent`, `CaptureTextIntent`, `FixHangulIntent`: 단축어 앱 동작 목록에 뜨는 PolyMac 동작 4개 (결과는 단축어로만, 기능이 꺼져 있으면 거절)
- [Added] - App/en.lproj/Localizable.strings: 단축어 동작 이름·설명 영어
- [Added] - Sources/PolyMacApp/Updater.swift `Updater`: Sparkle 자동 업데이트, 기본 꺼짐 — 공개 키 없는 빌드에서는 시작하지 않음
- [Changed] - Sources/PolyMacApp/AppDelegate.swift `menuNeedsUpdate`, `applicationDidFinishLaunching`: 업데이트 확인 메뉴, 시작할 때 Updater 시작(자동 확인 꺼져 있으면 네트워크 없음)
- [Changed] - Sources/PolyMacApp/Settings.swift `FeaturesPane`: 업데이트 자동 확인 토글과 지금 확인 버튼
- [Added] - scripts/fetch-sparkle.sh: Sparkle 2.10.0을 curl로 받아 체크섬이 맞을 때만 Vendor/에 푼다 (SwiftPM 원격 바이너리 받기가 멈춰서)
- [Changed] - Package.swift: 로컬 binaryTarget Sparkle을 PolyMacApp에 연결
- [Changed] - scripts/build-app.sh: Xcode가 있으면 Xcode로 빌드해 App Intents 메타데이터 생성, Sparkle.framework 넣기(XPC 서비스 뺌)·rpath, 안쪽부터 서명, 공개 키를 Info.plist에
- [Changed] - scripts/test.sh: 테스트 전에 Sparkle 받기 (패키지 매니페스트가 Vendor 경로를 요구)
- [Changed] - scripts/package-release.sh: zip EdDSA 서명 + appcast.xml 생성, 키체인 키와 공개 키 일치 확인, cask용 sha256 출력
- [Changed] - App/Info.plist: SUFeedURL(GitHub latest appcast)·SUPublicEDKey 자리·자동 확인/자동 설치/기기 정보 보내기 끔·압축 풀기 전 서명 확인
- [Security] - App/PolyMac.entitlements: disable-library-validation 추가 — 팀 ID 없는 자체 서명 인증서로는 앱 안의 Sparkle.framework를 불러오지 못함 (사용자 결정, SECURITY.md에 영향 기록)
- [Added] - packaging/homebrew/polymac.rb: 개인 tap(beomzh/homebrew-tap)용 cask 원본
- [Changed] - .gitignore: Vendor/ 제외
- [Changed] - VERSION: 0.2.0 (이후 작업마다 PATCH, 태그는 0.2.0만)
- [Changed] - docs/SECURITY.md: 업데이트 확인 예외, library validation 결정과 영향, 의존성 1개, App Intents 경로
- [Changed] - docs/RELEASING.md: appcast 올리기, Homebrew 절차, 서명 키 만들기·보관, 0.2.0 이후 버전 규칙
- [Changed] - docs/ROADMAP.md: App Intents, Sparkle + Homebrew 완료
- [Changed] - README.md: 0.2.0, Homebrew 설치, 업데이트, 단축어 앱 동작, 네트워크 예외, Sparkle 고지
- [Changed] - THIRD_PARTY_NOTICES.md: Sparkle 출처·체크섬·라이선스 원문

[2026-10-30 13:16]
- [Changed] - fix/keychain-startup: PR #21 push (키체인 허용 창이 앱 시작을 멈추던 문제)

[2026-10-30 13:15]
- [Fixed] - Sources/ClipboardModule/ClipboardModule.swift `openStoreInBackground`, `storeOpened`: 키체인 허용 창이 뜨면 메인 스레드가 답(약 2분)을 기다려 앱 시작 전체가 멈추고 Finder·한글 정리·자동 정리·앱 삭제가 켜지지 않던 문제. 키를 백그라운드에서 읽고, 기다리는 동안은 메모리에만 기록(디스크 쓰기 없음), 키가 오면 저장된 기록을 열어 합침. 기다리는 사이 기능을 껐다 켜면 늦은 답은 버림
- [Changed] - Sources/ClipboardModule/ClipboardModule.swift `preparePanel`: 기록 창 미리 준비를 키가 온 뒤로 (기다리는 사이 열었으면 새 키로 다시 준비)
- [Added] - Sources/ClipboardModule/ClipboardItem.swift `merge`, `sameContent`: 기다리는 사이 복사한 것을 저장된 기록 위에 얹고 같은 내용은 새 쪽만
- [Added] - Tests/ClipboardModuleTests/ClipboardMergeTests.swift: 합치기 순서·중복 테스트
- [Changed] - docs/SECURITY.md: 키를 백그라운드에서 읽고 기다리는 동안 디스크에 쓰지 않음

[2026-10-30 13:11]
- [Changed] - feat/small-polish: PR #20 push (리뷰 반영, 실제 앱 검증)

[2026-10-30 13:10]
- [Changed] - Sources/NormalizeModule/ClipboardHangulFix.swift `fixedItems`: 복사할 때마다 이미지 같은 큰 데이터까지 읽던 것을, 글자에 고칠 낱자가 있을 때만 읽도록 (리뷰)
- [Changed] - Sources/NormalizeModule/HangulNormalizer.swift `composeHangul`: 긴 글을 배열로 펼치기 전에 낱자가 있는지 먼저 훑음

[2026-10-30 10:42]
- [Changed] - feat/small-polish: PR #20 push (복사한 글자 한글 붙이기, 잘라내기 대기 표시, 치환어 자동완성)

[2026-10-30 10:40]
- [Added] - Sources/NormalizeModule/HangulNormalizer.swift `composeHangul`: 풀어진 한글 낱자만 완성형으로 붙임 (전체 NFC는 한자 호환 문자·옴 기호까지 바꿔서 쓰지 않음)
- [Added] - Sources/NormalizeModule/ClipboardHangulFix.swift `ClipboardHangulFix`: 복사한 글자(일반·HTML·RTF)의 풀어진 한글을 붙여 클립보드에 다시 넣음. 감춘·잠깐 쓰는 항목과 Finder 파일 복사(⌘X 잘라내기 판정)는 건드리지 않고, 읽는 사이 새로 복사됐으면 덮어쓰지 않음
- [Added] - Sources/NormalizeModule/NormalizeModule.swift `toggleClipboardFix`: 메뉴에 켜고 끄기 (기본 켜짐)
- [Fixed] - Sources/ClipboardModule/ClipboardModule.swift `record(text:)`: Swift는 풀어진 한글과 붙은 한글을 같은 글자로 봐서 기록에 풀어진 쪽이 남던 것을 고친 쪽으로 바꿈
- [Added] - Sources/FinderModule/CutHUD.swift `CutHUD`: ⌘X로 잘라 둔 동안 화면 아래에 개수와 취소 버튼 표시 (Finder가 앞일 때만, 클립보드는 번호와 파일 개수만 봄), 다른 앱이 덮어쓰거나 ⌘C가 닿지 않으면 스스로 풀림
- [Changed] - Sources/FinderModule/FinderKeyTap.swift `onCut`, `onCutEnd`, `cancelCut`: 잘라내기 시작·끝(이동·취소)을 알리고 밖에서 취소할 수 있게
- [Changed] - Sources/FinderModule/FinderModule.swift `startKeyTap`, `toggleCutHUD`: 대기 표시 연결, 메뉴에 켜고 끄기 (끄면 예전처럼 잠깐 알림)
- [Added] - Sources/OrganizeModule/TemplateTokens.swift `TemplateTokens`: 치환어 목록·`{` 입력 중 후보·채우기·모르는 치환어·실제 이름 바꾸기와 같은 규칙의 예시 미리보기
- [Changed] - Sources/OrganizeModule/OrganizeEditor.swift `ActionEditor`, `TokenBar`: 이동·복사·이름 바꾸기 칸 아래에 치환어 단추, 예시 결과, 오타 경고
- [Added] - Tests/NormalizeModuleTests/ClipboardHangulTests.swift, Tests/FinderModuleTests/CutHUDTests.swift, Tests/OrganizeModuleTests/TemplateTokensTests.swift: 한글 붙이기·클립보드 제외 조건, 잘라내기 상태 판정, 치환어 자동완성 테스트
- [Changed] - README.md, docs/ROADMAP.md, docs/SECURITY.md: 세 기능 사용법과 상태표, 클립보드를 다시 쓰는 곳·잘라내기 표시가 읽는 것 명시

[2026-10-29 16:51]
- [Changed] - feat/ocr-tables: PR #19 push (main 병합, 충돌 정리)

[2026-10-29 16:46]
- [Changed] - feat/capture-pins: PR #18 push (첫 클릭 수정)

[2026-10-29 16:45]
- [Fixed] - Sources/CaptureModule/PinPanel.swift `acceptsFirstMouse`: 다른 앱을 쓰다 핀을 누르면 첫 클릭이 창을 앞으로 가져오는 데만 쓰여 두 번 눌러야 옮기기·그리기가 되던 문제 (배경 끌기를 끈 뒤 드러남)
- [Fixed] - Sources/PolyMacCore/Annotation.swift `FirstClickButton`, `SwatchButton`: 표시 도구 막대(앞으로 오지 않는 패널) 버튼·색상도 첫 클릭에 바로 눌리게

[2026-10-29 16:36]
- [Changed] - feat/capture-pins: PR #18 push (표시 편집 중 핀 이동 수정)

[2026-10-29 16:35]
- [Fixed] - Sources/CaptureModule/PinPanel.swift `PinPanel.init`, `mouseDownCanMoveWindow`: 표시 편집 중 그리려고 끌면 핀이 같이 움직이던 문제. 배경 끌기(isMovableByWindowBackground)는 macOS가 끌 영역을 미리 정해 편집 여부를 다시 묻지 않아서, 끄고 편집 중이 아닐 때만 performDrag로 옮김

[2026-10-29 16:22]
- [Changed] - feat/ocr-tables: PR #19 push (표 인식 TSV·Markdown, 단축어용 polymac:// URL)

[2026-10-29 16:20]
- [Added] - Sources/OCRModule/TableRecognizer.swift `TableGrid`, `TableRecognizer`, `TableFormat`: macOS 26 문서 인식으로 표를 찾아 TSV·Markdown·HTML로 변환 (합친 칸은 왼쪽 위만, 칸 안 줄바꿈은 한 칸). 표는 확대해도 나아지지 않아 확대 없이 읽음
- [Added] - Sources/OCRModule/TextRecognizer.swift `recognizeTableAndCopy`: 표를 클립보드에 (TSV면 서식 앱용 HTML 표도), 표가 없거나 macOS 26 미만이면 일반 텍스트로. 두 복사 함수가 성공 여부를 돌려주도록 변경 (단축어에 결과 알림)
- [Added] - Sources/OCRModule/OCRModule.swift `activate`, `menuItems`: ⌃⇧6 영역 → 표 복사, 클립보드 이미지에서 표 추출, 표 형식 메뉴, 단축어·URL로 부르기 허용 토글, polymac://ocr·ocr-table 등록·해제
- [Added] - Sources/PolyMacCore/URLActions.swift `URLActions`: polymac:// 동작 처리. 웹 링크로도 불릴 수 있어 기본 꺼짐, X-Callback 복귀 주소는 shortcuts://만 열어 다른 주소로 튕기지 못하게 함. 주소 전체는 로그에 남기지 않음
- [Added] - Sources/PolyMacCore/SystemSupport.swift `PasteboardWriter.copy(_:html:)`: 글자와 HTML을 함께 넣기
- [Added] - Sources/PolyMacApp/AppDelegate.swift `application(_:open:)`, App/Info.plist `CFBundleURLTypes`: polymac 스킴 등록
- [Added] - Sources/OCRBench/Tables.swift `runTableBench`, scripts/make-table-samples.swift, Tests/OCRSamples/tables: 표 인식 측정 (scripts/ocr-bench.sh --tables)
- [Added] - Tests/OCRModuleTests/TableGridTests.swift, Tests/PolyMacCoreTests/URLActionsTests.swift: 표 변환, URL 파싱·복귀 주소 제한, HTML 복사 테스트
- [Changed] - README.md, docs/OCR-BENCH.md, docs/ROADMAP.md: 표 추출·단축어 사용법, 표 측정 결과 반영

[2026-10-29 15:41]
- [Changed] - feat/capture-pins: PR #18 push (핀 클릭 통과·드래그 내보내기·최근 캡처, 클립보드 이미지 핀)

[2026-10-29 15:39]
- [Added] - Sources/PolyMacCore/RegionCapture.swift `PinService`: 다른 모듈(클립보드)이 캡처 모듈을 직접 참조하지 않고 이미지를 핀으로 띄우는 통로
- [Added] - Sources/CaptureModule/RecentCaptures.swift `RecentCaptures`, `PinExport`: 최근 캡처 10개를 메모리에만(PNG + 표시) 보관, ⌘드래그용 임시 PNG를 사용자 임시 폴더(0700/0600)에 쓰고 1시간 뒤 정리
- [Added] - Sources/CaptureModule/PinPanel.swift `setClickThrough`, `beginExport`: 핀 우클릭 › 클릭 통과(주황 테두리, 안내 토스트), ⌘드래그로 표시까지 합친 PNG를 다른 앱에 넣기
- [Added] - Sources/CaptureModule/CaptureModule.swift `menuItems`: 메뉴바에 클릭 통과 끄기, 최근 캡처 다시 고정(썸네일·시각·크기), 목록 지우기. 끌 때 PinService 해제·최근 기록·임시 파일 삭제
- [Added] - Sources/ClipboardModule/ClipboardPanel.swift `handle`: 이미지 항목에서 ⌘↩, 미리보기 "화면에 고정" 버튼, 하단 안내 갱신
- [Added] - Sources/ClipboardModule/ClipboardModule.swift `pinOnScreen`: 봉인된 이미지를 읽어 PinService로 핀 표시, 캡처 · 핀이 꺼져 있으면 안내
- [Added] - Tests/CaptureModuleTests/RecentCapturesTests.swift: 최근 캡처 개수·순서·복원, 내보내기 PNG 권한·정리 테스트 (임시 폴더를 따로 써 실행 중인 앱 파일을 건드리지 않음)
- [Changed] - Package.swift: CaptureModuleTests 테스트 대상 추가
- [Changed] - README.md, docs/ROADMAP.md: 핀 클릭 통과·⌘드래그·최근 캡처·클립보드 ⌘↩ 반영, 상태표와 로드맵 체크

[2026-10-29 15:30]
- [Changed] - CHANGELOG.md: PR #17 push 기록 (리뷰 후 수정)

[2026-10-29 15:30]
- [Fixed] - Sources/OCRModule/TextRecognizer.swift `recognize`: 기호 정리를 줄을 잇기 전에 — "한 줄로"·"문단으로 잇기"에서 줄 맨 앞 글머리표가 가운뎃점으로 바뀌던 문제
- [Fixed] - Sources/OCRBench/main.swift: 측정 전에 모든 설정을 한 번씩 돌려, 첫 설정에만 모델 준비 시간이 붙어 느려 보이던 문제 (실제 차이 +11 ms)
- [Added] - Tests/OCRModuleTests/OCRCleanupTests.swift `bulletsSurviveSingleLineJoin`: 한 줄로 이어도 글머리표 유지
- [Changed] - docs/OCR-BENCH.md: 다시 잰 결과로 갱신

[2026-10-29 15:24]
- [Changed] - CHANGELOG.md: PR #17 push 기록 (feat/ocr-accuracy)

[2026-10-29 15:24]
- [Added] - scripts/make-ocr-samples.swift, Tests/OCRSamples/: 한글 OCR 측정용 합성 샘플 14개(본문·작은 글씨·한영·숫자·URL·코드·다크 모드·흐린 글자·기호·큰 캡처)와 정답
- [Added] - Sources/OCRBench/main.swift, scripts/ocr-bench.sh, Package.swift: 설정별 글자 오류율(CER)·정확 일치·시간 비교 도구 (개발용, 앱 번들에는 없음)
- [Changed] - Sources/OCRModule/TextRecognizer.swift `OCROptions`: 인식 설정을 한곳에, 2 MP 이하 캡처는 2배로 키워 읽음 — 측정 오류율 1.58% → 0.93%
- [Added] - Sources/OCRModule/OCRCleanup.swift `OCRCleanup`: 한글 사이 •→·, •·•→… 기호 오인식 고치기
- [Added] - Tests/OCRModuleTests/OCRCleanupTests.swift: 기호 정리·확대·기본값 테스트
- [Added] - docs/OCR-BENCH.md: 측정 방법·결과와 결정(영어 먼저·사용자 단어장·대소문자 복원은 효과 없거나 나빠 제외)
- [Changed] - README.md, docs/ROADMAP.md: OCR 설정 안내, 측정 도구, 상태 갱신

[2026-10-29 14:57]
- [Changed] - CHANGELOG.md: PR #16 push 기록 (링크 복사 수정)

[2026-10-29 14:57]
- [Fixed] - Sources/ClipboardModule/ClipboardModule.swift `poll`: Chrome 등에서 링크가 든 글을 복사하면 링크가 사라지던 문제 — RTF뿐 아니라 HTML도 해석 없이 그대로 보관·복원
- [Fixed] - Sources/ClipboardModule/ClipboardModule.swift `poll`: 글자 없이 URL만 들어오는 링크 복사(Safari 우클릭 등)가 기록되지 않던 문제
- [Added] - Sources/ClipboardModule/ClipboardItem.swift `RichFormats`: 서식 타입별 데이터를 plist 파일 하나로, 예전 .rtf 파일도 읽음
- [Added] - Tests/ClipboardModuleTests/ClipboardItemTests.swift: HTML·RTF 왕복, 빈 값·큰 값 제외
- [Changed] - README.md: 서식 보관 안내에 HTML·링크 복사 반영

[2026-10-29 14:45]
- [Changed] - CHANGELOG.md: PR #16 push 기록 (feat/clipboard-rich-text)

[2026-10-29 14:44]
- [Added] - Sources/PolyMacCore/SystemSupport.swift `PasteboardOrigin`: PolyMac이 복사한 것에 기능별 출처 표식 타입을 붙임 (붙여넣기에는 영향 없음)
- [Changed] - Sources/OCRModule/TextRecognizer.swift, Sources/CaptureModule/CaptureModule.swift, Sources/CaptureModule/PinPanel.swift, Sources/FinderModule/FinderModule.swift, Sources/FinderModule/FinderServices.swift, Sources/PolyMacCore/SelectionView.swift: 복사할 때 출처(ocr·capture·paths·color) 넘김
- [Added] - Sources/ClipboardModule/ClipboardItem.swift `richFile`/`origin`: 서식 RTF 파일과 출처 필드, 모르는 출처 값은 무시
- [Added] - Sources/ClipboardModule/ClipboardModule.swift `record(text:rich:)`/`copyToPasteboard(plain:)`/`pastePlainNow`: RTF를 봉인 파일로 보관(5MB, HTML은 원격 리소스 때문에 제외)·다시 복사 시 서식 복원, 서식 없이 복사, 단축키(기본 없음)로 서식 없이 붙여넣기; 중복 처리 `bump`로 정리
- [Added] - Sources/ClipboardModule/ClipboardPanel.swift: ⌥↩/⌥⇧↩ 서식 없이, 목록·미리보기에 출처 태그와 서식 아이콘, 태그·"서식" 검색
- [Added] - Tests/ClipboardModuleTests/ClipboardItemTests.swift, Tests/PolyMacCoreTests/PasteboardOriginTests.swift: RTF 항목·모르는 출처·출처 표식 테스트
- [Changed] - README.md, docs/ROADMAP.md: 서식·출처 태그·서식 없이 붙여넣기 안내, 데이터 표에 clipboard-rich

[2026-10-29 14:17]
- [Changed] - CHANGELOG.md: PR #15 push 기록 (환경 설정 Finder 도구 탭)

[2026-10-29 14:17]
- [Added] - Sources/FinderModule/FinderAppsPane.swift `FinderAppsPane`: 환경 설정에서 터미널 앱·에디터 앱 고르기 (메뉴와 같은 설정, 다른 앱 고르기 포함)
- [Added] - Sources/PolyMacApp/Settings.swift `SettingsWindow.Tab.finder`: 환경 설정에 Finder 도구 탭
- [Changed] - README.md: 환경 설정 탭 표와 앱 고르기 안내에 Finder 도구 탭 추가

[2026-10-29 14:14]
- [Changed] - CHANGELOG.md: PR #15 push 기록 (feat/finder-open-in-editor)

[2026-10-29 14:14]
- [Added] - Sources/FinderModule/EditorApp.swift `EditorApp`: 에디터로 열기에 쓸 앱 — 알려진 에디터 8종 중 설치된 것, 직접 고른 앱, 폴더를 못 여는 앱에는 파일만
- [Added] - Sources/FinderModule/FinderModule.swift `openEditor`/`editorMenuItem`: ⌃⌥E로 Finder 선택 항목(없으면 현재 폴더)을 에디터로, 메뉴에서 에디터 앱 고르기; 선택 항목 AppleScript를 경로 복사와 함께 씀
- [Added] - Sources/FinderModule/FinderServices.swift `openInEditor`: 단축키·우클릭 공통 열기, 뺀 폴더 수 알림
- [Added] - Sources/PolyMacApp/ServicesProvider.swift, App/Info.plist, App/en.lproj/ServicesMenu.strings: 우클릭 서비스 "PolyMac: 에디터로 열기"
- [Changed] - Sources/PolyMacApp/PermissionStatus.swift: 자동화 › Finder 설명에 에디터로 열기 추가
- [Added] - Package.swift, Tests/FinderModuleTests/EditorAppTests.swift: FinderModule 테스트 대상과 에디터 고르기·폴더 거르기 테스트
- [Changed] - README.md, docs/ROADMAP.md: 에디터로 열기 사용법, 단축키 표, 상태 갱신

[2026-10-29 14:08]
- [Changed] - CHANGELOG.md: PR #14 push 기록 (설정 창 기본 크기)

[2026-10-29 14:08]
- [Changed] - Sources/PolyMacApp/Settings.swift `SettingsWindow.defaultSize`: 환경 설정 창을 처음부터 모든 탭 같은 큰 크기(1000x680, 화면에 맞춰 줄임)로 — 자동 정리 탭에서만 창이 커지던 동작과 탭별 크기 조정(fit) 제거

[2026-10-29 14:06]
- [Changed] - CHANGELOG.md: PR #14 push 기록 (설정 탭 전환 수정)

[2026-10-29 14:06]
- [Fixed] - Sources/PolyMacApp/Settings.swift `SettingsWindow.fit`: 자동 정리 탭을 처음 누르면 창만 커지고 탭이 안 바뀌던 문제 — 크기 조정을 SwiftUI 갱신 뒤로 미루고, 이벤트를 붙잡지 않는 animator()로 바꿈

[2026-10-29 14:03]
- [Changed] - CHANGELOG.md: PR #14 push 기록 (feat/organize-rules-transfer)

[2026-10-29 14:03]
- [Added] - Sources/OrganizeModule/RuleTransfer.swift `RuleTransfer`: 규칙만 담은 JSON 내보내기·가져오기 — 형식·schemaVersion·1MB 검사, 겹치는 id 새로 만들기, 가져온 규칙은 꺼진 상태
- [Added] - Sources/OrganizeModule/OrganizeEditor.swift `OrganizeEditorModel.move(from:to:)`: 규칙 목록을 끌어서 순서 바꾸기
- [Added] - Sources/OrganizeModule/OrganizeEditor.swift `exportRules`/`importRules`: 더 보기 메뉴에서 내보내기·가져오기, 가져올 때 뒤에 붙이기/모두 바꾸기 선택, 저장해야 반영
- [Added] - Tests/OrganizeModuleTests/RuleTransferTests.swift: 왕복, organize.json 읽기, 새 버전·다른 파일·큰 파일 거부, id 겹침
- [Changed] - README.md, docs/ROADMAP.md: 순서 드래그·내보내기/가져오기 완료로 갱신

[2026-10-29 13:51]
- [Changed] - feat/clipboard-encryption: PR #13 이미지 표시 수정 push

[2026-10-29 13:51]
- [Fixed] - Sources/ClipboardModule/ClipboardPanel.swift `ClipboardRow`, `ClipboardPreview`: 기록 창 이미지가 한참 뒤에야 보이던 문제 — 줄·미리보기가 썸네일을 직접 꺼내 model 변화를 지켜보지 않아, 다 읽혀도 스크롤·선택 이동 전까지 다시 그려지지 않음, 썸네일을 부모에서 넘겨 도착하면 그 줄만 다시 그림 (복호화 비용은 50 MB 이미지도 7.5 ms로 원인 아님)

[2026-10-29 13:47]
- [Changed] - feat/clipboard-encryption: PR #13 썸네일 수정 push

[2026-10-29 13:47]
- [Fixed] - Sources/ClipboardModule/ClipboardModule.swift `keep`: 방금 복사한 이미지가 기록 창에서 안 보이던 문제 — 파일을 쓰기 전에 목록에 먼저 넣어 썸네일이 없는 파일을 읽고 실패한 채 다시 시도하지 않음, 파일을 다 쓴 뒤 목록에 넣고 그사이 같은 내용이 들어왔으면 방금 쓴 파일은 버림
- [Fixed] - Sources/ClipboardModule/ClipboardPanel.swift `thumbnail`, `thumbnailFailed`: 썸네일을 못 읽으면 0.5·1·1.5초 뒤 다시 시도(3번), 그래도 안 되면 이유를 로그에 남김

[2026-10-29 13:39]
- [Changed] - feat/clipboard-encryption: PR #13 생성 push

[2026-10-29 13:38]
- [Added] - Sources/PolyMacCore/SealedFiles.swift `SealedFiles`, `KeychainKey`: 앱 데이터 파일 AES-GCM 봉인 읽기/쓰기(머리 PMS1, 평문 예전 파일은 읽고 다시 봉인), 키체인 256비트 키 — 키체인을 못 읽으면 새 키를 만들지 않음
- [Changed] - Sources/ClipboardModule/ClipboardModule.swift `openStore`, `load`, `sealExisting`, `saveNow`: 클립보드 기록(목록·이미지·긴 텍스트)을 봉인해 저장 — 같은 사용자 권한의 다른 프로그램이 읽지 못하게, 기존 평문은 처음 한 번 봉인, 열 수 없는 목록은 옆으로 치움, 키가 없으면 디스크 없이 메모리만
- [Changed] - Sources/ClipboardModule/ClipboardPanel.swift `previewText`, `thumbnail`: 봉인된 파일을 열어 미리보기·썸네일
- [Added] - Tests/PolyMacCoreTests/SealedFilesTests.swift `sealedFilesRoundTripAndMigrate`: 왕복, 디스크 평문 없음, 평문 마이그레이션, 다른 키·변조 거부
- [Changed] - README.md, docs/SECURITY.md, docs/ROADMAP.md: 저장 암호화 설명, 없는 기능(덮어쓰기 후 삭제) 문구 정정

[2026-10-29 13:28]
- [Changed] - feat/app-onboarding-permissions: PR #12 Dock 표시 push

[2026-10-29 13:28]
- [Added] - Sources/PolyMacCore/SystemSupport.swift `DockPresence`: 환경 설정·시작 안내·앱 삭제 창이 열려 있는 동안만 Dock·⌘Tab에 나옴 — 창이 다른 앱 뒤로 가도 다시 찾을 수 있게, 마지막 창을 닫으면 메뉴바 전용으로 돌아감
- [Added] - Sources/PolyMacApp/AppDelegate.swift `applicationShouldHandleReopen`: Dock 아이콘을 누르거나 실행 중에 Spotlight로 다시 열면 열린 창을 앞으로 (최소화한 창도)
- [Changed] - README.md: Dock 표시 설명

[2026-10-29 11:12]
- [Changed] - feat/app-onboarding-permissions: PR #12 시작 안내 창 수정 push

[2026-10-29 11:12]
- [Fixed] - Sources/PolyMacApp/Onboarding.swift `OnboardingWindow.show`: 시작 안내 창이 크기 조절이 안 되고 내용이 아래로 넘쳐 보이지 않던 문제 — 크기 조절 가능, 화면 높이 안으로 제한, 단계마다 스크롤
- [Added] - Sources/PolyMacApp/Onboarding.swift `OnboardingView.progress`: 위쪽 단계 이름(소개·기능 고르기·권한·마무리)을 눌러 바로 이동

[2026-10-29 11:01]
- [Changed] - feat/app-onboarding-permissions: PR #12 생성 push

[2026-10-29 11:00]
- [Added] - Sources/PolyMacApp/Onboarding.swift `OnboardingWindow`: 처음 실행 시 시작 안내(소개 → 기능 고르기 → 권한 → 마무리), 메뉴 › 시작 안내…로 다시 열기, 이미 쓰던 사람에게는 자동으로 띄우지 않음
- [Added] - Sources/PolyMacApp/PermissionStatus.swift `PermissionState`, `PermissionMemory`: 권한 상태 4종, 한 번 허용됐던 권한을 기억해 나중에 꺼지면(서명 변경 등) 알림
- [Added] - Sources/PolyMacCore/SystemSupport.swift `Permissions.automationFinder`, `requestAutomationFinder`, `relaunch`, `resetRecords`: Finder 자동화 상태를 묻지 않고 확인, 바로 묻기, 다시 실행, PolyMac 권한 기록만 지우기(tccutil)
- [Changed] - Sources/PolyMacApp/Settings.swift `PermissionsPane`, `SettingsModel`: 권한 탭에 자동화 상태·켜진 기능 기준 표시·화면 녹음 다시 실행·풀린 권한 경고·권한 기록 지우기
- [Changed] - Sources/PolyMacApp/AppDelegate.swift `showGuidanceAtLaunch`: 첫 실행 안내, 권한 기록을 지운 뒤 다시 열리면 권한 탭, 풀린 권한 알림, 메뉴에 시작 안내…
- [Fixed] - Sources/UninstallerModule/UninstallerModel.swift `PkgForget.run`: 비동기 안에서 세마포어로 스레드를 붙잡던 대기(Swift 6 경고)를 continuation으로
- [Changed] - README.md, docs/ROADMAP.md: 시작 안내·권한 화면 설명, 로드맵 완료 표시

[2026-10-29 10:44]
- [Changed] - fix/release-zip-xattr: PR #11 생성 push

[2026-10-29 10:44]
- [Fixed] - scripts/package-release.sh: zip에 확장 속성이 ._ 파일로 들어가 unzip으로 풀면 서명이 깨지던 문제 — 확장 속성 없이 묶고, ._ 파일 여부와 풀어 낸 앱의 서명을 확인 (0.1.0 Release는 같은 방식으로 직접 묶어 올림)
- [Changed] - docs/RELEASING.md: zip에 확장 속성을 넣지 않는 이유

[2026-10-29 10:39]
- [Changed] - chore/release-0.1.0: PR #10 Finder 잘라내기 수정 push

[2026-10-29 10:27]
- [Changed] - chore/release-0.1.0: PR #10 인증서 적용 push

[2026-10-29 10:22]
- [Changed] - chore/release-0.1.0: PR #10 인증서 스크립트 push

## 0.1.0 (2026-10-29)
[2026-10-29 10:39]
- [Fixed] - Sources/FinderModule/FinderKeyTap.swift `handle`, `send`: Finder ⌘X 후 ⌘V가 아무 동작도 안 하던 문제 — 지나가는 키 이벤트의 키 코드만 고쳐 쓰면 Finder가 원래 키(⌘X)로 받아 복사가 안 됨, 원래 키는 버리고 ⌘C·⌥⌘V를 새 이벤트로 보냄
- [Changed] - Sources/FinderModule/FinderKeyTap.swift: 잘라내기·일반 붙여넣기 로그에 클립보드 변경 번호와 파일 여부 기록 (다음 진단용)

[2026-10-29 10:27]
- [Changed] - scripts/make-signing-cert.sh: 인증서 이름을 PolyMac Beomzh로
- [Changed] - scripts/build-app.sh: "PolyMac "으로 시작하는 자체 서명 인증서를 찾도록 — 이름을 바꿔도 Apple Development로 잘못 서명하지 않게
- [Changed] - scripts/package-release.sh, README.md, docs/RELEASING.md: 인증서 이름 반영

[2026-10-29 10:22]
- [Added] - scripts/make-signing-cert.sh: 배포용 자체 서명 인증서 PolyMac Local(10년, 코드 서명 전용) 생성 — 서명에 개인정보가 드러나지 않고 매년 바뀌지 않게, 백업 .p12 암호는 화면에 보이지 않게 입력받음
- [Changed] - scripts/package-release.sh: Apple Development 인증서로 서명되면 묶지 않음 (이메일·실명 노출, 1년 만료)
- [Changed] - README.md, docs/RELEASING.md: 고정 인증서는 스크립트 권장, Apple Development를 배포에 쓰지 않는 이유와 백업 필요성

[2026-10-29 10:11]
- [Changed] - chore/release-0.1.0: PR #10 생성 push

[2026-10-29 10:09]
- [Added] - Sources/PolyMacCore/SystemSupport.swift `AppPaths.appendLine`, `rotateIfNeeded`: 기록 파일(organize-log·uninstall-log)이 끝없이 커지지 않게 1 MB를 넘으면 `.1`로 넘기고 하나만 남김
- [Added] - Tests/PolyMacCoreTests/AppPathsTests.swift `logRotatesAtLimitAndKeepsOnePrevious`: 한도에서 넘기기, 이전 파일 하나만, 권한 0600 유지
- [Added] - scripts/package-release.sh: 태그 찍힌 깨끗한 main에서 zip + sha256 만들기 (사전 배포 번호·ad-hoc 서명이면 멈춤)
- [Changed] - docs/RELEASING.md: 공증 없이 배포(Apple 개발자 프로그램 미가입), 고정 인증서 서명·인증서 이름 노출 주의, 묶기·올리기 명령
- [Changed] - docs/ARCHITECTURE.md, docs/CONCEPT.md, docs/ROADMAP.md: 공증·공식 Homebrew cask 전제를 GitHub Releases + 개인 tap으로
- [Changed] - README.md: 0.1.0 표기, 받아서 설치·체크섬 확인, "처음 열 때 막히면"(그래도 열기) 안내, 기록 파일 로테이트·uninstall-log 데이터 표
- [Changed] - VERSION: 0.1.0-alpha.1 → 0.1.0 (첫 공개 버전)

[2026-10-28 16:10]
- [Changed] - fix/capture-number-position: PR #9 생성 push

[2026-10-28 16:10]
- [Fixed] - Sources/PolyMacCore/Annotation.swift `drawNumber`: 번호 스탬프 2번부터 숫자가 동그라미 밖 엉뚱한 곳에 그려지던 문제 — CTLineGetImageBounds가 앞 표시가 남긴 글자 위치 기준으로 재서 그만큼 밀림, 재기 전에 글자 위치를 원점으로
- [Added] - Tests/PolyMacCoreTests/AnnotationTests.swift `everyNumberIsDrawnInsideItsCircle`: 번호 여러 개가 각자 동그라미 안에 그려지는지

[2026-10-28 16:02]
- [Changed] - feat/organize-background-quarters: PR #8 생성 push

[2026-10-28 16:01]
- [Changed] - Sources/OrganizeModule/OrganizeModule.swift `scan`, `pendingPlans`: 폴더 검사를 백그라운드로 옮김(큰 파일 내용 비교·Spotlight 조회 동안 메뉴·단축키가 멈추지 않게), 검사 중 새 요청은 겹쳐 돌지 않고 끝난 뒤 한 번 더
- [Added] - Sources/OrganizeModule/OrganizeModule.swift `FileStamp`, `executeAll`: 옮기기 직전 크기·수정 시각·파일 번호를 다시 비교해 검사 뒤 바뀐(복사·덮어쓰기 중) 파일은 건너뛰고 나중에 재검사
- [Changed] - Sources/OrganizeModule/OrganizeModule.swift `facts`: 켜진 규칙이 안 쓰는 Spotlight·중복 비교는 읽지 않음, Finder 복사 중 표시(생성일 1984-01-24) 감지
- [Added] - Sources/OrganizeModule/RuleEngine.swift `FileFacts.modifiedAt`, `isBusy`, `RuleEngine.needs`: 방금 덮어쓰거나 고쳐 저장한 파일도 대기 시간만큼 기다림
- [Added] - Sources/WindowModule/WindowModule.swift `Action.topLeft` 등: 4분의 1 배치 4종, 기본 단축키 없음
- [Changed] - Sources/PolyMacCore/HotkeyCenter.swift `defaultCombo`, Sources/PolyMacCore/PolyMacModule.swift `hotkey`: 기본 단축키 없는 동작 등록 가능
- [Added] - Sources/PolyMacApp/ShortcutSettings.swift `clear`: 단축키 줄마다 지우기(사용 안 함) 버튼
- [Added] - Tests/OrganizeModuleTests/RuleEngineTests.swift: 수정·복사 중 대기, needs 판정 테스트
- [Fixed] - README.md: 구현 안 된 기능에 (예정) 표시, 핀 고정 키 P→F, 중복·모든 파일 조건 JSON 설명, 내보내기 문구 정정, 4분의 1 단축키·검사 안전장치 안내
- [Changed] - docs/ROADMAP.md: 4분의 1 배치 단축키 완료

[2026-10-28 15:46]
- [Changed] - feat/normalize-folders: PR #7에 미리보기 모드 확인 후 정리 push

[2026-10-28 15:46]
- [Added] - Sources/OrganizeModule/OrganizeModule.swift `confirmPreviewRun`: 미리보기 모드에서 "지금 정리 실행"을 누르면 정리할 파일·동작 목록을 확인 창으로 보여주고, "정리하기"를 누르면 이번 한 번만 실제로 정리(미리보기 모드 유지, 되돌리기 가능) — 기록만 남고 알림이 없어 실행이 안 된 것처럼 보이던 문제
- [Changed] - Sources/OrganizeModule/OrganizeModule.swift `pendingPlans`, `executeAll`, `runNow`: 계획 모으기와 실행을 나눔, 맞는 파일이 없으면 항상 알림, 처리 알림에 되돌리기 안내
- [Changed] - README.md: 미리보기 모드에서 지금 정리 실행 안내

[2026-10-28 15:38]
- [Changed] - feat/normalize-folders: PR #7에 설정 창 크기·앞에 띄우기 수정 push

[2026-10-28 15:38]
- [Fixed] - Sources/PolyMacApp/Settings.swift `SettingsWindow.fit`: 환경 설정 창이 탭 내용에 따라 저절로 크기가 바뀌어 자동 정리 탭에서 맞지 않던 문제 — 최소 크기만 따르고, 자동 정리 탭은 1000×680, 나머지는 760×560 이상으로 키움(사용자가 키운 크기는 유지, 화면 밖으로 안 나감)
- [Fixed] - Sources/PolyMacCore/SystemSupport.swift `NSWindow.bringToFront`: 메뉴바 앱의 활성화 요청이 거절되면 창이 다른 앱 뒤에 뜨던 문제 — orderFrontRegardless로 맨 앞에, 메뉴가 닫힌 뒤 한 번 더
- [Changed] - Sources/UninstallerModule/UninstallerModule.swift: 앱 삭제 창도 bringToFront 사용

[2026-10-28 15:35]
- [Changed] - feat/normalize-folders: PR #7에 기간 조건 개월·년 단위 push

[2026-10-28 15:35]
- [Added] - Sources/OrganizeModule/RuleRows.swift `ConditionRow.TimeUnit`: 기간 조건(받은 지·안 연 지)에 일·개월·년 단위 — 저장은 일 수 그대로(1개월 30일, 1년 365일), 불러올 때 나누어떨어지는 가장 큰 단위로 표시
- [Changed] - Sources/OrganizeModule/OrganizeEditor.swift `ConditionEditor`: 기간 숫자 칸 옆 단위 선택
- [Added] - Tests/OrganizeModuleTests/RuleRowsTests.swift: 단위 변환 테스트
- [Changed] - README.md: 조건 표의 기간 설명

[2026-10-28 15:32]
- [Changed] - feat/normalize-folders: PR #7에 규칙 편집 입력란 수정 push

[2026-10-28 15:32]
- [Fixed] - Sources/OrganizeModule/OrganizeEditor.swift `InputBox`, `ConditionEditor`, `ActionEditor`: 규칙 편집의 조건·동작·이름 입력란이 grouped Form 기본 모양(테두리 없음, 자리표시 글이 왼쪽 이름표로 빠짐)이라 칸으로 보이지 않던 문제 — 테두리 칸 + 칸 안 자리표시 글 + 왼쪽 정렬, 숫자 칸에 MB·일 단위 표시

[2026-10-28 15:28]
- [Changed] - feat/normalize-folders: PR #7에 자동 정리 "모든 파일" 조건 push

[2026-10-28 15:28]
- [Added] - Sources/OrganizeModule/OrganizeRule.swift `Condition.allFiles`, RuleEngine.swift `evaluate`: 자동 정리 조건 "모든 파일" — 감시 폴더의 파일 전체에 동작을 걸 수 있게 (빈 조건 규칙은 여전히 아무 파일과도 맞지 않음, 다운로드 중·폴더 제외)
- [Added] - Sources/OrganizeModule/RuleRows.swift, OrganizeEditor.swift: 편집 화면 조건 목록 맨 위에 "모든 파일"과 주의 설명
- [Added] - Tests/OrganizeModuleTests/RuleRowsTests.swift: 모든 파일·빈 조건·다운로드 중 파일 테스트
- [Changed] - README.md: 조건 표에 모든 파일

[2026-10-28 15:23]
- [Changed] - feat/normalize-folders: PR #7에 자동 정리 규칙 환경 설정 탭 push

[2026-10-28 15:23]
- [Added] - Sources/OrganizeModule/OrganizeStore.swift `OrganizeStore`, `OrganizeRulesPane`: organize.json 읽기·쓰기를 모듈 밖으로 빼 기능이 꺼져 있어도 규칙 편집, 환경 설정에 넣을 자동 정리 탭
- [Changed] - Sources/OrganizeModule/OrganizeEditor.swift `OrganizeEditorView`: 환경 설정에 들어가도록 닫기 버튼 선택·최소 크기 축소, 별도 창(OrganizeEditorWindow) 삭제
- [Changed] - Sources/OrganizeModule/OrganizeModule.swift: 저장 알림을 받으면 다시 불러오기, 메뉴 "규칙 편집…"은 환경 설정 › 자동 정리 탭을 염
- [Added] - Sources/PolyMacCore/PolyMacModule.swift `ModuleContext.openSettings(tab:)`, `SettingsRequest`: 모듈이 환경 설정 탭을 열어 달라고 요청
- [Changed] - Sources/PolyMacApp/Settings.swift, AppDelegate.swift: 자동 정리 탭 추가, 탭 열기 요청 처리, 창 기본 크기 900×620
- [Changed] - README.md: 자동 정리 규칙 편집 위치 안내, 환경 설정 탭 표

[2026-10-28 15:16]
- [Changed] - feat/normalize-folders: push 후 PR #7 생성 (자소분리 검사 폴더 지정)

[2026-10-28 15:15]
- [Added] - Sources/NormalizeModule/NormalizeFolders.swift `NormalizeFolders`: 자소분리 검사 폴더 목록을 변수 normalize.folders(끈 폴더는 normalize.disabledFolders)로 저장, 예전 normalize.extraFolders 이어받기, 홈 폴더 안의 실제 폴더만 허용(홈 전체·~/Library 거부) — 다운로드·데스크탑 고정 + 추가만 되던 것을 전체 지정 가능하게
- [Changed] - Sources/NormalizeModule/NormalizeModule.swift: 새 목록 사용, 목록이 바뀌면 감시 다시 시작, 폴더가 없으면 감시하지 않음
- [Added] - Sources/PolyMacApp/Settings.swift `NormalizePane`: 환경 설정 › 한글 파일명 — 폴더 추가·빼기·켜기/끄기·기본값, 막힌 폴더는 이유 표시
- [Added] - Tests/NormalizeModuleTests/NormalizeFoldersTests.swift: 기본값·이어받기·저장·허용 검사 테스트
- [Changed] - README.md: 검사 폴더 바꾸기 안내(환경 설정·defaults 변수), 환경 설정 탭 표

[2026-10-28 15:10]
- [Changed] - CHANGELOG.md: PR #5 머지 후 main을 feat/toast-style에 합침 — 두 브랜치 기록 모두 유지

[2026-10-28 15:09]
- [Changed] - feat/toast-style: PR #6에 알림 제목·내용 상자 분리 push

[2026-10-28 15:09]
- [Changed] - Sources/PolyMacCore/Toast.swift `Toast.show(_:content:)`: 안내 첫 줄은 가운데·굵게, 다음 줄은 가운데 보조 설명, 추출한 글 같은 내용은 아래 별도 상자(왼쪽 정렬, 6줄) — 안내와 내용이 섞여 보이던 문제
- [Changed] - Sources/OCRModule/TextRecognizer.swift `OCRRunner.recognizeAndCopy`: 미리보기를 내용 상자로 분리, 문구 "텍스트를 클립보드에 복사했습니다"
- [Changed] - Sources/PolyMacApp/Settings.swift `NotificationsPane`: 미리보기에 내용 상자도 함께 표시

[2026-10-28 15:02]
- [Changed] - feat/toast-style: PR #6에 한글 입력 캡처 단축키 수정·알림 위치·시간·끄기 push

[2026-10-28 15:02]
- [Fixed] - Sources/PolyMacCore/KeyInput.swift `NSEvent.latinKey`: 한글 입력 상태에서 캡처 단축키(R·A·P·T·F·C 등)가 "ㄱ" 같은 한글로 들어와 동작하지 않던 문제 — 글자 대신 자판 위치로 판단
- [Fixed] - Sources/PolyMacCore/SelectionView.swift, Sources/CaptureModule/PinPanel.swift, Sources/ClipboardModule/ClipboardPanel.swift: 키 판단을 `latinKey`로
- [Added] - Sources/PolyMacCore/ToastStyle.swift `ToastPosition`, `isEnabled`, `seconds`: 알림 위치 7곳, 표시 시간(1~10초, 오래 뜨는 안내는 같은 비율), 알림 끄기
- [Changed] - Sources/PolyMacCore/Toast.swift `Toast.show`: 꺼져 있으면 띄우지 않고, 위치·시간 적용
- [Added] - Sources/PolyMacApp/Settings.swift `NotificationsPane`: 알림 보이기·위치·표시 시간
- [Added] - Tests/PolyMacCoreTests/ToastStyleTests.swift: 위치·시간·끄기, 한글 입력 키 판단 테스트
- [Changed] - README.md: 알림 탭 설명, 한글 입력에서도 캡처 단축키 동작 안내

[2026-10-28 14:53]
- [Changed] - feat/toast-style: PR #6에 알림 색 견본·직접 고르기 push

[2026-10-28 14:53]
- [Changed] - Sources/PolyMacApp/Settings.swift `NotificationsPane`, `ColorChoiceRow`: 글자색·배경색을 "시스템 설정 따르기" 토글 뒤에 숨기지 않고 [시스템] [견본 6개] [직접 고르기]를 한 줄에 항상 보이게 — 직접 고르기가 없는 것처럼 보이던 문제
- [Changed] - README.md: 알림 탭 설명에 견본·직접 고르기 추가

[2026-10-28 14:47]
- [Changed] - feat/toast-style: push 후 PR #6 생성 (환경 설정 알림 모양)

[2026-10-28 14:46]
- [Added] - Sources/PolyMacCore/ToastStyle.swift `ToastStyle`: 안내 알림의 글자색·배경색(미지정 시 라이트·다크 모드 따름)·글자 크기·최대 너비·여백을 UserDefaults(toast.*)에 저장, 범위 밖 값과 잘못된 색은 보정
- [Changed] - Sources/PolyMacCore/Toast.swift `Toast.show`: 저장된 모양을 적용, 배경색을 직접 정하면 단색 박스, 미리보기용 `show(_:duration:style:)` 추가
- [Added] - Sources/PolyMacApp/Settings.swift `NotificationsPane`: 환경 설정 › 알림 탭 — 색 고르기, 크기 슬라이더, 바꾸면 바로 미리보기, 기본값으로
- [Added] - Tests/PolyMacCoreTests/ToastStyleTests.swift: 색 변환·저장·보정 테스트
- [Changed] - README.md: 환경 설정 탭 표에 알림 탭 추가

[2026-10-28 15:22]
- [Changed] - feat/remaining-features: push 후 PR #5 생성 (캡처 도구, Finder 우클릭, 클립보드 파일, 설치 기록, OCR 줄바꿈, 가장자리 배치, 자동 정리 편집)

[2026-10-28 15:18]
- [Changed] - docs/ROADMAP.md: 체크 항목을 실제 구현 상태로 갱신, 남은 일은 별도 줄로 분리

[2026-10-28 15:10]
- [Added] - Sources/OrganizeModule/OrganizeEditor.swift: 자동 정리 규칙 편집 창 — 규칙 목록(켜기·추가·삭제·순서), 조건·동작 편집, 감시 폴더 추가·끄기, 미리보기 모드·기다릴 시간, 빈 값 검사 후 저장
- [Added] - Sources/OrganizeModule/RuleRows.swift: 조건·동작을 편집용 줄로 바꾸고 되돌리기, 파일 종류 이름, 중복 이름 판정("이름 (1).pdf", "이름 2.pdf")
- [Changed] - Sources/OrganizeModule/OrganizeModule.swift: 메뉴 "규칙 편집…", 저장 시 바로 반영, 중복 판정(번호 뗀 원래 파일과 크기·내용 비교)
- [Added] - Tests/OrganizeModuleTests/RuleRowsTests.swift: 편집 줄 변환·중복 판정 테스트
- [Changed] - README.md: 규칙 편집 화면 안내, 중복 조건 설명, 개발 현황 갱신

[2026-10-28 14:52]
- [Added] - Sources/WindowModule/EdgeSnap.swift: 가장자리 끌기 배치 — 왼쪽·오른쪽 끝 절반, 위 최대화, 모서리 4분의 1, 놓을 자리 미리보기(클릭 통과), 마우스 전역 감시(키 입력은 보지 않음)
- [Added] - Sources/WindowModule/WindowModule.swift: 메뉴 토글(UserDefaults window.edgeSnap, 기본 꺼짐 — macOS 창 타일링과 겹침 방지), 스냅도 ⌥⌘Z로 되돌리기
- [Added] - Package.swift, Tests/WindowModuleTests: 스냅 영역·자리 계산 테스트
- [Changed] - README.md: 가장자리 끌기 안내, 개발 현황 갱신

[2026-10-28 14:40]
- [Added] - Sources/OCRModule/LineJoiner.swift: 텍스트 추출 줄바꿈 정리 — 보이는 줄 그대로 / 문단으로 잇기(줄 간격·들여쓰기·짧은 줄로 문단 판단) / 한 줄로, 영어 줄 끝 하이픈 잇기
- [Changed] - Sources/OCRModule/TextRecognizer.swift: 인식한 줄의 위치를 함께 넘겨 줄바꿈 방법대로 합침
- [Added] - Sources/OCRModule/OCRModule.swift: 메뉴 › 줄바꿈 하위 메뉴 (UserDefaults ocr.lineMode)
- [Added] - Package.swift, Tests/OCRModuleTests: 줄바꿈 정리 테스트
- [Changed] - README.md: OCR 줄바꿈 안내, 개발 현황 표(OCR 줄바꿈·Core 환경설정) 갱신

[2026-10-28 14:34]
- [Added] - Sources/UninstallerCore/LeftoverItem.swift, Sources/UninstallerModule/UninstallerModel.swift: 설치 기록(pkg)은 휴지통 대신 pkgutil --forget(관리자 암호 한 번), 패키지 ID는 영문·숫자·.-_만 허용
- [Added] - Sources/UninstallerModule/UninstallerModel.swift, UninstallerView.swift: "목록 저장…" — 지우기 전 고른 항목(없으면 전체)을 .tsv로
- [Added] - Tests/UninstallerCoreTests: 설치 기록 ID 검사 테스트
- [Changed] - README.md, docs/UNINSTALLER.md: 설치 기록 정리·목록 저장 안내

[2026-10-28 14:32]
- [Added] - Sources/ClipboardModule/ClipboardItem.swift, ClipboardModule.swift, ClipboardPanel.swift: Finder에서 복사한 파일·폴더 기록(경로만, 고르면 다시 파일로 들어가 Finder ⌘V), 목록·미리보기에 파일 표시
- [Added] - Sources/ClipboardModule/ClipboardModule.swift: 기록하지 않을 앱 — 메뉴에서 앞에 있는 앱을 바로 제외·다시 포함
- [Added] - Tests/ClipboardModuleTests: 파일 항목·앱 제외 테스트
- [Changed] - README.md: 클립보드 단축키 표를 실제 동작(↩ 복사, ⇧↩ 붙여넣기, ⌘1~⌘0, ⌘P, ⌘⌫)으로 바로잡음, 파일 기록·앱 제외 안내

[2026-10-28 14:31]
- [Added] - Sources/PolyMacApp/ServicesProvider.swift, App/Info.plist(NSServices), App/en.lproj/ServicesMenu.strings: Finder 우클릭 메뉴(macOS 서비스) — 여기서 터미널 열기, 경로 복사, 폴더로 보내기, 한글 파일명 정리, Windows용으로 압축. Finder 확장·Xcode 없이 동작, 자동화 권한 불필요
- [Added] - Sources/FinderModule/FinderServices.swift: 고른 항목으로 터미널 열기·경로 복사, 지정 폴더로 보내기(이동/복사, 이름 충돌 시 " 2", 마지막 폴더 기억)
- [Added] - Sources/NormalizeModule/NormalizeServices.swift, HangulNormalizer.swift: 하위 폴더까지 NFC 정리(개수 확인 후, 앱·번들·.git·숨김 제외)
- [Added] - Sources/NormalizeModule/WindowsZip.swift: UTF-8 이름 플래그를 켠 zip 작성기(deflate, NFC 이름, .DS_Store·__MACOSX 제외, 4 GB까지) — macOS 기본 압축은 이 표시가 없어 Windows에서 한글이 깨짐
- [Added] - Tests/NormalizeModuleTests: 하위 폴더 정리, zip 플래그·내용 왕복 테스트 (총 32개)
- [Changed] - README.md: 우클릭 메뉴 사용법, 개발 상태

[2026-10-28 11:00]
- [Removed] - README.md: "같은 일을 하는 앱 끄기" 안내 단계
- [Added] - Sources/PolyMacCore/Annotation.swift: 표시 도구 글자(E)·모자이크(M)·번호(N), 글자 입력 칸(↩ 확정·Esc 취소), 모자이크는 원본을 10pt 칸으로 뭉갬
- [Changed] - Sources/PolyMacCore/SelectionView.swift, Sources/CaptureModule/PinPanel.swift: 캡처 화면·핀 표시 편집에서 새 도구 사용, 단축키 안내에 E M N
- [Fixed] - Sources/PolyMacCore/RegionCapture.swift: 글자 입력 중 Esc가 캡처 전체를 취소하지 않게
- [Added] - Tests/PolyMacCoreTests/AnnotationTests.swift: 모자이크·번호·글자 렌더링 테스트

[2026-10-28 10:52]
- [Fixed] - Sources/PolyMacApp/Settings.swift: 환경 설정 사이드바를 접으면 여는 버튼이 툴바 오른쪽 위로 옮겨 가던 문제 — 사이드바를 항상 펼치고 접기 버튼 제거

[2026-10-28 10:46]
- [Changed] - 저장소: 위 변경(커밋 2d016a3)을 push, PR #4 생성

[2026-10-28 10:46]
- [Added] - Sources/PolyMacApp/Settings.swift: 환경 설정 창(⌘,) — 기능 켜기/끄기·로그인 시 자동 실행·데이터 폴더, 언어, 단축키, 권한(허용 상태·쓰는 기능·설정 바로가기) 네 탭
- [Changed] - Sources/PolyMacApp/AppDelegate.swift: 메뉴바 메뉴를 앱 삭제·기능 도구·환경 설정·종료로 줄임, 켜진 기능에 권한이 빠지면 "권한이 필요합니다…" 표시, 언어를 바꾸면 켜진 기능을 다시 올려 새 언어 적용
- [Changed] - Sources/PolyMacApp/ShortcutSettings.swift: 별도 창 대신 환경 설정의 단축키 탭으로
- [Added] - Sources/PolyMacL10n: 언어 설정(시스템/한국어/English)과 L("한국어", "English") 문구 고르기
- [Changed] - Sources/PolyMacCore/PolyMacModule.swift: 기능 이름·한 줄 설명을 두 언어로
- [Changed] - Sources/*: 화면 문구 전체(메뉴·알림·캡처 안내·클립보드·Finder·자동 정리·앱 삭제)에 영어 추가, 언어를 따라야 하는 static let(프리셋·색상표·터미널 목록)을 계산 속성으로
- [Added] - App/en.lproj/InfoPlist.strings, App/Info.plist, scripts/build-app.sh: macOS 권한 안내 문구 영어판
- [Added] - Tests: 기능 이름이 언어를 따르는지, 앱 삭제 문구 테스트는 한국어로 고정
- [Changed] - README.md, docs/ARCHITECTURE.md: 환경 설정 사용법, 화면 언어 규칙(6-1)

[2026-10-28 10:28]
- [Changed] - 저장소: 위 수정(커밋 963d32d)을 PR #3 브랜치에 push

[2026-10-28 10:28]
- [Added] - Sources/UninstallerModule/UninstallerView.swift, UninstallerModel.swift: 휴지통으로 못 옮긴 항목 안내 상자 — "Finder에서 열기"로 그 항목을 골라 둔 채 Finder를 열고 휴지통으로 옮기는 방법 안내, Containers 폴더는 macOS가 폴더 자체를 지킨다는 설명
- [Fixed] - Sources/PolyMacCore/Toast.swift: 알림 문구가 흰 글자 고정이라 라이트 모드에서 잘 안 보이던 문제 — 시스템 모드를 따르는 글자색·박스(popover 재질, 테두리)

[2026-10-28 10:19]
- [Changed] - 저장소: 위 수정(커밋 3611435)을 PR #3 브랜치에 push

[2026-10-28 10:19]
- [Fixed] - Sources/UninstallerModule/UninstallerModel.swift: 남은 흔적에서 하나를 지우면 고르지 않은 다른 묶음까지 목록에서 사라져 "다시 찾기"가 필요하던 문제 — 디스크에 아직 있는 항목은 목록에 그대로 둠 (앱 모드도 같음)
- [Added] - Sources/UninstallerCore/LeftoverScanner.swift: stillPresent(지운 뒤 남은 항목, 링크는 따라가지 않음)
- [Added] - Tests/UninstallerCoreTests/LeftoverScannerTests.swift: 지운 항목만 목록에서 빠지는지 테스트 (총 26개)

[2026-10-28 10:16]
- [Changed] - 저장소: 위 수정(커밋 88d76b8)을 push, PR #3 생성

[2026-10-28 10:16]
- [Fixed] - Sources/UninstallerModule/UninstallerModel.swift: "남은 흔적" 묶음 제목이 앱 이름 대신 회사 이름(TRex → ameba, BatteryMac → alanyan)으로 나오던 문제 — 앱 단위(ID 앞 세 부분)로 묶고 앱 이름을 제목으로, 회사·앱 ID는 설명 줄로
- [Added] - Sources/UninstallerCore/LeftoverScanner.swift: appKey(앱 단위 열쇠), appTitle(남은 폴더의 사람이 지은 이름 → ID의 앱 부분 → 일반 조각이면 회사 이름 붙임)
- [Added] - Tests/UninstallerCoreTests/LeftoverScannerTests.swift: 앱 이름 제목·앱 단위 묶음 테스트 (총 25개)
- [Changed] - docs/UNINSTALLER.md: 4-3 화면에서 묶는 방식, 제목 정하는 순서

[2026-10-28 10:11]
- [Changed] - 저장소: 아래 수정(커밋 02e2b6e)을 PR #2 브랜치에 push

[2026-10-28 10:10]
- [Fixed] - Sources/UninstallerModule/UninstallerModel.swift: 흔적 찾기를 설치된 앱 목록을 다 읽기 전에 시작해, 쓰고 있는 Chrome의 데이터(Application Support/Google 등)를 "유력"으로 고르던 문제 — 목록을 다 읽은 뒤에만 시작, 못 읽으면 멈춤
- [Changed] - Sources/UninstallerModule/UninstallerModel.swift: "설치된 앱"에 Spotlight가 아는 모든 앱과 실행 중인 앱 추가, 앱 ID·이름을 Spotlight 속성으로 받아 29초 → 0.15초
- [Added] - Tests/UninstallerCoreTests: Chrome·Drive가 설치돼 있으면 Google 폴더·업데이터 제외 테스트 (총 24개)
- [Changed] - docs/UNINSTALLER.md: "설치된 앱"의 범위

[2026-10-28 10:05]
- [Changed] - 저장소: 아래 변경(커밋 683394b)을 브랜치 fix/uninstaller-installed-app-names로 push하고 PR #2 생성

[2026-10-28 10:04]
- [Fixed] - Sources/UninstallerCore/LeftoverScanner.swift: 설치된 Discord의 업데이터(com.discord.discord.ShipIt)가 흔적으로 잡히던 문제 — 앱 ID가 달라도(com.hnc.Discord) ID 속 이름이 설치된 앱 이름과 겹치면 제외, macOS·공용 구성요소(org.cups, org.swift, org.sparkle-project, org.jcef, org.chromium, com.github.electron) 제외
- [Added] - Sources/UninstallerModule: 전체 선택·전체 해제·확실·유력만 버튼, 남은 흔적을 회사 단위로 묶어 묶음째 선택(일부 선택 표시), 항목마다 찾은 앱 ID·묶음 최근 수정일
- [Added] - Tests/UninstallerCoreTests: 업데이터 ID가 다른 설치 앱·공용 구성요소 제외 테스트 (총 23개)
- [Changed] - docs/UNINSTALLER.md: 제외 조건·묶는 방식

[2026-10-28 09:47]
- [Changed] - 저장소: 아래 변경(커밋 e5aa717)을 브랜치 fix/uninstaller-finder-clipboard로 push하고 PR #1 생성 — 이번부터 main 직접 push 대신 브랜치+PR

[2026-10-28 09:44]
- [Added] - Sources/UninstallerCore/LeftoverScanner.swift: 찾는 위치 확대 (충돌 기록, /var/folders 캐시·임시, 플러그인·확장 폴더, /Library/Logs), 앱이 든 폴더(다른 앱 없을 때) 폴더째 후보
- [Added] - Sources/UninstallerCore/InUseChecker.swift: 실행 파일이 안에 있거나 파일을 연 프로그램이 있는 항목을 "사용 중"으로 표시·삭제 제외 (proc_pidpath, lsof)
- [Added] - Sources/UninstallerModule: 항목별 마지막 수정일·앱 마지막 사용일 표시, Finder가 못 옮긴 항목(다른 앱 샌드박스 데이터)은 NSWorkspace.recycle로 재시도하고 남은 이유 표시
- [Fixed] - Sources/FinderModule/FinderKeyTap.swift: 다른 앱을 거치면 잘라내기가 풀리던 문제 — 클립보드 변경 번호로 판단, Finder 응답 대기 0.1→0.25초, 통과 단계 로그(키 내용 없음)
- [Fixed] - Sources/ClipboardModule: 창을 열 때마다 새로 만들던 것(약 100 ms)을 한 번 만들어 재사용, 썸네일·앱 아이콘을 미리 준비
- [Added] - docs/UNINSTALLER.md, .github/pull_request_template.md: 앱 삭제 판단 기준 문서, PR 템플릿
- [Changed] - CONTRIBUTING.md, docs/RELEASING.md, docs/ARCHITECTURE.md, README.md, docs/CONCEPT.md, docs/REFERENCES.md: 브랜치+PR 흐름, 버전별 변경 추적 규칙, 모듈별 사용 기술·OCR 설명, 잘라내기 사용 순서, 위치 이동 시 영향, md 이모지 제거
- [Changed] - scripts/build-app.sh: 설치 완료 문구

[2026-10-27 17:17]
- [Added] - Sources/UninstallerCore: /Users/Shared 탐색, 이름형 폴더("Riot Games" 등)를 지운 앱 묶음에 붙이기(유력)·공유 폴더 이름 묶음(추정), macOS 업데이트가 옮겨 둔 Relocated Items(추정), 설치된 앱 이름·회사와 겹치면 제외, 묶음 안 정렬
- [Added] - Tests/UninstallerCoreTests: 이름형 폴더 묶기 테스트 (총 22개)

[2026-10-27 17:06]
- [Changed] - 저장소: 창 닫기 키·⌘Q·캡처 ⌘C 수정(아래 항목)을 커밋 04c948d로 main에 push

[2026-10-27 17:04]
- [Fixed] - Sources/PolyMacApp/AppDelegate.swift: 메뉴바 전용 앱이라 기본 메뉴가 없어 ⌘W로 창이 안 닫히고 검색창 ⌘C/⌘V/⌘A가 안 되던 문제 — 화면에 안 보이는 기본 메뉴(편집·윈도우) 추가, ⌘Q는 PolyMac 창이 있으면 그 창만 닫고 캡처·클립보드 창 앞에서는 무시
- [Added] - Sources/PolyMacCore/SystemSupport.swift: Esc로 닫히는 ClosableWindow — 단축키 설정·앱 삭제 창에 적용
- [Fixed] - Sources/PolyMacCore/SelectionView.swift, Annotation.swift: 캡처 영역 선택 후 ⌘C로 복사하고 닫기 (기본 메뉴의 복사·모두 선택·실행 취소와도 연결)
- [Changed] - Sources/CaptureModule/PinPanel.swift: 클릭한 핀에서 기본 메뉴 ⌘C로도 복사
- [Changed] - README.md: 창 닫기 키, 캡처 ⌘C

[2026-10-27 16:54]
- [Changed] - 저장소: 클립보드 멈춤·버벅임 수정과 앱 완전 삭제 바로가기(아래 두 항목)를 커밋 274a009로 main에 push

[2026-10-27 16:53]
- [Fixed] - Sources/ClipboardModule/ClipboardPanel.swift: 히스토리 창이 버벅이던 원인 제거 — 행마다 전체 목록을 다시 거르던 것(200개면 그릴 때마다 4만 번)을 검색어·항목이 바뀔 때만 계산, 긴 텍스트 미리보기 파일을 그릴 때마다 다시 읽던 것을 캐시, 썸네일을 백그라운드에서 읽기, 줄 수 계산 가볍게
- [Added] - Sources/PolyMacApp/AppDelegate.swift, Sources/UninstallerModule/UninstallerModule.swift: 메뉴바 맨 위에 "앱 완전 삭제…" 바로가기
- [Changed] - README.md: 앱 완전 삭제 여는 위치

[2026-10-27 16:48]
- [Fixed] - Sources/ClipboardModule/ClipboardPanel.swift: 미리보기를 펼치면 앱이 멈추던 문제 — 긴 로그(고정폭 글꼴의 한글)를 SwiftUI Text로 한 번에 배치(200 KB에 82초)하면서 창 크기 애니메이션 프레임마다 반복함. 보이는 부분만 배치하는 NSTextView로 바꿔 0.12초, 창 크기 애니메이션 제거, 목록 한 줄 요약은 앞 300자만 배치

[2026-10-27 16:43]
- [Changed] - 저장소: 0.1.0-alpha.1 작업(아래 항목들)을 커밋 c7d0652로 main에 push — 53개 파일, 테스트 21개 통과

[2026-10-27 16:42]
- [Added] - Sources/UninstallerCore/LeftoverScanner.swift: 앱 잔여물 탐색 규칙 (앱 ID·팀 ID+앱 ID·개발사 데이터·백그라운드 항목·앱 이름·pkg 설치 기록) + 이미 지운 앱의 흔적 (설치된 상위 ID·컴퓨터 UUID·살아 있는 서비스·사용 중 도우미 제외)
- [Changed] - Sources/UninstallerCore/LeftoverItem.swift: 종류별 이름·설명, 판단 근거, 확실/유력/추정 등급, 앱 정보 모델
- [Added] - Sources/UninstallerModule: 앱 삭제 창(설치된 앱 / 남은 흔적, 드래그 앤 드롭, 종류별 그룹·용량·Finder에서 보기), 실행 중 앱 종료, 사용자 백그라운드 항목 내리기, Finder 휴지통 이동(경로는 인수로), 삭제 기록
- [Added] - Tests/UninstallerCoreTests: 잔여물 등급, 팀 ID 접두, 백그라운드 항목, 흔적 규칙 6개
- [Changed] - scripts/make-icon.swift, App/AppIcon.icns, docs/assets/logo.png, Sources/PolyMacApp/AppDelegate.swift: 로고·앱 아이콘·메뉴바 아이콘을 8번 다면체 큐브로 (디자인 6~8 추가)
- [Changed] - README.md, docs/ROADMAP.md, docs/SECURITY.md: 앱 완전 삭제 사용법, 0.7.0 체크, 삭제 안전 원칙

[2026-10-27 16:31]
- [Fixed] - Sources/PolyMacCore/RegionCapture.swift: 캡처 화면이 키 입력을 받지 못해 ⌘A·C·방향키·R/A/P가 안 되던 문제 — 앱 활성화 없이 키를 받는 패널로 (macOS 14+ 활성화 거절 대응)
- [Fixed] - Sources/PolyMacCore/SelectionView.swift: 작은 핸들 점만 잡혀 크기 조절이 안 되던 문제 — 테두리 어디든 잡으면 그 변으로 크기 조절, 다른 모니터 클릭 시 그 화면이 키 입력 받음
- [Added] - Sources/PolyMacCore/Annotation.swift: 색상 동그라미 8개(빨강 기본) + 1~8 키, 색을 고르면 사각형 도구 자동 선택
- [Added] - Sources/ClipboardModule: 보관 기간(기본 7일, 1시간마다 정리) + 개수 제한, 64 KB 넘는 텍스트는 별도 파일로 전체 보관(최대 20 MB), 미리보기 앞 200 KB
- [Changed] - scripts/make-icon.swift: 로고 디자인 5종(육각 다면체·도구 그리드·프리즘·모노그램 P·레이어 스택) + --sheet 비교 이미지
- [Changed] - Sources/PolyMacApp/AppDelegate.swift: 메뉴바 아이콘 육각형
- [Changed] - README.md, docs/SECURITY.md: 보관 기간·긴 텍스트·색상·크기 조절 설명

[2026-10-27 16:18]
- [Added] - Sources/PolyMacCore/SelectionView.swift: 캡처 화면 개편 — 십자선, 돋보기(15×15 픽셀·좌표·RGB/HEX, C 색상 복사), 픽셀 크기 표시, 단계별 단축키 안내, 8방향 핸들 크기 조절·영역 이동·방향키 이동·⌘A 전체
- [Fixed] - Sources/PolyMacCore/SelectionView.swift, RegionCapture.swift: 마우스를 움직일 때마다 전체 화면 이미지를 다시 그리던 것을 배경 레이어 + 바뀐 부분만 다시 그리기로 (고해상도 모니터 CPU 사용 감소)
- [Changed] - Sources/PolyMacCore/Annotation.swift: 도구 막대 버튼·아이콘 크게
- [Added] - Sources/ClipboardModule: 이미지 기록(PNG 0600, SHA-256 중복 제거, 30 MB 제한, 지우면 파일 삭제), 보관 개수 설정(50~1000), ⌘0(10번째)
- [Changed] - Sources/ClipboardModule/ClipboardPanel.swift: 간략 목록 + 옆으로 펼치는 미리보기(⌘→/⌘←, 상태 기억), 이미지 썸네일(ImageIO 축소본), Maccy식 한 줄 요약
- [Fixed] - Sources/ClipboardModule/ClipboardModule.swift: 복사할 때마다 메인 스레드에서 전체 기록을 다시 쓰던 것을 1초 묶음 + 백그라운드 저장으로, 텍스트 항목 제한 1 MB → 512 KB
- [Added] - Tests/ClipboardModuleTests: 이미지 필드 없는 예전 기록 읽기, 이미지 항목 저장·복원, 비밀번호 관리자 항목 제외
- [Changed] - README.md, docs/SECURITY.md: 캡처 화면·히스토리 창·보관 개수 설명, 클립보드 평문 저장 한계와 전역 키 감시 범위 명시

[2026-10-27 16:02]
- [Added] - Sources/PolyMacCore/RegionCapture.swift: 창 자동 감지 (마우스 아래 창 강조, 클릭만 하면 창 크기로 선택), 캡처가 끝나면 쓰던 앱으로 포커스 복귀
- [Added] - Sources/CaptureModule/PinPanel.swift: 핀 닫기 — 마우스 올리고 Esc(전역), 클릭한 핀에서 Esc·⌫·⌦, ⌘C 복사
- [Changed] - Sources/ClipboardModule: 히스토리에서 고르면 클립보드로 복사만 (↩︎·더블클릭·⌘1~9), ⇧↩︎는 바로 붙여넣기
- [Added] - Sources/OCRModule/OCRModule.swift: ⌃⇧5 클립보드 이미지 텍스트 추출 + 메뉴 항목
- [Changed] - README.md: 창 자동 감지, 핀 닫기, 히스토리 복사 동작, ⌃⇧5

[2026-10-27 15:51]
- [Added] - Sources/PolyMacCore/Annotation.swift: 사각형·화살표·펜 표시 모델, 렌더러(합성), 공용 도구 막대
- [Added] - Sources/PolyMacCore/RegionCapture.swift: 캡처 편집 모드 — 영역 선택 후 도구 막대(표시·텍스트 추출·핀·저장·복사), 키보드 단축키, 조작 시 자동 취소 타이머 연장(2분)
- [Changed] - Sources/CaptureModule: ⌃⇧1을 편집 도구로, 핀이 표시를 따로 보관하고 우클릭 › 표시 편집으로 다시 고침, 복사·저장은 합성 이미지 / 텍스트 추출은 원본
- [Added] - Sources/ClipboardModule/ClipboardPanel.swift: 검색·전체 내용 미리보기 창, 출처 앱 아이콘·이름·시각, ↑↓·⌘1~9·⌘P·⌘⌫ (포커스를 빼앗지 않는 패널)
- [Added] - Sources/FinderModule/FinderModule.swift: 터미널 앱 선택 (터미널·iTerm2·Ghostty·Warp·WezTerm·Alacritty·kitty, 설치된 것만)
- [Added] - Sources/PolyMacCore/HotkeyCenter.swift, Sources/FinderModule: Finder 잘라내기·붙여넣기를 "Finder 안에서만" 단축키로 설정 창에서 변경·끄기
- [Changed] - README.md: 캡처 편집·핀 편집·히스토리 창·Finder 잘라내기 설명, 터미널 선택, 모듈 현황

[2026-10-27 15:28]
- [Fixed] - Sources/FinderModule/FinderKeyTap.swift: ⌘X 키 이벤트 탭을 메인 스레드에서 전용 스레드로 옮기고 콜백 내 손쉬운 사용 API에 0.1초 타임아웃 — PolyMac이나 Finder가 잠깐 멈추면 Mac 전체 키 입력이 멈출 수 있던 위험 제거
- [Fixed] - Sources/FinderModule/FinderModule.swift: 터미널 열기·경로 복사 AppleScript를 백그라운드 osascript로 (60초 제한) — Finder 무응답·권한 창 대기 중 앱 멈춤 방지
- [Fixed] - Sources/PolyMacCore/RegionCapture.swift: 캡처 오버레이에 전역 Esc, 화면 구성 변경 시 자동 취소, 60초 자동 취소 — 화면이 멈춘 것처럼 보이는 상황 방지
- [Fixed] - Sources/ClipboardModule/ClipboardModule.swift, Sources/PolyMacCore/SystemSupport.swift: 자동 붙여넣기 ⌘V에 표식을 달아 잘라내기 대기 중 파일이 이동되던 문제 방지
- [Fixed] - Sources/WindowModule/WindowModule.swift: 응답 없는 앱에 손쉬운 사용 호출이 6초씩 묶이지 않게 0.5초 타임아웃
- [Fixed] - Sources/NormalizeModule/HangulNormalizer.swift: 숨김 파일·다운로드 중 파일(.crdownload 등)은 이름을 바꾸지 않음 (+테스트)
- [Changed] - Sources/PolyMacCore/SystemSupport.swift: 손쉬운 사용 권한 요청 창을 10분에 한 번만
- [Changed] - README.md, docs/SECURITY.md: 인증서 중간 인증서(WWDR G3) 문제 해결, 캡처 취소 방법, 이벤트 탭·전체 화면 창 안전 원칙

[2026-10-27 14:55]
- [Fixed] - Sources/FinderModule/FinderModule.swift: 실행 시 손쉬운 사용 권한이 없으면 ⌘X 잘라내기가 영영 꺼져 있던 문제 — 권한이 생길 때까지 2초마다 확인해 자동으로 켬 (시스템 권한 변경 알림이 오지 않는 경우 확인)
- [Added] - Sources/PolyMacCore/HotkeyCenter.swift: 단축키 변경·사용 안 함·기본값 복원·내부 충돌 검사, UserDefaults 저장, 녹화 중 일시 해제
- [Added] - Sources/PolyMacApp/ShortcutSettings.swift: 단축키 변경 창 (메뉴바 › 단축키 › 단축키 변경…)
- [Changed] - Sources/PolyMacCore/PolyMacModule.swift, 각 모듈: 단축키를 동작 id로 등록 (저장 키 hotkey.<모듈>.<동작>)
- [Changed] - Sources/PolyMacApp/AppDelegate.swift: 메뉴를 열 때도 손쉬운 사용 권한 변화 확인
- [Changed] - README.md: 단축키 바꾸기, ⌘X 문제 해결

[2026-10-27 14:41]
- [Added] - scripts/test.sh: 설치된 Xcode를 찾아 DEVELOPER_DIR로 지정해 swift test 실행 (xcode-select 변경·sudo 불필요)
- [Changed] - scripts/build-app.sh: 서명 인증서 자동 선택 (지정값 → PolyMac Local → Apple Development → ad-hoc)
- [Changed] - README.md, CONTRIBUTING.md: Xcode Apple Development 인증서로 권한 유지하는 방법, 테스트 실행 방법

[2026-10-27 14:40]
- [Added] - scripts/make-icon.swift, App/AppIcon.icns, docs/assets/logo.png: 2×2 타일 로고·앱 아이콘 (코드로 그려 모든 크기 생성)
- [Changed] - Sources/PolyMacApp/AppDelegate.swift: 메뉴바 아이콘을 로고와 같은 모양으로, 손쉬운 사용 권한 변경 알림을 받아 해당 모듈 자동 재시작
- [Changed] - App/Info.plist, scripts/build-app.sh: 앱 번들에 아이콘 포함
- [Changed] - README.md: 로고, ad-hoc 서명으로 권한이 예전 빌드를 가리키는 문제와 권한 초기화 방법

[2026-10-27 14:36]
- [Added] - Sources/PolyMacApp: 메뉴바 앱 (모듈 on/off, 단축키·권한 목록, 로그인 시 실행, 데이터 폴더 열기)
- [Added] - Sources/PolyMacCore: 전역 단축키(Carbon), 안내 토스트, 권한 확인, FSEvents 폴더 감시, ScreenCaptureKit 영역 선택 캡처, 0600 데이터 저장
- [Added] - Sources/WindowModule: Spectacle 단축키 호환 창 분할 (½·⅓·⅔ 순환, 디스플레이 이동, 되돌리기)
- [Added] - Sources/CaptureModule: 영역 캡처 → 클립보드 / 화면 고정(핀: 이동·확대·투명도·저장·텍스트 추출)
- [Added] - Sources/OCRModule: Vision 한/영 OCR + QR 인식, NFC 정규화 후 클립보드
- [Added] - Sources/ClipboardModule: 텍스트 히스토리, 고정, 자동 붙여넣기, 비밀번호 관리자 항목 제외
- [Added] - Sources/FinderModule: ⌘X 잘라내기(이벤트 탭, 이름 편집 중 제외), 터미널 열기, 경로 복사
- [Added] - Sources/NormalizeModule: 다운로드·데스크탑 FSEvents 감시로 NFD 파일명 자동 변환 (iCloud 폴더 제외)
- [Added] - Sources/OrganizeModule: 규칙 파일 로드·감시·실행·미리보기·되돌리기, 홈 밖 이동 거부, POSIX 파일 조작(NFC 유지)
- [Changed] - Sources/OrganizeModule/OrganizeRule.swift: 조건·동작 연관값에 이름을 붙여 JSON을 사람이 편집할 수 있게
- [Added] - scripts/build-app.sh, App/Info.plist, App/PolyMac.entitlements: Xcode 없이 .app 조립·서명·설치
- [Changed] - VERSION: 0.1.0-alpha.1
- [Changed] - README.md, CONTRIBUTING.md, App/README.md: 지금 바로 쓰기(빌드·권한·고정 인증서), 동작하는 단축키, 규칙 JSON 형식, 모듈별 현황

[2026-10-27 14:15]
- [Changed] - README.md, CONTRIBUTING.md: clone 주소와 Releases 링크를 실제 저장소(github.com/beomzh/PolyMac)로 교체

[2026-10-27 14:13]
- [Added] - README.md, docs/*.md: 프로젝트 컨셉·아키텍처·로드맵·보안·릴리즈 규칙·참고자료 문서 작성
- [Added] - Package.swift, Sources/PolyMacCore: 모듈 계약(PolyMacModule)과 lazy 활성화 레지스트리
- [Added] - Sources/NormalizeModule/HangulNormalizer.swift: NFD → NFC 파일명 변환 (POSIX rename, APFS 2단계 변경)
- [Added] - Sources/OrganizeModule: 다운로드 자동 정리 규칙 모델·엔진·프리셋, 경로 탈출 방지
- [Added] - Sources/ClipboardModule/ClipboardItem.swift: 클립보드 항목 모델과 저장 제외 규칙
- [Added] - Sources/{Window,Capture,OCR,Finder}Module, Sources/UninstallerCore: 모듈 골격
- [Added] - Tests/: 레지스트리·NFC 변환·규칙 엔진 테스트
- [Added] - LICENSE, CONTRIBUTING.md, THIRD_PARTY_NOTICES.md, VERSION(0.0.1): MIT 라이선스와 기여·고지 문서

