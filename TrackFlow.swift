import AppKit
import ServiceManagement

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
func appName(_ bundle: String) -> String {
  if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first,
    let name = app.localizedName
  {
    return name
  }
  if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) {
    return url.deletingPathExtension().lastPathComponent
  }
  return bundle
}
func scopeName(_ scope: String) -> String {
  scope.isEmpty ? L("Mọi ứng dụng") : scope == browserScope ? L("Trình duyệt") : appName(scope)
}
func keyEvent(_ action: Action, _ custom: Shortcut?, _ down: Bool) -> CGEvent? {
  let code: UInt16, flags: CGEventFlags
  switch action.kind {
  case .key(let c, let f): (code, flags) = (c, f)
  case .custom:
    guard let custom else { return nil }
    (code, flags) = (custom.code, CGEventFlags(rawValue: custom.flags))
  default: return nil
  }
  let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)
  e?.flags = flags
  return e
}
func quitUnderPointer(expectedPID: pid_t? = nil) -> Bool {
  guard let target = appUnderPointer(),
    expectedPID == nil || expectedPID == target.processIdentifier
  else { return false }
  return target.terminate()
}
func send(_ action: Action, _ custom: Shortcut?, tabTarget: pid_t? = nil) -> Bool {
  switch action.kind {
  case .none: return false
  case .quit: return quitUnderPointer(expectedPID: tabTarget)
  case .closeWindow:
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
  case .middleClick, .rightClick:
    guard let pt = CGEvent(source: nil)?.location else { return false }
    let middle = action.kind == .middleClick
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
  case .key, .custom:
    for down in [true, false] {
      guard let e = keyEvent(action, custom, down) else { return false }
      if let pid = tabTarget { e.postToPid(pid) } else { e.post(tap: .cghidEventTap) }
    }
    return true
  }
}
// Called only on the main queue at gesture boundaries or preview changes.
@_cdecl("padBoundary") func padBoundary(_ id: Int, _ n: Int32, _ peak: Int32, _ code: Int32) {
  Model.shared.boundary(id, Int(n), Motion.fromCode(code).map { (Int(peak), $0) })
}
// Query cumulative button-down counters at both ends, including clicks that
// started and finished between two samples. No polling; the only event tap
// is ScrollGuard, which sees scroll events alone.
private func clicks() -> UInt32 {
  CGEventSource.counterForEventType(.combinedSessionState, eventType: .leftMouseDown)
    &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .rightMouseDown)
    &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .otherMouseDown)
}
/// Drops scroll events while three or more fingers rest on the trackpad.
/// macOS turns a three-finger swipe into scrolling when its own three-finger
/// gesture is off, and browsers turn horizontal scrolling into back/forward.
/// The tap runs on its own thread so a busy main thread never delays scrolling.
final class ScrollGuard {
  static let shared = ScrollGuard()
  private var tap: CFMachPort?
  // Tap thread only.
  private var swallowing = false, mid = false
  /// Main thread only.
  func set(_ on: Bool) {
    if on && tap == nil { start() }
    if let tap, CGEvent.tapIsEnabled(tap: tap) != on {
      CGEvent.tapEnable(tap: tap, enable: on)
    }
  }
  private func start() {
    let callback: CGEventTapCallBack = { _, type, event, info in
      Unmanaged<ScrollGuard>.fromOpaque(info!).takeUnretainedValue().handle(type, event)
    }
    guard
      let tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
        eventsOfInterest: CGEventMask(1) << CGEventType.scrollWheel.rawValue,
        callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque())
    else { return }  // no Accessibility yet; tried again on the next update
    self.tap = tap
    let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
    let thread = Thread {
      CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
      CFRunLoopRun()
    }
    thread.name = "TrackFlow scroll guard"
    thread.qualityOfService = .userInteractive
    thread.start()
  }
  private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(event)
    if type == .tapDisabledByTimeout, let tap {
      CGEvent.tapEnable(tap: tap, enable: true)
      return pass
    }
    guard type == .scrollWheel else { return pass }
    let phase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
    let momentum = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
    if padScrollBlocked() != 0 {
      defer {
        swallowing = true
        mid = false
      }
      // The app already saw this scroll begin: end it instead of cutting it off.
      if mid && !swallowing {
        event.setIntegerValueField(.scrollWheelEventScrollPhase, value: 4)  // ended
        for field: CGEventField in [
          .scrollWheelEventDeltaAxis1, .scrollWheelEventDeltaAxis2,
          .scrollWheelEventPointDeltaAxis1, .scrollWheelEventPointDeltaAxis2,
        ] {
          event.setIntegerValueField(field, value: 0)
        }
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: 0)
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: 0)
        return pass
      }
      return nil
    }
    if swallowing {
      // The rest of the swallowed swipe, its ending and its momentum stay
      // hidden until a new scroll begins or a mouse wheel turns.
      guard phase == 1 || (phase == 0 && momentum == 0) else { return nil }
      swallowing = false
    }
    mid = momentum == 0 && (phase == 1 || phase == 2)  // began or changed
    return pass
  }
}

