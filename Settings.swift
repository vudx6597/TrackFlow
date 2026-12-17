import AppKit
import ServiceManagement

private func color(_ day: Int, _ night: Int) -> NSColor {
  let rgb =
    NSAppearance.currentDrawing().bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? night : day
  return NSColor(
    srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
    blue: CGFloat(rgb & 255) / 255, alpha: 1)
}
private var accent: NSColor { color(0x5841c9, 0xb4a7ff) }
private func box(_ rect: NSRect, _ radius: CGFloat, _ fill: NSColor, _ border: NSColor? = nil) {
  let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
  fill.setFill()
  path.fill()
  if let border {
    border.setStroke()
    path.lineWidth = 1
    path.stroke()
  }
}
private class Flipped: NSView { override var isFlipped: Bool { true } }
private final class Canvas: Flipped {
  var active = 0
  var table = true
  override func draw(_ dirtyRect: NSRect) {
    color(0xf6f7fb, 0x18191f).setFill()
    bounds.fill()
    box(
      NSRect(x: 16, y: 140, width: 608, height: 330), 14, color(0xffffff, 0x23242b),
      color(0xe0e1e9, 0x353640))
    if table {
      color(0xe0e1e9, 0x353640).setFill()
      NSRect(x: 17, y: 172, width: 606, height: 1).fill()
    }
    let rect = NSRect(x: 16, y: 15, width: 166, height: 109)
    if !dirtyRect.intersects(rect) { return }
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: rect, xRadius: 15, yRadius: 15).addClip()
    NSGradient(colors: [
      NSColor(srgbRed: 0.16, green: 0.10, blue: 0.44, alpha: 1),
      NSColor(srgbRed: 0.35, green: 0.24, blue: 0.84, alpha: 1),
      NSColor(srgbRed: 0.50, green: 0.36, blue: 0.96, alpha: 1),
    ])?.draw(in: rect, angle: 28)
    for j in 0...16 {
      let f = CGFloat(j)
      let wave = NSBezierPath()
      wave.move(to: NSPoint(x: 8, y: 35 + 4 * f))
      wave.curve(
        to: NSPoint(x: 195, y: 10 + 5 * f), controlPoint1: NSPoint(x: 62, y: 121 + 2 * f),
        controlPoint2: NSPoint(x: 127, y: 2 + 6 * f))
      NSColor.white.withAlphaComponent(0.14).setStroke()
      wave.lineWidth = 0.7
      wave.stroke()
    }
    let n = min(5, active > 0 ? active : 3)
    for i in 0..<n {
      let x = 99 - ((n - 1) * 23) / 2 + i * 23 - 8
      let y = 43 + Int(abs(Double(i) - Double(n - 1) / 2) * 6)
      box(
        NSRect(x: x, y: y, width: 16, height: 33), 8,
        NSColor.white.withAlphaComponent(active > 0 ? 1 : 0.68),
        NSColor.white.withAlphaComponent(0.8))
    }
    NSGraphicsContext.restoreGraphicsState()
  }
}
private final class RuleList: Flipped {
  var count = 0
  override func draw(_ rect: NSRect) {
    color(0xebecf3, 0x353640).setFill()
    for i in 1..<max(1, count) {
      NSRect(x: 12, y: CGFloat(37 * i), width: bounds.width - 24, height: 1).fill()
    }
  }
}
private final class ActionMenu: NSPopUpButton {
  var configured = false
  override func draw(_ dirtyRect: NSRect) {
    let fill = configured ? color(0xefedff, 0x353050) : color(0xf4f5f8, 0x2d2f39)
    box(bounds.insetBy(dx: 1, dy: 1), 8, isHighlighted ? accent.withAlphaComponent(0.22) : fill)
    let ink = configured ? accent : color(0x616578, 0xb7b9c9)
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineBreakMode = .byTruncatingTail
    let text = NSAttributedString(
      string: titleOfSelectedItem ?? "",
      attributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: ink,
        .paragraphStyle: paragraph,
      ])
    text.draw(
      in: NSRect(
        x: 12, y: (bounds.height - text.size().height) / 2, width: bounds.width - 39, height: 19))
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: bounds.width - 22, y: 14))
    arrow.line(to: NSPoint(x: bounds.width - 18, y: 18))
    arrow.line(to: NSPoint(x: bounds.width - 14, y: 14))
    ink.setStroke()
    arrow.lineWidth = 1.6
    arrow.lineCapStyle = .round
    arrow.stroke()
  }
}
final class Settings: NSObject, NSWindowDelegate {
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 640, height: 520),
    styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
  private let view = Canvas()
  var rescan: (() -> Void)?
  private let close: () -> Void
  private let m = Model.shared
  private var count: NSTextField!, last: NSTextField!, detail: NSTextField!, device: NSTextField!
  private var enable: NSSwitch!, login: NSSwitch!, access: NSButton!
  private var threshold: NSSlider!
  private var language: NSPopUpButton!
  private var fingers: NSPopUpButton!, scope: NSPopUpButton!, motion: NSPopUpButton!,
    action: NSPopUpButton!
  private var hint: NSTextField!
  private var list: NSScrollView?
  private var keys = [String]()
  private var motions = [Motion]()
  enum Page { case main, options, add }
  private var page = Page.main
  init(_ close: @escaping () -> Void) {
    self.close = close
    super.init()
    window.isReleasedWhenClosed = false
    window.title = "TrackFlow"
    window.delegate = self
    window.contentView = view
    window.center()
    m.refresh()
    m.login = SMAppService.mainApp.status == .enabled
    m.changed = { [weak self] in self?.update() }
    layout(.main)
  }
  private func layout(_ next: Page) {
    page = next
    view.table = next == .main
    view.subviews.forEach { $0.removeFromSuperview() }
    list = nil
    view.needsDisplay = true
    count = label("", 20, 91, 158, 22, 12, .semibold)
    count.alignment = .center
    count.textColor = .white
    label("TrackFlow", 200, 17, 161, 29, 22, .bold)
    device = label("", 201, 51, 256, 21, 12, .medium)
    enable = control(L("Thực thi cử chỉ"), 565, 20, #selector(toggle))
    let caption = label(L("Thực thi cử chỉ"), 362, 25, 192, 24, 12, .medium)
    caption.alignment = .right
    last = label("", 201, 79, 412, 21, 14, .semibold)
    detail = label("", 201, 103, 414, 33, 12)
    detail.textColor = .secondaryLabelColor
    access = button(L("Cấp quyền Trợ năng"), 405, 44, 217, #selector(authorize))
    switch next {
    case .main: rulesPage()
    case .options: optionsPage()
    case .add: addPage()
    }
    update()
  }
  private func control(_ text: String, _ x: Int, _ y: Int, _ selector: Selector) -> NSSwitch {
    let toggle = NSSwitch()
    toggle.target = self
    toggle.action = selector
    toggle.setAccessibilityLabel(text)
    add(toggle, x, y, 44, 26)
    return toggle
  }
  private func menu(_ title: String, _ names: [String], _ y: Int) -> NSPopUpButton {
    label(title, 39, y + 7, 232, 23, 13, .medium)
    let popup = ActionMenu(frame: .zero, pullsDown: false)
    popup.addItems(withTitles: names)
    popup.setAccessibilityLabel(title)
    add(popup, 279, y, 321, 32)
    return popup
  }
  private func rulesPage() {
    for (text, x) in [("Cử chỉ", 32), ("Ứng dụng", 245), ("Thao tác", 360)] {
      label(L(text), x, 149, 170, 21, 12, .semibold).textColor = .secondaryLabelColor
    }
    let scroll = NSScrollView()
    scroll.drawsBackground = false
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.scrollerStyle = .overlay
    add(scroll, 18, 173, 604, 296)
    list = scroll
    populate()
    let options = button(L("Cài đặt"), 11, 479, 126, #selector(optionsPageButton))
    options.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
    options.imagePosition = .imageLeading
    label("✓  " + L("Tự động lưu"), 151, 488, 271, 21, 12).textColor = .secondaryLabelColor
    let plus = button("＋ " + L("Thêm cử chỉ"), 450, 479, 180, #selector(addPageButton))
    plus.bezelColor = .systemIndigo
  }
  private func optionsPage() {
    label(L("Cài đặt"), 38, 154, 270, 29, 18, .bold)
    language = menu(L("Ngôn ngữ"), Language.names, 197)
    language.selectItem(at: Language.current)
    language.target = self
    language.action = #selector(changeLanguage)
    label(L("Mở khi đăng nhập"), 39, 253, 330, 23, 13, .medium)
    login = control(L("Mở khi đăng nhập"), 555, 248, #selector(startup))
    login.state = m.login ? .on : .off
    label(L("Quãng vuốt"), 39, 301, 201, 25, 13, .medium)
    label(L("Ngắn"), 280, 301, 58, 22, 12)
    label(L("Dài"), 561, 301, 51, 22, 12)
    threshold = NSSlider(
      value: m.sensitivity, minValue: 0.045, maxValue: 0.22, target: self,
      action: #selector(distance))
    threshold.setAccessibilityLabel(L("Quãng vuốt"))
    threshold.isContinuous = false
    add(threshold, 326, 294, 222, 29)
    label(L("Thả tay để thực hiện. Nhấn giữ từ 0,55 giây."), 39, 344, 554, 45, 12).textColor =
      .secondaryLabelColor
    button(L("Cài đặt Trackpad"), 30, 401, 194, #selector(system))
    button(L("Kết nối lại"), 230, 401, 164, #selector(reconnect))
    button(L("Đặt lại…"), 442, 401, 166, #selector(reset))
    button(L("Xong"), 500, 479, 130, #selector(back)).keyEquivalent = "\r"
  }
  private func addPage() {
    label(L("Chọn cử chỉ để thêm hoặc thay thế."), 39, 155, 546, 30, 16, .semibold)
    fingers = menu(L("Số ngón"), (1...5).map(fingerName), 198)
    fingers.selectItem(at: 2)
    fingers.target = self
    fingers.action = #selector(updateMotions)
    motion = menu(L("Cử chỉ"), [], 241)
    scope = menu(L("Ứng dụng"), [L("Mọi ứng dụng"), "Safari / Chrome"], 284)
    action = menu(L("Thao tác"), actions.map { L($0.0) }, 327)
    action.selectItem(at: 1)
    hint = label("", 39, 379, 556, 34, 12)
    hint.textColor = .secondaryLabelColor
    label(L("Quy tắc riêng được ưu tiên trong Safari và Chrome."), 39, 419, 555, 35, 12).textColor =
      .secondaryLabelColor
    updateMotions()
    button(L("Huỷ"), 11, 479, 114, #selector(back)).keyEquivalent = "\u{1b}"
    button(L("Thêm"), 500, 479, 130, #selector(commitRule)).keyEquivalent = "\r"
  }
  private func available(_ n: Int) -> [Motion] {
    n == 1 ? [.corner] : Motion.allCases.filter { $0 != .corner && ($0 != .tail || n == 4) }
  }
  @objc private func updateMotions() {
    let n = fingers.indexOfSelectedItem + 1
    motions = available(n)
    motion.removeAllItems()
    motion.addItems(withTitles: motions.map { L($0.rawValue) })
    hint.stringValue = L(
      n == 1
        ? "Chạm nhanh ở góc trên bên phải."
        : n == 4
          ? "Đặt 4 ngón, nhấc 3 ngón rồi vuốt ngón còn lại xuống."
          : "Thả tay để thực hiện. Nhấn giữ từ 0,55 giây.")
  }
  @objc private func commitRule() {
    let k =
      (scope.indexOfSelectedItem == 1 ? "web-" : "")
      + key(fingers.indexOfSelectedItem + 1, motions[motion.indexOfSelectedItem])
    save(k, action.indexOfSelectedItem)
    layout(.main)
    if let i = keys.firstIndex(of: k) {
      list?.documentView?.scrollToVisible(NSRect(x: 0, y: i * 37, width: 550, height: 37))
    }
  }
  private func save(_ k: String, _ value: Int) {
    if value < 0 || (value == 0 && !k.hasPrefix("web-")) {
      m.rules[k] = nil
    } else {
      m.rules[k] = value
    }
  }
  @objc func optionsPageButton() { layout(.options) }
  @objc func addPageButton() { layout(.add) }
  @objc func back() { layout(.main) }
  @objc private func changeLanguage() {
    Language.current = language.indexOfSelectedItem
    m.store.set(Language.codes[Language.current], forKey: "interfaceLanguage")
    m.last = L("Thử vuốt ba ngón")
    m.detail = L("Thả tay để xem kết quả")
    m.onEdit?()
    layout(.options)
  }
  func windowWillClose(_ notification: Notification) {
    m.changed = nil
    close()
  }
  func windowDidBecomeKey(_ notification: Notification) {
    m.refresh()
    update()
  }
  private func add(_ control: NSView, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
    control.frame = NSRect(x: x, y: y, width: w, height: h)
    view.addSubview(control)
  }
  @discardableResult private func label(
    _ text: String, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ size: CGFloat = 13,
    _ weight: NSFont.Weight = .regular
  ) -> NSTextField {
    let l = NSTextField(wrappingLabelWithString: text)
    l.font = .systemFont(ofSize: size, weight: weight)
    add(l, x, y, w, h)
    return l
  }
  @discardableResult private func button(
    _ text: String, _ x: Int, _ y: Int, _ width: Int, _ action: Selector
  ) -> NSButton {
    let b = NSButton(title: text, target: self, action: action)
    add(b, x, y, width, 34)
    return b
  }
  private func update() {
    let ready = m.devices > 0 && m.trusted && !m.conflict
    device.stringValue =
      m.devices > 0 ? "●  " + L("Kết nối") + " · \(m.devices) trackpad" : L("Chưa kết nối")
    device.textColor = ready ? .systemTeal : .systemOrange
    if view.active != m.count {
      view.active = m.count
      view.setNeedsDisplay(NSRect(x: 16, y: 15, width: 166, height: 109))
    }
    count.stringValue = m.count == 0 ? L("Thử cử chỉ") : fingerName(m.count)
    last.stringValue = m.last
    if m.devices < 1 {
      detail.stringValue = L("Chưa kết nối") + " · " + L("Cài đặt") + " → " + L("Kết nối lại")
    } else if m.conflict {
      detail.stringValue = L("Thoát Multitouch để tránh chạy lệnh hai lần.")
    } else if !m.trusted {
      detail.stringValue = L(m.hasAX ? "Thiếu quyền gửi phím." : "Thiếu quyền Trợ năng.")
    } else {
      detail.stringValue = m.detail
    }
    enable.state = m.live ? .on : .off
    enable.isEnabled = ready || m.live
    access.isHidden = m.trusted
  }
  private func populate() {
    guard let scroll = list else { return }
    let offset = scroll.contentView.bounds.origin
    let doc = RuleList()
    keys.removeAll()
    for n in 1...5 {
      for motion in available(n) {
        for web in [false, true] {
          let k = (web ? "web-" : "") + key(n, motion)
          guard let a = m.rules[k], actions.indices.contains(a), a > 0 || web else { continue }
          let y = 37 * keys.count
          func text(_ title: String, _ x: Int, _ width: Int, _ font: CGFloat = 12) -> NSTextField {
            let l = NSTextField(labelWithString: title)
            l.font = .systemFont(ofSize: font, weight: .medium)
            l.frame = NSRect(x: x, y: y + 10, width: width, height: 21)
            l.toolTip = title
            doc.addSubview(l)
            return l
          }
          text(fingerName(n), 12, 64).textColor = .secondaryLabelColor
          let icon = NSImageView()
          icon.image = NSImage(systemSymbolName: motion.icon, accessibilityDescription: nil)
          icon.contentTintColor = .systemIndigo
          icon.frame = NSRect(x: 73, y: y + 8, width: 19, height: 20)
          doc.addSubview(icon)
          _ = text(L(motion.rawValue), 98, 123, 13)
          text(web ? "Safari / Chrome" : L("Mọi ứng dụng"), 226, 114).textColor =
            .secondaryLabelColor
          let popup = ActionMenu(frame: .zero, pullsDown: false)
          popup.configured = a != 0
          popup.setAccessibilityLabel(
            fingerName(n) + " " + L(motion.rawValue)
              + (web ? " Safari / Chrome" : " " + L("Mọi ứng dụng")))
          if web {
            popup.addItem(withTitle: L("Tắt cho trình duyệt"))
            popup.lastItem?.tag = 0
          }
          for i in 1..<actions.count {
            popup.addItem(withTitle: L(actions[i].0))
            popup.lastItem?.tag = i
          }
          popup.menu?.addItem(.separator())
          popup.addItem(withTitle: L("Xoá quy tắc"))
          popup.lastItem?.tag = -1
          popup.selectItem(withTag: a)
          popup.tag = keys.count
          keys.append(k)
          popup.target = self
          popup.action = #selector(change(_:))
          popup.frame = NSRect(x: 338, y: y + 2, width: a == 25 ? 142 : 253, height: 32)
          doc.addSubview(popup)
          if a == 25 {
            let r = Recorder()
            r.bezelStyle = .rounded
            r.recordedTitle = m.shortcuts[k]?.label ?? L("Ghi phím")
            r.title = r.recordedTitle
            r.save = { [weak self] shortcut in self?.m.shortcuts[k] = shortcut }
            r.frame = NSRect(x: 481, y: y + 3, width: 112, height: 31)
            doc.addSubview(r)
          }
        }
      }
    }
    doc.count = keys.count
    doc.frame = NSRect(x: 0, y: 0, width: 604, height: max(296, 37 * keys.count))
    if keys.isEmpty {
      let empty = NSTextField(labelWithString: L("Chưa có cử chỉ"))
      empty.alignment = .center
      empty.frame = NSRect(x: 0, y: 132, width: 604, height: 30)
      doc.addSubview(empty)
    }
    scroll.documentView = doc
    scroll.contentView.scroll(to: NSPoint(x: 0, y: min(offset.y, max(0, doc.frame.height - 296))))
  }
  @objc private func change(_ popup: NSPopUpButton) {
    save(keys[popup.tag], popup.selectedTag())
    populate()
  }
  @objc private func reconnect() { rescan?() }
  @objc private func toggle() {
    m.live = enable.state == .on
    update()
  }
  @objc private func authorize() { m.access() }
  @objc private func distance() { m.sensitivity = threshold.doubleValue }
  @objc private func startup() {
    do {
      if login.state == .on {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch { m.detail = error.localizedDescription }
    m.login = SMAppService.mainApp.status == .enabled
    login.state = m.login ? .on : .off
    if SMAppService.mainApp.status == .requiresApproval {
      SMAppService.openSystemSettingsLoginItems()
    }
    update()
  }
  @objc private func system() {
    NSWorkspace.shared.open(
      URL(string: "x-apple.systempreferences:com.apple.Trackpad-Settings.extension")!)
  }
  @objc private func reset() {
    let alert = NSAlert()
    alert.messageText = L("Khôi phục tất cả cử chỉ mặc định?")
    alert.addButton(withTitle: L("Huỷ"))
    alert.addButton(withTitle: L("Khôi phục"))
    guard alert.runModal() == .alertSecondButtonReturn else { return }
    m.rules = defaults
    m.shortcuts = [:]
    m.sensitivity = 0.105
    m.live = false
    threshold.doubleValue = m.sensitivity
    layout(.options)
    update()
  }
}
