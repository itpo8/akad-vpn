#!/usr/bin/env python3
"""Generate a private, no-Apple-Developer-account IKEv2 profile for iPhone.

Apple's built-in IKEv2 client connects via the iOS VPN settings, not through
AkadVPN's unsigned Flutter app. Requires a real compatible IKEv2 server.
No password or shared secret is written into the profile.
"""
import argparse
import ipaddress
import pathlib
import plistlib
import re
import sys
import uuid


def validate_host(value: str) -> str:
    value = value.strip()
    if not value or len(value) > 253:
        raise ValueError("Provide a valid server DNS hostname or IP address")
    try:
        ipaddress.ip_address(value)
        return value
    except ValueError:
        pass
    if not re.fullmatch(r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*", value):
        raise ValueError("Invalid DNS hostname")
    if "." not in value:
        raise ValueError("Use a full DNS hostname or IP address")
    return value


def make_profile(server: str, remote_id: str, username: str,
                 title: str = "AkadVPN Private IKEv2") -> dict:
    server = validate_host(server)
    remote_id = remote_id.strip()
    username = username.strip()
    if not remote_id or not username:
        raise ValueError("Remote ID and username are required")
    if len(remote_id) > 255 or len(username) > 255 or len(title) > 120:
        raise ValueError("Input is too long")
    payload_id = "com.akadweb.akadvpn.ikev2"
    profile = {
        "PayloadType": "Configuration",
        "PayloadVersion": 1,
        "PayloadIdentifier": payload_id + ".profile",
        "PayloadUUID": str(uuid.uuid4()).upper(),
        "PayloadDisplayName": title,
        "PayloadDescription": "Private IKEv2 VPN connection using the native iOS VPN client. Not the AkadVPN Go Packet Tunnel.",
        "PayloadOrganization": "AkadVPN",
        "PayloadRemovalDisallowed": False,
        "PayloadContent": [{
            "PayloadType": "com.apple.vpn.managed",
            "PayloadVersion": 1,
            "PayloadIdentifier": payload_id + ".vpn",
            "PayloadUUID": str(uuid.uuid4()).upper(),
            "PayloadDisplayName": title,
            "UserDefinedName": title,
            "VPNType": "IKEv2",
            "IKEv2": {
                "RemoteAddress": server,
                "RemoteIdentifier": remote_id,
                "LocalIdentifier": "",
                "AuthenticationMethod": "None",
                "ExtendedAuthEnabled": 1,
                "AuthName": username,
                "DeadPeerDetectionRate": "Medium",
            }
        }],
    }
    return profile


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--server", required=True, help="IKEv2 server hostname or IP")
    parser.add_argument("--remote-id", required=True,
                        help="Expected certificate identity, usually server DNS hostname")
    parser.add_argument("--username", required=True, help="IKEv2 EAP username")
    parser.add_argument("--title", default="AkadVPN Private IKEv2")
    parser.add_argument("--output", default="AkadVPN-Private.mobileconfig")
    args = parser.parse_args()
    try:
        profile = make_profile(args.server, args.remote_id, args.username, args.title)
    except ValueError as exc:
        parser.error(str(exc))
    destination = pathlib.Path(args.output)
    if destination.suffix != ".mobileconfig":
        parser.error("Output must have a .mobileconfig extension")
    if destination.exists():
        parser.error(f"Refusing to overwrite an existing profile: {destination}")
    try:
        with destination.open("xb") as file:
            plistlib.dump(profile, file, fmt=plistlib.FMT_XML, sort_keys=False)
    except OSError as exc:
        print(f"Cannot create profile: {exc}", file=sys.stderr)
        return 1
    print(f"Created {destination}. This is a configuration, not a connected VPN.")
    print("Transfer securely to your iPhone, install under Settings > General > VPN & Device Management.")
    print("A compatible reachable IKEv2 server with a trusted certificate is required.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
