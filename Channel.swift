import Foundation

// Dedicated pipes inherited by the transient settings window. Only the main
// process registers for trackpad frames and executes gestures.
struct PreviewState: Codable {
  var count: Int, devices: Int, last: String, detail: String, live: Bool
}
final class Channel {
  let output: FileHandle
  init(_ input: FileHandle, _ output: FileHandle, _ receiver: @escaping (String) -> Void) {
    self.output = output
    DispatchQueue.global(qos: .utility).async {
      var bytes = Data()
      while true {
        let chunk = input.availableData
        if chunk.isEmpty { break }
        bytes.append(chunk)
        while let i = bytes.firstIndex(of: 10) {
          let text = String(decoding: bytes[..<i], as: UTF8.self)
          bytes.removeSubrange(...i)
          DispatchQueue.main.async { receiver(text) }
        }
      }
      DispatchQueue.main.async { receiver("eof") }
    }
  }
  func send(_ text: String) { try? output.write(contentsOf: Data((text + "\n").utf8)) }
}
