"""Check signing identity selection with fixture certificates."""
from datetime import datetime
import hashlib
import unittest

from build_app import APP_ID_ENTITLEMENT, PASSKEY_ENTITLEMENT, TEAM_ENTITLEMENT, passkey_entitlements, select_signer


class PasskeySigningTests(unittest.TestCase):
    def setUp(self):
        self.bundle = 'local.example.browser'
        self.claims = {
            APP_ID_ENTITLEMENT: 'PREFIX.' + self.bundle,
            TEAM_ENTITLEMENT: 'TEAM',
            PASSKEY_ENTITLEMENT: True,
        }
        self.profile = {
            'Platform': ['OSX'], 'ExpirationDate': datetime(2099, 1, 1),
            'TeamIdentifier': ['TEAM'], 'ApplicationIdentifierPrefix': ['PREFIX'],
            'Entitlements': {**self.claims, 'keychain-access-groups': ['PREFIX.*']},
            'DeveloperCertificates': [b'fixture certificate'],
        }

    def test_exact_id_and_only_required_claims(self):
        self.assertEqual(passkey_entitlements(self.profile, self.bundle), self.claims)

    def test_wildcard_is_expanded_using_the_app_id_prefix(self):
        self.profile['Entitlements'][APP_ID_ENTITLEMENT] = 'PREFIX.local.example.*'
        self.assertEqual(passkey_entitlements(self.profile, self.bundle), self.claims)

    def test_invalid_profile_is_rejected(self):
        for changes in [{'Platform': ['iOS']}, {'ExpirationDate': datetime(2000, 1, 1)},
                        {'TeamIdentifier': ['OTHER']}, {'ApplicationIdentifierPrefix': ['OTHER']}]:
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                passkey_entitlements({**self.profile, **changes}, self.bundle)

    def test_wrong_app_or_missing_capability_is_rejected(self):
        for key, value in [(APP_ID_ENTITLEMENT, 'PREFIX.other.app'), (APP_ID_ENTITLEMENT, 'PREFIX.other.*'),
                           (PASSKEY_ENTITLEMENT, False), (PASSKEY_ENTITLEMENT, None)]:
            allowed = {**self.claims, key: value}
            if value is None:
                del allowed[key]
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                passkey_entitlements({**self.profile, 'Entitlements': allowed}, self.bundle)

    def test_only_an_identity_listed_in_the_profile_is_selected(self):
        fingerprint = hashlib.sha1(b'fixture certificate').hexdigest()
        other = '  1) ' + '0' * 40 + ' "unrelated identity"\n'
        local = other + f'  2) {fingerprint} "matching identity"\n'
        self.assertEqual(select_signer(local, profile=self.profile), fingerprint.upper())
        for identities in (other, '0 valid identities found'):
            with self.subTest(identities=identities), self.assertRaises(ValueError):
                select_signer(identities, profile=self.profile)

    def test_explicit_team_identity_with_or_without_a_profile(self):
        first, second = '0' * 40, hashlib.sha1(b'fixture certificate').hexdigest()
        local = f'  1) {first} "same name"\n  2) {second} "same name"\n'
        self.assertEqual(select_signer(local, fingerprint=second), second.upper())
        self.assertEqual(select_signer(local, profile=self.profile, fingerprint=second), second.upper())
        with self.assertRaises(ValueError):
            select_signer(local, profile=self.profile, fingerprint=first)

    def test_missing_identity_does_not_fall_back_to_another_signer(self):
        local = '  1) ' + '0' * 40 + ' "a valid identity"'
        for value in (None, '', '-', 'a valid identity', 'f' * 40):
            with self.subTest(value=value), self.assertRaises(ValueError):
                select_signer(local, fingerprint=value)
