import XCTest
import AppKit
@testable import MarlinKit

/// End-to-end coverage for the Go-to-Line feature that the pure-offset
/// `TextLocatorTests` never exercised: presenting the sheet, submitting a line
/// the way the Go button does, and confirming the caret actually MOVES and the
/// sheet dismisses. This is the test whose absence let a real navigation bug
/// ship — `TextLocator` math was correct, but nothing checked the wired path.
final class GoToLineTests: XCTestCase {
    override func setUp() { super.setUp(); _ = NSApplication.shared }

    private func makeEditor(text: String) -> EditorWindowController {
        let prefs = Preferences(defaults: UserDefaults(suiteName: "marlin.goto.\(UUID().uuidString)")!)
        let doc = TextDocument()
        doc.setTextForTesting(text)
        let wc = EditorWindowController(document: doc, preferences: prefs)
        _ = wc.window
        wc.loadViewIfNeededForTesting()
        wc.window?.makeKeyAndOrderFront(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        return wc
    }

    /// A 20-line document; Go to Line 8 must land the caret on line 8.
    func testGoToLineMovesCaretToRequestedLine() throws {
        let text = (1...20).map { "line \($0)" }.joined(separator: "\n")
        let wc = makeEditor(text: text)
        defer { wc.window?.close() }
        let vc = try XCTUnwrap(wc.editorForTesting)

        vc.goToLine(nil)
        let sheet = try XCTUnwrap(vc.goToLineSheetForTesting, "sheet was not presented")
        XCTAssertTrue(sheet.isPresentedForTesting, "sheet should be live after goToLine")

        let navigated = sheet.submitLineForTesting(8)
        XCTAssertTrue(navigated, "Go should navigate and dismiss for a valid in-range line")
        XCTAssertEqual(vc.caretLineForTesting, 8, "caret must move to the requested line 8")
        XCTAssertFalse(sheet.isPresentedForTesting, "sheet must dismiss after a successful Go")
    }

    /// An out-of-range line must NOT dismiss the sheet and must NOT move the caret.
    func testGoToLineRejectsOutOfRange() throws {
        let text = (1...5).map { "line \($0)" }.joined(separator: "\n")
        let wc = makeEditor(text: text)
        defer { wc.window?.close() }
        let vc = try XCTUnwrap(wc.editorForTesting)
        let startLine = vc.caretLineForTesting

        vc.goToLine(nil)
        let sheet = try XCTUnwrap(vc.goToLineSheetForTesting)
        let navigated = sheet.submitLineForTesting(999)
        XCTAssertFalse(navigated, "an out-of-range line should be refused")
        XCTAssertTrue(sheet.isPresentedForTesting, "sheet stays open on an invalid line")
        XCTAssertEqual(vc.caretLineForTesting, startLine, "caret must not move on a refused line")
    }
}
