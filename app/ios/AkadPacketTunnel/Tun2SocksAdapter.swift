import Foundation
import Tun2SocksKit

/// Experimental userspace IP-to-SOCKS adapter for Network Extension.
///
/// Apple's Packet Tunnel creates the utun interface when network settings
/// are installed. Tun2SocksKit locates that descriptor and converts IP
/// packets to the core's authenticated SOCKS5 listener. This adapter does
/// not bypass Apple's signing requirements and must undergo physical-device
/// routing, DNS, IPv6 and leak tests before release.
final class AkadTun2SocksAdapter {
  private var running = false
  private let lock = NSLock()

  func start(configPath: String, onExit: @escaping (Error?) -> Void) {
    lock.lock()
    let shouldStart = !running
    if shouldStart {
      running = true
    }
    lock.unlock()

    guard shouldStart else {
      onExit(NSError(domain: "com.akadweb.akadvpn.tun2socks", code: 2,
        userInfo: [NSLocalizedDescriptionKey: "The packet adapter is already running."]))
      return
    }

    Socks5Tunnel.run(withConfig: .file(path: URL(fileURLWithPath: configPath))) {
      [weak self] code in
      self?.lock.lock()
      self?.running = false
      self?.lock.unlock()
      if code == 0 {
        onExit(nil)
      } else {
        onExit(NSError(domain: "com.akadweb.akadvpn.tun2socks",
          code: Int(code), userInfo: [
            NSLocalizedDescriptionKey: "iOS packet adapter exited with code \(code)."
          ]))
      }
    }
  }

  var isRunning: Bool {
    lock.lock()
    defer { lock.unlock() }
    return running
  }

  func stop() {
    lock.lock()
    let wasRunning = running
    lock.unlock()
    if wasRunning {
      Socks5Tunnel.quit()
    }
  }
}
