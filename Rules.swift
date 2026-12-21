import CoreGraphics
import Foundation

// MARK: Actions

struct Action {
  enum Kind: Equatable {
    case none, key(UInt16, CGEventFlags), closeWindow, middleClick, rightClick, custom, quit
  }
  // `id` is stored on disk and must never change. `name` is the translation key.
  let id: String, name: String, kind: Kind, symbol: String
  // Keyboard actions posted to the frontmost app's PID instead of the HID tap.
  let targeted: Bool
  init(_ id: String, _ name: String, _ kind: Kind, _ symbol: String = "", targeted: Bool = false) {
    self.id = id
    self.name = name
    self.kind = kind
    self.symbol = symbol
    self.targeted = targeted
  }
}

private let cmd = CGEventFlags.maskCommand, ctrl = CGEventFlags.maskControl
private let shift = CGEventFlags.maskShift

// Menu order. Before 1.2 rules stored the index into this list, so the first
// 28 entries keep their legacy positions; append new actions at the end.
let actions: [Action] = [
  Action("none", "Không gán", .none),
  Action("tab.previous", "Tab trước", .key(48, [ctrl, shift]), "⌃⇧Tab", targeted: true),
  Action("tab.next", "Tab tiếp theo", .key(48, ctrl), "⌃Tab", targeted: true),
  Action("window.close", "Đóng cửa sổ", .closeWindow),
  Action("tab.close", "Đóng tab / tài liệu", .key(13, cmd), "⌘W", targeted: true),
  Action("tab.new", "Mở tab", .key(17, cmd), "⌘T", targeted: true),
  Action("tab.reopen", "Khôi phục tab", .key(17, [cmd, shift]), "⇧⌘T", targeted: true),
  Action("nav.back", "Quay lại", .key(33, cmd), "⌘[", targeted: true),
  Action("nav.forward", "Tiến tới", .key(30, cmd), "⌘]", targeted: true),
  Action("page.reload", "Tải lại", .key(15, cmd), "⌘R", targeted: true),
  Action("window.minimize", "Thu nhỏ cửa sổ", .key(46, cmd), "⌘M", targeted: true),
  Action("app.hide", "Ẩn ứng dụng", .key(4, cmd), "⌘H", targeted: true),
  Action("window.fullscreen", "Toàn màn hình", .key(3, [cmd, ctrl]), "⌃⌘F", targeted: true),
  Action("system.missionControl", "Mission Control", .key(126, ctrl), "⌃↑"),
  Action("system.appWindows", "Cửa sổ ứng dụng", .key(125, ctrl), "⌃↓"),
  Action("system.spaceLeft", "Desktop bên trái", .key(123, ctrl), "⌃←"),
  Action("system.spaceRight", "Desktop bên phải", .key(124, ctrl), "⌃→"),
  Action("system.spotlight", "Spotlight", .key(49, cmd), "⌘Space"),
  Action("edit.copy", "Sao chép", .key(8, cmd), "⌘C", targeted: true),
  Action("edit.paste", "Dán", .key(9, cmd), "⌘V", targeted: true),
  Action("edit.undo", "Hoàn tác", .key(6, cmd), "⌘Z", targeted: true),
  Action("view.zoomIn", "Phóng to", .key(24, cmd), "⌘=", targeted: true),
  Action("view.zoomOut", "Thu nhỏ", .key(27, cmd), "⌘-", targeted: true),
  Action("mouse.middle", "Bấm giữa", .middleClick),
  Action("mouse.right", "Bấm phải", .rightClick),
  Action("custom", "Phím tắt riêng", .custom),
  Action("browser.address", "Thanh địa chỉ · ⌘L", .key(37, cmd), "⌘L", targeted: true),
  Action("app.quit", "Thoát app dưới con trỏ", .quit),
]
let actionByID = Dictionary(uniqueKeysWithValues: actions.map { ($0.id, $0) })

struct Shortcut: Codable, Equatable {
  let code: UInt16, flags: UInt64, label: String
}

// MARK: Rule keys
// "3-left" applies to all apps, "web:3-left" to browsers and
// "com.example.App:3-left" to one app. Bundle IDs never contain ':'.

