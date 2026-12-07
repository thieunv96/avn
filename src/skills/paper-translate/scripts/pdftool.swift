// pdftool: small PDF helper for paper translation, built on macOS PDFKit/CoreGraphics only
// (no poppler/Python PDF libs needed). Compiled and cached by the `pdftool` wrapper script.
//
// Coordinates: all rects are in PDF points (1/72 in), with y measured FROM THE TOP of the page,
// which matches how you read a rendered page image (pixel_y * 72 / dpi).
//
//   pdftool info   <pdf>                                   page count, page size, fonts (+ suggested replacements)
//   pdftool text   <pdf> [pages]                           plain text with "=== Page N ===" markers
//   pdftool find   <pdf> <string>                          where a string occurs (page + rect), e.g. "Figure 3:"
//   pdftool compare <orig.pdf> <vi.pdf> <string>... | -     first occurrence of each string in both PDFs + drift
//   pdftool frame  <pdf> <page>                            header rule / text block / page number positions
//   pdftool render <pdf> <outdir> <dpi> [pages]            pages -> <outdir>/pNN.png
//   pdftool crop   <pdf> <page> <x0> <ytop0> <x1> <ytop1> <out.pdf> [pad]
//                                                          rough rect -> trimmed vector PDF of the figure
//   pdftool tile   <out.png> <img1> <img2> ...             images side by side (gray gutter)
//   pdftool pair   <a.pdf> <pageA> <b.pdf> <pageB> <out.png> [dpi]
//                                                          original page next to translated page
// [pages] = "3" | "1-4" | "1,3,8-10" (1-based). Default: all pages.

import Foundation
import PDFKit
import AppKit
import ImageIO

func die(_ msg: String) -> Never {
  FileHandle.standardError.write((msg + "\n").data(using: .utf8)!)
  exit(1)
}

func openDoc(_ path: String) -> PDFDocument {
  guard let d = PDFDocument(url: URL(fileURLWithPath: path)) else { die("cannot open PDF: \(path)") }
  return d
}

func parsePages(_ spec: String?, count: Int) -> [Int] {
  guard let spec = spec, !spec.isEmpty else { return Array(1...max(count, 1)) }
  var out: [Int] = []
  for part in spec.split(separator: ",") {
    let r = part.split(separator: "-")
    if r.count == 2, let a = Int(r[0]), let b = Int(r[1]), a <= b { out += Array(a...b) }
    else if let a = Int(part) { out.append(a) }
    else { die("bad page spec: \(spec)") }
  }
  return out.filter { $0 >= 1 && $0 <= count }
}

func makeContext(_ w: Int, _ h: Int, gray: CGFloat = 1) -> CGContext {
  let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                      space: CGColorSpaceCreateDeviceRGB(),
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.setFillColor(CGColor(red: gray, green: gray, blue: gray, alpha: 1))
  ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
  return ctx
}

func renderPage(_ page: PDFPage, dpi: Double) -> CGImage {
  let b = page.bounds(for: .mediaBox)
  let s = dpi / 72.0
  let ctx = makeContext(Int(b.width * s), Int(b.height * s))
  ctx.scaleBy(x: s, y: s)
  page.draw(with: .mediaBox, to: ctx)
  return ctx.makeImage()!
}

func writePNG(_ img: CGImage, _ path: String) {
  guard let data = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:]) else {
    die("PNG encode failed")
  }
  do { try data.write(to: URL(fileURLWithPath: path)) } catch { die("cannot write \(path)") }
}

func loadImage(_ path: String) -> CGImage {
  guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
        let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { die("cannot read image: \(path)") }
  return img
}

func tile(_ imgs: [CGImage], gap: Int = 12) -> CGImage {
  let W = imgs.reduce(0) { $0 + $1.width } + gap * (imgs.count - 1)
  let H = imgs.map { $0.height }.max()!
  let ctx = makeContext(W, H, gray: 0.6)
  var x = 0
  for im in imgs {
    ctx.draw(im, in: CGRect(x: x, y: H - im.height, width: im.width, height: im.height))
    x += im.width + gap
  }
  return ctx.makeImage()!
}

// ---------------------------------------------------------------- fonts
final class FontAcc {
  var direct: [String: Set<Int>] = [:]   // used in page content
  var inForm: [String: Set<Int>] = [:]   // used inside Form XObjects (usually embedded figures)
}

func stripSubset(_ s: String) -> String {
  if let plus = s.firstIndex(of: "+"), s.distance(from: s.startIndex, to: plus) == 6 {
    return String(s[s.index(after: plus)...])
  }
  return s
}

