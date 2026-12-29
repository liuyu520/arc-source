#!/usr/bin/env python3
"""Create a local code-signing chain and a matching browser profile for passkeys.

The chain mirrors Apple's layout so the profile reaches AMFI's last gate: a root
carrying Apple's intermediate marker, an intermediate carrying the same marker,
and a leaf carrying Apple's leaf marker plus the Apple certificate policy. Leaf
lifetimes stay under a year because AMFI rejects longer profile-signing
certificates.

A self-signed chain clears every check except `AnchorApple`, which still
requires the anchor to be Apple's. Use this to practise the flow or to inspect a
profile's structure; the passkey panel itself only appears with an Apple-issued
certificate and Apple-issued profile.

Sign in two steps. First build the material, then sign the application with the
printed identity and the generated profile:

    python3 tools/make_passkey_profile.py --output ~/.arc-replica-passkeys
    python3 source/scripts/build_app.py \
        --provisioning-profile ~/.arc-replica-passkeys/passkeys.provisionprofile \
        --signing-identity <printed fingerprint>

The profile-signing leaf has no extended key usage on purpose, so it cannot sign
code; generate or import a second certificate with `critical,codeSigning` for
`codesign`. Keep the root out of the `-T`/`-A` import flags, add its keychain to
the search list (`security list-keychains -d user -s <keychain>`), and grant the
private key with
`security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k <password>
<keychain>`, otherwise `codesign` reports "no identity found".

Trust the root once with `security add-trusted-cert -d -r trustRoot -p basic \
-p codeSign -p ssl -k /Library/Keychains/System.keychain <root>`, otherwise AMFI
reports "signature not trusted". macOS keeps that trust in memory only on
current releases, so re-run the command after a trust daemon restart.
"""
import argparse
from datetime import datetime, timedelta, timezone
import hashlib
from pathlib import Path
import plistlib
import subprocess
import sys

APPLE_ROOT_NAME = ('/CN=Apple Root CA/OU=Apple Certification Authority'
                   '/O=Apple Inc./C=US')
APPLE_WWDR_NAME = ('/CN=Apple Worldwide Developer Relations Certification Authority'
                   '/OU=G5/O=Apple Inc./C=US')
INTERMEDIATE_MARKER = '1.2.840.113635.100.6.2.1'
LEAF_MARKER = '1.2.840.113635.100.4.11'
APPLE_POLICY = '1.2.840.113635.100.5.1'


def run(*command, **keywords):
    return subprocess.run(command, check=True, capture_output=True, **keywords)


def openssl(*arguments):
    return run('openssl', *arguments).stdout


def subject_of(certificate):
    text = run('openssl', 'x509', '-in', str(certificate), '-noout', '-subject', '-nameopt', 'RFC2253')
    return text.stdout.decode().strip()


def key_identifier(certificate):
    text = run('openssl', 'x509', '-in', str(certificate), '-noout', '-text').stdout.decode()
    for line in text.splitlines():
        if 'Subject Key Identifier' in line:
            continue
        stripped = line.strip()
        if stripped.count(':') >= 10 and all(part for part in stripped.split(':')):
            return stripped
    raise SystemExit('Cannot read a subject key identifier.')


def root_configuration(name):
    return f"""\
[req]
distinguished_name=dn
x509_extensions=v3
prompt=no
[dn]
CN={name['CN']}
OU={name['OU']}
O={name['O']}
C={name['C']}
[v3]
basicConstraints=critical,CA:TRUE
keyUsage=critical,keyCertSign,cRLSign
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid:always
certificatePolicies={APPLE_POLICY}
{INTERMEDIATE_MARKER}=ASN1:NULL
"""


def intermediate_configuration(name, root_key_identifier):
    return f"""\
[req]
distinguished_name=dn
prompt=no
[dn]
CN={name['CN']}
OU={name['OU']}
O={name['O']}
C={name['C']}
[v3]
basicConstraints=critical,CA:TRUE,pathlen:0
keyUsage=critical,keyCertSign,cRLSign
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid:always,issuer:always
{INTERMEDIATE_MARKER}=ASN1:NULL
"""


def leaf_configuration(team_identifier):
    return f"""\
[req]
distinguished_name=dn
prompt=no
[dn]
CN=Arc Replica Profile Signing
OU={team_identifier}
O=Arc Replica
[v3]
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid:always,issuer:always
certificatePolicies={APPLE_POLICY}
{LEAF_MARKER}=ASN1:NULL
"""


def write(path, text):
    path.write_text(text)


