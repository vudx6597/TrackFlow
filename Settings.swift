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
private final class Canvas: NSView {
  override var isFlipped: Bool { true }
  var fingers = 3, active = 0, rowCount = 8
  override func draw(_ dirtyRect: NSRect) {
    color(0xf6f7fb, 0x17181e).setFill()
    bounds.fill()
    color(0xeeeff9, 0x20212b).setFill()
    NSRect(x: 0, y: 0, width: 276, height: bounds.height).fill()
    let line = color(0xdfe1ee, 0x343641)
    line.setFill()
    NSRect(x: 275, y: 0, width: 1, height: bounds.height).fill()
    for y in [346, 539] { NSRect(x: 23, y: y, width: 230, height: 1).fill() }
    box(
      NSRect(x: 300, y: 136, width: 580, height: 42 * rowCount + 4), 15, color(0xffffff, 0x22232c),
      line)
    for i in 1..<max(rowCount, 1) {
      line.setFill()
      NSRect(x: 348, y: 138 + 42 * i, width: 515, height: 1).fill()
    }
    box(NSRect(x: 300, y: 556, width: 580, height: 53), 13, color(0xffffff, 0x22232c), line)
    let rect = NSRect(x: 21, y: 96, width: 234, height: 152)
    if !dirtyRect.intersects(rect) { return }
    NSGraphicsContext.saveGraphicsState()
    let pad = NSBezierPath(roundedRect: rect, xRadius: 18, yRadius: 18)
    pad.addClip()
    NSGradient(colors: [
      NSColor(srgbRed: 0.16, green: 0.10, blue: 0.44, alpha: 1),
      NSColor(srgbRed: 0.35, green: 0.24, blue: 0.84, alpha: 1),
      NSColor(srgbRed: 0.50, green: 0.36, blue: 0.96, alpha: 1),
    ])?.draw(in: rect, angle: 28)
    for j in 0...20 {
      let f = CGFloat(j)
      let path = NSBezierPath()
      path.move(to: NSPoint(x: 12, y: 132 + 4 * f))
      path.curve(
        to: NSPoint(x: 280, y: 99 + 6 * f), controlPoint1: NSPoint(x: 92, y: 237 + 3 * f),
        controlPoint2: NSPoint(x: 180, y: 47 + 9 * f))
      NSColor.white.withAlphaComponent(0.13).setStroke()
      path.lineWidth = 0.8
      path.stroke()
    }
    let n = min(5, active > 0 ? active : fingers)
    for i in 0..<n {
      let x = 138 - ((n - 1) * 30) / 2 + i * 30 - 10
      let y = 140 + Int(abs(Double(i) - Double(n - 1) / 2) * 7)
      box(
        NSRect(x: x, y: y, width: 20, height: 44), 10,
        NSColor.white.withAlphaComponent(active > 0 ? 1 : 0.72),
        NSColor.white.withAlphaComponent(0.85))
    }
    NSGraphicsContext.restoreGraphicsState()
  }
}
private final class ChoiceBar: NSSegmentedControl {
  override func draw(_ dirtyRect: NSRect) {
    guard segmentCount > 0 else { return }
    box(bounds, 9, color(0xe8eaf4, 0x282a35))
    let width = bounds.width / CGFloat(segmentCount)
    for index in 0..<segmentCount {
      let area = NSRect(x: CGFloat(index) * width, y: 0, width: width, height: bounds.height)
      let picked = index == selectedSegment
      if picked { box(area.insetBy(dx: 2, dy: 2), 7, color(0x5c45d6, 0x6551d6)) }
      let text = NSAttributedString(
        string: label(forSegment: index) ?? "",
        attributes: [
          .font: NSFont.systemFont(ofSize: 13, weight: picked ? .semibold : .medium),
          .foregroundColor: picked ? NSColor.white : color(0x484862, 0xc4c5d5),
        ])
      text.draw(
        at: NSPoint(x: area.midX - text.size().width / 2, y: area.midY - text.size().height / 2))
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
    contentRect: NSRect(x: 0, y: 0, width: 904, height: 668),
    styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
  private let view = Canvas()
  var rescan: (() -> Void)?
  private let close: () -> Void
  private let m = Model.shared
  private var device: NSTextField!, count: NSTextField!, last: NSTextField!, detail: NSTextField!,
    state: NSTextField!, hint: NSTextField!
  private var enable: NSSwitch!, login: NSSwitch!, access: NSButton!
  private var threshold: NSSlider!
  private var fingers: NSSegmentedControl!, scope: NSSegmentedControl!
  private var language: NSPopUpButton!
  private var rows = [NSView]()
  private var motions = [Motion]()
  private var keys = [String]()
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
    layout(2, 1)
  }
  private func layout(_ finger: Int, _ app: Int) {
    view.subviews.forEach { $0.removeFromSuperview() }
    let logo = NSImageView()
    logo.image = NSApp.applicationIconImage
    add(logo, 14, 12, 56, 56)
    label("TrackFlow", 76, 25, 177, 34, 24, .bold)
    device = label("", 23, 67, 185, 21, 12, .medium)
    let retry = button("↻", 214, 58, 44, #selector(reconnect))
    retry.toolTip = L("Kết nối lại")
    retry.setAccessibilityLabel(L("Kết nối lại"))
    count = label("", 26, 208, 224, 25, 13, .semibold)
    count.alignment = .center
    count.textColor = .white
    last = label("", 22, 266, 234, 26, 14, .semibold)
    detail = label("", 22, 295, 234, 47, 12)
    detail.textColor = .secondaryLabelColor
    enable = check(L("Thực thi cử chỉ"), 366, #selector(toggle))
    state = label("", 23, 402, 230, 76, 13)
    access = button(L("Cấp quyền Trợ năng"), 18, 476, 240, #selector(authorize))
    login = check(L("Mở khi đăng nhập"), 553, #selector(startup))
    label(L("Ngôn ngữ"), 23, 606, 92, 24, 12, .medium)
    language = ActionMenu(frame: .zero, pullsDown: false)
    language.addItems(withTitles: Language.names)
    language.selectItem(at: Language.current)
    language.target = self
    language.action = #selector(changeLanguage)
    language.setAccessibilityLabel(L("Ngôn ngữ"))
    add(language, 114, 598, 144, 33)
    label(L("Cử chỉ trackpad"), 301, 18, 446, 40, 24, .bold)
    button(L("Đặt lại…"), 765, 16, 119, #selector(reset))
    fingers = segments((1...5).map(fingerName), 60, finger)
    fingers.setAccessibilityLabel(L("Số ngón"))
    scope = segments([L("Mọi ứng dụng"), "Safari / Chrome"], 97, app)
    scope.setAccessibilityLabel(L("Ứng dụng"))
    hint = label("", 306, 524, 566, 29, 12)
    hint.textColor = .secondaryLabelColor
    label(L("Quãng vuốt"), 319, 574, 145, 25, 13, .semibold)
    label(L("Ngắn"), 466, 575, 56, 24, 12)
    threshold = NSSlider(
      value: m.sensitivity, minValue: 0.045, maxValue: 0.22, target: self,
      action: #selector(distance))
    threshold.setAccessibilityLabel(L("Quãng vuốt"))
    threshold.isContinuous = false
    add(threshold, 515, 570, 289, 26)
    label(L("Dài"), 819, 575, 54, 24, 12)
    button(L("Cài đặt Trackpad"), 295, 619, 210, #selector(system))
    let saved = label("✓  " + L("Tự động lưu"), 632, 628, 243, 20, 12, .medium)
    saved.alignment = .right
    saved.textColor = .secondaryLabelColor
    populate()
    update()
  }
  @objc private func changeLanguage() {
    Language.current = language.indexOfSelectedItem
    m.store.set(Language.codes[Language.current], forKey: "interfaceLanguage")
    m.last = L("Thử vuốt ba ngón")
    m.detail = L("Thả tay để xem kết quả")
    m.onEdit?()
    layout(fingers.selectedSegment, scope.selectedSegment)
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
  private func check(_ text: String, _ y: Int, _ action: Selector) -> NSSwitch {
    label(text, 23, y + 4, 188, 29, 13, .medium)
    let b = NSSwitch()
    b.setAccessibilityLabel(text)
    b.target = self
    b.action = action
    add(b, 213, y, 42, 26)
    return b
  }
  private func segments(_ names: [String], _ y: Int, _ selection: Int) -> NSSegmentedControl {
    let v = ChoiceBar()
    v.segmentCount = names.count
    for (i, name) in names.enumerated() { v.setLabel(name, forSegment: i) }
    v.trackingMode = .selectOne
    v.target = self
    v.action = #selector(populate)
    v.segmentDistribution = .fillEqually
    v.selectedSegment = selection
    add(v, 300, y, 580, 31)
    return v
  }
  private func update() {
    let ready = m.devices > 0 && m.trusted && !m.conflict
    device.stringValue =
      m.devices > 0 ? "●  " + L("Kết nối") + " · \(m.devices) trackpad" : L("Chưa kết nối")
    device.textColor =
      m.devices > 0
      ? NSColor(name: nil) { a in
        a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
          ? .systemMint : NSColor(srgbRed: 0.01, green: 0.39, blue: 0.29, alpha: 1)
      } : .systemOrange
    if view.active != m.count {
      view.active = m.count
      view.setNeedsDisplay(NSRect(x: 21, y: 96, width: 234, height: 152))
    }
    count.stringValue = m.count == 0 ? L("Thử cử chỉ") : fingerName(m.count)
    if last.stringValue != m.last { last.stringValue = m.last }
    if detail.stringValue != m.detail { detail.stringValue = m.detail }
    enable.state = m.live ? .on : .off
    enable.isEnabled = ready || m.live
    login.state = m.login ? .on : .off
    access.isHidden = m.trusted
    state.textColor = ready ? .secondaryLabelColor : .systemOrange
    if m.devices < 1 {
      state.stringValue = L("Chưa có trackpad. Nhấn ↻ để kết nối lại.")
    } else if m.conflict {
      state.stringValue = L("Thoát Multitouch để tránh chạy lệnh hai lần.")
    } else if !m.trusted {
      state.stringValue = m.hasAX ? L("Thiếu quyền gửi phím.") : L("Thiếu quyền Trợ năng.")
    } else {
      state.stringValue =
        m.live
        ? L("Thử tại đây. Chuyển sang ứng dụng khác để thực thi.")
        : L("Chế độ thử · Không gửi lệnh.")
    }
  }
  @objc private func populate() {
    for v in rows { v.removeFromSuperview() }
    rows.removeAll()
    keys.removeAll()
    let n = fingers.selectedSegment + 1
    let web = scope.selectedSegment == 1
    view.fingers = n
    view.needsDisplay = true
    motions =
      n == 1 ? [.corner] : Motion.allCases.filter { $0 != .corner && ($0 != .tail || n == 4) }
    view.rowCount = motions.count
    hint.stringValue =
      n == 1
      ? L("Chạm nhanh ở góc trên bên phải.")
      : n == 4
        ? L("Đặt 4 ngón, nhấc 3 ngón rồi vuốt ngón còn lại xuống.")
        : (web
          ? L("↳ Dùng thao tác chung. Nhấn giữ từ 0,55 giây.")
          : L("Thả tay để thực hiện. Nhấn giữ từ 0,55 giây."))
    for (i, motion) in motions.enumerated() {
      let base = key(n, motion)
      let k = (web ? "web-" : "") + base
      let y = 143 + 42 * i
      let fallback = m.rules[base] ?? 0
      let a = m.rules[k] ?? fallback
      keys.append(k)
      let icon = NSImageView()
      icon.image = NSImage(
        systemSymbolName: motion.icon, accessibilityDescription: L(motion.rawValue))
      icon.contentTintColor =
        a == 0
        ? .secondaryLabelColor
        : NSColor(name: nil) { a in
          a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(srgbRed: 0.72, green: 0.66, blue: 1, alpha: 1) : .systemIndigo
        }
      add(icon, 314, y + 4, 26, 24)
      rows.append(icon)
      rows.append(label(L(motion.rawValue), 350, y + 8, 160, 24, 13, .medium))
      if m.rules[k] == 25 {
        let r = Recorder()
        r.bezelStyle = .rounded
        r.recordedTitle = m.shortcuts[k]?.label ?? L("Ghi phím")
        r.title = r.recordedTitle
        r.save = { [weak self] shortcut in self?.m.shortcuts[k] = shortcut }
        add(r, 508, y, 108, 32)
        rows.append(r)
      }
      let popup = ActionMenu(frame: .zero, pullsDown: false)
      popup.configured = a != 0
      popup.setAccessibilityLabel(L(motion.rawValue))
      if web {
        popup.addItem(withTitle: "↳ " + L(actions[fallback].0))
        popup.lastItem?.tag = -1
      }
      for (index, action) in actions.enumerated() {
        popup.addItem(withTitle: L(action.0))
        popup.lastItem?.tag = index
      }
      popup.selectItem(withTag: m.rules[k] ?? (web ? -1 : 0))
      popup.tag = i
      popup.target = self
      popup.action = #selector(change(_:))
      add(popup, 620, y, 247, 32)
      rows.append(popup)
    }
  }
  @objc private func change(_ popup: NSPopUpButton) {
    let value = popup.selectedTag()
    m.rules[keys[popup.tag]] = value == -1 ? nil : value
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
    populate()
    update()
  }
}
