import AppKit
import Testing

@testable import MarkdownEditor

/// Renders the text view and returns the color at the middle of `range`'s first segment.
@MainActor
func renderedColor(_ h: Harness, in range: NSRange, dump: String? = nil) -> NSColor {
  let tv = h.tv
  h.window.layoutIfNeeded()
  tv.display()
  let lm = tv.textLayoutManager!
  let cs = lm.textContentManager!
  let start = cs.location(cs.documentRange.location, offsetBy: range.location)!
  let end = cs.location(start, offsetBy: range.length)!
  var rect = CGRect.null
  lm.enumerateTextSegments(
    in: NSTextRange(location: start, end: end)!, type: .standard, options: []
  ) { _, r, _, _ in
    rect = r
    return false
  }
  let origin = tv.textContainerOrigin
  let p = CGPoint(x: rect.midX + origin.x, y: rect.minY + origin.y + 2)
  let rep = tv.bitmapImageRepForCachingDisplay(in: tv.bounds)!
  tv.cacheDisplay(in: tv.bounds, to: rep)
  if let dump {
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: dump))
  }
  let scale = CGFloat(rep.pixelsWide) / tv.bounds.width
  return rep.colorAt(x: Int(p.x * scale), y: Int(p.y * scale))!.usingColorSpace(.sRGB)!
}

@MainActor @Test func selectionShowsInsideCodeBlocks() {
  let src = "Plain paragraph text.\n\n```\nlet greeting = 1\n```\n\nAfter.\n"
  let h = Harness(src)
  let ns = src as NSString
  let plain = ns.range(of: "paragraph")
  let code = ns.range(of: "greeting")
  h.caret(ns.length)
  let plainBefore = renderedColor(h, in: plain)
  let codeBefore = renderedColor(h, in: code)
  h.tv.setSelectedRanges(
    [NSValue(range: plain), NSValue(range: code)], affinity: .downstream, stillSelecting: false)
  let plainAfter = renderedColor(h, in: plain)
  let codeAfter = renderedColor(h, in: code)
  print("plain \(plainBefore) -> \(plainAfter); code \(codeBefore) -> \(codeAfter)")
  #expect(plainBefore != plainAfter, "selection highlight in plain text")
  #expect(codeBefore != codeAfter, "selection highlight inside a code block")
}
