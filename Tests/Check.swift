import CoreGraphics
import Foundation

@main struct Test {
  static func main() {
    rules()
    migration()
    commands()
    detector()
    system()
    config()
    let m = Model.shared
    m.managePads = true
    m.quietly {
      m.rules = defaults
      m.live = false
    }
    m.scan()
    expect(!m.listening, "gestures off: trackpad stopped")
    m.quietly { m.live = true }
    expect(m.listening, "gestures on: trackpad started")
    m.changed = {}
    m.quietly { m.live = false }
    expect(m.listening, "preview open: trackpad started")
    m.changed = nil
    expect(!m.listening, "preview closed: trackpad stopped")
    m.managePads = false
    stopPads()
    print("PASS trackpad stops when nothing needs it")
    let first = listenPads()
    let second = listenPads()
    stopPads()
    expect(first == second, "reconnect \(first) vs \(second)")
    print("PASS device reconnect · trackpads", first)
  }

  static func rules() {
    expect(interestMask(defaults) == 26)
    expect(interestMask(["2-tap": "tab.next"]) == 4)
    expect(interestMask(["web:3-tap": "none"]) == 0)
    expect(interestMask([:]) == 0)
    for id in ["3-left", "web:4-tail", "com.apple.TextEdit:2-pinch", "1-corner"] {
      let r = parseRule(id)
      expect(r.map { ruleID($0.fingers, $0.motion, $0.scope) } == id, id)
    }
    for bad in ["", "web:", ":3-left", "6-left", "0-tap", "3-sideways", "3-Vuốt trái", "a:b:3-left"] {
      expect(parseRule(bad) == nil, bad)
    }
    let clean = sanitize([
      "1-left": "tab.next", "2-corner": "tab.new", "3-tail": "app.quit", "3-left": "bogus",
      "3-right": "none", "web:3-right": "none", "4-tail": "app.quit", "1-corner": "tab.new",
    ])
    expect(clean == ["web:3-right": "none", "4-tail": "app.quit", "1-corner": "tab.new"], "\(clean)")
    var r = defaults
    r["com.apple.TextEdit:3-left"] = "edit.undo"
    r["com.google.Chrome:3-left"] = "none"
    expect(route(r, 3, .left, "com.google.Chrome") == "com.google.Chrome:3-left")
    expect(route(r, 3, .left, "com.apple.Safari") == "web:3-left")
    expect(route(r, 3, .left, "company.thebrowser.Browser") == "web:3-left")
    expect(route(r, 3, .left, "org.mozilla.firefox") == "web:3-left")
    expect(route(r, 3, .left, "com.apple.TextEdit") == "com.apple.TextEdit:3-left")
    expect(route(r, 3, .left, "com.apple.Notes") == "3-left")
    expect(route(r, 3, .left, "") == "3-left")
    for (f, m, web, other) in [
      (1, Motion.corner, "tab.new", String?.none), (3, .tap, "browser.address", nil),
      (3, .left, "tab.next", nil), (3, .right, "tab.previous", nil), (3, .down, "tab.close", nil),
      (4, .tap, "window.fullscreen", "window.fullscreen"), (4, .tail, "app.quit", nil),
    ] {
      for b in ["com.apple.Safari", "com.google.Chrome", "com.brave.Browser", "com.apple.TextEdit"] {
        let got = defaults[route(defaults, f, m, b)]
        expect(got == (b == "com.apple.TextEdit" ? other : web), "\(f) \(m) \(b) → \(got ?? "-")")
      }
    }
    expect(defaults["3-down"] == nil && defaults["3-tap"] == nil, "no quit or ⌘L in all apps")
    expect(defaults.values.allSatisfy { actionByID[$0] != nil })
    print("PASS rule keys, sanitizing, app > browser > all routing and safe defaults")
  }

