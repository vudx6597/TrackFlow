import AppKit

@main struct Test {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let m = Model.shared
    m.rules = defaults
    for action in actions { precondition(Language.strings[action.0] != nil) }
    for motion in Motion.allCases { precondition(Language.strings[motion.rawValue] != nil) }
    for dark in [false, true] {
      app.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
      weak var old: Settings?
      autoreleasepool {
        var panel: Settings? = Settings {}
        old = panel
        let w = panel!.window
        w.makeKeyAndOrderFront(nil)
        let v = w.contentView!
        func menus() -> [NSPopUpButton] { v.subviews.compactMap { $0 as? NSPopUpButton } }
        func rows() -> [NSPopUpButton] {
          let doc = v.subviews.compactMap { $0 as? NSScrollView }.first!.documentView!
          return doc.subviews.compactMap { $0 as? NSPopUpButton }
        }
        w.display()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        precondition(rows().count == 8)
        for (index, code) in Language.codes.enumerated() {
          panel!.optionsPageButton()
          let language = menus()[0]
          language.selectItem(at: index)
          language.sendAction(language.action, to: language.target)
          precondition(Language.current == index && m.rules == defaults)
          w.display()
          panel!.addPageButton()
          let form = menus()
          for n in 1...5 {
            for b in 0...1 {
              form[0].selectItem(at: n - 1)
              form[0].sendAction(form[0].action, to: form[0].target)
              form[2].selectItem(at: b)
              w.display()
              precondition(form[1].numberOfItems == (n == 1 ? 1 : n == 4 ? 9 : 8))
              precondition(form[3].numberOfItems == 28)
            }
          }
          let add = v.subviews.compactMap { $0 as? NSButton }.first { $0.title == L("Thêm") }!
          add.sendAction(add.action, to: add.target)
          precondition(rows().count == 9)
          let rule = rows().last!
          rule.selectItem(withTag: -1)
          rule.sendAction(rule.action, to: rule.target)
          precondition(m.rules == defaults && rows().count == 8)
          m.devices = 1
          m.trusted = true
          m.live = true
          m.conflict = false
          m.last = fingerName(3) + " · " + L("Vuốt trái")
          m.detail = "Safari / Chrome · " + L("Tab tiếp theo")
          m.changed?()
          RunLoop.main.run(until: Date().addingTimeInterval(0.15))
          let dest = ".build/" + code + (dark ? "-dark" : "") + ".png"
          if let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
            v.cacheDisplay(in: v.bounds, to: rep)
            try! rep.representation(using: .png, properties: [:])!.write(
              to: URL(fileURLWithPath: dest))
          }
        }
        panel!.window.close()
        panel = nil
      }
      RunLoop.main.run(until: Date().addingTimeInterval(0.1))
      precondition(old == nil && m.changed == nil)
    }
    print(
      "PASS initial layout, 80 settings combinations, add/remove, translations and panel release")
  }
}
