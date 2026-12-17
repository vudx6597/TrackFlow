import CoreGraphics
import Foundation

@main struct Test {
  static func main() {
    precondition(interestMask(defaults) == 26)
    precondition(interestMask([key(2, .tap): 1]) == 4)
    precondition(interestMask([:]) == 0)
    let suite = "local.TrackFlow.check." + UUID().uuidString
    let prefs = UserDefaults(suiteName: suite)!
    defer { prefs.removePersistentDomain(forName: suite) }
    precondition(initialRules(prefs) == defaults)
    prefs.set(["3-Vuốt xuống": 99, "web-3-Vuốt trái": 0], forKey: "rules")
    let repaired = initialRules(prefs)
    precondition(repaired["3-Vuốt xuống"] == 0)
    precondition(route(repaired, 3, .left, "com.google.Chrome") == "web-3-Vuốt trái")
    let shortcut = Shortcut(code: 48, flags: CGEventFlags.maskControl.rawValue, label: "⌃⇥")
    let expectedKeys = [
      -1, 48, 48, -2, 13, 17, 17, 33, 30, 15, 46, 4, 3, 126, 125, 123, 124, 49, 8, 9, 6, 24, 27, -3,
      -4, 48, 37, -6,
    ]
    precondition(actions.count == expectedKeys.count)
    for (index, code) in expectedKeys.enumerated() {
      for down in [true, false] {
        let event = keyEvent(index, shortcut, down)
        if code < 0 {
          precondition(event == nil)
          continue
        }
        precondition(event?.type == (down ? .keyDown : .keyUp))
        precondition(event?.getIntegerValueField(.keyboardEventKeycode) == Int64(code))
        precondition(event?.flags == (index == 25 ? .maskControl : actions[index].2))
      }
    }
    print("PASS command table and key pairs")
    let data = try! JSONEncoder().encode(shortcut)
    let decoded = try! JSONDecoder().decode(Shortcut.self, from: data)
    precondition(
      decoded.label == shortcut.label && decoded.flags == shortcut.flags
        && decoded.code == shortcut.code)
    precondition(!send(25, nil) && !send(-1, nil) && !send(0, nil) && !send(999, nil))
    for n in [2, 3, 4, 5] {
      for seq in [[n, n - 1, n], [n, n - 1, n, 1]] {
        var sample = Detector()
        for (i, c) in seq.enumerated() { _ = sample.feed(c, 0.5, 0.5, 0.1, Double(i) * 0.05, 0.1) }
        precondition(sample.feed(0, 0, 0, 0, 0.25, 0.1) == nil)
      }
    }
    for (x, y, t, limit, result) in [
      (0.2, 0.2, 0.2, 0.1, Motion?.none), (0.1, 0, 0.2, 0.15, nil), (0.1, 0, 0.2, 0.05, .right),
      (0.2, 0.0, 1.4, 0.1, nil), (0, 0, 0.4, 0.1, nil), (0, 0, 0.02, 0.1, nil),
    ] {
      var sample = Detector()
      _ = sample.feed(3, 0.5, 0.5, 0.1, 0, limit)
      _ = sample.feed(3, 0.5 + x, 0.5 + y, 0.1, t, limit)
      precondition(sample.feed(0, 0, 0, 0, t, limit)?.1 == result)
    }
    print("PASS settings, invalid actions, incomplete gestures and sensitivity")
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
        precondition(result?.0 == f && result?.1 == want)
        precondition(d.feed(0, 0, 0, 0, t, 0.1) == nil)
      }
    }
    var d = Detector()
    _ = d.feed(1, 0.92, 0.92, 0, 0, 0.1)
    precondition(d.feed(0, 0, 0, 0, 0.13, 0.1)?.1 == .corner)
    _ = d.feed(1, 0.45, 0.4, 0, 0, 0.1)
    precondition(d.feed(0, 0, 0, 0, 0.13, 0.1) == nil)
    _ = d.feed(4, 0.5, 0.5, 0.2, 0, 0.1)
    _ = d.feed(1, 0.7, 0.7, 0, 0.15, 0.1)
    _ = d.feed(1, 0.7, 0.5, 0, 0.35, 0.1)
    precondition(d.feed(0, 0, 0, 0, 0.4, 0.1)?.1 == .tail)
    for (f, m, web, other) in [
      (1, Motion.corner, 5, 0), (3, .tap, 26, 26), (3, .left, 2, 0), (3, .right, 1, 0),
      (3, .down, 4, 27), (4, .tap, 12, 12), (4, .tail, 27, 0), (4, .down, 0, 0),
    ] {
      for b in ["com.apple.Safari", "com.google.Chrome", "com.apple.TextEdit"] {
        let k = route(defaults, f, m, b)
        precondition((defaults[k] ?? 0) == (b == "com.apple.TextEdit" ? other : web))
      }
    }
    precondition(actions[12].1 == 3 && actions[12].2 == [.maskControl, .maskCommand])
    precondition(actions[27].1 == -6)
    print("Four finger shortcut and 4-to-1 action OK")
    for browser in ["com.apple.Safari", "com.google.Chrome"] {
      for (motion, action, flags) in [
        (Motion.left, 2, CGEventFlags.maskControl), (.right, 1, [.maskControl, .maskShift]),
      ] {
        let k = route(defaults, 3, motion, browser)
        precondition(defaults[k] == action)
        precondition(actions[action].1 == 48 && actions[action].2 == flags)

      }
    }
    print("Horizontal tab commands OK")
    print("Corner, tail, routing OK")
    let first = listenPads()
    let second = listenPads()
    stopPads()
    print("32 gestures OK. Trackpads", first, "reconnect", second)
    precondition(first == second)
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
