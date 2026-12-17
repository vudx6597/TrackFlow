import AppKit
import ServiceManagement

let actions: [(String, Int, CGEventFlags)] = [
  ("Không gán", -1, []), ("Tab trước", 48, [.maskControl, .maskShift]),
  ("Tab tiếp theo", 48, .maskControl),
  ("Đóng cửa sổ", -2, []), ("Đóng tab / tài liệu", 13, .maskCommand), ("Mở tab", 17, .maskCommand),
  ("Khôi phục tab", 17, [.maskCommand, .maskShift]), ("Quay lại", 33, .maskCommand),
  ("Tiến tới", 30, .maskCommand),
  ("Tải lại", 15, .maskCommand), ("Thu nhỏ cửa sổ", 46, .maskCommand),
  ("Ẩn ứng dụng", 4, .maskCommand),
  ("Toàn màn hình", 3, [.maskCommand, .maskControl]), ("Mission Control", 126, .maskControl),
  ("Cửa sổ ứng dụng", 125, .maskControl),
  ("Desktop bên trái", 123, .maskControl), ("Desktop bên phải", 124, .maskControl),
  ("Spotlight", 49, .maskCommand),
  ("Sao chép", 8, .maskCommand), ("Dán", 9, .maskCommand), ("Hoàn tác", 6, .maskCommand),
  ("Phóng to", 24, .maskCommand), ("Thu nhỏ", 27, .maskCommand), ("Bấm giữa", -3, []),
  ("Bấm phải", -4, []),
  ("Phím tắt riêng", -5, []), ("Thanh địa chỉ · ⌘L", 37, .maskCommand),
  ("Thoát app dưới con trỏ", -6, []),
]
func key(_ count: Int, _ motion: Motion) -> String { "\(count)-\(motion.rawValue)" }
let defaults = [
  key(3, .tap): 26, key(3, .down): 27, key(4, .tap): 12,
  "web-" + key(1, .corner): 5, "web-" + key(3, .down): 4, "web-" + key(3, .left): 2,
  "web-" + key(3, .right): 1, "web-" + key(4, .tail): 27,
]
func initialRules(_ prefs: UserDefaults = .standard) -> [String: Int] {
  if prefs.bool(forKey: "profile2") {
    return (prefs.dictionary(forKey: "rules") as? [String: Int] ?? defaults).mapValues {
      actions.indices.contains($0) ? $0 : 0
    }
  }
  var rules = prefs.dictionary(forKey: "rules") as? [String: Int] ?? [:]
  for (k, v) in [key(3, .left): 1, key(3, .right): 2, key(3, .down): 3] where rules[k] == v {
    rules[k] = nil
  }
  rules.merge(defaults) { old, _ in old }
  prefs.set(rules, forKey: "rules")
  prefs.set(true, forKey: "profile2")
  return rules
}
func route(_ rules: [String: Int], _ f: Int, _ m: Motion, _ bundle: String) -> String {
  let k = key(f, m)
  let browser = [
    "com.apple.Safari", "com.apple.SafariTechnologyPreview", "com.google.Chrome",
    "com.google.Chrome.beta", "com.google.Chrome.canary", "com.google.Chrome.dev",
  ].contains(bundle)
  return browser && rules["web-" + k] != nil ? "web-" + k : k
}
func appUnderPointer() -> NSRunningApplication? {
  guard let p = CGEvent(source: nil)?.location else { return nil }
  var element: AXUIElement?
  guard
    AXUIElementCopyElementAtPosition(
      AXUIElementCreateSystemWide(), Float(p.x), Float(p.y), &element) == .success, let element
  else { return nil }
  var pid: pid_t = 0
  guard AXUIElementGetPid(element, &pid) == .success, pid > 1, pid != getpid(),
    let app = NSRunningApplication(processIdentifier: pid), app.activationPolicy == .regular,
    app.bundleIdentifier != "com.apple.finder", app.bundleIdentifier != Bundle.main.bundleIdentifier
  else { return nil }
  return app
}
struct Shortcut: Codable {
  let code: UInt16, flags: UInt64, label: String
}
func keyEvent(_ action: Int, _ custom: Shortcut?, _ down: Bool) -> CGEvent? {
  guard actions.indices.contains(action) else { return nil }
  let (_, code, flags) = actions[action]
  guard code >= 0 || (code == -5 && custom != nil) else { return nil }
  let e = CGEvent(
    keyboardEventSource: nil, virtualKey: code < 0 ? custom!.code : UInt16(code), keyDown: down)
  e?.flags = code < 0 ? CGEventFlags(rawValue: custom!.flags) : flags
  return e
}
func quitUnderPointer(expectedPID: pid_t? = nil) -> Bool {
  guard let target = appUnderPointer(),
    expectedPID == nil || expectedPID == target.processIdentifier
  else { return false }
  return target.terminate()
}
func send(_ action: Int, _ custom: Shortcut?, tabTarget: pid_t? = nil) -> Bool {
  guard actions.indices.contains(action) else { return false }
  let (_, code, _) = actions[action]
  if code == -6 { return quitUnderPointer() }
  if code == -2 {
    guard let app = NSWorkspace.shared.frontmostApplication else { return false }
    var win: CFTypeRef?
    var button: CFTypeRef?
    guard
      AXUIElementCopyAttributeValue(
        AXUIElementCreateApplication(app.processIdentifier), kAXFocusedWindowAttribute as CFString,
        &win) == .success, let win,
      AXUIElementCopyAttributeValue(
        win as! AXUIElement, kAXCloseButtonAttribute as CFString, &button) == .success, let button
    else { return false }
    return AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString) == .success
  }
  if code == -3 || code == -4 {
    guard let pt = CGEvent(source: nil)?.location else { return false }
    let middle = code == -3
    for down in [true, false] {
      let type: CGEventType =
        middle ? (down ? .otherMouseDown : .otherMouseUp) : (down ? .rightMouseDown : .rightMouseUp)
      guard
        let click = CGEvent(
          mouseEventSource: nil, mouseType: type, mouseCursorPosition: pt,
          mouseButton: middle ? .center : .right)
      else { return false }
      click.post(tap: .cghidEventTap)
    }
    return true
  }
  guard code >= 0 || (code == -5 && custom != nil) else { return false }
  for down in [true, false] {
    guard let e = keyEvent(action, custom, down) else { return false }
    if let pid = tabTarget { e.postToPid(pid) } else { e.post(tap: .cghidEventTap) }
  }
  return true
}
// The driver may call us on different threads. Consume all samples here;
// only gesture boundaries and preview changes need the main run loop.
final class GestureStream {
  static let shared = GestureStream()
  private let lock = NSLock()
  private struct State {
    var detector = Detector()
    var count = 0
    var epoch: Int32
  }
  private var devices = [Int: State]()
  private var threshold = 0.105
  private var preview = false
  func configure(_ mask: Int32, _ show: Bool, _ distance: Double) {
    lock.lock()
    defer { lock.unlock() }
    devices.removeAll(keepingCapacity: true)
    threshold = distance
    preview = show
    setInterest(mask, show ? 1 : 0)
  }
  func consume(
    _ id: Int, _ n: Int, _ x: Double, _ y: Double, _ radius: Double, _ time: Double, _ epoch: Int32
  ) {
    lock.lock()
    defer { lock.unlock() }
    guard epoch == padGeneration() else { return }
    if devices[id]?.epoch != epoch { devices[id] = State(epoch: epoch) }
    let previous = devices[id]!.count
    let result = devices[id]!.detector.feed(n, x, y, radius, time, threshold)
    guard n != previous else { return }
    devices[id]!.count = n
    guard previous == 0 || n == 0 || preview else { return }
    DispatchQueue.main.async {
      guard epoch == padGeneration() else { return }
      Model.shared.boundary(id, n, result)
    }
  }
}
@_cdecl("padFrame") func frame(
  _ id: Int, _ n: Int32, _ x: Double, _ y: Double, _ r: Double, _ t: Double, _ epoch: Int32
) {
  GestureStream.shared.consume(id, Int(n), x, y, r, t, epoch)
}
// Query cumulative button-down counters at both ends, including clicks that
// started and finished between two samples. No polling or global event tap.
private func clicks() -> UInt32 {
  CGEventSource.counterForEventType(.combinedSessionState, eventType: .leftMouseDown)
    &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .rightMouseDown)
    &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .otherMouseDown)
}
func interestMask(_ rules: [String: Int]) -> Int32 {
  var bits: Int32 = 0
  for f in 1...5 {
    for motion in Motion.allCases {
      let k = key(f, motion)
      if (rules[k] ?? 0) > 0 || (rules["web-" + k] ?? 0) > 0 {
        bits |= 1 << f
        break
      }
    }
  }
  return bits
}
final class Model {
  var editorPID: pid_t?
  var onEdit: (() -> Void)?
  var changed: (() -> Void)? { didSet { updateInterest() } }
  func updateInterest() {
    starts.removeAll(keepingCapacity: true)
    count = 0
    GestureStream.shared.configure(live ? interestMask(rules) : 0, changed != nil, sensitivity)
  }
  static let shared = Model()
  let store = UserDefaults.standard
  var rules = initialRules() {
    didSet {
      store.set(rules, forKey: "rules")
      updateInterest()
      onEdit?()
    }
  }
  var shortcuts =
    (try? JSONDecoder().decode(
      [String: Shortcut].self, from: UserDefaults.standard.data(forKey: "keys") ?? Data())) ?? [:]
  {
    didSet {
      store.set(try? JSONEncoder().encode(shortcuts), forKey: "keys")
      onEdit?()
    }
  }
  var live = UserDefaults.standard.bool(forKey: "live") {
    didSet {
      store.set(live, forKey: "live")
      updateInterest()
      onEdit?()
    }
  }
  var sensitivity = UserDefaults.standard.object(forKey: "distance") as? Double ?? 0.105 {
    didSet {
      store.set(sensitivity, forKey: "distance")
      updateInterest()
      onEdit?()
    }
  }
  var trusted = AXIsProcessTrusted()
  var devices = 0
  var count = 0
  var last = L("Thử vuốt ba ngón")
  var detail = L("Thả tay để xem kết quả")
  var conflict = false
  var login = false
  private var starts = [Int: (pid: pid_t, clicks: UInt32)]()
  var hasAX = false
  var hasKeys = false
  func refresh() {
    hasAX = AXIsProcessTrusted()
    hasKeys = CGPreflightPostEventAccess()
    trusted = hasAX && hasKeys
    let state = "pads=\(devices) ax=\(hasAX) keys=\(hasKeys)"
    if !CommandLine.arguments.contains("--editor"), store.string(forKey: "health") != state {
      store.set(state, forKey: "health")
    }
    if store.object(forKey: "canPost") as? Bool != trusted { store.set(trusted, forKey: "canPost") }
    conflict = NSWorkspace.shared.runningApplications.contains {
      ["com.brassmonkery.Multitouch", "local.multitouchlite"].contains($0.bundleIdentifier ?? "")
    }
  }
  func scan() {
    updateInterest()
    devices = Int(listenPads())
    refresh()
    changed?()
  }
  func boundary(_ id: Int, _ n: Int, _ result: (Int, Motion)?) {
    if n != count {
      count = n
      changed?()
    }
    if n > 0 {
      if starts[id] == nil {
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
        starts[id] = (NSEvent.pressedMouseButtons == 0 ? pid : -1, clicks())
      }
      return
    }
    guard let start = starts.removeValue(forKey: id), start.pid > 0,
      let (f, m) = result, NSEvent.pressedMouseButtons == 0, start.clicks == clicks()
    else { return }
    let base = key(f, m)
    if changed == nil && (rules[base] ?? 0) == 0 && (rules["web-" + base] ?? 0) == 0 { return }
    let front = NSWorkspace.shared.frontmostApplication
    let bundle = front?.bundleIdentifier ?? ""
    let k = route(rules, f, m, bundle)
    let a = rules[k] ?? 0
    if changed == nil && a == 0 { return }
    guard actions.indices.contains(a) else { return }
    defer { changed?() }
    last = fingerName(f) + " · " + L(m.rawValue)
    detail = (k.hasPrefix("web-") ? "Safari / Chrome · " : "") + L(actions[a].0)
    guard a != 0 else { return }
    guard live else {
      detail = L("Chỉ thử") + " · " + detail
      return
    }
    if !trusted { refresh() }
    guard trusted else {
      detail = L("Chưa gửi · Thiếu quyền Trợ năng")
      return
    }
    guard !conflict else {
      detail = L("Chưa gửi · Multitouch đang chạy")
      return
    }
    guard let front, front.processIdentifier == start.pid,
      front.processIdentifier != getpid(), front.processIdentifier != editorPID,
      front.bundleIdentifier == bundle
    else {
      detail = L("Chọn cửa sổ đích trước khi vuốt")
      return
    }
    let tabCommand = k.hasPrefix("web-") && [1, 2, 4].contains(a)
    let targeted = [1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 26].contains(a)
    if !send(a, shortcuts[k], tabTarget: targeted ? front.processIdentifier : nil) {
      detail = L("Không thực hiện được") + " · " + detail
    } else if a == 12 {
      detail = String(format: L("Đã gửi %@ tới %@"), "⌃⌘F", front.localizedName ?? L("Ứng dụng"))
    } else if tabCommand {
      let shortcut = a == 1 ? "⌃⇧Tab" : (a == 2 ? "⌃Tab" : "⌘W")
      detail = String(format: L("Đã gửi %@ tới %@"), shortcut, front.localizedName ?? L("Ứng dụng"))
    }
  }
  func access() {
    let opts = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
    let granted = AXIsProcessTrustedWithOptions(opts)
    if !granted || !CGRequestPostEventAccess() {
      NSWorkspace.shared.open(
        URL(
          string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
  }
}
class Recorder: NSButton {
  var save: ((Shortcut) -> Void)?
  var recordedTitle = L("Ghi phím")
  override func resignFirstResponder() -> Bool {
    let result = super.resignFirstResponder()
    if result { title = recordedTitle }
    return result
  }
  override var acceptsFirstResponder: Bool { true }
  override func mouseDown(with event: NSEvent) {
    window?.makeFirstResponder(self)
    title = L("Nhấn tổ hợp…")
  }
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    guard window?.firstResponder === self else { return false }
    keyDown(with: event)
    return true
  }
  override func keyDown(with e: NSEvent) {
    if e.keyCode == 53 {
      window?.makeFirstResponder(nil)
      return
    }
    let flags = e.modifierFlags.intersection([.command, .option, .control, .shift])
    guard !flags.isEmpty else { return }
    let name =
      (flags.contains(.control) ? "⌃" : "") + (flags.contains(.option) ? "⌥" : "")
      + (flags.contains(.shift) ? "⇧" : "") + (flags.contains(.command) ? "⌘" : "")
    let special: [UInt16: String] = [
      36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 123: "←", 124: "→", 125: "↓", 126: "↑",
    ]
    recordedTitle = name + (special[e.keyCode] ?? e.charactersIgnoringModifiers?.uppercased() ?? "")
    save?(Shortcut(code: e.keyCode, flags: UInt64(flags.rawValue), label: recordedTitle))
    window?.makeFirstResponder(nil)
  }
}