func collectFonts(_ res: CGPDFDictionaryRef, page: Int, form: Bool, depth: Int, acc: FontAcc) {
  var fontDict: CGPDFDictionaryRef? = nil
  if CGPDFDictionaryGetDictionary(res, "Font", &fontDict), let fd = fontDict {
    CGPDFDictionaryApplyBlock(fd, { _, obj, _ in
      var d: CGPDFDictionaryRef? = nil
      if CGPDFObjectGetValue(obj, .dictionary, &d), let d = d {
        var name: UnsafePointer<CChar>? = nil
        if CGPDFDictionaryGetName(d, "BaseFont", &name), let name = name {
          let s = stripSubset(String(cString: name))
          if form { acc.inForm[s, default: []].insert(page) } else { acc.direct[s, default: []].insert(page) }
        }
      }
      return true
    }, nil)
  }
  guard depth < 6 else { return }
  var xo: CGPDFDictionaryRef? = nil
  if CGPDFDictionaryGetDictionary(res, "XObject", &xo), let xo = xo {
    CGPDFDictionaryApplyBlock(xo, { _, obj, _ in
      var st: CGPDFStreamRef? = nil
      if CGPDFObjectGetValue(obj, .stream, &st), let st = st, let sd = CGPDFStreamGetDictionary(st) {
        var sub: UnsafePointer<CChar>? = nil
        if CGPDFDictionaryGetName(sd, "Subtype", &sub), let sub = sub, String(cString: sub) == "Form" {
          var r: CGPDFDictionaryRef? = nil
          if CGPDFDictionaryGetDictionary(sd, "Resources", &r), let r = r {
            collectFonts(r, page: page, form: true, depth: depth + 1, acc: acc)
          }
        }
      }
      return true
    }, nil)
  }
}

func pageResources(_ page: PDFPage) -> CGPDFDictionaryRef? {
  guard var dict = page.pageRef?.dictionary else { return nil }
  for _ in 0..<8 {  // Resources may be inherited from the page tree
    var res: CGPDFDictionaryRef? = nil
    if CGPDFDictionaryGetDictionary(dict, "Resources", &res), let res = res { return res }
    var parent: CGPDFDictionaryRef? = nil
    guard CGPDFDictionaryGetDictionary(dict, "Parent", &parent), let p = parent else { return nil }
    dict = p
  }
  return nil
}

// Suggested Vietnamese-capable OpenType replacement (same design where one exists).
let fontSuggestions: [(String, String)] = [
  ("NimbusRomNo9L", "TeX Gyre Termes (texgyretermes) — same design, has Vietnamese"),
  ("NimbusRoman", "TeX Gyre Termes (texgyretermes)"),
  ("Times", "TeX Gyre Termes (texgyretermes)"),
  ("STIX", "STIX Two Text (if installed) or TeX Gyre Termes"),
  ("NimbusSan", "TeX Gyre Heros (texgyreheros)"),
  ("Helvetica", "TeX Gyre Heros (texgyreheros)"),
  ("Arial", "TeX Gyre Heros (texgyreheros), or system Arial"),
  ("Palatino", "TeX Gyre Pagella (texgyrepagella)"),
  ("URWPalladio", "TeX Gyre Pagella (texgyrepagella)"),
  ("Bookman", "TeX Gyre Bonum (texgyrebonum)"),
  ("CenturySchL", "TeX Gyre Schola (texgyreschola)"),
  ("NewCenturySchlbk", "TeX Gyre Schola (texgyreschola)"),
  ("NimbusMon", "TeX Gyre Cursor (texgyrecursor)"),
  ("Courier", "TeX Gyre Cursor (texgyrecursor)"),
  ("Inconsolata", "Inconsolatazi4 (package: inconsolata)"),
  ("LMRoman", "Latin Modern Roman (lmroman10) — has Vietnamese"),
  ("LMSans", "Latin Modern Sans (lmsans10)"),
  ("LMMono", "Latin Modern Mono (lmmono10)"),
  ("SFRM", "Latin Modern Roman (lmroman10)"),
  ("CMR", "text: Latin Modern Roman (lmroman10); math: keep CM via fontspec[no-math]"),
  ("CMBX", "text: Latin Modern Roman Bold; math: keep CM"),
  ("CMTI", "text: Latin Modern Roman Italic"),
  ("CMTT", "Latin Modern Mono (lmmono10)"),
  ("CMSS", "Latin Modern Sans (lmsans10)"),
  ("CMMI", "math — keep CM via fontspec[no-math]"),
  ("CMSY", "math — keep CM via fontspec[no-math]"),
  ("CMEX", "math — keep CM via fontspec[no-math]"),
  ("MSBM", "math (amssymb) — keep"),
  ("MSAM", "math (amssymb) — keep"),
  ("LinLibertine", "Libertinus Serif (libertinus)"),
  ("Libertinus", "Libertinus Serif (libertinus)"),
  ("XCharter", "XCharter"),
  ("Charter", "XCharter"),
  ("Calibri", "usually only inside figures — figures are cropped, nothing to do"),
]

