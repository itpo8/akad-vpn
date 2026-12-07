# AkadVPN on iPhone without Apple Developer Program

**Status:** This provides an Apple-supported route to a **real IKEv2 VPN connection**, without an App Store listing or Apple Developer Program membership. It is **not** the existing proprietary Go/Firefox/Mozilla proxy tunnel: an IKEv2-capable server must be provisioned separately. No app can gain the `NEPacketTunnelProvider` entitlement through an arbitrary or self-signed certificate on a normal iPhone.

## Option A: Set up a real native VPN directly in iOS

You need a reachable **IKEv2/IPsec server** which accepts EAP username/password, provides a valid server certificate, and permits UDP 500/4500. A normal HTTPS/SOCKS5/VLESS/Trojan server is **not** an IKEv2 endpoint. Ensure the server is operated by you or a trusted party; this workflow does not provide VPN service or free servers.

Run with Python 3 (on Windows or other computer; no developer account or Mac required):

```powershell
python scripts/create-ios-ikev2-profile.py --server vpn.example.com --remote-id vpn.example.com --username my-ikev2-user --output AkadVPN-Private.mobileconfig
```

Replace the example host, remote ID and username with those supplied by your real IKEv2 server. Do **not** embed a password or private key in a profile you share.

Transfer the resulting `.mobileconfig` file to the iPhone using a trusted method (for example AirDrop from a Mac or serving it from a trusted private HTTPS download page). Open the file on the device and follow Settings → General → VPN & Device Management → Profile Downloaded → Install. Verify the profile details before accepting. A configuration profile may show an 'unsigned profile' warning; never install unknown/untrusted profiles.

Then open Settings → VPN, select the newly installed **AkadVPN Private IKEv2** configuration, and enter the EAP password when prompted. Toggle VPN on. Verify actual connectivity and public IP routing using a trusted diagnostics site. If an IKEv2 certificate mismatch appears, stop: the server's certificate identity must match the configured Remote ID, and the certificate must be trusted.

Alternatively configure the same values manually in Settings → General → VPN & Device Management → VPN → Add VPN Configuration → IKEv2; fill Description, Server, Remote ID, Local ID (when needed), User Authentication, Username, Password. iOS Settings wording may differ by version.

## Option B: Keep the AkadVPN-branded demo app alongside native VPN

The **AkadVPN iOS investor demo** remains independently installable via free Apple ID personal signing. The *actual* IKEv2 session is managed by iOS Settings, not started from the unsigned demo app. Its connect button **must not** claim to establish the connection or show fake transfer statistics.

## Caveats

- Apple ID free signing never guarantees Packet Tunnel entitlements; a functioning custom Go packet engine and `NEPacketTunnelProvider` would still need Apple-issued network extension provisioning.
- Native IKEv2 is a **different protocol**. The preexisting AkadVPN Go transport and proxy configuration cannot simply be pasted into this script.
- VPN connectivity through some restrictive networks may fail because UDP 500/4500 or IKEv2 can be blocked. This does not imply the profile is invalid.
- A server cannot be provisioned without having its host, its certificate/identity, and authenticated credentials. The example `vpn.example.com` is documentation only, **not a live server**.

## Sources

- Apple developer device management VPN payload: https://developer.apple.com/documentation/devicemanagement/vpn
- Apple VPN management schema: https://github.com/apple/device-management/blob/release/mdm/profiles/com.apple.vpn.managed.yaml
- Apple packet tunnel entitlement requirement: https://developer.apple.com/documentation/NetworkExtension/NEPacketTunnelProvider
- strongSwan Apple IKEv2 profiles: https://docs.strongswan.org/docs/latest/interop/appleIkev2Profile.html