final class Model {
  static let shared = Model()
  let store = UserDefaults.standard
  var editorPID: pid_t?
  /// Called after a change made in this process has been saved.
  var onEdit: (() -> Void)?
  var changed: (() -> Void)? { didSet { updateInterest() } }
  private var quiet = false
  private func persist(_ write: () -> Void) {
    guard !quiet else { return }
    write()
    onEdit?()
  }
  /// Set by the menu bar process only. When nothing needs trackpad frames
  /// (gestures off and no preview), it stops the devices so touches no longer
  /// wake the process at all.
  var managePads = false
  private(set) var listening = false
  private var padsNeeded: Bool { (live && interestMask(rules) != 0) || changed != nil }
  func updateInterest() {
    starts.removeAll(keepingCapacity: true)
    count = 0
    configurePad(live ? interestMask(rules) : 0, changed == nil ? 0 : 1, sensitivity)
    updateScrollGuard()
    guard managePads, padsNeeded != listening else { return }
    if padsNeeded {
      devices = Int(listenPads())
    } else {
      stopPads()
    }
    listening = padsNeeded
  }
  /// Only the menu bar process filters scrolling, and only while a rule uses
  /// three or more fingers.
  private func updateScrollGuard() {
    guard managePads else { return }
    ScrollGuard.shared.set(live && hasAX && interestMask(rules) >> 3 != 0)
  }
  var rules = initialRules() {
    didSet {
      persist { store.set(rules, forKey: "rules3") }
      updateInterest()
    }
  }
  var shortcuts = initialShortcuts() {
    didSet { persist { store.set(try? JSONEncoder().encode(shortcuts), forKey: "shortcuts3") } }
  }
  var live = UserDefaults.standard.bool(forKey: "live") {
    didSet {
      persist { store.set(live, forKey: "live") }
      updateInterest()
    }
  }
  var sensitivity = UserDefaults.standard.object(forKey: "distance") as? Double ?? 0.105 {
    didSet {
      persist { store.set(sensitivity, forKey: "distance") }
      updateInterest()
    }
  }
  var protectedApps = UserDefaults.standard.stringArray(forKey: "protectedApps")
    ?? defaultProtectedApps
  {
    didSet { persist { store.set(protectedApps, forKey: "protectedApps") } }
  }
  var confirmQuit = UserDefaults.standard.object(forKey: "confirmQuit") as? Bool ?? true {
    didSet { persist { store.set(confirmQuit, forKey: "confirmQuit") } }
  }
  var feedback = UserDefaults.standard.bool(forKey: "feedback") {
    didSet { persist { store.set(feedback, forKey: "feedback") } }
  }
  var config: Config {
    var c = Config(rules: rules)
    c.shortcuts = shortcuts
    c.live = live
    c.distance = sensitivity
    c.language = Language.codes[Language.current]
    c.protectedApps = protectedApps
    c.confirmQuit = confirmQuit
    c.feedback = feedback
    return c
  }
  /// Runs `block` without saving or notifying the other process.
  func quietly(_ block: () -> Void) {
    let old = quiet
    quiet = true
    block()
    quiet = old
  }
  /// Applies settings received from the other process (save: false) or from an
  /// imported file (save: true).
  func apply(_ c: Config, save: Bool) {
    quietly {
      rules = c.rules
      shortcuts = c.shortcuts
      live = c.live
      sensitivity = c.distance
      protectedApps = c.protectedApps
      confirmQuit = c.confirmQuit
      feedback = c.feedback
    }
    if let index = Language.codes.firstIndex(of: c.language), index != Language.current {
      Language.current = index
      last = L("Thử vuốt ba ngón")
      detail = L("Thả tay để xem kết quả")
    }
    guard save else { return }
    store.set(rules, forKey: "rules3")
    store.set(try? JSONEncoder().encode(shortcuts), forKey: "shortcuts3")
    store.set(live, forKey: "live")
    store.set(sensitivity, forKey: "distance")
    store.set(protectedApps, forKey: "protectedApps")
    store.set(confirmQuit, forKey: "confirmQuit")
    store.set(feedback, forKey: "feedback")
    store.set(Language.codes[Language.current], forKey: "interfaceLanguage")
    onEdit?()
  }
  var trusted = AXIsProcessTrusted()
  var devices = 0
  var count = 0
  var last = L("Thử vuốt ba ngón")
  var detail = L("Thả tay để xem kết quả")
  var conflict = false
  var login = false
  /// Filled by the settings window only; the menu bar process never needs it.
  var systemConflicts = Set<String>()
  private var starts = [Int: (pid: pid_t, clicks: UInt32)]()
  var hasAX = false
  var hasKeys = false
  func refresh() {
    hasAX = AXIsProcessTrusted()
    hasKeys = CGPreflightPostEventAccess()
    trusted = hasAX && hasKeys
    updateScrollGuard()
    let state = "pads=\(devices) ax=\(hasAX) keys=\(hasKeys)"
    if !CommandLine.arguments.contains("--editor"), store.string(forKey: "health") != state {
      store.set(state, forKey: "health")
    }
    if store.object(forKey: "canPost") as? Bool != trusted { store.set(trusted, forKey: "canPost") }
    conflict = NSWorkspace.shared.runningApplications.contains {
      multitouchApps.contains($0.bundleIdentifier ?? "")
    }
  }
  func scan() {
    updateInterest()
    devices = Int(listenPads())
    listening = true
    if managePads && !padsNeeded {
      stopPads()  // the count above stays valid for the menu and settings
      listening = false
    }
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
        // Touching the trackpad again cancels a pending quit.
        if HUD.shared.cancel() { changed?() }
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
        starts[id] = (NSEvent.pressedMouseButtons == 0 ? pid : -1, clicks())
      }
      return
    }
    guard let start = starts.removeValue(forKey: id), start.pid > 0,
      let (f, m) = result, NSEvent.pressedMouseButtons == 0, start.clicks == clicks()
    else { return }
    let front = NSWorkspace.shared.frontmostApplication
    let bundle = front?.bundleIdentifier ?? ""
    let k = route(rules, f, m, bundle)
    let a = actionByID[rules[k] ?? "none"] ?? actions[0]
    if changed == nil && a.kind == .none { return }
    defer { changed?() }
    let scope = parseRule(k)?.scope ?? ""
    last = fingerName(f) + " · " + L(m.label)
    detail = (scope.isEmpty ? "" : scopeName(scope) + " · ") + L(a.name)
    guard a.kind != .none else { return }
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
    let name = front.localizedName ?? L("Ứng dụng")
    if a.kind == .quit {
      quit(front)
    } else if !send(a, shortcuts[k], tabTarget: a.targeted ? front.processIdentifier : nil) {
      detail = L("Không thực hiện được") + " · " + detail
    } else {
      let symbol = a.kind == .custom ? shortcuts[k]?.label ?? "" : a.symbol
      if !symbol.isEmpty { detail = String(format: L("Đã gửi %@ tới %@"), symbol, name) }
      if feedback { HUD.shared.show(L(a.name) + (symbol.isEmpty ? "" : "  " + symbol)) }
    }
  }
  /// Quits only the frontmost app, and only while the pointer is over it.
  private func quit(_ front: NSRunningApplication) {
    guard let target = appUnderPointer() else {
      detail = L("Không có ứng dụng dưới con trỏ")
      return
    }
    guard target.processIdentifier == front.processIdentifier else {
      detail = L("Đặt con trỏ trên cửa sổ đang dùng để thoát")
      return
    }
    let name = target.localizedName ?? L("Ứng dụng")
    if protectedApps.contains(target.bundleIdentifier ?? "") {
      detail = String(format: L("%@ được bảo vệ, không thoát"), name)
      return
    }
    let finish = { [weak self] in
      guard let self, !target.isTerminated else { return }
      self.detail =
        target.terminate()
        ? String(format: L("Đã thoát %@"), name) : L("Không thực hiện được")
      self.changed?()
    }
    guard confirmQuit else { return finish() }
    detail = String(format: L("Sắp thoát %@…"), name)
    HUD.shared.show(detail, delay: 1.5, cancel: L("Huỷ"), then: finish)
    HUD.shared.onCancelled { [weak self] in
      self?.detail = L("Đã huỷ thoát ứng dụng")
      self?.changed?()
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
