import Foundation

// rawValue is the stable on-disk ID. `label` is the Vietnamese string key used
// for translation and was the on-disk ID before version 1.2.
enum Motion: String, CaseIterable {
  case left, right, up, down, tap, hold, pinch, spread, corner, tail
  var label: String {
    switch self {
    case .left: return "Vuốt trái"
    case .right: return "Vuốt phải"
    case .up: return "Vuốt lên"
    case .down: return "Vuốt xuống"
    case .tap: return "Chạm nhanh"
    case .hold: return "Nhấn giữ"
    case .pinch: return "Chụm ngón"
    case .spread: return "Xoè ngón"
    case .corner: return "Chạm góc trên phải"
    case .tail: return "4 → 1 vuốt xuống"
    }
  }
  var icon: String {
    switch self {
    case .left: return "arrow.left"
    case .right: return "arrow.right"
    case .up: return "arrow.up"
    case .down: return "arrow.down"
    case .tap: return "hand.tap"
    case .hold: return "hand.point.up.left"
    case .pinch: return "arrow.down.right.and.arrow.up.left"
    case .spread: return "arrow.up.left.and.arrow.down.right"
    case .corner: return "arrow.up.right.square"
    case .tail: return "arrow.down.to.line"
    }
  }
  static func legacy(_ label: String) -> Motion? { allCases.first { $0.label == label } }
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
