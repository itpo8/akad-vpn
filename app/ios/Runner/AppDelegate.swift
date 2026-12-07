import Flutter
import NetworkExtension
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AkadVPNiOS") {
      AkadVPNiOSBridge.register(with: registrar)
    }
  }
}

/// Native VPN configuration management for privately signed builds.
///
/// IMPORTANT: The packet engine is not yet attached to packetFlow. The extension
/// deliberately rejects startTunnel until that is fixed. Never report a VPN
/// connection as successful merely because the manager exists.
private final class AkadVPNiOSBridge: NSObject {
  private static var activeBridge: AkadVPNiOSBridge?
  private static let providerID = "com.akadweb.akadvpn.PacketTunnel"
  private let channel: FlutterMethodChannel

  private init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "akad_vpn/ios", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterError(code: "BRIDGE_UNAVAILABLE", message: "Bridge is unavailable", details: nil))
        return
      }
      self.handle(call, result: result)
    }
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    activeBridge = AkadVPNiOSBridge(messenger: registrar.messenger())
  }

  private func vpnManager(_ completion: @escaping (NETunnelProviderManager?, Error?) -> Void) {
    NETunnelProviderManager.loadAllFromPreferences { managers, error in
      if let error = error {
        completion(nil, error)
        return
      }
      let configured = managers?.first(where: {
        ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier ==
          Self.providerID
      })
      completion(configured, nil)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "status":
      vpnManager { manager, error in
        DispatchQueue.main.async {
          if let error = error {
            result(self.failure("VPN_STATUS", error))
          } else {
            result([
              "status": self.statusName(manager?.connection.status),
              "configured": manager != nil,
              "engineReady": false,
              "providerBundleIdentifier": Self.providerID
            ] as [String: Any])
          }
        }
      }

    case "prepare", "prepareExperimental":
      let experimental = call.method == "prepareExperimental"
      // This operation requires a provisioning profile with Network Extension
      // capability. A free UI-demo signature is not sufficient.
      vpnManager { existing, loadError in
        if let loadError = loadError {
          DispatchQueue.main.async { result(self.failure("VPN_LOAD", loadError)) }
          return
        }
        let manager = existing ?? NETunnelProviderManager()
        let config = NETunnelProviderProtocol()
        config.providerBundleIdentifier = Self.providerID
        config.serverAddress = "AkadVPN Private"
        config.providerConfiguration = [
          "version": 1,
          "experimentalTun": experimental
        ]
        manager.protocolConfiguration = config
        manager.localizedDescription = experimental ? "AkadVPN Experimental" : "AkadVPN"
        manager.isEnabled = true
        manager.saveToPreferences { saveError in
          if let saveError = saveError {
            DispatchQueue.main.async { result(self.failure("VPN_PROVISIONING", saveError)) }
            return
          }
          manager.loadFromPreferences { reloadError in
            DispatchQueue.main.async {
              if let reloadError = reloadError {
                result(self.failure("VPN_RELOAD", reloadError))
              } else {
                result(["configured": true, "experimentalTun": experimental, "engineReady": false])
              }
            }
          }
        }
      }

    case "connect":
      // Ask the OS to start only a previously provisioned Packet Tunnel. On
      // the present build the provider fails closed with a readable error.
      vpnManager { manager, error in
        DispatchQueue.main.async {
          if let error = error {
            result(self.failure("VPN_LOAD", error))
            return
          }
          guard let manager = manager else {
            result(FlutterError(code: "VPN_NOT_CONFIGURED",
              message: "Call prepare after signing with Network Extension entitlement.",
              details: nil))
            return
          }
          do {
            try manager.connection.startVPNTunnel()
            result(["requested": true, "engineReady": false])
          } catch {
            result(self.failure("VPN_START", error))
          }
        }
      }

    case "disconnect":
      vpnManager { manager, error in
        DispatchQueue.main.async {
          if let error = error {
            result(self.failure("VPN_STOP", error))
          } else {
            manager?.connection.stopVPNTunnel()
            result(nil)
          }
        }
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func failure(_ code: String, _ error: Error) -> FlutterError {
    FlutterError(code: code, message: error.localizedDescription,
      details: (error as NSError).code)
  }

  private func statusName(_ status: NEVPNStatus?) -> String {
    switch status {
    case .connected: return "connected"
    case .connecting: return "connecting"
    case .disconnecting: return "disconnecting"
    case .reasserting: return "reasserting"
    case .invalid: return "invalid"
    default: return "disconnected"
    }
  }
}
