import AppKit
import ApplicationServices

func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
  var val: CFTypeRef?
  let err = AXUIElementCopyAttributeValue(e, name as CFString, &val)
  _ = err
  return val
}
struct Result {
  var tabs = [Int]()
  var full = false
  var address = false
}
func inspect(_ p: pid_t) -> Result {
  var result = Result()
  let root = AXUIElementCreateApplication(p)
  AXUIElementSetMessagingTimeout(root, 2)
  AXUIElementSetAttributeValue(root, "AXManualAccessibility" as CFString, kCFBooleanTrue)
  guard let window = attr(root, "AXFocusedWindow") else { return result }
  let win = window as! AXUIElement
  result.full = attr(win, "AXFullScreen") as? Bool ?? false
  var roles = [String: Int]()
  func visit(_ e: AXUIElement, _ depth: Int) {
    guard depth < 15, let role = attr(e, "AXRole") as? String else { return }
    roles[role, default: 0] += 1
    if role == "AXRadioButton" { result.tabs.append(attr(e, "AXValue") as? Int ?? -1) }
    if role == "AXTextField", attr(e, "AXFocused") as? Bool == true { result.address = true }
    if role != "AXWebArea" {
      for child in attr(e, "AXChildren") as? [AXUIElement] ?? [] { visit(child, depth + 1) }
    }
  }
  visit(win, 0)
  return result
}
@main struct BrowserQA {
  static func main() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(
      "TrackFlowQA-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    let p = Process()
    p.executableURL = URL(
      fileURLWithPath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
    p.arguments = [
      "--user-data-dir=" + folder.path, "--no-first-run", "--no-default-browser-check",
      "--disable-background-networking", "--disable-sync", "--disable-extensions", "about:blank",
      "about:blank",
    ]
    p.standardError = FileHandle.nullDevice
    p.standardOutput = FileHandle.nullDevice
    try p.run()
    defer {
      if p.isRunning {
        p.terminate()
        p.waitUntilExit()
      }
      try? FileManager.default.removeItem(at: folder)
    }
    _ = NSApplication.shared
    RunLoop.main.run(until: Date().addingTimeInterval(3))
    NSRunningApplication(processIdentifier: p.processIdentifier)?.activate(options: [])
    RunLoop.main.run(until: Date().addingTimeInterval(2))
    guard p.isRunning else { return }
    let pid = p.processIdentifier
    let m = Model.shared
    m.rules = defaults
    m.live = true
    m.sensitivity = 0.105
    func wait(_ seconds: Double) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
    func fire(_ n: Int, _ movement: Double = 0) {
      guard p.isRunning, NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else {
        print("Chrome not frontmost")
        return
      }
      let x = n == 1 ? 0.95 : 0.5
      padConsume(1, Int32(n), x, x, 0.15, 0, padGeneration())
      padConsume(1, Int32(n), x + movement, x, 0.15, 0.1, padGeneration())
      padConsume(1, 0, 0, 0, 0, 0.14, padGeneration())
      wait(0.05)
      print(m.last, m.detail)
      wait(n == 4 ? 1.6 : 0.6)
    }
    var failed = 0
    func test(_ name: String, _ condition: (Result) -> Bool) {
      var r = inspect(pid)
      for _ in 0..<10 where r.tabs.isEmpty || !condition(r) {
        wait(0.25)
        r = inspect(pid)
      }
      if r.tabs.isEmpty || !condition(r) {
        failed += 1
        print("FAIL", name, r)
      } else {
        print("PASS", name, r)
      }
    }
    let first = inspect(pid)
    guard first.tabs.count == 2 else {
      print("No Chrome fixture")
      return
    }
    fire(3, -0.2)
    test("next") { $0.tabs == first.tabs.reversed() }
    fire(3, 0.2)
    test("previous") { $0.tabs == first.tabs }

    fire(4)
    test("fullscreen") { $0.full }
    fire(4)
    test("restore") { !$0.full }
    let before = inspect(pid)
    if !before.address && !before.tabs.isEmpty {
      fire(3)
      test("address") { $0.address }
    } else {
      print("No address baseline")
      failed += 1
    }
    fire(1)
    test("new") { $0.tabs.count == 3 }
    if inspect(pid).tabs.count == 3,
      NSWorkspace.shared.frontmostApplication?.processIdentifier == pid, p.isRunning
    {
      padConsume(1, 3, 0.5, 0.5, 0.15, 0, padGeneration())
      padConsume(1, 3, 0.5, 0.25, 0.15, 0.1, padGeneration())
      padConsume(1, 0, 0, 0, 0, 0.15, padGeneration())
      wait(0.7)
      test("close") { $0.tabs.count == 2 }
    } else {
      failed += 1
    }
    if p.isRunning && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid {
      let root = AXUIElementCreateApplication(pid)
      if let window = attr(root, "AXFocusedWindow") {
        let win = window as! AXUIElement
        if let point = CGEvent(source: nil)?.location {
          var size = CGSize(width: 880, height: 600)
          var pos = CGPoint(x: max(0, point.x - 400), y: max(25, point.y - 260))
          AXUIElementSetAttributeValue(win, "AXSize" as CFString, AXValueCreate(.cgSize, &size)!)
          AXUIElementSetAttributeValue(
            win, "AXPosition" as CFString, AXValueCreate(.cgPoint, &pos)!)
          wait(0.4)
        }
      }
      if p.isRunning && quitUnderPointer(expectedPID: pid) {
        wait(1.2)
        print("Quit fixture", !p.isRunning)
      } else {
        print("Skipped quit: pointer outside fixture")
      }
    }
    print("Failures", failed)
  }
}