let browserScope = "web"
func key(_ fingers: Int, _ motion: Motion) -> String { "\(fingers)-\(motion.rawValue)" }
func ruleID(_ fingers: Int, _ motion: Motion, _ scope: String = "") -> String {
  (scope.isEmpty ? "" : scope + ":") + key(fingers, motion)
}
func parseRule(_ id: String) -> (scope: String, fingers: Int, motion: Motion)? {
  let parts = id.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
    .map(String.init)
  let scope = parts.count == 2 ? parts[0] : ""
  guard parts.count == 2 ? !scope.isEmpty : parts.count == 1 else { return nil }
  let base = parts.last!
  guard let dash = base.firstIndex(of: "-"), let f = Int(base[..<dash]), (1...5).contains(f),
    let m = Motion(rawValue: String(base[base.index(after: dash)...]))
  else { return nil }
  return (scope, f, m)
}

let browserBundles: Set<String> = [
  "com.apple.Safari", "com.apple.SafariTechnologyPreview",
  "com.google.Chrome", "com.google.Chrome.beta", "com.google.Chrome.dev",
  "com.google.Chrome.canary", "org.chromium.Chromium",
  "company.thebrowser.Browser", "company.thebrowser.dia",
  "com.brave.Browser", "com.brave.Browser.beta", "com.brave.Browser.nightly",
  "com.microsoft.edgemac", "com.microsoft.edgemac.Beta", "com.microsoft.edgemac.Dev",
  "com.microsoft.edgemac.Canary",
  "org.mozilla.firefox", "org.mozilla.firefoxdeveloperedition", "org.mozilla.nightly",
  "com.vivaldi.Vivaldi", "com.operasoftware.Opera", "com.kagi.kagimacOS",
  "app.zen-browser.zen",
]
let multitouchApps: Set<String> = ["com.brassmonkery.Multitouch", "local.multitouchlite"]
let defaultProtectedApps = [
  "com.apple.Terminal", "com.googlecode.iterm2", "dev.warp.Warp-Stable", "com.mitchellh.ghostty",
  "com.apple.dt.Xcode", "com.microsoft.VSCode",
]

// The quit action is limited to one deliberate gesture in browsers by default.
let defaults: [String: String] = [
  "4-tap": "window.fullscreen",
  "web:1-corner": "tab.new", "web:3-tap": "browser.address", "web:3-down": "tab.close",
  "web:3-left": "tab.next", "web:3-right": "tab.previous", "web:4-tail": "app.quit",
]

/// The rule that applies: the app's own rule, then the browser rule, then all apps.
func route(_ rules: [String: String], _ f: Int, _ m: Motion, _ bundle: String) -> String {
  let base = key(f, m)
  if !bundle.isEmpty, rules[bundle + ":" + base] != nil { return bundle + ":" + base }
  if browserBundles.contains(bundle), rules[browserScope + ":" + base] != nil {
    return browserScope + ":" + base
  }
  return base
}

func interestMask(_ rules: [String: String]) -> Int32 {
  var bits: Int32 = 0
  for (id, action) in rules where action != "none" {
    if let rule = parseRule(id) { bits |= 1 << rule.fingers }
  }
  return bits
}

/// Drops unknown keys and actions. "none" is kept only where it blocks a general rule.
func sanitize(_ rules: [String: String]) -> [String: String] {
  rules.filter { id, action in
    guard let rule = parseRule(id), actionByID[action] != nil else { return false }
    if rule.fingers == 1 && rule.motion != .corner { return false }
    if rule.motion == .corner && rule.fingers != 1 { return false }
    if rule.motion == .tail && rule.fingers != 4 { return false }
    return action != "none" || !rule.scope.isEmpty
  }
}

// MARK: Migration from 1.0 / 1.1 (index values, Vietnamese motion names)

let legacyDefaults: [String: Int] = [
  "3-Chạm nhanh": 26, "3-Vuốt xuống": 27, "4-Chạm nhanh": 12, "web-1-Chạm góc trên phải": 5,
  "web-3-Vuốt xuống": 4, "web-3-Vuốt trái": 2, "web-3-Vuốt phải": 1, "web-4-4 → 1 vuốt xuống": 27,
]
func convertLegacyKey(_ old: String) -> String? {
  var rest = Substring(old)
  var scope = ""
  if rest.hasPrefix("web-") {
    scope = browserScope
    rest = rest.dropFirst(4)
  }
  guard let dash = rest.firstIndex(of: "-"), let f = Int(rest[..<dash]), (1...5).contains(f),
    let m = Motion.legacy(String(rest[rest.index(after: dash)...]))
  else { return nil }
  return ruleID(f, m, scope)
}

