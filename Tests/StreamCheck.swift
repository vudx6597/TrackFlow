import AppKit

@main struct StreamCheck {
  static func main() {
    _ = NSApplication.shared
    Language.current = 0
    let model = Model.shared
    model.live = false
    model.rules = defaults
    var updates = 0
    model.changed = { updates += 1 }
    let stream = GestureStream.shared
    let epoch = padGeneration()
    func feed(_ n: Int, _ x: Double, _ y: Double, _ time: Double) {
      stream.consume(1, n, x, y, 0.15, time, epoch)
    }
    func drain() { RunLoop.main.run(until: Date().addingTimeInterval(0.10)) }
    for i in 0..<120 { feed(3, 0.75 - Double(i) / 400, 0.45, Double(i) / 120) }
    feed(0, 0, 0, 1)
    drain()
    precondition(updates == 3 && model.last == "3 ngón · Vuốt trái")
    feed(4, 0.4, 0.6, 2)
    feed(3, 0.5, 0.5, 2.05)
    feed(1, 0.4, 0.7, 2.10)
    feed(1, 0.4, 0.4, 2.25)
    feed(0, 0, 0, 2.3)
    drain()
    precondition(model.last == "4 ngón · 4 → 1 vuốt xuống")
    feed(1, 0.95, 0.94, 3)
    feed(0, 0, 0, 3.15)
    drain()
    precondition(model.last == "1 ngón · Chạm góc trên phải")
    feed(4, 0.3, 0.3, 4)
    feed(0, 0, 0, 4.15)
    model.updateInterest()
    drain()
    precondition(model.last == "1 ngón · Chạm góc trên phải")
    print("PASS 120 samples: 3 UI updates, tail, corner and cancelled queued actions")
  }
}
