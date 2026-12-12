"""Use an already authenticated asc and gh on a trusted release host.
No credential arguments, local key exports, deletions or profile replacement.
"""
from __future__ import annotations
import argparse
import base64
import datetime as dt
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys


REPO = 'Kzggzk/KTimeline-iOS'
ENVIRONMENT = 'testflight'
IDS = {'com.kzg.ktimeline': ('K Timeline', 'APP_PROFILE_B64'),
       'com.kzg.ktimeline.widget': ('K Timeline Widget', 'WIDGET_PROFILE_B64')}
REQUIRED = {'DISTRIBUTION_P12_B64', 'DISTRIBUTION_P12_PASSWORD',
            'APPLE_TEAM_ID', 'ASC_KEY_ID', 'ASC_ISSUER_ID', 'ASC_PRIVATE_KEY_B64'}


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def run(args, payload=None):
    env = os.environ.copy()
    for key in ('GH_DEBUG', 'ASC_DEBUG', 'ASC_TRACE', 'DEBUG', 'GH_HOST'):
        env.pop(key, None)
    env.update(ASC_BYPASS_KEYCHAIN='1', ASC_NO_UPDATE='1', GH_HOST='github.com',
               GH_PROMPT_DISABLED='1', GH_NO_UPDATE_NOTIFIER='1')
    try:
        r = subprocess.run(args, input=payload or b'', capture_output=True,
                           timeout=90, env=env, check=False)
    except (OSError, subprocess.TimeoutExpired):
        raise SystemExit('Required CLI unavailable or request timed out. Recheck state before retry.')
    require(r.returncode == 0, 'Command did not complete: ' + ' '.join(args[:3]) +
            '. Check authentication and permissions privately.')
    return r.stdout


def parse(raw):
    try:
        return json.loads(raw)
    except (TypeError, ValueError):
        raise SystemExit('Unexpected response. No raw response was logged.')


def asc(*args):
    obj = parse(run(['asc', *args, '--output', 'json']))
    if isinstance(obj, dict):
        obj = obj.get('data', obj.get('items', obj))
    items = [obj] if isinstance(obj, dict) else obj
    require(isinstance(items, list) and all(isinstance(row, dict) and row.get('id')
            and isinstance(row.get('attributes'), dict) for row in items),
            'Unsupported asc object format. Check CLI version.')
    return items


def single(rows, label):
    require(len(rows) == 1, 'Expected exactly one ' + label + '.')
    return rows[0]


def future(value):
    try:
        return dt.datetime.fromisoformat(value.replace('Z', '+00:00')) > dt.datetime.now(dt.timezone.utc)
    except (TypeError, ValueError, AttributeError):
        return False


def check_profile(raw, team, bundle, cert):
    begin = raw.find(b'<?xml')
    end = raw.find(b'</plist>', begin)
    require(begin >= 0 and end > begin, 'No embedded profile plist.')
    doc = plistlib.loads(raw[begin:end + 8])
    e = doc.get('Entitlements', {})
    require(e.get('application-identifier') == team + '.' + bundle
            and team in doc.get('TeamIdentifier', [])
            and doc.get('ExpirationDate') > dt.datetime.now(dt.timezone.utc).replace(tzinfo=None)
            and cert in doc.get('DeveloperCertificates', [])
            and e.get('beta-reports-active') is True and not e.get('get-task-allow')
            and not doc.get('ProvisionsAllDevices') and 'ProvisionedDevices' not in doc,
            'Profile does not match this team, certificate, bundle or distribution type.')


def environment():
    args = ['gh', 'api', f'repos/{REPO}/environments/{ENVIRONMENT}/deployment-branch-policies']
    rules = parse(run(args))
    policy = single(rules.get('branch_policies', []), 'allowed deployment branch')
    require(rules.get('total_count') == 1 and policy.get('name') == 'main'
            and policy.get('type') == 'branch', 'Restrict testflight to main first.')
    items = parse(run(['gh', 'secret', 'list', '-R', REPO, '--env', ENVIRONMENT, '--json', 'name']))
    return {item['name'] for item in items}