def certificate(work, name, key, csr, der):
    run('openssl', 'req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', str(key),
        '-out', str(work / f'{name}.pem'), '-days', '3650', '-config', str(work / f'{name}.cnf'))
    run('openssl', 'x509', '-in', str(work / f'{name}.pem'), '-outform', 'DER', '-out', str(der))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--output', type=Path, required=True, help='directory for the generated material')
    parser.add_argument('--team-identifier', default='ARCREPLICA',
                        help='team identifier written into the leaf certificate (default ARCREPLICA)')
    parser.add_argument('--bundle-identifier', default='local.arcreplica.browser')
    parser.add_argument('--display-name', default='Arc Replica')
    parser.add_argument('--root-name', default='Apple Root CA',
                        help='root common name; Apple uses the Apple name so the chain looks familiar')
    parser.add_argument('--intermediate-name',
                        default='Apple Worldwide Developer Relations Certification Authority')
    parser.add_argument('--days', type=int, default=365, help='leaf lifetime, at most 365 days')
    args = parser.parse_args()
    work = args.output.expanduser().resolve()
    work.mkdir(parents=True, exist_ok=True)

    root = work / 'root.pem'
    root_name = {'CN': args.root_name, 'OU': 'Apple Certification Authority',
                 'O': 'Apple Inc.', 'C': 'US'}
    write(work / 'root.cnf', root_configuration(root_name))
    run('openssl', 'req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', str(work / 'root.key'),
        '-out', str(root), '-days', '3650', '-config', str(work / 'root.cnf'))
    root_identifier = key_identifier(root)
    work.joinpath('root.cnf').write_text(
        root_configuration(root_name)
        .replace('authorityKeyIdentifier=keyid:always', f'authorityKeyIdentifier={root_identifier}'))

    intermediate = work / 'intermediate.pem'
    write(work / 'intermediate.cnf', intermediate_configuration(
        {'CN': args.intermediate_name, 'OU': 'G5', 'O': 'Apple Inc.', 'C': 'US'}, root_identifier))
    run('openssl', 'req', '-new', '-newkey', 'rsa:2048', '-nodes', '-keyout', str(work / 'intermediate.key'),
        '-out', str(work / 'intermediate.csr'), '-config', str(work / 'intermediate.cnf'))
    run('openssl', 'x509', '-req', '-in', str(work / 'intermediate.csr'), '-CA', str(root),
        '-CAkey', str(work / 'root.key'), '-CAcreateserial', '-out', str(intermediate),
        '-days', '1825', '-extfile', str(work / 'intermediate.cnf'), '-extensions', 'v3')

    leaf = work / 'leaf.pem'
    write(work / 'leaf.cnf', leaf_configuration(args.team_identifier))
    run('openssl', 'req', '-new', '-newkey', 'rsa:2048', '-nodes', '-keyout', str(work / 'leaf.key'),
        '-out', str(work / 'leaf.csr'), '-config', str(work / 'leaf.cnf'))
    run('openssl', 'x509', '-req', '-in', str(work / 'leaf.csr'), '-CA', str(intermediate),
        '-CAkey', str(work / 'intermediate.key'), '-CAcreateserial', '-out', str(leaf),
        '-days', str(min(args.days, 365)), '-extfile', str(work / 'leaf.cnf'), '-extensions', 'v3')

    leaf_der = openssl('x509', '-in', str(leaf), '-outform', 'DER')
    application_identifier = f'{args.team_identifier}.{args.bundle_identifier}'
    entitlements = {
        'com.apple.application-identifier': application_identifier,
        'com.apple.developer.team-identifier': args.team_identifier,
        'com.apple.developer.web-browser.public-key-credential': True,
    }
    now = datetime.now(timezone.utc)
    profile = {
        'AppIDName': args.display_name,
        'ApplicationIdentifierPrefix': [args.team_identifier],
        'CreationDate': now,
        'ExpirationDate': now + timedelta(days=730),
        'Entitlements': entitlements,
        'IsXcodeManaged': False,
        'Name': f'{args.display_name} Browser Passkeys',
        'Platform': ['OSX'],
        'ProfileDistributionType': 'DIRECT',
        'ProvisionsAllDevices': True,
        'TeamIdentifier': [args.team_identifier],
        'TeamName': args.display_name,
        'TimeToLive': 6570,
        'UUID': hashlib.sha1(str(now.timestamp()).encode()).hexdigest().upper()[:8] + '-0000-4000-8000-000000000000',
        'Version': 1,
    }
    profile['DeveloperCertificates'] = [leaf_der]
    profile_path = work / 'passkeys.provisionprofile'
    write(work / 'profile.plist', plistlib.dumps(profile).decode('utf-8'))
    chain = work / 'chain.pem'
    chain.write_bytes(intermediate.read_bytes() + root.read_bytes())
    run('openssl', 'cms', '-sign', '-binary', '-nodetach', '-in', str(work / 'profile.plist'),
        '-signer', str(leaf), '-inkey', str(work / 'leaf.key'), '-certfile', str(chain),
        '-outform', 'DER', '-out', str(profile_path))
    work.joinpath('entitlements.plist').write_bytes(plistlib.dumps(entitlements))

    fingerprint = run('openssl', 'x509', '-in', str(leaf), '-noout', '-fingerprint', '-sha1'
                      ).stdout.decode().split('=', 1)[1].strip()
    print(f'profile={profile_path}')
    print(f'identity={fingerprint}')
    print(f'root={root}')
    print(f'entitlements={work / "entitlements.plist"}')
    print('The leaf above signs the profile and has no EKU; sign code with a certificate')
    print('that carries critical codeSigning instead.')
    print('Trust the root once, then sign with the identity and profile above:')
    print(f'  sudo security add-trusted-cert -d -r trustRoot -p basic -p codeSign -p ssl '
          f'-k /Library/Keychains/System.keychain {root}')
    sys.stdout.flush()


if __name__ == '__main__':
    main()
