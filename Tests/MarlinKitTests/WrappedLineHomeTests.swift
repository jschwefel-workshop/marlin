import XCTest
import AppKit
@testable import MarlinKit

/// Home on a soft-wrapped line must place the caret at the start of the CURRENT
/// visual line — not at the end of the visual line above.
///
/// The wrap-boundary character index is ambiguous: it is both the end of the visual
/// line above and the start of the visual line below. AppKit's default (upstream)
/// selection affinity draws the caret at the end of the line above, so Home looked
/// like it jumped up a line. The fix sets DOWNSTREAM affinity for Home so the caret
/// renders on the visual line it logically starts.
///
/// The test measures the DRAWN caret's y (the layout fragment it lands in), because
/// the target character index alone is correct in both the buggy and fixed cases —
/// only the affinity, and thus the rendered position, differs.
final class WrappedLineHomeTests: XCTestCase {
    override func setUp() { super.setUp(); _ = NSApplication.shared }

    private func makeWrappedEditor() -> (EditorWindowController, EditorTextView) {
        let prefs = Preferences(defaults: UserDefaults(suiteName: "marlin.wraphome.\(UUID().uuidString)")!)
        prefs.wrapLines = true
        let doc = TextDocument()
        // One long logical line that wraps into several visual lines in a narrow view.
        doc.setTextForTesting(String(repeating: "word ", count: 60))
        let wc = EditorWindowController(document: doc, preferences: prefs)
        _ = wc.window
        wc.loadViewIfNeededForTesting()
        wc.window?.setContentSize(NSSize(width: 300, height: 300))
        wc.window?.makeKeyAndOrderFront(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        return (wc, wc.focusedTextView as! EditorTextView)
    }

    /// The y of the visual line fragment the caret is drawn in, for the current selection.
    private func drawnCaretFragmentY(_ tv: EditorTextView) -> CGFloat {
        guard let lm = tv.layoutManager, let tc = tv.textContainer else { return -1 }
        let loc = tv.selectedRange().location
        let gr = lm.glyphRange(forCharacterRange: NSRange(location: loc, length: 0), actualCharacterRange: nil)
        return lm.boundingRect(forGlyphRange: gr, in: tc).origin.y
    }

    func testHomeOnWrappedLineLandsOnThatVisualLine() throws {
        let (wc, tv) = makeWrappedEditor()
        defer { wc.window?.close() }
        tv.layoutManager?.ensureLayout(for: tv.textContainer!)

        // Find the 2nd visual line's char range.
        guard let lm = tv.layoutManager else { return XCTFail("no layout manager") }
        var second = NSRange()
        _ = lm.lineFragmentRect(forGlyphAt: lm.glyphIndexForCharacter(at: 0), effectiveRange: &second)
        let secondStartGlyph = NSMaxRange(second)
        try XCTSkipUnless(secondStartGlyph < lm.numberOfGlyphs, "text did not wrap; skipping")
        let secondStartChar = lm.characterIndexForGlyph(at: secondStartGlyph)
        let y2 = lm.lineFragmentRect(forGlyphAt: secondStartGlyph, effectiveRange: nil).origin.y
        XCTAssertGreaterThan(y2, 0, "precondition: the 2nd visual line is below the first")

        // Put the caret in the middle of the 2nd visual line, then press Home.
        tv.setSelectedRange(NSRange(location: secondStartChar + 3, length: 0))
        tv.pressHomeForTesting()

        // Caret must be at the visual-line start AND drawn ON that visual line
        // (y == the 2nd line's y), not up on the line above (y == 0).
        XCTAssertEqual(tv.selectedRange().location, secondStartChar,
                       "Home should move to the start of the current visual line")
        XCTAssertEqual(drawnCaretFragmentY(tv), y2, accuracy: 0.5,
                       "the caret must be DRAWN on the current visual line, not the line above")
    }
}
