import contextlib
import datetime as dt
import io
import json
from pathlib import Path
import plistlib
import unittest
from unittest.mock import patch

import prepare


class ProvisioningChecks(unittest.TestCase):
    def setUp(self):
        self.certificate = b'synthetic-fixture'
        self.bundle = next(iter(prepare.IDS))
        self.team = 'EXAMPLE'
        self.ident = self.team + '.' + self.bundle
        self.plist = {
            'TeamIdentifier': [self.team],
            'DeveloperCertificates': [self.certificate],
            'ExpirationDate': dt.datetime(2100, 1, 1),
            'Entitlements': {'application-identifier': self.ident, 'beta-reports-active': True},
        }

    def check(self):
        prepare.check_profile(plistlib.dumps(self.plist), self.team, self.bundle, self.certificate)

    def test_profile_constraints(self):
        self.check()
        for key, value in [('DeveloperCertificates', []), ('TeamIdentifier', []),
                           ('ProvisionedDevices', []), ('ProvisionsAllDevices', True),
                           ('ExpirationDate', dt.datetime(2000, 1, 1))]:
            with self.subTest(key=key), patch.dict(self.plist, {key: value}), self.assertRaises(SystemExit):
                self.check()
        for key, value in [('application-identifier', self.ident + '.widget'),
                           ('beta-reports-active', False), ('get-task-allow', True)]:
            with self.subTest(key=key), patch.dict(self.plist['Entitlements'], {key: value}), self.assertRaises(SystemExit):
                self.check()

    def test_no_overwrite(self):
        with patch.object(prepare, 'run') as launch, contextlib.redirect_stdout(io.StringIO()):
            prepare.install('APP_PROFILE_B64', b'', {'APP_PROFILE_B64'})
            launch.assert_not_called()
            with self.assertRaises(SystemExit):
                prepare.install('UNKNOWN', b'', set())
            launch.assert_not_called()

    def test_scope(self):
        for rule in [{'type': 'tag', 'name': 'main'}, {'type': 'branch', 'name': '*'}]:
            result = json.dumps({'total_count': 1, 'branch_policies': [rule]})
            with patch.object(prepare, 'run', return_value=result), self.assertRaises(SystemExit):
                prepare.environment()

    def test_store_listing(self):
        listing = json.loads(Path(__file__).with_name('metadata.json').read_text())
        self.assertEqual(set(prepare.IDS), {listing['bundleId'], listing['widgetBundleId']})
        for entry in listing['localizations'].values():
            for key, maximum in [('name', 30), ('subtitle', 30), ('description', 4000)]:
                self.assertLessEqual(len(entry[key]), maximum)
            self.assertLessEqual(len(entry['keywords'].encode()), 100)