def install(name, data, existing):
    require(name in {'APP_PROFILE_B64', 'WIDGET_PROFILE_B64', 'ASC_APP_ID'}, 'Unexpected secret name.')
    if name in existing:
        print(name, 'already set, preserving.')
        return
    run(['gh', 'secret', 'set', name, '-R', REPO, '--env', ENVIRONMENT], data)
    print(name, 'set.')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--apply', action='store_true')
    parser.add_argument('--team', required=True, help='Expected team ID for the existing distribution identity')
    parser.add_argument('--certificate-id', required=True, help='Existing distribution certificate resource ID')
    args = parser.parse_args()
    require(bool(re.fullmatch('[A-Z0-9]{10}', args.team)), 'Invalid team.')
    require(bool(re.fullmatch('[A-Za-z0-9-]+', args.certificate_id)), 'Invalid certificate reference.')
    require(Path.cwd().is_relative_to(Path('/home/ubuntu/ios-factory/ktimeline')),
            'Use the isolated ktimeline release directory.')
    existing = environment()
    require(REQUIRED <= existing, 'Provide existing distribution and App Store Connect secrets in testflight first.')
    record = single(asc('certificates', 'view', '--id', args.certificate_id), 'certificate')
    ca = record['attributes']
    require(record['id'] == args.certificate_id and ca.get('certificateType') in {'DISTRIBUTION', 'IOS_DISTRIBUTION'}
            and future(ca.get('expirationDate')), 'Matching active Apple distribution certificate required.')
    cert = base64.b64decode(ca['certificateContent'], validate=True)
    subject = run(['openssl', 'x509', '-inform', 'DER', '-noout', '-subject', '-nameopt', 'RFC2253'], cert)
    require(re.search(rb'(?:^|[, ])OU=' + args.team.encode() + rb'(?:,|$)', subject),
            'Certificate does not match expected developer team.')
    for bundle, (title, secret) in IDS.items():
        items = asc('bundle-ids', 'list', '--identifier', bundle)
        exact = [item for item in items if item['attributes'].get('identifier') == bundle]
        if not exact and not items:
            if not args.apply:
                print('Would register', bundle)
                continue
            exact = asc('bundle-ids', 'create', '--identifier', bundle, '--name', title, '--platform', 'IOS')
        ident = single(exact, 'iOS identifier')
        require(ident['attributes'].get('identifier') == bundle
                and ident['attributes'].get('platform') in {'IOS', 'UNIVERSAL'}, 'Identifier mismatch.')
        if secret in existing:
            print(bundle, 'already has a protected profile entry. Signing will validate it.')
            continue
        label = title + ' App Store ' + args.certificate_id
        records = asc('profiles', 'list', '--name', label, '--profile-type', 'IOS_APP_STORE')
        if not records:
            if not args.apply:
                print('Would issue', bundle)
                continue
            records = asc('profiles', 'create', '--name', label, '--profile-type', 'IOS_APP_STORE',
                          '--bundle', ident['id'], '--certificate', args.certificate_id)
        obj = single(records, 'profile')
        data = single(asc('profiles', 'view', '--id', obj['id']), 'profile')['attributes']
        require(data.get('profileState') == 'ACTIVE' and data.get('profileType') == 'IOS_APP_STORE'
                and data.get('name') == label, 'Active app-specific profile required.')
        raw = base64.b64decode(data['profileContent'], validate=True)
        check_profile(raw, args.team, bundle, cert)
        if args.apply:
            install(secret, base64.b64encode(raw), existing)
        else:
            print('Profile verified for', bundle)
    if args.apply:
        rows = asc('apps', 'list', '--bundle-id', 'com.kzg.ktimeline')
        if not rows:
            print('App record pending. Create it in App Store Connect and rerun to bind it.')
            return
        item = single(rows, 'app')
        require(item['attributes'].get('bundleId') == 'com.kzg.ktimeline'
                and re.fullmatch('[0-9]+', item['id']), 'App Store Connect record mismatch.')
        install('ASC_APP_ID', item['id'].encode(), existing)


if __name__ == '__main__':
    os.umask(0o077)
    try:
        main()
    except Exception:
        sys.exit('Stopped before further changes. Check asc and gh privately, then rerun read-only.')
