import XCTest
import AppKit
@testable import MarlinKit

/// Page Up / Page Down must move the CARET with the page, not just scroll the
/// viewport and leave the insertion point behind (AppKit's old-Mac default). The
/// caret-moving variants land the insertion point ~one visible page away; the
/// …AndModifySelection variants extend the selection.
final class PageNavigationTests: XCTestCase {
    override func setUp() { super.setUp(); _ = NSApplication.shared }

    // MARK: Pure — selection math (no window/layout needed)

    func testPageMoveCollapsesToCaretAtTarget() {
        let sel = EditorTextView.pageSelection(current: NSRange(location: 50, length: 0),
                                               target: 200, extend: false)
        XCTAssertEqual(sel, NSRange(location: 200, length: 0),
                       "a plain page move is a zero-width caret at the target")
    }

    func testPageMoveDownFromSelectionCollapsesToCaret() {
        let sel = EditorTextView.pageSelection(current: NSRange(location: 10, length: 40),
                                               target: 300, extend: false)
        XCTAssertEqual(sel, NSRange(location: 300, length: 0),
                       "without extend, an existing selection collapses to the caret")
    }

    func testExtendDownGrowsFromStartAnchor() {
        // Target below the selection → anchor is the start, selection spans start…target.
        let sel = EditorTextView.pageSelection(current: NSRange(location: 20, length: 0),
                                               target: 120, extend: true)
        XCTAssertEqual(sel, NSRange(location: 20, length: 100))
    }

    func testExtendUpGrowsToStartFromEndAnchor() {
        // Target above the selection end → anchor is the end, selection spans target…end.
        let sel = EditorTextView.pageSelection(current: NSRange(location: 200, length: 0),
                                               target: 80, extend: true)
        XCTAssertEqual(sel, NSRange(location: 80, length: 120))
    }

    func testExtendUpFromExistingSelectionKeepsEndAnchor() {
        // Selection 100..150; extend up to 40 → anchor stays at 150 (the far end).
        let sel = EditorTextView.pageSelection(current: NSRange(location: 100, length: 50),
                                               target: 40, extend: true)
        XCTAssertEqual(sel, NSRange(location: 40, length: 110))
    }

    // MARK: Live — the caret actually moves in a laid-out text view

