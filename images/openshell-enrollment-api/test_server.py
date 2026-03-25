import os
import sys
import unittest


sys.path.insert(0, os.path.dirname(__file__))

import server  # noqa: E402


class HelpersTest(unittest.TestCase):
    def test_slugify(self):
        self.assertEqual(server.slugify("Tim's Laptop"), "tim-s-laptop")

    def test_build_common_name(self):
        common_name = server.build_common_name("b8b2d49c-ed01", "Tim Laptop")
        self.assertEqual(common_name, "tim-laptop.b8b2d49c-ed01.openshell-client.cancilico.dev")

    def test_build_uri_san(self):
        uri_san = server.build_uri_san("user-123", "MacBook Pro")
        self.assertEqual(uri_san, "spiffe://cancilico.dev/openshell/user/user-123/device/macbook-pro")

    def test_clamp_ttl_hours(self):
        self.assertEqual(server.clamp_ttl_hours(None, 720, 2160), 720)
        self.assertEqual(server.clamp_ttl_hours(9999, 720, 2160), 2160)
        self.assertEqual(server.clamp_ttl_hours(1, 720, 2160), 1)

    def test_extract_identity_rejects_machine_identities(self):
        with self.assertRaises(PermissionError):
            server.extract_identity_from_headers(
                {
                    "X-User-Id": "openshell-agent",
                    "X-User-Email": "openshell-agent@m2m",
                }
            )

    def test_extract_identity_accepts_browser_identity(self):
        identity = server.extract_identity_from_headers(
            {
                "X-User-Id": "user-123",
                "X-User-Email": "tim@cancilico.dev",
                "X-User-Name": "Tim",
            }
        )
        self.assertEqual(identity.user_id, "user-123")
        self.assertEqual(identity.email, "tim@cancilico.dev")
        self.assertEqual(identity.display_name, "Tim")

    def test_pkce_challenge(self):
        verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        challenge = server.pkce_challenge_from_verifier(verifier)
        self.assertEqual(challenge, "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")

    def test_normalize_redirect_uri(self):
        uri = server.normalize_redirect_uri("http://127.0.0.1:43123/callback?foo=bar")
        self.assertEqual(uri, "http://127.0.0.1:43123/callback?foo=bar")

    def test_normalize_redirect_uri_rejects_non_loopback(self):
        with self.assertRaises(ValueError):
            server.normalize_redirect_uri("https://example.com/callback")


if __name__ == "__main__":
    unittest.main()
