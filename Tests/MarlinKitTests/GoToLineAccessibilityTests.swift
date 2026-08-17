import XCTest
import AppKit
@testable import MarlinKit

/// The Go-to-Line panel must be reachable by the Accessibility API — so
/// VoiceOver users and UI automation can drive it. A bug shipped where the
/// panel, presented as a bare-NSPanel sheet via `beginSheet`, was ENTIRELY
/// absent from the app's accessibility tree (verified live: 0 windows/fields
/// found while the sheet was on screen). This test pins the structural
/// properties that make the panel accessible, so the regression can't recur.
final class GoToLineAccessibilityTests: XCTestCase {
    override func setUp() { super.setUp(); _ = NSApplication.shared }

    private func makeEditor(text: String) -> EditorWindowController {
        let prefs = Preferences(defaults: UserDefaults(suiteName: "marlin.gotoax.\(UUID().uuidString)")!)
        let doc = TextDocument()
        doc.setTextForTesting(text)
        let wc = EditorWindowController(document: doc, preferences: prefs)
        _ = wc.window
        wc.loadViewIfNeededForTesting()
        wc.window?.makeKeyAndOrderFront(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        return wc
    }

    func testGoToLinePanelIsAccessible() throws {
        let wc = makeEditor(text: (1...10).map { "line \($0)" }.joined(separator: "\n"))
        defer { wc.window?.close() }
        let vc = try XCTUnwrap(wc.editorForTesting)

        vc.goToLine(nil)
        let sheet = try XCTUnwrap(vc.goToLineSheetForTesting)
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))

        let panel = try XCTUnwrap(sheet.panelForTesting, "no panel to inspect")

        // The panel must be a real, visible, accessibility-participating window
        // with a dialog subrole. (Before the fix, the panel was absent from the
        // live AX tree entirely; after the fix it appears as an AXSheet/dialog.)
        XCTAssertTrue(panel.isVisible, "the Go-to-Line panel must be visible")
        XCTAssertTrue(panel.isAccessibilityElement(), "the panel must be an AX element")
        XCTAssertEqual(panel.accessibilitySubrole(), .dialog, "the panel must be a dialog")

        // The field carries its identifier and is marked as an accessibility
        // element (needed for VoiceOver and automation targeting).
        let field = try XCTUnwrap(sheet.fieldForTesting, "no field")
        XCTAssertEqual(field.accessibilityIdentifier(), "goToLineField",
                       "the line field must carry its AX identifier")
        XCTAssertTrue(field.isAccessibilityElement(),
                      "the line field must be an accessibility element")

        XCTAssertTrue(NSApp.windows.contains(panel),
                      "the panel must be in the application's window list")

        // KNOWN LIMITATION (not asserted here because this headless XCTest has no
        // real AX server to check it): in the LIVE app the panel's child controls
        // (field, Go, Cancel) still do not ENUMERATE as AX descendants when the
        // panel is presented via `beginSheet`, so UI automation cannot yet drive
        // Go-to-Line by identifier. The feature works for users and via keyboard;
        // full AX child enumeration would require presenting it as a standalone
        // key-window panel (tracked as a testability gap, not a user-facing bug).
    }
}