  static func migration() {
    func prefs(_ setup: (UserDefaults) -> Void, _ check: (UserDefaults, [String: String]) -> Void)
    {
      let suite = "local.TrackFlow.check." + UUID().uuidString
      let p = UserDefaults(suiteName: suite)!
      defer { p.removePersistentDomain(forName: suite) }
      setup(p)
      check(p, initialRules(p))
    }
    prefs({ _ in }) { p, rules in
      expect(rules == defaults, "fresh install")
      expect(initialRules(p) == defaults, "saved")
    }
    let shortcut = Shortcut(code: 0, flags: CGEventFlags.maskCommand.rawValue, label: "⌘A")
    prefs({ p in
      p.set(true, forKey: "profile2")
      p.set(
        [
          "3-Vuốt xuống": 27, "3-Chạm nhanh": 26, "4-Chạm nhanh": 12, "web-3-Vuốt trái": 2,
          "web-3-Vuốt phải": 0, "2-Nhấn giữ": 25, "5-Xoè ngón": 99, "garbage": 3,
        ], forKey: "rules")
      p.set(try! JSONEncoder().encode(["2-Nhấn giữ": shortcut]), forKey: "keys")
    }) { p, rules in
      expect(
        rules == [
          "web:3-tap": "browser.address", "4-tap": "window.fullscreen", "web:3-left": "tab.next",
          "web:3-right": "none", "2-hold": "custom",
        ], "profile2 → \(rules)")
      expect(initialShortcuts(p) == ["2-hold": shortcut], "shortcuts")
    }
    prefs({ p in p.set(["3-Vuốt trái": 1], forKey: "rules") }) { _, rules in
      expect(rules == defaults, "profile1 → \(rules)")
    }
    print("PASS migration from 1.0 and 1.1 settings, including removal of risky defaults")
  }

  static func commands() {
    expect(actions.count == 28)
    expect(Set(actions.map(\.id)).count == actions.count, "unique IDs")
    for (index, id) in [(0, "none"), (12, "window.fullscreen"), (25, "custom"), (26, "browser.address"), (27, "app.quit")] {
      expect(actions[index].id == id, "legacy index \(index)")
    }
    let shortcut = Shortcut(code: 48, flags: CGEventFlags.maskControl.rawValue, label: "⌃⇥")
    for a in actions {
      for down in [true, false] {
        let event = keyEvent(a, shortcut, down)
        switch a.kind {
        case .key(let code, let flags):
          expect(event?.type == (down ? .keyDown : .keyUp), a.id)
          expect(event?.getIntegerValueField(.keyboardEventKeycode) == Int64(code), a.id)
          expect(event?.flags == flags, a.id)
          expect(!a.symbol.isEmpty, "symbol for \(a.id)")
        case .custom:
          expect(event?.getIntegerValueField(.keyboardEventKeycode) == 48)
          expect(event?.flags == .maskControl)
          expect(keyEvent(a, nil, down) == nil)
        default: expect(event == nil, a.id)
        }
      }
    }
    expect(!send(actionByID["custom"]!, nil) && !send(actions[0], nil))
    let decoded = try! JSONDecoder().decode(
      Shortcut.self, from: try! JSONEncoder().encode(shortcut))
    expect(decoded == shortcut)
    print("PASS action table, key pairs and custom shortcuts")
  }

  static func detector() {
    for n in [2, 3, 4, 5] {
      for seq in [[n, n - 1, n], [n, n - 1, n, 1]] {
        var sample = Detector()
        for (i, c) in seq.enumerated() { _ = sample.feed(c, 0.5, 0.5, 0.1, Double(i) * 0.05, 0.1) }
        expect(sample.feed(0, 0, 0, 0, 0.25, 0.1) == nil, "interrupted \(seq)")
      }
    }
    for (x, y, t, limit, result) in [
      (0.2, 0.2, 0.2, 0.1, Motion?.none), (0.1, 0, 0.2, 0.15, nil), (0.1, 0, 0.2, 0.05, .right),
      (0.2, 0.0, 1.4, 0.1, nil), (0, 0, 0.4, 0.1, nil), (0, 0, 0.02, 0.1, nil),
    ] {
      var sample = Detector()
      _ = sample.feed(3, 0.5, 0.5, 0.1, 0, limit)
      _ = sample.feed(3, 0.5 + x, 0.5 + y, 0.1, t, limit)
      expect(sample.feed(0, 0, 0, 0, t, limit)?.1 == result, "\(x) \(y) \(t) \(limit)")
    }
    for f in 2...5 {
      for (dx, dy, dr, t, want) in [
        (0.2, 0.0, 0.0, 0.2, Motion.right), (-0.2, 0, 0, 0.2, .left), (0, 0.2, 0, 0.2, .up),
        (0, -0.2, 0, 0.2, .down), (0, 0, 0, 0.15, .tap), (0, 0, 0, 0.7, .hold),
        (0, 0, 0.1, 0.2, .spread), (0, 0, -0.1, 0.2, .pinch),
      ] {
        var d = Detector()
        _ = d.feed(f, 0.5, 0.5, 0.2, 0, 0.1)
        _ = d.feed(f, 0.5 + dx, 0.5 + dy, 0.2 + dr, t - 0.02, 0.1)
        _ = d.feed(f - 1, 0.3, 0.5, 0.2, t - 0.01, 0.1)
        let result = d.feed(0, 0, 0, 0, t, 0.1)
        expect(result?.0 == f && result?.1 == want, "\(f) fingers \(want)")
        expect(d.feed(0, 0, 0, 0, t, 0.1) == nil)
      }
    }
    var d = Detector()
    _ = d.feed(1, 0.92, 0.92, 0, 0, 0.1)
    expect(d.feed(0, 0, 0, 0, 0.13, 0.1)?.1 == .corner)
    _ = d.feed(1, 0.45, 0.4, 0, 0, 0.1)
    expect(d.feed(0, 0, 0, 0, 0.13, 0.1) == nil)
    _ = d.feed(4, 0.5, 0.5, 0.2, 0, 0.1)
    _ = d.feed(1, 0.7, 0.7, 0, 0.15, 0.1)
    _ = d.feed(1, 0.7, 0.5, 0, 0.35, 0.1)
    expect(d.feed(0, 0, 0, 0, 0.4, 0.1)?.1 == .tail)
    print("PASS detector: 32 gestures, corner, tail, interruptions and sensitivity")
  }

