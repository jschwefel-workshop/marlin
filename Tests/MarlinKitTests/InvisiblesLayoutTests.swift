import XCTest
import AppKit
@testable import MarlinKit

/// Headless SMOKE tests for `InvisiblesLayoutManager` — NOT a crash-regression gate.
///
/// Background: the Show-Invisibles crash (marlin 2.9.3) came from `drawGlyphs`
/// positioning markers with `boundingRect(forGlyphRange:in:)`, which *ensures*
/// layout; with an unfilled layout hole, that fill ran mid-window-draw, invalidated
/// display re-entrantly, and threw → hard crash. The fix reads existing layout only
/// (`location(forGlyphAt:)` + `lineFragmentRect(…withoutAdditionalLayout:true)`).
///
/// IMPORTANT — what these tests do and DON'T do:
/// - The re-entrant throw only fires inside a live on-screen window display cycle,
///   which a headless XCTest cannot enter. These tests therefore CANNOT reproduce
///   the crash, and they do NOT fail if the buggy `boundingRect` path is restored
///   (verified: the buggy code passes them too). They are not a regression gate.
/// - Because it drives a live window, AutoPilot CAN exercise the crash path that a
///   headless test can't: the plan `uitests/show-invisibles-bottom-no-crash.json` runs
///   the exact gesture (Show Invisibles ON, jump to a bottom-of-doc hole, add lines,
///   jump again) against the isolated aptest bundle. That makes the crash observable in
///   principle; whether the plan reliably FAILS on the buggy `boundingRect` path has to
///   be demonstrated by running it, not assumed.
/// - What these DO cover, cheaply, on every `swift test`: the marker-drawing path
///   runs to completion without hanging or trapping, over both a large partially-laid
///   document (invisibles ON) and a small one (invisibles OFF passthrough). That is
///   worth having — perfect headless crash repro is impractical; this is the good-enough
///   part we can test without it.
final class InvisiblesLayoutTests: XCTestCase {
    override func setUp() { super.setUp(); _ = NSApplication.shared }

    /// Run `body` with a valid offscreen graphics context current.
    ///
    /// `NSLayoutManager.drawGlyphs` (and the `NSString.draw` inside our override)
    /// are only valid inside a view's draw cycle, where an `NSGraphicsContext` is
    /// current. Called with NO current context — as a headless unit test does —
    /// AppKit's text drawing spins a `CFRunLoop` that blocks forever waiting on a
    /// mach port that never replies (observed: the whole suite hangs). Backing the
    /// call with an offscreen bitmap context gives it the context it needs so it
    /// draws and returns, while still exercising the real marker-positioning path.
    private func drawingIntoOffscreenContext(_ body: () -> Void) {
        let image = NSImage(size: NSSize(width: 320, height: 480))
        image.lockFocus()
        defer { image.unlockFocus() }
        body()
    }

    private func makeLayoutManager(_ text: String, showInvisibles: Bool)
        -> (InvisiblesLayoutManager, NSTextContainer, NSTextStorage) {
        let storage = NSTextStorage(string: text)
        let lm = InvisiblesLayoutManager()
        lm.showInvisibles = showInvisibles
        let container = NSTextContainer(size: NSSize(width: 300, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = false
        lm.addTextContainer(container)
        storage.addLayoutManager(lm)
        return (lm, container, storage)
    }

    /// Smoke: with invisibles ON, a large document laid out only up to a bounded
    /// prefix (leaving a real hole), drawing within the laid-out prefix completes
    /// without hanging or trapping, and leaves the hole unfilled. (Does not prove the
    /// crash is gone — see the type doc; the buggy path also passes this.)
    func testDrawingMarkersDoesNotForceFullLayout() {
        let text = (1...600).map { "row \($0):  spaced\ttabbed text" }.joined(separator: "\n")
        // NSTextStorage owns the layout stack; it must stay alive for the whole test
        // or the manager tears down and numberOfGlyphs collapses to 0.
        let (lm, _, storage) = makeLayoutManager(text, showInvisibles: true)
        withExtendedLifetime(storage) {
            // Force layout of ONLY a bounded prefix, leaving the rest a hole. Two steps,
            // both required (measured on current TextKit):
            //   1. glyphRange(forCharacterRange:) — generates glyphs + resolves the mapping.
            //   2. ensureLayout(forGlyphRange:) — lays out that bounded glyph range.
            let prefix = lm.glyphRange(forCharacterRange: NSRange(location: 0, length: 20),
                                       actualCharacterRange: nil)
            lm.ensureLayout(forGlyphRange: prefix)
            let laidOutBefore = lm.firstUnlaidGlyphIndex()
            // Precondition the test depends on: a real partial layout with a real hole.
            XCTAssertGreaterThan(laidOutBefore, 0, "expected a partial layout")
            XCTAssertLessThan(Int(laidOutBefore), lm.numberOfGlyphs, "expected an unfilled hole below")

            // Draw only within the laid-out range. Must not trigger a fill of the hole.
            // Inside a bitmap context so drawGlyphs has a valid graphics context (a bare
            // call with no current context spins a CFRunLoop that never returns — measured).
            let drawRange = NSRange(location: 0, length: min(10, Int(laidOutBefore)))
            drawingIntoOffscreenContext {
                lm.drawGlyphs(forGlyphRange: drawRange, at: .zero)
            }

            let laidOutAfter = lm.firstUnlaidGlyphIndex()
            XCTAssertEqual(laidOutAfter, laidOutBefore,
                           "drawing within the laid-out prefix left firstUnlaidGlyphIndex unchanged")
        }
    }

    /// Sanity: with invisibles OFF the override is a straight passthrough and lays
    /// out normally on demand (no marker work at all).
    func testInvisiblesOffIsPassthrough() {
        let (lm, container, storage) = makeLayoutManager("a b\tc", showInvisibles: false)
        withExtendedLifetime(storage) {
            // Force full layout: glyphRange(for:) generates glyphs AND lays them out for
            // the container.
            let full = lm.glyphRange(for: container)
            XCTAssertGreaterThan(full.length, 0)
            // Just assert it draws without incident, inside a valid graphics context.
            drawingIntoOffscreenContext {
                lm.drawGlyphs(forGlyphRange: full, at: .zero)
            }
            XCTAssertGreaterThan(lm.numberOfGlyphs, 0)
        }
    }
}
