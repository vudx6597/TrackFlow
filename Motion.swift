import Foundation

enum Motion: String, CaseIterable {
  case left = "Vuốt trái"
  case right = "Vuốt phải"
  case up = "Vuốt lên"
  case down = "Vuốt xuống"
  case tap = "Chạm nhanh"
  case hold = "Nhấn giữ"
  case pinch = "Chụm ngón"
  case spread = "Xoè ngón"
  case corner = "Chạm góc trên phải"
  case tail = "4 → 1 vuốt xuống"
  var icon: String {
    [
      "arrow.left", "arrow.right", "arrow.up", "arrow.down", "hand.tap", "hand.point.up.left",
      "arrow.down.right.and.arrow.up.left", "arrow.up.left.and.arrow.down.right",
      "arrow.up.right.square", "arrow.down.to.line",
    ][Self.allCases.firstIndex(of: self)!]
  }
}
struct Detector {
  var peak = 0, t = 0.0, x = 0.0, y = 0.0, r = 0.0, dx = 0.0, dy = 0.0, dr = 0.0, travel = 0.0
  var lifted = false, cancelled = false
  var single: (Double, Double, Double)?
  var tail = false
  var releasedAt: Double?
  mutating func feed(
    _ n: Int, _ px: Double, _ py: Double, _ radius: Double, _ time: Double, _ threshold: Double
  ) -> (Int, Motion)? {
    if n == 0 {
      defer { self = Detector() }
      guard !cancelled else { return nil }
      let duration = time - t
      if peak == 1 && x >= 0.82 && y >= 0.80 && travel < 0.022 && (0.035...0.27).contains(duration)
      {
        return (1, .corner)
      }
      if peak == 4 && tail && duration < 2 { return (4, .tail) }
      guard (2...5).contains(peak), duration >= 0.035, duration < 2.5 else { return nil }
      if travel < 0.022 && time - (releasedAt ?? time) < 0.14 {
        if duration <= 0.27 { return (peak, .tap) }
        if duration >= 0.55 { return (peak, .hold) }
      }
      if duration > 1.3 { return nil }
      let a = abs(dx)
      let b = abs(dy)
      if abs(dr) > threshold * 0.55 && abs(dr) > max(a, b) * 0.8 {
        return (peak, dr < 0 ? .pinch : .spread)
      }
      if a >= threshold && a > b * 1.45 { return (peak, dx < 0 ? .left : .right) }
      if b >= threshold && b > a * 1.45 { return (peak, dy < 0 ? .down : .up) }
    } else if lifted && n >= peak {
      cancelled = true
    } else if n > peak {
      peak = n
      t = time
      x = px
      y = py
      r = radius
      dx = 0
      dy = 0
      dr = 0
      travel = 0
      lifted = false
    } else if n < peak {
      lifted = true
      if releasedAt == nil { releasedAt = time }
      if single != nil && n != 1 {
        cancelled = true
        return nil
      }
      if peak == 4 && n == 1 && travel < 0.04 {
        if let (sx, sy, st) = single {
          let distance = sy - py
          tail = time - st < 1.1 && distance >= threshold && distance > abs(px - sx) * 1.45
          if hypot(px - sx, py - sy) > 0.025 { travel = 0.03 }
        } else {
          single = (px, py, time)
        }
      }
    } else if !lifted && peak >= 1 {
      dx = px - x
      dy = py - y
      dr = radius - r
      travel = max(travel, hypot(dx, dy), abs(dr))
    }
    return nil
  }
}