    private func makeController(text: String) -> EditorWindowController {
        let prefs = Preferences(defaults: UserDefaults(suiteName: "marlin.pagenav.\(UUID().uuidString)")!)
        let doc = TextDocument()
        doc.setTextForTesting(text)
        let wc = EditorWindowController(document: doc, preferences: prefs)
        _ = wc.window
        wc.loadViewIfNeededForTesting()
        wc.window?.setContentSize(NSSize(width: 500, height: 200))
        wc.window?.makeKeyAndOrderFront(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        return wc
    }

    func testPageDownMovesCaretDown() throws {
        let lines = (1...400).map { "line \($0)" }.joined(separator: "\n")
        let wc = makeController(text: lines)
        guard let tv = wc.focusedTextView as? EditorTextView else { return XCTFail("no editor text view") }
        tv.layoutManager?.ensureLayout(for: tv.textContainer!)
        tv.setSelectedRange(NSRange(location: 0, length: 0))

        tv.pageDown(nil)
        wc.window?.layoutIfNeeded()

        XCTAssertGreaterThan(tv.selectedRange().location, 0,
                             "Page Down must move the caret DOWN, not leave it at the top")
        XCTAssertEqual(tv.selectedRange().length, 0, "a plain Page Down leaves a caret, not a selection")
    }

    func testPageDownThenPageUpReturnsNearStart() throws {
        let lines = (1...400).map { "line \($0)" }.joined(separator: "\n")
        let wc = makeController(text: lines)
        guard let tv = wc.focusedTextView as? EditorTextView else { return XCTFail("no editor text view") }
        tv.layoutManager?.ensureLayout(for: tv.textContainer!)
        tv.setSelectedRange(NSRange(location: 0, length: 0))

        tv.pageDown(nil)
        let afterDown = tv.selectedRange().location
        XCTAssertGreaterThan(afterDown, 0, "precondition: Page Down moved the caret")

        tv.pageUp(nil)
        wc.window?.layoutIfNeeded()
        XCTAssertLessThan(tv.selectedRange().location, afterDown,
                          "Page Up must move the caret back UP")
    }

    func testShiftPageDownExtendsSelection() throws {
        let lines = (1...400).map { "line \($0)" }.joined(separator: "\n")
        let wc = makeController(text: lines)
        guard let tv = wc.focusedTextView as? EditorTextView else { return XCTFail("no editor text view") }
        tv.layoutManager?.ensureLayout(for: tv.textContainer!)
        tv.setSelectedRange(NSRange(location: 0, length: 0))

        tv.pageDownAndModifySelection(nil)
        wc.window?.layoutIfNeeded()

        XCTAssertEqual(tv.selectedRange().location, 0, "extend down keeps the anchor at the start")
        XCTAssertGreaterThan(tv.selectedRange().length, 0,
                             "⇧Page Down must EXTEND the selection down one page")
    }

    // MARK: The KEY path (regression: AutoPilot caught the caret staying put).
    //
    // The earlier tests call tv.pageDown(nil) directly, which invokes the override —
    // so they passed even though the PageDown KEY never reached it. macOS binds the
    // Page keys to scrollPageDown:/scrollPageUp: (scroll-only), NOT pageDown:/pageUp:,
    // so overriding pageDown:/pageUp: alone left the caret behind while the view
    // scrolled. These tests drive the actual key event through keyDown, the path the
    // user's keystroke takes, and were confirmed to FAIL before the keyDown fix.

    private func pageKeyEvent(_ functionKey: Int, shift: Bool) -> NSEvent? {
        let ch = String(utf16CodeUnits: [unichar(functionKey)], count: 1)
        return NSEvent.keyEvent(
            with: .keyDown, location: .zero,
            modifierFlags: shift ? [.shift, .function] : [.function],
            timestamp: 0, windowNumber: 0, context: nil,
            characters: ch, charactersIgnoringModifiers: ch,
            isARepeat: false, keyCode: shift ? 0x79 : 0x79)
    }

    func testPageDownKEYMovesCaret() throws {
        let lines = (1...400).map { "line \($0)" }.joined(separator: "\n")
        let wc = makeController(text: lines)
        guard let tv = wc.focusedTextView as? EditorTextView else { return XCTFail("no editor text view") }
        tv.layoutManager?.ensureLayout(for: tv.textContainer!)
        tv.setSelectedRange(NSRange(location: 0, length: 0))
        wc.window?.makeFirstResponder(tv)

        let ev = try XCTUnwrap(pageKeyEvent(NSPageDownFunctionKey, shift: false))
        tv.keyDown(with: ev)
        wc.window?.layoutIfNeeded()

        XCTAssertGreaterThan(tv.selectedRange().location, 0,
                             "the Page Down KEY must move the caret, not just scroll the view")
        XCTAssertEqual(tv.selectedRange().length, 0, "a plain Page Down key leaves a caret")
    }

    func testShiftPageDownKEYExtendsSelection() throws {
        let lines = (1...400).map { "line \($0)" }.joined(separator: "\n")
        let wc = makeController(text: lines)
        guard let tv = wc.focusedTextView as? EditorTextView else { return XCTFail("no editor text view") }
        tv.layoutManager?.ensureLayout(for: tv.textContainer!)
        tv.setSelectedRange(NSRange(location: 0, length: 0))
        wc.window?.makeFirstResponder(tv)

        let ev = try XCTUnwrap(pageKeyEvent(NSPageDownFunctionKey, shift: true))
        tv.keyDown(with: ev)
        wc.window?.layoutIfNeeded()

        XCTAssertEqual(tv.selectedRange().location, 0, "⇧Page Down key keeps the anchor at the start")
        XCTAssertGreaterThan(tv.selectedRange().length, 0,
                             "the ⇧Page Down KEY must extend the selection")
    }
}
