import AppKit

/// NSLayoutManager that, when `showInvisibles` is on, draws faint markers for
/// spaces (·) and tabs (⟶) over the text. Toggling the flag redraws via the
/// text view. Drawing markers does not modify the document text.
public final class InvisiblesLayoutManager: NSLayoutManager {

    public var showInvisibles: Bool = false

    private let markerAttributes: [NSAttributedString.Key: Any] = [
        .foregroundColor: NSColor.tertiaryLabelColor,
        .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
    ]

    public override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        if showInvisibles, let textStorage = textStorage {
            let charRange = characterRange(forGlyphRange: glyphsToShow, actualGlyphRange: nil)
            let string = textStorage.string as NSString
            string.enumerateSubstrings(in: charRange, options: [.byComposedCharacterSequences]) { sub, subRange, _, _ in
                guard let sub = sub else { return }
                let marker: String
                if sub == " " { marker = "·" }
                else if sub == "\t" { marker = "⟶" }
                else { return }
                // Position the marker from geometry of glyphs that are ALREADY laid
                // out (they are — NSTextView is drawing them right now). Use
                // `location(forGlyphAt:)` + `lineFragmentRect(...effectiveRange:)`,
                // which read existing layout. Do NOT call `boundingRect(forGlyphRange:in:)`
                // here: it ENSURES layout, and if a layout hole exists (e.g. below the
                // fold — the same state as the "trailing lines don't render" bug) it
                // fills that hole mid-draw, which calls `setNeedsDisplay` re-entrantly
                // inside the window display cycle and throws → hard crash. (Crash
                // observed in 2.9.3 with Show Invisibles on; stack ran drawGlyphs →
                // boundingRect → _fillLayoutHoleForCharacterRange → _postWindowNeedsDisplay.)
                let glyphRange = self.glyphRange(forCharacterRange: subRange, actualCharacterRange: nil)
                guard glyphRange.length > 0 else { return }
                let g = glyphRange.location
                // Only draw a marker for a glyph within the range being drawn — i.e.
                // one already laid out for this pass. Never probe outside it.
                guard NSLocationInRange(g, glyphsToShow) else { return }
                let fragment = self.lineFragmentRect(forGlyphAt: g, effectiveRange: nil,
                                                     withoutAdditionalLayout: true)
                let loc = self.location(forGlyphAt: g)
                let point = NSPoint(x: origin.x + fragment.origin.x + loc.x,
                                    y: origin.y + fragment.origin.y)
                (marker as NSString).draw(at: point, withAttributes: self.markerAttributes)
            }
        }
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)
    }
}