func suggestion(_ name: String) -> String {
  for (k, v) in fontSuggestions where name.contains(k) { return v }
  return "?"
}

func cmdInfo(_ a: [String]) {
  guard a.count >= 3 else { die("usage: pdftool info <pdf>") }
  let doc = openDoc(a[2])
  print("pages: \(doc.pageCount)")
  if let p1 = doc.page(at: 0) {
    let b = p1.bounds(for: .mediaBox)
    let paper = abs(b.width - 612) < 2 && abs(b.height - 792) < 2 ? "letter"
              : abs(b.width - 595) < 2 && abs(b.height - 842) < 2 ? "A4" : "custom"
    print(String(format: "page 1 mediaBox: %.0f x %.0f pt (%@)", b.width, b.height, paper))
  }
  if let attrs = doc.documentAttributes {
    for k in [PDFDocumentAttribute.titleAttribute, .authorAttribute, .creatorAttribute, .producerAttribute] {
      if let v = attrs[k] { print("\(k.rawValue): \(v)") }
    }
  }
  let acc = FontAcc()
  for i in 0..<doc.pageCount {
    if let page = doc.page(at: i), let res = pageResources(page) {
      collectFonts(res, page: i + 1, form: false, depth: 0, acc: acc)
    }
  }
  func show(_ title: String, _ m: [String: Set<Int>]) {
    guard !m.isEmpty else { return }
    print("\n\(title)")
    for (name, pages) in m.sorted(by: { $0.value.count > $1.value.count }) {
      let ps = pages.sorted()
      let pstr = ps.count > 6 ? "\(ps.count) pages" : "p" + ps.map(String.init).joined(separator: ",")
      let col1 = name.padding(toLength: max(34, name.count), withPad: " ", startingAt: 0)
      let col2 = pstr.padding(toLength: max(14, pstr.count), withPad: " ", startingAt: 0)
      print("  \(col1) \(col2) -> \(suggestion(name))")
    }
  }
  show("fonts in page text:", acc.direct)
  let onlyForm = acc.inForm.filter { acc.direct[$0.key] == nil }
  show("fonts only inside Form XObjects (usually embedded figures — ignore if figures are cropped):", onlyForm)
}

func cmdText(_ a: [String]) {
  guard a.count >= 3 else { die("usage: pdftool text <pdf> [pages]") }
  let doc = openDoc(a[2])
  for p in parsePages(a.count > 3 ? a[3] : nil, count: doc.pageCount) {
    print("=== Page \(p) ===")
    print(doc.page(at: p - 1)?.string ?? "")
  }
}

func cmdFind(_ a: [String]) {
  guard a.count >= 4 else { die("usage: pdftool find <pdf> <string>") }
  let doc = openDoc(a[2])
  let hits = doc.findString(a[3], withOptions: [.caseInsensitive])
  if hits.isEmpty { print("not found"); return }
  for sel in hits {
    for page in sel.pages {
      let mb = page.bounds(for: .mediaBox)
      let r = sel.bounds(for: page)
      let pn = doc.index(for: page) + 1
      let ytop = mb.maxY - r.maxY, ybot = mb.maxY - r.minY
      print(String(format: "page %d  x %.1f-%.1f  ytop %.1f-%.1f   %@", pn, r.minX - mb.minX, r.maxX - mb.minX,
                   ytop, ybot, (sel.string ?? "") as NSString))
    }
  }
}

// First occurrence of each string (case-insensitive) in both PDFs: page + ytop, and the drift.
// Strings come as arguments, or one per line on stdin when the only string is "-".
func firstHit(_ doc: PDFDocument, _ s: String) -> (Int, Double)? {
  guard let sel = doc.findString(s, withOptions: [.caseInsensitive]).first, let page = sel.pages.first else {
    return nil
  }
  let mb = page.bounds(for: .mediaBox)
  return (doc.index(for: page) + 1, mb.maxY - sel.bounds(for: page).maxY)
}

