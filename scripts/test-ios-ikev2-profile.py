#!/usr/bin/env python3
"""Unit tests for native iOS IKEv2 configuration profile creation."""
import importlib.util
import pathlib
import plistlib
import unittest

SCRIPT = pathlib.Path(__file__).with_name("create-ios-ikev2-profile.py")
spec = importlib.util.spec_from_file_location("akad_ikev2", SCRIPT)
module = importlib.util.module_from_spec(spec)
assert spec.loader
spec.loader.exec_module(module)


class ProfileTests(unittest.TestCase):
    def test_correct_native_vpn_payload(self):
        profile = module.make_profile(
            "vpn.example.com", "vpn.example.com", "private-user")
        clone = plistlib.loads(plistlib.dumps(profile))
        item = clone["PayloadContent"][0]
        self.assertEqual(item["PayloadType"], "com.apple.vpn.managed")
        self.assertEqual(item["VPNType"], "IKEv2")
        ike = item["IKEv2"]
        self.assertEqual(ike["RemoteAddress"], "vpn.example.com")
        self.assertEqual(ike["RemoteIdentifier"], "vpn.example.com")
        self.assertEqual(ike["AuthName"], "private-user")
        self.assertEqual(ike["ExtendedAuthEnabled"], 1)
        self.assertEqual(ike["AuthenticationMethod"], "None")
        self.assertNotIn("AuthPassword", ike)
        self.assertNotIn("Password", ike)
        self.assertFalse(clone["PayloadRemovalDisallowed"])

    def test_ip_accepted_and_invalid_host_rejected(self):
        self.assertEqual(module.validate_host("203.0.113.7"), "203.0.113.7")
        for host in ("", "server bad", "https://vpn.example.com/path",
                     "-invalid.example", "vpn.example.com:500"):
            with self.subTest(host=host):
                with self.assertRaises(ValueError):
                    module.validate_host(host)

    def test_empty_identity_rejected(self):
        with self.assertRaises(ValueError):
            module.make_profile("vpn.example.com", "", "username")
        with self.assertRaises(ValueError):
            module.make_profile("vpn.example.com", "vpn.example.com", "")


if __name__ == "__main__":
    unittest.main()
