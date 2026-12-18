import AppKit
import IOKit
import ServiceManagement

/// Rescans when a multitouch device appears or disappears, such as a Magic
/// Trackpad connecting over Bluetooth. Events are coalesced for one second.
final class PadWatcher {
  private let port = IONotificationPortCreate(kIOMainPortDefault)
  private var iterators = [io_iterator_t]()
  private var pending: DispatchWorkItem?
  private let onChange: () -> Void
  init(_ onChange: @escaping () -> Void) {
    self.onChange = onChange
    guard let port else { return }
    IONotificationPortSetDispatchQueue(port, .main)
    let me = Unmanaged.passUnretained(self).toOpaque()
    let callback: IOServiceMatchingCallback = { refcon, iterator in
      PadWatcher.drain(iterator)
      guard let refcon else { return }
      Unmanaged<PadWatcher>.fromOpaque(refcon).takeUnretainedValue().schedule()
    }
    for type in [kIOFirstMatchNotification, kIOTerminatedNotification] {
      var iterator: io_iterator_t = 0
      if IOServiceAddMatchingNotification(
        port, type, IOServiceMatching("AppleMultitouchDevice"), callback, me, &iterator)
        == KERN_SUCCESS
      {
        PadWatcher.drain(iterator)  // arms the notification
        iterators.append(iterator)
      }
    }
  }
  deinit {
    iterators.forEach { IOObjectRelease($0) }
    if let port { IONotificationPortDestroy(port) }
  }
  private static func drain(_ iterator: io_iterator_t) {
    while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
  }
  private func schedule() {
    pending?.cancel()
    let work = DispatchWorkItem { [weak self] in self?.onChange() }
    pending = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
  }
}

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
  var watcher: PadWatcher?
  var relaunching = false
  let child = CommandLine.arguments.contains("--editor")
  func applicationDidFinishLaunching(_ notification: Notification) {
    signal(SIGPIPE, SIG_IGN)
    if child {
      channel = Channel(.standardInput, .standardOutput) { [weak self] line in self?.display(line) }
      panel = Settings { NSApp.terminate(nil) }
      panel?.rescan = { [weak self] in self?.channel?.send("scan") }
      // Changes are saved here, then sent whole so the main process never
      // reads them back from UserDefaults or writes them a second time.
      m.onEdit = { [weak self] in
        guard let self, let data = try? JSONEncoder().encode(self.m.config) else { return }
        self.channel?.send("config:" + String(decoding: data, as: UTF8.self))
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
    m.managePads = true
    m.scan()
    watcher = PadWatcher { [weak self] in self?.scan() }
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
    // macOS posts this whenever the Accessibility list changes.
    DistributedNotificationCenter.default().addObserver(
      self, selector: #selector(accessibilityChanged),
      name: NSNotification.Name("com.apple.accessibility.api"), object: nil)
  }
  @objc func accessibilityChanged() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
      self?.checkPermission()
      self?.m.changed?()
    }
  }
  /// AXIsProcessTrusted is checked live, but macOS caches the keystroke
  /// permission for the life of the process. After access is granted to a
  /// running TrackFlow, relaunch once so gestures work without a manual restart.
  func checkPermission() {
    m.refresh()
    guard !child, !relaunching, m.hasAX, !m.hasKeys else { return }
    let last = m.store.double(forKey: "relaunchedAt")
    guard Date().timeIntervalSince1970 - last > 60 else { return }
    m.store.set(Date().timeIntervalSince1970, forKey: "relaunchedAt")
    relaunching = true
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/bin/sh")
    p.arguments = ["-c", "sleep 1; /usr/bin/open -n \"$0\" --args --settings", Bundle.main.bundlePath]
    do { try p.run() } catch {
      relaunching = false
      return
    }
    NSApp.terminate(nil)
  }
  @objc func appChanged(_ note: Notification) {
    guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
      multitouchApps.contains(app.bundleIdentifier ?? "")
    else { return }
    m.refresh()
    m.changed?()
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    show()
    return false
  }
  func applicationDidBecomeActive(_ notification: Notification) {
    checkPermission()
    m.changed?()
  }
  func applicationWillTerminate(_ notification: Notification) {
    if !child {
      channel?.send("quit")
      stopPads()
    }
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    checkPermission()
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
    if m.live != state.live { m.quietly { m.live = state.live } }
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
    if cmd.hasPrefix("config:") {
      if let config = try? JSONDecoder().decode(Config.self, from: Data(cmd.dropFirst(7).utf8)) {
        m.apply(config, save: false)
      }
      publish()
      return
    }
    switch cmd {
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