func initialRules(_ prefs: UserDefaults = .standard) -> [String: String] {
  if let saved = prefs.dictionary(forKey: "rules3") as? [String: String] { return sanitize(saved) }
  let stored = prefs.dictionary(forKey: "rules") as? [String: Int]
  var rules: [String: String]
  if stored == nil && !prefs.bool(forKey: "profile2") {
    rules = defaults
  } else {
    var legacy = stored ?? legacyDefaults
    if !prefs.bool(forKey: "profile2") {
      for (k, v) in ["3-Vuốt trái": 1, "3-Vuốt phải": 2, "3-Vuốt xuống": 3] where legacy[k] == v {
        legacy[k] = nil
      }
      legacy.merge(legacyDefaults) { old, _ in old }
    }
    rules = [:]
    for (old, index) in legacy {
      guard let id = convertLegacyKey(old), actions.indices.contains(index) else { continue }
      rules[id] = actions[index].id
    }
    // Safety: the old all-apps defaults quit apps and sent ⌘L everywhere.
    if rules["3-down"] == "app.quit" { rules["3-down"] = nil }
    if rules["3-tap"] == "browser.address" {
      rules["3-tap"] = nil
      if rules["web:3-tap"] == nil { rules["web:3-tap"] = "browser.address" }
    }
    rules = sanitize(rules)
    if let data = prefs.data(forKey: "keys"),
      let old = try? JSONDecoder().decode([String: Shortcut].self, from: data)
    {
      var shortcuts = [String: Shortcut]()
      for (k, v) in old { if let id = convertLegacyKey(k) { shortcuts[id] = v } }
      prefs.set(try? JSONEncoder().encode(shortcuts), forKey: "shortcuts3")
    }
  }
  prefs.set(rules, forKey: "rules3")
  return rules
}

func initialShortcuts(_ prefs: UserDefaults = .standard) -> [String: Shortcut] {
  (try? JSONDecoder().decode(
    [String: Shortcut].self, from: prefs.data(forKey: "shortcuts3") ?? Data())) ?? [:]
}

// MARK: macOS gestures that also react to a TrackFlow gesture