func cmdCompare(_ a: [String]) {
  guard a.count >= 5 else { die("usage: pdftool compare <orig.pdf> <translated.pdf> <string>... | -") }
  let da = openDoc(a[2]), db = openDoc(a[3])
  var items = Array(a[4...])
  if items == ["-"] {
    items = []
    while let line = readLine() { if !line.trimmingCharacters(in: .whitespaces).isEmpty { items.append(line) } }
  }
  func cell(_ h: (Int, Double)?) -> String {
    guard let h = h else { return "not found" }
    return String(format: "p%-3d y%6.1f", h.0, h.1)
  }
  print("orig            translated      drift        string")
  var pageDrift = 0, missing = 0
  for s in items {
    let ha = firstHit(da, s), hb = firstHit(db, s)
    var drift = ""
    if let x = ha, let y = hb {
      if x.0 != y.0 { drift = String(format: "PAGE %+d", y.0 - x.0); pageDrift += 1 }
      else { drift = String(format: "%+6.1fpt", y.1 - x.1) }
    } else { drift = "?"; missing += 1 }
    print("\(cell(ha).padding(toLength: 16, withPad: " ", startingAt: 0))"
          + "\(cell(hb).padding(toLength: 16, withPad: " ", startingAt: 0))"
          + "\(drift.padding(toLength: 13, withPad: " ", startingAt: 0))\(s)")
  }
  print("\(items.count) strings: \(pageDrift) on a different page, \(missing) not found in one of the PDFs")
}

// Page frame from pixels: dark horizontal bands (header rule, text lines, page number) and the
// x-extent of text lines. Run on a plain text page (e.g. page 2) of both PDFs to match geometry.
func cmdFrame(_ a: [String]) {
  guard a.count >= 4, let pn = Int(a[3]) else { die("usage: pdftool frame <pdf> <page>") }
  let doc = openDoc(a[2])
  guard let page = doc.page(at: pn - 1) else { die("no page \(pn)") }
  let s = 2.0  // 144 dpi -> 0.5pt resolution
  let mb = page.bounds(for: .mediaBox)
  let w = Int(mb.width * s), h = Int(mb.height * s)
  let ctx = makeContext(w, h)
  ctx.scaleBy(x: s, y: s)
  page.draw(with: .mediaBox, to: ctx)
  let buf = ctx.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
  var bands: [(y0: Int, y1: Int, x0: Int, x1: Int)] = []
  for y in 0..<h {
    var x0 = Int.max, x1 = -1
    for x in 0..<w {
      let i = (y * w + x) * 4
      if buf[i] < 200 || buf[i + 1] < 200 || buf[i + 2] < 200 { if x < x0 { x0 = x }; x1 = x }
    }
    guard x1 >= 0 else { continue }
    if let last = bands.last, y - last.y1 <= 1 {
      bands[bands.count - 1] = (last.y0, y, min(last.x0, x0), max(last.x1, x1))
    } else {
      bands.append((y, y, x0, x1))
    }
  }
  func pt(_ v: Int) -> Double { Double(v) / s }
  func line(_ b: (y0: Int, y1: Int, x0: Int, x1: Int)) -> String {
    String(format: "  y %6.1f-%6.1f   x %6.1f-%6.1f", pt(b.y0), pt(b.y1), pt(b.x0), pt(b.x1))
  }
  print(String(format: "page %d (%.0f x %.0f pt) — dark bands, pt from top:", pn, mb.width, mb.height))
  if bands.count <= 10 { bands.forEach { print(line($0)) } }
  else { bands.prefix(4).forEach { print(line($0)) }; print("  ..."); bands.suffix(4).forEach { print(line($0)) } }
  let lines = bands.filter { let hh = pt($0.y1 - $0.y0); return hh >= 4 && hh <= 14 }
  if let lx = lines.map({ $0.x0 }).min(), let rx = lines.map({ $0.x1 }).max() {
    print(String(format: "text-like lines: %d   x %.1f-%.1f  -> left margin %.1fpt (%.3fin), width %.1fpt (%.3fin)",
                 lines.count, pt(lx), pt(rx), pt(lx), pt(lx) / 72, pt(rx - lx), pt(rx - lx) / 72))
  }
  print("note: first text line top ≈ text block top + (topskip − cap height); header rule = thin band near top")
}

