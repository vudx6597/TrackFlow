import AppKit
import ServiceManagement

@main final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  static func main() {
    let app = NSApplication.shared
    let delegate = Delegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
  let m = Model.shared
  var item: NSStatusItem!
  var panel: Settings?
  var editor: Process?
  var channel: Channel?
  let child = CommandLine.arguments.contains("--editor")
  func applicationDidFinishLaunching(_ notification: Notification) {
    signal(SIGPIPE, SIG_IGN)
    if child {
      channel = Channel(.standardInput, .standardOutput) { [weak self] line in self?.display(line) }
      panel = Settings { NSApp.terminate(nil) }
      panel?.rescan = { [weak self] in self?.channel?.send("scan") }
      m.onEdit = { [weak self] in
        UserDefaults.standard.synchronize()
        self?.channel?.send("reload")
      }
      show()
      return
    }
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let image = NSImage(systemSymbolName: "hand.draw", accessibilityDescription: "TrackFlow")
    image?.isTemplate = true
    item.button?.image = image
    item.button?.toolTip = "TrackFlow"
    let menu = NSMenu()
    menu.delegate = self
    item.menu = menu
    m.scan()
    let center = NSWorkspace.shared.notificationCenter
    center.addObserver(
      self, selector: #selector(scan), name: NSWorkspace.didWakeNotification, object: nil)
    for name in [
      NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
    ] {
      center.addObserver(self, selector: #selector(appChanged(_:)), name: name, object: nil)
    }
    if !m.trusted || m.devices < 1 || !m.store.bool(forKey: "welcomeSeen")
      || CommandLine.arguments.contains("--settings")
    {
      show()
      m.store.set(true, forKey: "welcomeSeen")
    }
    if CommandLine.arguments.contains("--request-access") && !m.trusted { m.access() }
  }
  @objc func appChanged(_ note: Notification) {
    guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
      ["com.brassmonkery.Multitouch", "local.multitouchlite"].contains(app.bundleIdentifier ?? "")
    else { return }
    m.refresh()
    m.changed?()
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    show()
    return false
  }
  func applicationDidBecomeActive(_ notification: Notification) {
    m.refresh()
    m.changed?()
  }
  func applicationWillTerminate(_ notification: Notification) {
    if !child {
      channel?.send("quit")
      stopPads()
    }
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    m.refresh()
    menu.removeAllItems()
    func add(_ title: String, _ action: Selector, _ shortcut: String = "") -> NSMenuItem {
      let row = menu.addItem(withTitle: title, action: action, keyEquivalent: shortcut)
      row.target = self
      return row
    }
    _ = add(L("Cài đặt TrackFlow…"), #selector(show), ",")
    add(L("Thực thi cử chỉ"), #selector(toggle)).state = m.live ? .on : .off
    _ = add(L("Kết nối lại"), #selector(scan))
    menu.addItem(.separator())
    _ = add(L("Thoát TrackFlow"), #selector(quit), "q")
  }
  @objc func scan() { m.scan() }
  @objc func quit() { NSApp.terminate(nil) }
  @objc func toggle() {
    if !m.live && (!m.trusted || m.conflict || m.devices < 1) {
      show()
      return
    }
    m.live.toggle()
    m.changed?()
  }
  func display(_ text: String) {
    if text == "eof" || text == "quit" {
      NSApp.terminate(nil)
      return
    }
    if text == "show" {
      show()
      return
    }
    guard let state = try? JSONDecoder().decode(PreviewState.self, from: Data(text.utf8)) else {
      return
    }
    m.count = state.count
    m.devices = state.devices
    m.last = state.last
    m.detail = state.detail
    if m.live != state.live {
      let old = m.onEdit
      m.onEdit = nil
      m.live = state.live
      m.onEdit = old
    }
    m.changed?()
  }
  func publish() {
    let state = PreviewState(
      count: m.count, devices: m.devices, last: m.last, detail: m.detail, live: m.live)
    if let bytes = try? JSONEncoder().encode(state) {
      channel?.send(String(decoding: bytes, as: UTF8.self))
    }
  }
  func command(_ cmd: String) {
    switch cmd {
    case "reload":
      m.store.synchronize()
      if Language.current != Language.preferred() {
        Language.current = Language.preferred()
        m.last = L("Thử vuốt ba ngón")
        m.detail = L("Thả tay để xem kết quả")
      }
      m.rules = initialRules()
      m.live = m.store.bool(forKey: "live")
      m.sensitivity = m.store.object(forKey: "distance") as? Double ?? 0.105
      m.shortcuts =
        (try? JSONDecoder().decode(
          [String: Shortcut].self, from: m.store.data(forKey: "keys") ?? Data())) ?? [:]
      publish()
    case "scan": m.scan()
    case "eof":
      m.changed = nil
      m.editorPID = nil
      channel = nil
      editor = nil
      m.refresh()
    default: break
    }
  }
  @objc func show() {
    if child {
      NSApp.activate(ignoringOtherApps: true)
      panel?.window.makeKeyAndOrderFront(nil)
      return
    }
    if editor?.isRunning == true {
      channel?.send("show")
      return
    }
    guard let url = Bundle.main.executableURL else { return }
    let process = Process()
    let incoming = Pipe()
    let outgoing = Pipe()
    process.executableURL = url
    process.arguments = ["--editor"]
    process.standardOutput = incoming
    process.standardInput = outgoing
    do { try process.run() } catch {
      NSApp.presentError(error)
      return
    }
    editor = process
    m.editorPID = process.processIdentifier
    channel = Channel(incoming.fileHandleForReading, outgoing.fileHandleForWriting) {
      [weak self, weak process] text in
      guard let process, self?.editor === process else { return }
      self?.command(text)
    }
    m.changed = { [weak self] in self?.publish() }
    publish()
  }
}
