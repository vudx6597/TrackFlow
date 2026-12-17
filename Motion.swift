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

extension Motion {
  static func fromCode(_ code: Int32) -> Motion? {
    switch TFMotion(rawValue: UInt32(clamping: code)) {
    case TFLeft: return .left
    case TFRight: return .right
    case TFUp: return .up
    case TFDown: return .down
    case TFTap: return .tap
    case TFHold: return .hold
    case TFPinch: return .pinch
    case TFSpread: return .spread
    case TFCorner: return .corner
    case TFTail: return .tail
    default: return nil
    }
  }
}