func cmdRender(_ a: [String]) {
  guard a.count >= 5, let dpi = Double(a[4]) else { die("usage: pdftool render <pdf> <outdir> <dpi> [pages]") }
  let doc = openDoc(a[2])
  try? FileManager.default.createDirectory(atPath: a[3], withIntermediateDirectories: true)
  for p in parsePages(a.count > 5 ? a[5] : nil, count: doc.pageCount) {
    let out = "\(a[3])/p\(String(format: "%02d", p)).png"
    writePNG(renderPage(doc.page(at: p - 1)!, dpi: dpi), out)
    print(out)
  }
}

func cmdCrop(_ a: [String]) {
  guard a.count >= 9, let pn = Int(a[3]), let rx0 = Double(a[4]), let ry0 = Double(a[5]),
        let rx1 = Double(a[6]), let ry1 = Double(a[7]) else {
    die("usage: pdftool crop <pdf> <page> <x0> <ytop0> <x1> <ytop1> <out.pdf> [pad]")
  }
  let pad = a.count > 9 ? (Double(a[9]) ?? 2) : 2
  let doc = openDoc(a[2])
  guard let page = doc.page(at: pn - 1) else { die("no page \(pn)") }
  let mb = page.bounds(for: .mediaBox)
  // Rasterize at 300 dpi and find the non-white bbox inside the rough rect, so the crop is tight.
  let s = 300.0 / 72.0
  let w = Int(mb.width * s), h = Int(mb.height * s)
  let ctx = makeContext(w, h)
  ctx.scaleBy(x: s, y: s)
  page.draw(with: .mediaBox, to: ctx)
  let buf = ctx.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)  // row 0 = top
  var minx = Int.max, miny = Int.max, maxx = -1, maxy = -1
  let px0 = max(0, Int(rx0 * s)), px1 = min(w, Int(rx1 * s))
  let py0 = max(0, Int(ry0 * s)), py1 = min(h, Int(ry1 * s))
  for y in py0..<py1 {
    for x in px0..<px1 {
      let i = (y * w + x) * 4
      if buf[i] < 240 || buf[i + 1] < 240 || buf[i + 2] < 240 {
        minx = min(minx, x); maxx = max(maxx, x); miny = min(miny, y); maxy = max(maxy, y)
      }
    }
  }
  guard maxx >= 0 else { die("rect is empty (all white) — check coordinates with `render` first") }
  let x0 = Double(minx) / s - pad, x1 = Double(maxx) / s + pad
  let yt0 = Double(miny) / s - pad, yt1 = Double(maxy) / s + pad
  print(String(format: "content bbox (pt, y from top): x %.1f-%.1f  y %.1f-%.1f  size %.1f x %.1f",
               x0, x1, yt0, yt1, x1 - x0, yt1 - yt0))
  let box = CGRect(x: mb.minX + x0, y: mb.minY + mb.height - yt1, width: x1 - x0, height: yt1 - yt0)
  let np = page.copy() as! PDFPage
  np.setBounds(box, for: .mediaBox)
  np.setBounds(box, for: .cropBox)
  let out = PDFDocument()
  out.insert(np, at: 0)
  if !out.write(to: URL(fileURLWithPath: a[8])) { die("cannot write \(a[8])") }
}

func cmdTile(_ a: [String]) {
  guard a.count >= 4 else { die("usage: pdftool tile <out.png> <img1> <img2> ...") }
  writePNG(tile(a[3...].map(loadImage)), a[2])
}

func cmdPair(_ a: [String]) {
  guard a.count >= 7, let pa = Int(a[3]), let pb = Int(a[5]) else {
    die("usage: pdftool pair <a.pdf> <pageA> <b.pdf> <pageB> <out.png> [dpi]")
  }
  let dpi = a.count > 7 ? (Double(a[7]) ?? 80) : 80
  let da = openDoc(a[2]), db = openDoc(a[4])
  guard let A = da.page(at: pa - 1), let B = db.page(at: pb - 1) else { die("page out of range") }
  writePNG(tile([renderPage(A, dpi: dpi), renderPage(B, dpi: dpi)]), a[6])
}

let args = CommandLine.arguments
guard args.count >= 2 else {
  die("usage: pdftool info|text|find|compare|frame|render|crop|tile|pair ... (see header of pdftool.swift)")
}
switch args[1] {
case "info": cmdInfo(args)
case "text": cmdText(args)
case "find": cmdFind(args)
case "render": cmdRender(args)
case "crop": cmdCrop(args)
case "tile": cmdTile(args)
case "pair": cmdPair(args)
case "compare": cmdCompare(args)
case "frame": cmdFrame(args)
default: die("unknown command: \(args[1])")
}
