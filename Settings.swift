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
      NSRect(x: 16, y: 140, width: 608, height: bounds.height - 190), 14, color(0xffffff, 0x23242b),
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
private let windowHeight = 640
private let footerY = windowHeight - 41
private let listHeight = windowHeight - 224
private let rowHeight = 37

final class Settings: NSObject, NSWindowDelegate {
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 640, height: windowHeight),
    styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
  private let view = Canvas()
  var rescan: (() -> Void)?
  private let close: () -> Void
  private let m = Model.shared
  private var count: NSTextField!, last: NSTextField!, detail: NSTextField!, device: NSTextField!
  private var enable: NSSwitch!, login: NSSwitch!, access: NSButton!
  private var threshold: NSSlider!
  private var confirm: NSSwitch!, feedback: NSSwitch!
  private var protected: NSPopUpButton!
  // Internal so the settings test can drive the forms.
  var language: NSPopUpButton!
  var fingers: NSPopUpButton!, scope: NSPopUpButton!, motion: NSPopUpButton!,
    action: NSPopUpButton!
  private(set) var list: NSScrollView?
  private var hint: NSTextField!, overlap: NSTextField!
  private var saved: NSTextField?, handover: NSButton?
  private var overlapRow: NSGridRow?
  private var keys = [String]()
  private var motions = [Motion]()
  private var lastScope = 0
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
    m.systemConflicts = systemGestureConflicts()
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
    device = label("", 201, 51, 200, 21, 12, .medium)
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

  // MARK: Building blocks

  private func control(_ text: String, _ x: Int, _ y: Int, _ selector: Selector) -> NSSwitch {
    let toggle = makeSwitch(text, selector)
    add(toggle, x, y, 44, 26)
    return toggle
  }
  private func makeSwitch(_ text: String, _ selector: Selector) -> NSSwitch {
    let toggle = NSSwitch()
    toggle.target = self
    toggle.action = selector
    toggle.setAccessibilityLabel(text)
    return toggle
  }
  private func caption(_ text: String, _ size: CGFloat = 13, _ weight: NSFont.Weight = .medium)
    -> NSTextField
  {
    let l = NSTextField(wrappingLabelWithString: text)
    l.font = .systemFont(ofSize: size, weight: weight)
    l.preferredMaxLayoutWidth = 230
    l.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    return l
  }
  private func note(_ text: String) -> NSTextField {
    let l = caption(text, 12, .regular)
    l.textColor = .secondaryLabelColor
    l.preferredMaxLayoutWidth = 560
    return l
  }
  private func popup(_ title: String, _ names: [String], _ selector: Selector? = nil)
    -> NSPopUpButton
  {
    let p = ActionMenu(frame: .zero, pullsDown: false)
    p.addItems(withTitles: names)
    p.setAccessibilityLabel(title)
    p.target = self
    p.action = selector
    p.translatesAutoresizingMaskIntoConstraints = false
    p.heightAnchor.constraint(equalToConstant: 32).isActive = true
    p.widthAnchor.constraint(equalToConstant: 300).isActive = true
    return p
  }
  private func makeButton(_ text: String, _ selector: Selector) -> NSButton {
    let b = NSButton(title: text, target: self, action: selector)
    b.bezelStyle = .rounded
    return b
  }
  private func buttons(_ items: [NSButton]) -> NSStackView {
    let stack = NSStackView(views: items)
    stack.orientation = .horizontal
    stack.distribution = .fillEqually
    stack.spacing = 8
    return stack
  }
  private enum Row {
    case pair(NSView, NSView, trailing: Bool)
    case wide(NSView)
  }
  /// Lays out label/control rows in the card with Auto Layout, so translated
  /// text wraps instead of being clipped.
  private func form(_ rows: [Row], top: CGFloat) {
    let grid = NSGridView(numberOfColumns: 2, rows: 0)
    grid.translatesAutoresizingMaskIntoConstraints = false
    grid.rowSpacing = 12
    grid.columnSpacing = 16
    grid.rowAlignment = .none
    grid.column(at: 1).xPlacement = .trailing
    for row in rows {
      switch row {
      case .pair(let left, let right, let trailing):
        let r = grid.addRow(with: [left, right])
        r.yPlacement = .center
        if !trailing { grid.cell(for: right)?.xPlacement = .fill }
      case .wide(let view):
        let r = grid.addRow(with: [view, NSGridCell.emptyContentView])
        r.mergeCells(in: NSRange(location: 0, length: 2))
        grid.cell(for: view)?.xPlacement = .fill
        if view === overlap { overlapRow = r }
      }
    }
    view.addSubview(grid)
    NSLayoutConstraint.activate([
      grid.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 38),
      grid.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -38),
      grid.topAnchor.constraint(equalTo: view.topAnchor, constant: top),
      grid.bottomAnchor.constraint(
        lessThanOrEqualTo: view.topAnchor, constant: CGFloat(footerY - 12)),
    ])
  }

  // MARK: Pages

  private func rulesPage() {
    for (text, x) in [("Cử chỉ", 32), ("Ứng dụng", 245), ("Thao tác", 360)] {
      label(L(text), x, 149, 110, 21, 12, .semibold).textColor = .secondaryLabelColor
    }
    let scroll = NSScrollView()
    scroll.drawsBackground = false
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.scrollerStyle = .overlay
    add(scroll, 18, 173, 604, listHeight)
    list = scroll
    populate()
    let options = button(L("Cài đặt"), 11, footerY, 126, #selector(optionsPageButton))
    options.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
    options.imagePosition = .imageLeading
    let saved = label("✓  " + L("Tự động lưu"), 151, footerY + 9, 271, 21, 12)
    saved.textColor = .secondaryLabelColor
    self.saved = saved
    let handover = button(L("Nhường 3 ngón cho TrackFlow"), 143, footerY, 300, #selector(yieldThree))
    handover.image = NSImage(
      systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
    handover.imagePosition = .imageLeading
    handover.contentTintColor = .systemOrange
    handover.toolTip = L("Trùng với cử chỉ của macOS.")
    self.handover = handover
    updateHandover()
    let plus = button("＋ " + L("Thêm cử chỉ"), 450, footerY, 180, #selector(addPageButton))
    plus.bezelColor = .systemIndigo
  }
  private func optionsPage() {
    language = popup(L("Ngôn ngữ"), Language.names, #selector(changeLanguage))
    language.selectItem(at: Language.current)
    login = makeSwitch(L("Mở khi đăng nhập"), #selector(startup))
    login.state = m.login ? .on : .off
    threshold = NSSlider(
      value: m.sensitivity, minValue: 0.045, maxValue: 0.22, target: self,
      action: #selector(distance))
    threshold.setAccessibilityLabel(L("Quãng vuốt"))
    threshold.isContinuous = false
    let short = caption(L("Ngắn"), 12, .regular), long = caption(L("Dài"), 12, .regular)
    let slider = NSStackView(views: [short, threshold, long])
    slider.spacing = 8
    slider.widthAnchor.constraint(equalToConstant: 300).isActive = true
    confirm = makeSwitch(L("Xác nhận trước khi thoát ứng dụng"), #selector(toggleConfirm))
    confirm.state = m.confirmQuit ? .on : .off
    feedback = makeSwitch(L("Hiện thông báo khi thực hiện"), #selector(toggleFeedback))
    feedback.state = m.feedback ? .on : .off
    protected = NSPopUpButton(frame: .zero, pullsDown: true)
    protected.setAccessibilityLabel(L("Không bao giờ thoát"))
    protected.target = self
    protected.action = #selector(changeProtected)
    protected.widthAnchor.constraint(equalToConstant: 300).isActive = true
    fillProtected()
    form(
      [
        .pair(caption(L("Ngôn ngữ")), language, trailing: true),
        .pair(caption(L("Mở khi đăng nhập")), login, trailing: true),
        .pair(caption(L("Quãng vuốt")), slider, trailing: true),
        .pair(caption(L("Xác nhận trước khi thoát ứng dụng")), confirm, trailing: true),
        .pair(caption(L("Hiện thông báo khi thực hiện")), feedback, trailing: true),
        .pair(caption(L("Không bao giờ thoát")), protected, trailing: true),
        .wide(note(L("Thả tay để thực hiện. Nhấn giữ từ 0,55 giây."))),
        .wide(
          buttons([
            makeButton(L("Cài đặt Trackpad"), #selector(system)),
            makeButton(L("Kết nối lại"), #selector(reconnect)),
            makeButton(L("Đặt lại…"), #selector(reset)),
          ])),
        .wide(
          buttons([
            makeButton(L("Xuất cấu hình…"), #selector(exportConfig)),
            makeButton(L("Nhập cấu hình…"), #selector(importConfig)),
            makeButton(L("Sao chép chẩn đoán"), #selector(copyDiagnostics)),
          ])),
      ], top: 158)
    button(L("Xong"), 500, footerY, 130, #selector(back)).keyEquivalent = "\r"
  }
  private func addPage() {
    let title = caption(L("Chọn cử chỉ để thêm hoặc thay thế."), 16, .semibold)
    title.preferredMaxLayoutWidth = 560
    fingers = popup(L("Số ngón"), (1...5).map(fingerName), #selector(updateMotions))
    fingers.selectItem(at: 2)
    motion = popup(L("Cử chỉ"), [], #selector(updateHint))
    scope = popup(L("Ứng dụng"), [], #selector(changeScope))
    fillScopes()
    action = popup(L("Thao tác"), actions.map { L($0.name) })
    action.selectItem(at: 1)
    hint = note("")
    overlap = note("")
    overlap.textColor = .systemOrange
    form(
      [
        .wide(title),
        .pair(caption(L("Số ngón")), fingers, trailing: true),
        .pair(caption(L("Cử chỉ")), motion, trailing: true),
        .pair(caption(L("Ứng dụng")), scope, trailing: true),
        .pair(caption(L("Thao tác")), action, trailing: true),
        .wide(hint),
        .wide(overlap),
        .wide(note(L("Quy tắc cho từng ứng dụng được ưu tiên, sau đó đến trình duyệt."))),
      ], top: 156)
    updateMotions()
    button(L("Huỷ"), 11, footerY, 114, #selector(back)).keyEquivalent = "\u{1b}"
    button(L("Thêm"), 500, footerY, 130, #selector(commitRule)).keyEquivalent = "\r"
  }

  // MARK: Add form

  private func available(_ n: Int) -> [Motion] {
    n == 1 ? [.corner] : Motion.allCases.filter { $0 != .corner && ($0 != .tail || n == 4) }
  }
  /// All apps, browsers, apps with rules or running, then a file picker.
  private func fillScopes() {
    scope.removeAllItems()
    func item(_ title: String, _ id: String, _ image: NSImage? = nil) {
      scope.addItem(withTitle: title)
      scope.lastItem?.representedObject = id
      image?.size = NSSize(width: 16, height: 16)
      scope.lastItem?.image = image
    }
    item(L("Mọi ứng dụng"), "")
    item(L("Trình duyệt"), browserScope)
    var apps = Set(m.rules.keys.compactMap { parseRule($0)?.scope })
    apps.subtract(["", browserScope])
    for app in NSWorkspace.shared.runningApplications
    where app.activationPolicy == .regular && app.processIdentifier != getpid() {
      if let id = app.bundleIdentifier, id != Bundle.main.bundleIdentifier { apps.insert(id) }
    }
    if !apps.isEmpty { scope.menu?.addItem(.separator()) }
    for id in apps.sorted(by: { appName($0).localizedCompare(appName($1)) == .orderedAscending }) {
      let icon = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id).map {
        NSWorkspace.shared.icon(forFile: $0.path)
      }
      item(appName(id), id, icon)
    }
    scope.menu?.addItem(.separator())
    item(L("Ứng dụng khác…"), "?")
  }
  private var selectedScope: String { scope.selectedItem?.representedObject as? String ?? "" }
  @objc private func changeScope() {
    guard selectedScope == "?" else {
      lastScope = scope.indexOfSelectedItem
      return updateHint()
    }
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.application]
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    panel.prompt = L("Chọn")
    guard panel.runModal() == .OK, let url = panel.url,
      let id = Bundle(url: url)?.bundleIdentifier
    else {
      scope.selectItem(at: lastScope)
      return
    }
    if let index = scope.itemArray.firstIndex(where: { $0.representedObject as? String == id }) {
      scope.selectItem(at: index)
    } else {
      let index = scope.numberOfItems - 2
      scope.insertItem(withTitle: url.deletingPathExtension().lastPathComponent, at: index)
      let item = scope.item(at: index)!
      item.representedObject = id
      let icon = NSWorkspace.shared.icon(forFile: url.path)
      icon.size = NSSize(width: 16, height: 16)
      item.image = icon
      scope.selectItem(at: index)
    }
    lastScope = scope.indexOfSelectedItem
    updateHint()
  }
  @objc private func updateMotions() {
    let n = fingers.indexOfSelectedItem + 1
    motions = available(n)
    motion.removeAllItems()
    motion.addItems(withTitles: motions.map { L($0.label) })
    updateHint()
  }
  @objc private func updateHint() {
    let n = fingers.indexOfSelectedItem + 1
    hint.stringValue = L(
      n == 1
        ? "Chạm nhanh ở góc trên bên phải."
        : n == 4 && motions[motion.indexOfSelectedItem] == .tail
          ? "Đặt 4 ngón, nhấc 3 ngón rồi vuốt ngón còn lại xuống."
          : "Thả tay để thực hiện. Nhấn giữ từ 0,55 giây.")
    let base = key(n, motions[max(0, motion.indexOfSelectedItem)])
    let overlaps = m.systemConflicts.contains(base)
    overlap.stringValue =
      overlaps ? "⚠︎ " + L("Trùng với cử chỉ của macOS. Đổi một bên trong Cài đặt Trackpad.") : ""
    overlapRow?.isHidden = !overlaps
  }
  @objc private func commitRule() {
    let k = ruleID(
      fingers.indexOfSelectedItem + 1, motions[motion.indexOfSelectedItem],
      selectedScope == "?" ? "" : selectedScope)
    save(k, action.indexOfSelectedItem)
    layout(.main)
    if let i = keys.firstIndex(of: k) {
      list?.documentView?.scrollToVisible(
        NSRect(x: 0, y: i * rowHeight, width: 550, height: rowHeight))
    }
  }
  /// `index` is a position in `actions`, or -1 to remove the rule.
  private func save(_ k: String, _ index: Int) {
    let scoped = !(parseRule(k)?.scope ?? "").isEmpty
    if index < 0 || (index == 0 && !scoped) || !actions.indices.contains(index) {
      m.rules[k] = nil
    } else {
      m.rules[k] = actions[index].id
    }
  }

  // MARK: Options

  private func fillProtected() {
    protected.removeAllItems()
    protected.addItem(withTitle: String(format: L("%d ứng dụng"), m.protectedApps.count))
    for id in m.protectedApps.sorted(by: {
      appName($0).localizedCompare(appName($1)) == .orderedAscending
    }) {
      protected.addItem(withTitle: appName(id))
      protected.lastItem?.representedObject = id
      protected.lastItem?.state = .on
      protected.lastItem?.toolTip = L("Chọn để bỏ khỏi danh sách")
    }
    protected.menu?.addItem(.separator())
    protected.addItem(withTitle: L("Thêm ứng dụng…"))
    protected.lastItem?.tag = 1
    protected.addItem(withTitle: L("Khôi phục danh sách mặc định"))
    protected.lastItem?.tag = 2
  }
  @objc private func changeProtected() {
    guard let item = protected.selectedItem else { return }
    if let id = item.representedObject as? String {
      m.protectedApps.removeAll { $0 == id }
    } else if item.tag == 2 {
      m.protectedApps = defaultProtectedApps
    } else if item.tag == 1 {
      let panel = NSOpenPanel()
      panel.allowedContentTypes = [.application]
      panel.allowsMultipleSelection = true
      panel.directoryURL = URL(fileURLWithPath: "/Applications")
      panel.prompt = L("Chọn")
      if panel.runModal() == .OK {
        let ids = panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier }
        m.protectedApps += ids.filter { !m.protectedApps.contains($0) }
      }
    }
    fillProtected()
  }
  @objc private func toggleConfirm() { m.confirmQuit = confirm.state == .on }
  @objc private func toggleFeedback() { m.feedback = feedback.state == .on }
  @objc private func exportConfig() {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.json]
    panel.nameFieldStringValue = "TrackFlow.json"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    do {
      try encoder.encode(m.config).write(to: url, options: .atomic)
      m.detail = L("Đã xuất cấu hình")
    } catch { m.detail = error.localizedDescription }
    update()
  }
  @objc private func importConfig() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.json]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do {
      var config = try JSONDecoder().decode(Config.self, from: Data(contentsOf: url))
      config.live = m.live  // importing never switches gestures on
      m.apply(config, save: true)
      m.detail = L("Đã nhập cấu hình")
    } catch {
      m.detail = L("Không đọc được tệp cấu hình")
    }
    layout(.options)
  }
  func diagnostics() -> String {
    let info = Bundle.main.infoDictionary ?? [:]
    var size = 0
    sysctlbyname("hw.model", nil, &size, nil, 0)
    var model = [CChar](repeating: 0, count: max(1, size))
    sysctlbyname("hw.model", &model, &size, nil, 0)
    #if arch(arm64)
      let arch = "arm64"
    #else
      let arch = "x86_64"
    #endif
    let rules = m.rules.sorted { $0.key < $1.key }.map { "  \($0.key) → \($0.value)" }
    return ([
      "TrackFlow \(info["CFBundleShortVersionString"] as? String ?? "dev") (\(info["CFBundleVersion"] as? String ?? "?"))",
      "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)",
      "Mac \(String(cString: model)) \(arch)",
      "Trackpads \(m.devices) · \(m.store.string(forKey: "health") ?? "-")",
      "Gestures enabled \(m.live) · Multitouch running \(m.conflict)",
      "Swipe distance \(String(format: "%.3f", m.sensitivity)) · Language \(Language.codes[Language.current])",
      "Confirm quit \(m.confirmQuit) · Protected \(m.protectedApps.joined(separator: ", "))",
      "macOS gesture overlaps \(m.systemConflicts.sorted().joined(separator: ", "))",
      "Rules",
    ] + rules).joined(separator: "\n")
  }
  @objc private func copyDiagnostics() {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(diagnostics(), forType: .string)
    m.detail = L("Đã sao chép thông tin chẩn đoán")
    update()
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
    m.systemConflicts = systemGestureConflicts()
    if page == .main {
      populate()
      updateHandover()
    }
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
    l.lineBreakMode = .byTruncatingTail
    l.toolTip = text.isEmpty ? nil : text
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
    detail.toolTip = detail.stringValue
    enable.state = m.live ? .on : .off
    enable.isEnabled = ready || m.live
    access.isHidden = m.trusted
  }

  // MARK: Rule list

  private func populate() {
    guard let scroll = list else { return }
    let offset = scroll.contentView.bounds.origin
    let doc = RuleList()
    keys.removeAll()
    let order = Motion.allCases
    func scopeRank(_ s: String) -> (Int, String) {
      s.isEmpty ? (0, "") : s == browserScope ? (1, "") : (2, appName(s).lowercased())
    }
    let sorted = m.rules.keys.compactMap { k in parseRule(k).map { (k, $0) } }.sorted { a, b in
      if a.1.fingers != b.1.fingers { return a.1.fingers < b.1.fingers }
      let ma = order.firstIndex(of: a.1.motion)!, mb = order.firstIndex(of: b.1.motion)!
      if ma != mb { return ma < mb }
      return scopeRank(a.1.scope) < scopeRank(b.1.scope)
    }
    for (k, rule) in sorted {
      guard let id = m.rules[k], let index = actions.firstIndex(where: { $0.id == id }) else {
        continue
      }
      let scoped = !rule.scope.isEmpty
      let y = rowHeight * keys.count
      func text(_ title: String, _ x: Int, _ width: Int, _ font: CGFloat = 12) -> NSTextField {
        let l = NSTextField(labelWithString: title)
        l.font = .systemFont(ofSize: font, weight: .medium)
        l.lineBreakMode = .byTruncatingTail
        l.frame = NSRect(x: x, y: y + 10, width: width, height: 21)
        l.toolTip = title
        doc.addSubview(l)
        return l
      }
      text(fingerName(rule.fingers), 12, 64).textColor = .secondaryLabelColor
      let icon = NSImageView()
      let overlaps = id != "none" && m.systemConflicts.contains(key(rule.fingers, rule.motion))
      icon.image = NSImage(
        systemSymbolName: overlaps ? "exclamationmark.triangle.fill" : rule.motion.icon,
        accessibilityDescription: overlaps ? L("Trùng với cử chỉ của macOS.") : nil)
      icon.contentTintColor = overlaps ? .systemOrange : .systemIndigo
      icon.toolTip = overlaps ? L("Trùng với cử chỉ của macOS. Đổi một bên trong Cài đặt Trackpad.") : nil
      icon.frame = NSRect(x: 73, y: y + 8, width: 19, height: 20)
      doc.addSubview(icon)
      _ = text(L(rule.motion.label), 98, 123, 13)
      text(scopeName(rule.scope), 226, 108).textColor = .secondaryLabelColor
      let popup = ActionMenu(frame: .zero, pullsDown: false)
      popup.configured = id != "none"
      popup.setAccessibilityLabel(
        fingerName(rule.fingers) + " " + L(rule.motion.label) + " " + scopeName(rule.scope))
      if scoped {
        popup.addItem(
          withTitle: L(rule.scope == browserScope ? "Tắt cho trình duyệt" : "Tắt cho ứng dụng này"))
        popup.lastItem?.tag = 0
      }
      for i in 1..<actions.count {
        popup.addItem(withTitle: L(actions[i].name))
        popup.lastItem?.tag = i
      }
      popup.menu?.addItem(.separator())
      popup.addItem(withTitle: L("Xoá quy tắc"))
      popup.lastItem?.tag = -1
      popup.selectItem(withTag: index)
      popup.tag = keys.count
      keys.append(k)
      popup.target = self
      popup.action = #selector(change(_:))
      let custom = id == "custom"
      popup.frame = NSRect(x: 338, y: y + 2, width: custom ? 142 : 253, height: 32)
      doc.addSubview(popup)
      if custom {
        let r = Recorder()
        r.bezelStyle = .rounded
        r.recordedTitle = m.shortcuts[k]?.label ?? L("Ghi phím")
        r.title = r.recordedTitle
        r.save = { [weak self] shortcut in self?.m.shortcuts[k] = shortcut }
        r.frame = NSRect(x: 481, y: y + 3, width: 112, height: 31)
        doc.addSubview(r)
      }
    }
    doc.count = keys.count
    doc.frame = NSRect(x: 0, y: 0, width: 604, height: max(listHeight, rowHeight * keys.count))
    if keys.isEmpty {
      let empty = NSTextField(labelWithString: L("Chưa có cử chỉ"))
      empty.alignment = .center
      empty.frame = NSRect(x: 0, y: listHeight / 2 - 15, width: 604, height: 30)
      doc.addSubview(empty)
    }
    scroll.documentView = doc
    scroll.contentView.scroll(
      to: NSPoint(x: 0, y: min(offset.y, max(0, doc.frame.height - CGFloat(listHeight)))))
  }
  @objc private func change(_ popup: NSPopUpButton) {
    save(keys[popup.tag], popup.selectedTag())
    populate()
    updateHandover()
  }
  /// Shows the handover button instead of "Saved automatically" while a macOS
  /// three-finger gesture overlaps an active rule.
  private func updateHandover() {
    let needed = !threeFingerHandover(m.rules).isEmpty
    handover?.isHidden = !needed
    saved?.isHidden = needed
  }
  private func describe(_ c: TrackpadChange) -> String {
    switch c.global {
    case "threeFingerHorizSwipeGesture": return L("Tắt vuốt 3 ngón ngang (chuyển màn hình)")
    case "threeFingerVertSwipeGesture": return L("Tắt vuốt 3 ngón dọc (Mission Control, App Exposé)")
    case "threeFingerTapGesture": return L("Tắt chạm 3 ngón (Tra cứu)")
    case "fourFingerHorizSwipeGesture": return L("Dùng 4 ngón để vuốt chuyển màn hình")
    case "fourFingerVertSwipeGesture": return L("Dùng 4 ngón cho Mission Control và App Exposé")
    default: return c.global
    }
  }
  @objc private func yieldThree() {
    let changes = threeFingerHandover(m.rules)
    guard !changes.isEmpty else { return updateHandover() }
    let alert = NSAlert()
    alert.messageText = L("Nhường cử chỉ 3 ngón cho TrackFlow?")
    alert.informativeText =
      L("TrackFlow sẽ đổi cài đặt Trackpad của macOS:") + "\n"
      + changes.map { "• " + describe($0) }.joined(separator: "\n") + "\n\n"
      + L("Dock sẽ khởi động lại. Nếu macOS vẫn phản hồi 3 ngón, hãy đăng xuất rồi đăng nhập lại.")
    alert.addButton(withTitle: L("Huỷ"))
    alert.addButton(withTitle: L("Đổi cài đặt"))
    guard alert.runModal() == .alertSecondButtonReturn else { return }
    applyTrackpad(changes)
    m.systemConflicts = systemGestureConflicts()
    m.detail = L("Đã nhường cử chỉ 3 ngón cho TrackFlow")
    populate()
    updateHandover()
    update()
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
    var config = Config(rules: defaults)
    config.language = Language.codes[Language.current]
    m.apply(config, save: true)
    layout(.options)
  }
}
