import AppKit

@main struct Test {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    if let image = NSImage(contentsOfFile: "TrackFlow.app/Contents/Resources/TrackFlow.icns") {
      app.applicationIconImage = image
    }
    let m = Model.shared
    let codes = Language.codes
    let rules = m.rules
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
        w.display()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        precondition(v.subviews.compactMap { $0 as? NSPopUpButton }.count == 9)
        for (index, code) in codes.enumerated() {
          let language = v.subviews.compactMap { $0 as? NSPopUpButton }.first!
          language.selectItem(at: index)
          language.sendAction(language.action, to: language.target)
          precondition(Language.current == index && m.rules == rules)
          let segments = v.subviews.compactMap { $0 as? NSSegmentedControl }
          for n in [1, 2, 5, 4, 3] {
            for b in 0...1 {
              segments[0].selectedSegment = n - 1
              segments[1].selectedSegment = b
              segments[0].sendAction(segments[0].action, to: segments[0].target)
              w.display()
              let menus = v.subviews.compactMap { $0 as? NSPopUpButton }.dropFirst()
              precondition(menus.count == (n == 1 ? 1 : n == 4 ? 9 : 8))
              precondition(menus.allSatisfy { $0.numberOfItems == 28 + b })
            }
          }
          m.devices = 1
          m.trusted = true
          m.live = true
          m.conflict = false
          m.last = fingerName(3) + " · " + L("Vuốt trái")
          m.detail = "Safari / Chrome · " + L("Tab tiếp theo")
          m.changed?()
          RunLoop.main.run(until: Date().addingTimeInterval(0.16))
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
      RunLoop.main.run(until: Date().addingTimeInterval(0.15))
      precondition(old == nil && m.changed == nil)
    }
    print("PASS 80 settings combinations, translations, rule persistence and panel release")
  }
}
