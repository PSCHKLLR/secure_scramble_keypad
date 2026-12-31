import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import release as r


class ReleaseTests(unittest.TestCase):
    def test_exact_version_and_notes(self):
        changes = '## Unreleased\nnext\n## 1.2.3-beta.1\n- feature\n## 1.2.2\nold'
        self.assertEqual(r.notes(changes, '1.2.3-beta.1'), '- feature')
        for bad in ['1.2.3', '1.2.2+foo', '1.2.4']:
            with self.assertRaises(ValueError):
                r.notes(changes, bad)
        for tag in ['v1.2.4', 'v1.2.3/extra', '1.2.3', 'v1.2.3\n']:
            with self.assertRaises(ValueError):
                r.validate_tag(tag, '1.2.3')

    def test_release_dispatch_requires_version_first_and_no_unreleased(self):
        version = '1.2.3'
        good = '## 1.2.3\n- feature\n## 1.2.2\nold'
        for bad in ['## Unreleased\n\n' + good, '## Unreleased\nnext\n' + good,
                    good + '\n## Unreleased\n', '## 1.2.2\nold\n## 1.2.3\n- feature']:
            with self.subTest(changes=bad), self.assertRaisesRegex(ValueError, 'Unreleased|must start'):
                self.release_metadata(bad, 'workflow_dispatch')
            with self.subTest(changes=bad), self.assertRaisesRegex(ValueError, 'Unreleased|must start'):
                self.release_metadata(bad, 'push', 'refs/tags/v1.2.3')
        self.assertEqual(self.release_metadata(good, 'workflow_dispatch'), (version, '- feature'))
        self.assertEqual(self.release_metadata('## Unreleased\nnext\n' + good, 'pull_request'),
                         (version, '- feature'))

    def release_metadata(self, changes, event, ref='refs/heads/trunk'):
        files = {'pubspec.yaml': f'name: {r.PACKAGE}\nversion: 1.2.3\n',
                 'android/build.gradle.kts': 'version = "1.2.3"\n',
                 f'ios/{r.PACKAGE}.podspec': "  s.version = '1.2.3'\n",
                 'CHANGELOG.md': changes}
        with tempfile.TemporaryDirectory() as tmp:
            previous = Path.cwd()
            try:
                r.os.chdir(tmp)
                for path, content in files.items():
                    p = Path(path)
                    p.parent.mkdir(parents=True, exist_ok=True)
                    p.write_text(content)
                with patch.dict(r.os.environ, GITHUB_EVENT_NAME=event, GITHUB_REF=ref):
                    return r.metadata()
            finally:
                r.os.chdir(previous)

    def test_manual_and_pr_cannot_write(self):
        for event in ['pull_request', 'workflow_dispatch']:
            with patch.dict(r.os.environ, GITHUB_EVENT_NAME=event, GITHUB_REPOSITORY=r.REPO,
                            GITHUB_REF='refs/tags/v1.2.3'):
                with self.assertRaises(ValueError):
                    r.require_push('1.2.3')

    def test_prerelease_is_never_latest(self):
        with patch.object(r, 'run') as run:
            r.make_public(7, True)
            self.assertIn('make_latest=false', run.call_args.args)
            self.assertIn(f'repos/{r.REPO}/releases/7', run.call_args.args)

    def test_invalid_uploaded_bytes_keep_draft_private(self):
        draft = {'id': 7, 'draft': True, 'body': 'notes', 'prerelease': False}
        with tempfile.TemporaryDirectory() as tmp:
            asset = Path(tmp) / 'asset'
            asset.write_bytes(b'expected')
            with patch.object(r, 'find_release', return_value=draft), \
                 patch.object(r, 'upload_asset'), \
                 patch.object(r, 'asset_bytes', side_effect=[None, b'corrupt']), \
                 patch.object(r, 'make_public') as publish:
                with self.assertRaises(ValueError):
                    r.finish('v1.2.3', 'notes', [asset])
                publish.assert_not_called()

    def test_registry_retry_is_bounded(self):
        with patch.object(r, 'lookup', return_value=None) as get, patch.object(r.time, 'sleep'):
            with self.assertRaises(TimeoutError):
                r.wait_for_version('1.2.3')
            self.assertEqual(get.call_count, 12)

    def test_wrong_digest_stops_release(self):
        with self.assertRaises(ValueError):
            r.verify_archive(b'wrong', '0' * 64)

    def test_registry_failure_does_not_trigger_upload(self):
        with patch.object(r, 'lookup', side_effect=OSError), patch.object(r, 'run') as run:
            with self.assertRaises(OSError):
                r.publish_once('1.2.3')
            run.assert_not_called()

    def test_propagation_lag_does_not_upload_again(self):
        index = b'{"name":"secure_scramble_keypad","versions":[{"version":"1.2.3"}]}'
        with patch.object(r, 'fetch', return_value=index), patch.object(r, 'lookup', return_value=None), patch.object(r, 'run') as run:
            r.publish_once('1.2.3')
            run.assert_not_called()

    def test_retry_after_publication_and_partial_upload(self):
        with patch.object(r, 'fetch', return_value=b'{"name":"secure_scramble_keypad","versions":[]}'), \
             patch.object(r, 'lookup', side_effect=[None, {'version': '1.2.3'}]), patch.object(r, 'run') as run:
            r.publish_once('1.2.3')
            r.publish_once('1.2.3')
            run.assert_called_once_with('flutter', 'pub', 'publish', '--force')

        assets = {}
        draft = {'id': 7, 'draft': True, 'body': 'notes', 'prerelease': True, 'tag_name': 'v1.2.3-rc.1'}
        with tempfile.TemporaryDirectory() as tmp:
            files = [Path(tmp) / name for name in ['archive.tar.gz', 'archive.tar.gz.sha256']]
            for f in files:
                f.write_bytes(f.name.encode())

            def upload(tag, path):
                if assets:
                    raise OSError('interrupted')
                assets[path.name] = path.read_bytes()

            with patch.object(r, 'find_release', side_effect=[None, draft, draft, draft, draft, draft]), \
                 patch.object(r, 'create_draft') as create, patch.object(r, 'make_public') as publish, \
                 patch.object(r, 'asset_bytes', side_effect=lambda _, name: assets.get(name)), \
                 patch.object(r, 'upload_asset', side_effect=upload) as send:
                with self.assertRaises(OSError):
                    r.finish('v1.2.3-rc.1', 'notes', files)
                publish.assert_not_called()
                assets[files[0].name] = b'conflict'
                with self.assertRaises(ValueError):
                    r.finish('v1.2.3-rc.1', 'notes', files)
                publish.assert_not_called()
                assets[files[0].name] = files[0].read_bytes()
                send.side_effect = lambda _, p: assets.update({p.name: p.read_bytes()})
                r.finish('v1.2.3-rc.1', 'notes', files)
                create.assert_called_once()
                publish.assert_called_once_with(7, True)
                self.assertEqual(send.call_count, 3)
