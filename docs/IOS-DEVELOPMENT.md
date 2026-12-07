# AkadVPN iOS — private VPN build status

AkadVPN is a private iOS development project, **not an operational VPN yet**. No App Store publication is required for private testing, but Apple's Network Extension entitlement must still be present in the provisioning profile for a packet tunnel to run.

## Implemented and compiled

- Flutter iOS investor demo, separate from the operational VPN target
- Native `NEPacketTunnelProvider` extension target, App Group and entitlements
- Go mobile core compiled as an iOS XCFramework and linked to the extension
- Swift Go-core lifecycle bridge (`MobileStart`, `MobileStop`, `MobileRunning`)
- Native `NETunnelProviderManager` provisioning and OS status/start/stop requests
- Opt-in diagnostics page (`--dart-define=AKAD_PRIVATE_VPN=true`)
- An unsigned private VPN build pipeline (`.github/workflows/ios-private-vpn.yml`) containing the actual extension; it is **not signable with arbitrary self-issued certificates** on an ordinary non-jailbroken iPhone

## Required before declaring a functioning VPN

1. **Packet ingress/egress:** Implement a bidirectional packet adapter between Apple's `NEPacketTunnelFlow.readPackets/writePackets` and an iOS-compatible tun2socks engine. The Android path uses hev-socks5-tunnel on a TUN file descriptor; that cannot simply be substituted with Apple's packetFlow.
2. **Protected upstream:** Ensure the Go proxy core's outbound sockets do not traverse the same VPN route (no infinite loop). Design and test routing/exclusion for real device operation.
3. **Routes and DNS:** Apply `NEPacketTunnelNetworkSettings` only after a working packet adapter and proxy route exist; test IPv4 and IPv6, DNS, MTU, sleep/wake, and failure recovery.
4. **Connection lifecycle:** Start the engine after native profile authorization, verify actual end-to-end traffic, and shut down safely. Currently the provider returns a failure from `startTunnel` and this is intentional.
5. **Apple-issued provisioning:** Sign both Runner and the Packet Tunnel extension with profiles carrying their respective registered identifiers, App Group and Network Extension capabilities. Personal Team free certificates typically do not include the needed packet-tunnel-provider entitlement.

## Private signing and installation

Private means **no App Store listing is necessary**. It does **not** eliminate Apple's entitlements or provisioning requirements. A regular Sideloadly/Apple ID UI demo may install, but a working `NEPacketTunnelProvider` is not guaranteed to sign or launch using that method.

Check the final signed entitlements with `codesign -d --entitlements :- <binary>` and verify `com.apple.developer.networking.networkextension` includes `packet-tunnel-provider` on both eligible targets. Never commit signing keys, Apple IDs, passwords or provisioning files to this repository.

## Safety

Do not change the provider to report connected before verified packet flow. Incorrect route settings can black-hole the user's phone traffic.

References: [Apple Packet Tunnel Provider](https://developer.apple.com/documentation/NetworkExtension/NEPacketTunnelProvider), [Apple Configuring Network Extensions](https://developer.apple.com/documentation/xcode/configuring-network-extensions), [Flutter iOS deployment](https://docs.flutter.dev/deployment/ios).
