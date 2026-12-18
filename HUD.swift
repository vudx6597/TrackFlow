import AppKit

/// A small non-activating panel near the bottom of the screen under the pointer.
/// It never takes focus, so the frontmost app keeps receiving input.
/// One panel is created on first use and reused; it has no blur, which keeps
/// the menu bar process small.
final class HUD {
  static let shared = HUD()
  private var panel: NSPanel?
  private var label: NSTextField!
  private var button: NSButton!
  private var trailing: NSLayoutConstraint!
  private var timer: Timer?
  private var onCancel: (() -> Void)?
  private(set) var pending = false

  private func make() -> NSPanel {
    let panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 300, height: 52),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
    panel.isReleasedWhenClosed = false
    panel.level = .statusBar
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.hidesOnDeactivate = false
    panel.animationBehavior = .none
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    let box = NSBox()
    box.boxType = .custom
    box.borderWidth = 0
    box.cornerRadius = 14
    box.fillColor = NSColor.windowBackgroundColor.withAlphaComponent(0.96)
    box.contentViewMargins = .zero
    panel.contentView = box
    let content = box.contentView!
    label = NSTextField(labelWithString: "")
    label.font = .systemFont(ofSize: 13, weight: .semibold)
    label.lineBreakMode = .byTruncatingTail
    label.translatesAutoresizingMaskIntoConstraints = false
    button = NSButton(title: "", target: self, action: #selector(cancelled))
    button.bezelStyle = .rounded
    button.translatesAutoresizingMaskIntoConstraints = false
    content.addSubview(label)
    content.addSubview(button)
    trailing = label.trailingAnchor.constraint(lessThanOrEqualTo: content.trailingAnchor, constant: -18)
    NSLayoutConstraint.activate([
      label.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 18),
      label.centerYAnchor.constraint(equalTo: content.centerYAnchor),
      button.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
      button.centerYAnchor.constraint(equalTo: content.centerYAnchor),
      trailing,
    ])
    return panel
  }

  /// Shows `text`. With `cancel`, the panel offers a Cancel button and runs
  /// `then` after `delay` unless cancelled first.
  func show(
    _ text: String, delay: TimeInterval = 0.9, cancel: String? = nil,
    then: (() -> Void)? = nil
  ) {
    dismiss()
    let panel = self.panel ?? make()
    self.panel = panel
    label.stringValue = text
    button.isHidden = cancel == nil
    button.title = cancel ?? ""
    trailing.isActive = false
    trailing =
      cancel == nil
      ? label.trailingAnchor.constraint(
        lessThanOrEqualTo: label.superview!.trailingAnchor, constant: -18)
      : label.trailingAnchor.constraint(lessThanOrEqualTo: button.leadingAnchor, constant: -12)
    trailing.isActive = true
    panel.ignoresMouseEvents = cancel == nil
    let width: CGFloat = cancel == nil ? 300 : 360
    let mouse = NSEvent.mouseLocation
    let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    let frame = screen?.visibleFrame ?? .zero
    panel.setFrame(
      NSRect(x: frame.midX - width / 2, y: frame.minY + 72, width: width, height: 52), display: false)
    panel.orderFrontRegardless()
    pending = then != nil
    onCancel = nil
    timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
      guard let self else { return }
      let action = self.pending ? then : nil
      self.dismiss()
      action?()
    }
  }

  func onCancelled(_ block: @escaping () -> Void) { onCancel = block }

  /// Cancels a pending action, if any. Returns whether one was pending.
  @discardableResult func cancel() -> Bool {
    guard pending else { return false }
    let block = onCancel
    dismiss()
    block?()
    return true
  }

  @objc private func cancelled() { cancel() }

  func dismiss() {
    timer?.invalidate()
    timer = nil
    pending = false
    onCancel = nil
    panel?.orderOut(nil)
  }
}
