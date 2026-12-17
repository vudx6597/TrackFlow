import AppKit

@_silgen_name("replayFrame") func replayFrame(_ fingers: Int32, _ frame: Int32, _ time: Double)
@main struct Replay {
  static func main() {
    _ = NSApplication.shared
    let m = Model.shared
    m.live = false
    m.rules = defaults
    m.sensitivity = 0.105
    setInterest(26, 0)
    DispatchQueue.global(qos: .userInitiated).async {
      for (run, fingers) in [3, 1, 2, 3, 4, 3].enumerated() {
        let begin = DispatchTime.now().uptimeNanoseconds
        let start = clock()
        let frames = run == 0 ? 240 : 600
        for i in 0..<frames {
          let f = i % 60
          replayFrame(f == 59 ? 0 : Int32(fingers), Int32(f), Double(i) / 120)
          let next = begin + UInt64(i + 1) * 1_000_000_000 / 120
          let now = DispatchTime.now().uptimeNanoseconds
          if now < next { usleep(useconds_t((next - now) / 1000)) }
        }
        DispatchQueue.main.sync {
          let elapsed = Double(DispatchTime.now().uptimeNanoseconds - begin) / 1e9
          print(
            run == 0 ? "warmup" : "sample", fingers, frames,
            String(
              format: "%.4f%% CPU, %.3f ms",
              Double(clock() - start) / Double(CLOCKS_PER_SEC) * 100 / elapsed,
              Double(clock() - start) / Double(CLOCKS_PER_SEC) * 1000), m.last)
          fflush(stdout)
        }
      }
      exit(0)
    }
    NSApp.run()
  }
}
