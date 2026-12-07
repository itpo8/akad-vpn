import Foundation
import NetworkExtension

/// Experimental device VPN. Normal builds refuse to alter network routes.
/// Only a profile explicitly provisioned with experimentalTun=true can start.
/// This path needs signed-device tests before it is considered safe or complete.
final class PacketTunnelProvider: NEPacketTunnelProvider {
  private let packetAdapter = AkadTun2SocksAdapter()
  private let stateLock = NSLock()
  private var stopping = false

  override func startTunnel(
    options: [String: NSObject]?,
    completionHandler: @escaping (Error?) -> Void
  ) {
    guard
      let protocolSettings = protocolConfiguration as? NETunnelProviderProtocol,
      let config = protocolSettings.providerConfiguration,
      config["experimentalTun"] as? Bool == true
    else {
      completionHandler(tunnelError(1,
        "Packet forwarding is experimental and disabled in this profile."))
      return
    }

    stateLock.lock()
    stopping = false
    stateLock.unlock()

    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try AkadCoreBinding.startDisabled()
        AkadCoreBinding.requestConnection()
        guard AkadCoreBinding.running else {
          throw self.tunnelError(2, "The Go VPN core did not start.")
        }

        let mtu: Int32 = 1500
        let configPath = try AkadCoreBinding.tunnelConfig(mtu: mtu)

        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        settings.mtu = NSNumber(value: mtu)

        let ipv4 = NEIPv4Settings(
          addresses: ["10.77.0.2"], subnetMasks: ["255.255.255.0"])
        ipv4.includedRoutes = [NEIPv4Route.default()]
        settings.ipv4Settings = ipv4

        let ipv6 = NEIPv6Settings(
          addresses: ["fd77:7::2"], networkPrefixLengths: [64])
        ipv6.includedRoutes = [NEIPv6Route.default()]
        settings.ipv6Settings = ipv6

        // hev-socks5-tunnel's mapdns endpoint, as written by Go TunConfig.
        let dns = NEDNSSettings(servers: ["172.19.0.2"])
        dns.matchDomains = [""]
        settings.dnsSettings = dns

        self.setTunnelNetworkSettings(settings) { settingsError in
          if let settingsError = settingsError {
            AkadCoreBinding.stop()
            completionHandler(settingsError)
            return
          }
          self.packetAdapter.start(configPath: configPath) { [weak self] exitError in
            guard let self = self, !self.isStopping else { return }
            self.cancelTunnelWithError(exitError ?? self.tunnelError(
              3, "The packet-to-SOCKS engine stopped unexpectedly."))
          }

          DispatchQueue.global(qos: .userInitiated).asyncAfter(
            deadline: .now() + 1.0
          ) {
            guard self.packetAdapter.isRunning && AkadCoreBinding.running else {
              self.packetAdapter.stop()
              AkadCoreBinding.stop()
              completionHandler(self.tunnelError(
                4, "The packet-to-SOCKS engine did not stay running."))
              return
            }
            // This confirms startup only; physical packet-routing and
            // upstream socket loop-avoidance tests are still required.
            completionHandler(nil)
          }
        }
      } catch {
        self.packetAdapter.stop()
        AkadCoreBinding.stop()
        completionHandler(error)
      }
    }
  }

  override func stopTunnel(
    with reason: NEProviderStopReason,
    completionHandler: @escaping () -> Void
  ) {
    stateLock.lock()
    stopping = true
    stateLock.unlock()

    packetAdapter.stop()
    DispatchQueue.global(qos: .userInitiated).async {
      AkadCoreBinding.stop()
      completionHandler()
    }
  }

  private var isStopping: Bool {
    stateLock.lock()
    defer { stateLock.unlock() }
    return stopping
  }

  private func tunnelError(_ code: Int, _ message: String) -> NSError {
    NSError(domain: "com.akadweb.akadvpn.packet-tunnel", code: code,
      userInfo: [NSLocalizedDescriptionKey: message])
  }
}
