import AppKit

@main struct Test {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let m = Model.shared
    m.rules = defaults
    translations()
    for dark in [false, true] {
      app.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
      weak var old: Settings?
      autoreleasepool {
        var panel: Settings? = Settings {}
        old = panel
        let p = panel!
        let w = p.window
        w.makeKeyAndOrderFront(nil)
        let v = w.contentView!
        func rows() -> [NSPopUpButton] {
          p.list!.documentView!.subviews.compactMap { $0 as? NSPopUpButton }
        }
        func send(_ control: NSControl) { control.sendAction(control.action, to: control.target) }
        func shot(_ name: String) {
          guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return }
          v.cacheDisplay(in: v.bounds, to: rep)
          try! rep.representation(using: .png, properties: [:])!.write(
            to: URL(fileURLWithPath: ".build/" + name + (dark ? "-dark" : "") + ".png"))
        }
        func fits(_ page: String) {
          w.layoutIfNeeded()
          for grid in v.subviews.compactMap({ $0 as? NSGridView }) {
            let bottom = grid.frame.minY + grid.fittingSize.height
            expect(bottom <= v.bounds.height - 45, "\(page) form overflows: \(bottom)")
            expect(grid.frame.maxX <= v.bounds.width - 30, "\(page) form too wide")
            expect(!grid.hasAmbiguousLayout, "\(page) ambiguous layout")
          }
        }
        w.display()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        expect(rows().count == defaults.count, "initial rows \(rows().count)")
        for (index, code) in Language.codes.enumerated() {
          p.optionsPageButton()
          p.language.selectItem(at: index)
          send(p.language)
          expect(Language.current == index && m.rules == defaults, "language \(code)")
          fits("options \(code)")
          w.display()
          shot(code + "-options")
          p.addPageButton()
          fits("add \(code)")
          w.display()
          shot(code + "-add")
          expect(p.scope.numberOfItems >= 4, "scopes")
          for n in 1...5 {
            for b in 0...1 {
              p.fingers.selectItem(at: n - 1)
              send(p.fingers)
              p.scope.selectItem(at: b)
              w.display()
              expect(p.motion.numberOfItems == (n == 1 ? 1 : n == 4 ? 9 : 8), "\(n) motions")
              expect(p.action.numberOfItems == actions.count)
            }
          }
          m.systemConflicts = ["3-left"]
          p.fingers.selectItem(at: 2)
          send(p.fingers)
          fits("add warning \(code)")
          w.display()
          shot(code + "-add-warning")
          p.scope.selectItem(at: 0)
          let add = v.subviews.compactMap { $0 as? NSButton }.first { $0.title == L("Thêm") }!
          send(add)
          expect(m.rules["3-left"] == "tab.previous" && rows().count == defaults.count + 1)
          // Sorted by fingers, motion, then scope: the new all-apps row comes second.
          let added = rows()[1]
          added.selectItem(withTag: -1)
          send(added)
          expect(m.rules == defaults && rows().count == defaults.count, "remove")
          m.rules["com.apple.TextEdit:2-pinch"] = "custom"
          p.back()
          let doc = p.list!.documentView!
          expect(rows().count == defaults.count + 1)
          expect(doc.subviews.contains { $0 is Recorder }, "recorder row")
          expect(doc.subviews.contains { ($0 as? NSTextField)?.stringValue == appName("com.apple.TextEdit") })
          m.rules["com.apple.TextEdit:2-pinch"] = nil
          p.back()
          expect(p.diagnostics().contains("4-tap → window.fullscreen"))
          m.systemConflicts = []  // keep doc screenshots independent of this Mac
          p.back()
          m.devices = 1
          m.trusted = true
          m.live = true
          m.conflict = false
          m.last = fingerName(3) + " · " + L("Vuốt trái")
          m.detail = L("Trình duyệt") + " · " + L("Tab tiếp theo")
          m.changed?()
          RunLoop.main.run(until: Date().addingTimeInterval(0.15))
          shot(code)
        }
        p.window.close()
        panel = nil
      }
      RunLoop.main.run(until: Date().addingTimeInterval(0.1))
      expect(old == nil && m.changed == nil, "panel released")
    }
    print(
      "PASS layout in 4 languages × 2 appearances, 80 form combinations, app rules, add/remove, panel release"
    )
  }

  /// Every Vietnamese literal passed to L(...) has a row in the table.
  static func translations() {
    for a in actions { expect(Language.strings[a.name] != nil, a.name) }
    for motion in Motion.allCases { expect(Language.strings[motion.label] != nil, motion.label) }
    let literal = try! NSRegularExpression(pattern: #""((?:[^"\\]|\\.)*)""#)
    for file in ["TrackFlow.swift", "Settings.swift", "Panel.swift", "Rules.swift", "HUD.swift"] {
      let text = try! String(contentsOfFile: file, encoding: .utf8)
      for line in text.split(separator: "\n") where line.contains("L(") {
        let s = String(line)
        for match in literal.matches(in: s, range: NSRange(s.startIndex..., in: s)) {
          let value = (s as NSString).substring(with: match.range(at: 1))
          // Vietnamese text always has a non-ASCII letter; symbols like ● do not.
          guard value.unicodeScalars.contains(where: { $0.value > 127 && $0.properties.isAlphabetic })
          else { continue }
          expect(Language.strings[value] != nil, "missing translation in \(file): \(value)")
        }
      }
    }
  }
}