  static func system() {
    let values = ["fourFingerHorizSwipeGesture": 2, "threeFingerDragGesture": 1]
    let found = systemGestureConflicts { global, _ in values[global] ?? 0 }
    expect(
      found == ["4-left", "4-right", "3-left", "3-right", "3-up", "3-down"], "\(found.sorted())")
    expect(systemGestureConflicts { _, _ in 0 }.isEmpty)
    _ = systemGestureConflicts()  // reads the real preferences without crashing
    // The host key says off but the driver still says on: both get written.
    let split = ["threeFingerHorizSwipeGesture": 0, "fourFingerHorizSwipeGesture": 2]
    let driver = ["TrackpadThreeFingerHorizSwipeGesture": 2, "TrackpadThreeFingerVertSwipeGesture": 2,
      "TrackpadThreeFingerTapGesture": 2]
    let read = { (g: String, d: String) in max(split[g] ?? 0, driver[d] ?? 0) }
    let handover = threeFingerHandover(defaults, read)
    expect(
      handover.map { "\($0.global)=\($0.value)" } == [
        "threeFingerHorizSwipeGesture=0", "threeFingerVertSwipeGesture=0",
        "fourFingerVertSwipeGesture=2", "threeFingerTapGesture=0",
      ], "\(handover)")
    // A four-finger rule keeps that swipe off instead of moving it there.
    var four = defaults
    four["4-up"] = "tab.new"
    expect(!threeFingerHandover(four, read).contains { $0.global == "fourFingerVertSwipeGesture" })
    // Nothing to change when no three-finger rule overlaps.
    expect(threeFingerHandover(["4-tap": "window.fullscreen"], read).isEmpty)
    expect(threeFingerHandover(["web:3-left": "none"], read).isEmpty)
    print("PASS macOS gesture overlap detection and three-finger handover")
  }

  static func config() {
    var c = Config(rules: defaults)
    c.shortcuts = ["2-hold": Shortcut(code: 1, flags: 0, label: "S")]
    c.language = "ja"
    c.protectedApps = ["com.example"]
    let back = try! JSONDecoder().decode(Config.self, from: try! JSONEncoder().encode(c))
    expect(back == c, "round trip")
    let odd = #"{"format":"TrackFlow","rules":{"3-left":"tab.next","9-left":"x","3-up":"nope"},"distance":5}"#
    let parsed = try! JSONDecoder().decode(Config.self, from: Data(odd.utf8))
    expect(parsed.rules == ["3-left": "tab.next"] && parsed.distance == 0.22 && parsed.confirmQuit)
    expect((try? JSONDecoder().decode(Config.self, from: Data(#"{"rules":{}}"#.utf8))) == nil)
    print("PASS settings export and import validation")
  }
}

private struct Detector {
  var state = TFDetector()
  mutating func feed(
    _ count: Int, _ x: Double, _ y: Double, _ r: Double, _ t: Double, _ limit: Double
  ) -> (Int, Motion)? {
    let peak = state.peak
    let motion = detect(&state, Int32(count), x, y, r, t, limit)
    return Motion.fromCode(Int32(motion.rawValue)).map { (Int(peak), $0) }
  }
}
