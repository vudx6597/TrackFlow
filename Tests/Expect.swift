import Foundation

/// Like precondition, but names the failing check and exits with status 1.
func expect(
  _ condition: @autoclosure () -> Bool, _ message: @autoclosure () -> String = "",
  file: StaticString = #fileID, line: UInt = #line
) {
  guard !condition() else { return }
  let note = message()
  FileHandle.standardError.write(
    Data("FAIL \(file):\(line)\(note.isEmpty ? "" : " · " + note)\n".utf8))
  exit(1)
}