/// Base keys ("3-left") that a system trackpad gesture also uses.
func systemGestureConflicts(_ value: (String, String) -> Int = systemTrackpadValue) -> Set<String>
{
  var result = Set<String>()
  func add(_ f: Int, _ motions: [Motion]) { for m in motions { result.insert(key(f, m)) } }
  let swipes: [Motion] = [.left, .right, .up, .down]
  if value("threeFingerHorizSwipeGesture", "TrackpadThreeFingerHorizSwipeGesture") != 0 {
    add(3, [.left, .right])
  }
  if value("threeFingerVertSwipeGesture", "TrackpadThreeFingerVertSwipeGesture") != 0 {
    add(3, [.up, .down])
  }
  if value("threeFingerDragGesture", "TrackpadThreeFingerDrag") != 0 { add(3, swipes) }
  if value("threeFingerTapGesture", "TrackpadThreeFingerTapGesture") != 0 { add(3, [.tap]) }
  if value("fourFingerHorizSwipeGesture", "TrackpadFourFingerHorizSwipeGesture") != 0 {
    add(4, [.left, .right])
  }
  if value("fourFingerVertSwipeGesture", "TrackpadFourFingerVertSwipeGesture") != 0 {
    add(4, [.up, .down])
  }
  if value("fourFingerPinchSwipeGesture", "TrackpadFourFingerPinchGesture") != 0 {
    add(4, [.pinch, .spread])
  }
  if value("fiveFingerPinchSwipeGesture", "TrackpadFiveFingerPinchGesture") != 0 {
    add(5, [.pinch, .spread])
  }
  return result
}
private let trackpadDomains = [
  "com.apple.AppleMultitouchTrackpad", "com.apple.driver.AppleBluetoothMultitouch.trackpad",
]
func systemTrackpadValue(_ global: String, _ driver: String) -> Int {
  let host = CFPreferencesCopyValue(
    "com.apple.trackpad.\(global)" as CFString, kCFPreferencesAnyApplication,
    kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
  var best = (host as? Int) ?? ((host as? Bool) == true ? 1 : 0)
  for domain in trackpadDomains {
    let v = CFPreferencesCopyAppValue(driver as CFString, domain as CFString)
    best = max(best, (v as? Int) ?? ((v as? Bool) == true ? 1 : 0))
  }
  return best
}

// MARK: Handing three fingers to TrackFlow

struct TrackpadChange: Equatable {
  let global: String, driver: String, value: Int
}
/// macOS three-finger gestures and the four-finger setting each can move to.
private let threeFingerGestures: [(String, String, [Motion], (String, String)?)] = [
  ("threeFingerHorizSwipeGesture", "TrackpadThreeFingerHorizSwipeGesture", [.left, .right],
   ("fourFingerHorizSwipeGesture", "TrackpadFourFingerHorizSwipeGesture")),
  ("threeFingerVertSwipeGesture", "TrackpadThreeFingerVertSwipeGesture", [.up, .down],
   ("fourFingerVertSwipeGesture", "TrackpadFourFingerVertSwipeGesture")),
  ("threeFingerTapGesture", "TrackpadThreeFingerTapGesture", [.tap], nil),
]
/// The trackpad settings that leave three fingers to TrackFlow. Each macOS
/// three-finger gesture that overlaps an active rule is turned off; a swipe
/// moves to four fingers unless TrackFlow already uses those four-finger
/// motions. Three-finger drag (an Accessibility setting) is left alone.
func threeFingerHandover(
  _ rules: [String: String], _ value: (String, String) -> Int = systemTrackpadValue
) -> [TrackpadChange] {
  let used = Set(
    rules.compactMap { id, action in
      action == "none" ? nil : parseRule(id).map { key($0.fingers, $0.motion) }
    })
  var changes = [TrackpadChange]()
  for (global, driver, motions, four) in threeFingerGestures where value(global, driver) != 0 {
    guard motions.contains(where: { used.contains(key(3, $0)) }) else { continue }
    changes.append(TrackpadChange(global: global, driver: driver, value: 0))
    if let (g4, d4) = four, value(g4, d4) == 0,
      !motions.contains(where: { used.contains(key(4, $0)) })
    {
      changes.append(TrackpadChange(global: g4, driver: d4, value: 2))
    }
  }
  return changes
}
/// Writes the changes where System Settings keeps them, then asks macOS to
/// reload them and restarts the Dock, which handles the swipe gestures.
func applyTrackpad(_ changes: [TrackpadChange]) {
  for c in changes {
    let number = c.value as CFNumber
    CFPreferencesSetValue(
      "com.apple.trackpad.\(c.global)" as CFString, number, kCFPreferencesAnyApplication,
      kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
    for domain in trackpadDomains {
      CFPreferencesSetAppValue(c.driver as CFString, number, domain as CFString)
    }
  }
  CFPreferencesSynchronize(
    kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
  for domain in trackpadDomains { CFPreferencesAppSynchronize(domain as CFString) }
  DispatchQueue.global(qos: .userInitiated).async {
    func run(_ path: String, _ args: [String]) {
      guard FileManager.default.isExecutableFile(atPath: path) else { return }
      let p = Process()
      p.executableURL = URL(fileURLWithPath: path)
      p.arguments = args
      try? p.run()
      p.waitUntilExit()
    }
    run(
      "/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings",
      ["-u"])
    run("/usr/bin/killall", ["Dock"])
  }
}

// MARK: Settings shared between processes and in export files

struct Config: Codable, Equatable {
  var format = "TrackFlow"
  var version = 3
  var rules: [String: String]
  var shortcuts: [String: Shortcut] = [:]
  var live = false
  var distance = 0.105
  var language = ""
  var protectedApps = defaultProtectedApps
  var confirmQuit = true
  var feedback = false
  init(rules: [String: String]) { self.rules = rules }
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    guard (try? c.decode(String.self, forKey: .format)) == "TrackFlow" else {
      throw DecodingError.dataCorruptedError(
        forKey: .format, in: c, debugDescription: "Not a TrackFlow file")
    }
    rules = sanitize(try c.decode([String: String].self, forKey: .rules))
    let keys = (try? c.decode([String: Shortcut].self, forKey: .shortcuts)) ?? [:]
    shortcuts = keys.filter { parseRule($0.key) != nil }
    live = (try? c.decode(Bool.self, forKey: .live)) ?? false
    let d = (try? c.decode(Double.self, forKey: .distance)) ?? 0.105
    distance = min(0.22, max(0.045, d))
    language = (try? c.decode(String.self, forKey: .language)) ?? ""
    protectedApps = (try? c.decode([String].self, forKey: .protectedApps)) ?? defaultProtectedApps
    confirmQuit = (try? c.decode(Bool.self, forKey: .confirmQuit)) ?? true
    feedback = (try? c.decode(Bool.self, forKey: .feedback)) ?? false
  }
}
