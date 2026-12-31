"""Release gates for secure_scramble_keypad. Run from the checkout root."""
import hashlib
import io
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tarfile
import tempfile
import time
from urllib.error import HTTPError, URLError
from urllib.request import urlopen

PACKAGE = 'secure_scramble_keypad'
REPO = f'PSCHKLLR/{PACKAGE}'
API = f'https://pub.dev/api/packages/{PACKAGE}'
VERSION = r'(?:0|[1-9][0-9]*)'
SEMVER = rf'{VERSION}\.{VERSION}\.{VERSION}(?:-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?'


def run(*args, **kwargs):
    subprocess.run(args, check=True, **kwargs)


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def check(ok, message):
    if not ok:
        raise ValueError(message)


def notes(changes, version):
    sections = re.split(r'^## +', changes, flags=re.M)[1:]
    matches = [s.partition('\n')[2].strip() for s in sections
               if s.partition('\n')[0].strip() == version]
    check(len(matches) == 1 and matches[0], 'Expected one nonempty changelog entry')
    return matches[0]


def validate_tag(tag, version):
    check(tag == 'v' + version and re.fullmatch(SEMVER, version), 'Tag/version mismatch')


def require_push(version):
    check(os.environ.get('GITHUB_EVENT_NAME') == 'push' and
          os.environ.get('GITHUB_REF') == f'refs/tags/v{version}' and
          os.environ.get('GITHUB_REPOSITORY') == REPO, 'Expected a release tag push')


def metadata():
    spec = Path('pubspec.yaml').read_text()
    check(re.findall(r'^name: (.+)$', spec, re.M) == [PACKAGE], 'Unexpected package')
    check(not re.search(r'^publish_to:', spec, re.M), 'Expected default pub.dev registry')
    versions = re.findall(r'^version: (.+)$', spec, re.M)
    check(len(versions) == 1, 'Expected one package version')
    version = versions[0]
    validate_tag(f'v{version}', version)
    for path, pattern in [('android/build.gradle.kts', r'^version = "([^"]+)"'),
                          (f'ios/{PACKAGE}.podspec', r"^ +s\.version += '([^']+)'")]:
        check(re.findall(pattern, Path(path).read_text(), re.M) == [version], path)
    changes = Path('CHANGELOG.md').read_text()
    body = notes(changes, version)
    ref = os.environ.get('GITHUB_REF', '')
    if ref.startswith('refs/tags/') or os.environ.get('GITHUB_EVENT_NAME') == 'workflow_dispatch':
        headings = re.findall(r'^## +([^\n]+)$', changes, re.M)
        check(not any(h.strip().casefold() == 'unreleased' for h in headings),
              'Remove the Unreleased heading before tagging a release')
        check(changes.lstrip().startswith(f'## {version}\n'),
              'Release changelog must start with the package version')
    if ref.startswith('refs/tags/'):
        validate_tag(ref.removeprefix('refs/tags/'), version)
        run('git', 'merge-base', '--is-ancestor', 'HEAD', 'origin/main')
        sha = output('git', 'rev-parse', 'HEAD')
        check(sha == os.environ['GITHUB_SHA'], 'Wrong checkout')
        refs = output('git', 'ls-remote', 'origin', ref, ref + '^{}')
        remote = {line.split()[1]: line.split()[0] for line in refs.splitlines()}
        check(remote.get(ref + '^{}', remote.get(ref)) == sha, 'Missing or moved tag')
    print('Validated', PACKAGE, version)
    return version, body


def package_files():
    tracked = set(output('git', 'ls-files').splitlines())
    excluded = set(output('git', 'ls-files', '-ci', '--exclude-from=.pubignore').splitlines())
    return {name for name in tracked - excluded
            if not any(part.startswith('.') for part in Path(name).parts)
            and name != 'example/pubspec.lock'}


def preflight():
    # Keep verbose output (including local paths and network traces) out of CI logs.
    result = subprocess.run(['flutter', 'pub', 'publish', '--dry-run', '-v'],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    check(result.returncode == 0 and 'Package has 0 warnings.' in result.stdout,
          'Run flutter pub publish --dry-run locally to inspect errors or warnings')
    selected = set()
    for line in result.stdout.split('Creating .tar.gz stream containing:')[-1].splitlines()[1:]:
        if not line.startswith('    | /'):
            break
        path = Path(line[6:])
        if path.is_file():
            check(not path.is_symlink(), 'Unexpected symlink')
            selected.add(str(path.relative_to(Path.cwd())))
    expected = package_files()
    check(selected == expected, f'Unexpected package selection: {selected ^ expected}')
    run('git', 'diff', '--exit-code', 'HEAD')
    print('Zero warnings. Verified package selection:', len(selected), 'files')


def fetch(url):
    with urlopen(url, timeout=30) as response:
        return response.read()


def lookup(version):
    try:
        data = json.loads(fetch(f'{API}/versions/{version}'))
    except HTTPError as error:
        if error.code == 404:
            return None
        raise
    check(data['version'] == version and data['pubspec']['name'] == PACKAGE,
          'Unexpected pub.dev response')
    return data


def publish_once(version):
    if lookup(version) is None:
        # A stale version endpoint must not turn a retry into another upload.
        index = json.loads(fetch(API))
        check(index['name'] == PACKAGE, 'Unregistered package')
        if any(item['version'] == version for item in index['versions']):
            print('Version already listed. Waiting for registry propagation.')
            return
        run('flutter', 'pub', 'publish', '--force')
    else:
        print('Already published. Continuing with byte verification.')


def wait_for_version(version):
    for attempt in range(12):
        try:
            data = lookup(version)
            if data:
                return data
        except (URLError, TimeoutError):
            pass
        if attempt < 11:
            time.sleep(10)
    raise TimeoutError('Version unavailable on pub.dev')


def verify_archive(data, digest):
    check(hashlib.sha256(data).hexdigest() == digest, 'Archive checksum mismatch')
    expected = package_files()
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz') as archive:
        for member in archive:
            if member.isdir():
                continue
            name = member.name.removeprefix('./')
            check(member.isfile() and name in expected, f'Unexpected file: {name}')
            expected.remove(name)
            check(archive.extractfile(member).read() == Path(name).read_bytes(),
                  f'Content mismatch: {name}')
    check(not expected, f'Missing files: {expected}')


def download(version, folder):
    record = wait_for_version(version)
    archive = folder / f'{PACKAGE}-{version}.tar.gz'
    check(record['archive_url'] == f'https://pub.dev/api/archives/{archive.name}',
          'Unexpected archive URL')
    data = fetch(record['archive_url'])
    digest = record['archive_sha256']
    verify_archive(data, digest)
    archive.write_bytes(data)
    checksum = folder / (archive.name + '.sha256')
    checksum.write_text(f'{digest}  {archive.name}\n')
    print('Verified registry archive against checkout:', digest)
    return [archive, checksum]


def consumer(version, folder):
    (folder / 'pubspec.yaml').write_text(
        "name: clean_consumer\npublish_to: none\nenvironment:\n  sdk: ^3.6.0\n"
        f"dependencies:\n  flutter:\n    sdk: flutter\n  {PACKAGE}: '{version}'\n")
    (folder / 'main.dart').write_text(
        f"import 'package:{PACKAGE}/{PACKAGE}.dart';\n"
        "void main() => KeypadController(pinLength: 4).dispose();\n")
    run('flutter', 'pub', 'get', cwd=folder, env=dict(os.environ, PUB_CACHE=str(folder / 'cache')))
    run('flutter', 'analyze', '--no-pub', 'main.dart', cwd=folder)


def find_release(tag):
    pages = json.loads(output('gh', 'api', '--paginate', '--slurp', f'repos/{REPO}/releases'))
    matches = [item for page in pages for item in page if item['tag_name'] == tag]
    check(len(matches) <= 1, 'Ambiguous GitHub release')
    return matches[0] if matches else None


def create_draft(tag, body, prerelease):
    run('gh', 'release', 'create', tag, '--repo', REPO, '--draft', '--verify-tag',
        '--title', tag, '--notes-file', '-', f'--prerelease={str(prerelease).lower()}',
        input=body, text=True)


def asset_bytes(release_id, name):
    base = f'repos/{REPO}/releases'
    assets = json.loads(output('gh', 'api', f'{base}/{release_id}/assets?per_page=100'))
    for asset in assets:
        if asset['name'] == name:
            check(asset['state'] == 'uploaded', 'Incomplete asset')
            return subprocess.check_output(['gh', 'api', '-H', 'Accept: application/octet-stream',
                                            f"{base}/assets/{asset['id']}"])
    return None


def upload_asset(tag, path):
    run('gh', 'release', 'upload', tag, str(path), '--repo', REPO)


def make_public(release_id, prerelease):
    run('gh', 'api', '--silent', '--method', 'PATCH', f'repos/{REPO}/releases/{release_id}',
        '-F', 'draft=false', '-f', f'make_latest={str(not prerelease).lower()}')


def finish(tag, body, files):
    prerelease = '-' in tag
    release = find_release(tag)
    if release is None:
        create_draft(tag, body, prerelease)
        release = find_release(tag)
    check(release and release['body'].replace('\r\n', '\n').strip() == body and
          release['prerelease'] == prerelease, 'Existing release metadata conflict')
    for path in files:
        existing = asset_bytes(release['id'], path.name)
        if existing is None and release['draft']:
            upload_asset(tag, path)
        else:
            check(existing == path.read_bytes(), f'Asset conflict: {path.name}')
    for path in files:
        check(asset_bytes(release['id'], path.name) == path.read_bytes(),
              f'Asset verification failed: {path.name}')
    if release['draft']:
        current = find_release(tag)
        check(current and current['id'] == release['id'] and current['draft'] and
              current['body'].replace('\r\n', '\n').strip() == body and
              current['prerelease'] == prerelease, 'Draft changed during verification')
        make_public(release['id'], prerelease)


def main(command):
    version, body = metadata()
    if command in ('preflight', 'publish'):
        preflight()
        check(json.loads(fetch(API))['name'] == PACKAGE, 'Unregistered package')
        if command == 'publish':
            require_push(version)
            publish_once(version)
    elif command in ('verify', 'release'):
        with tempfile.TemporaryDirectory() as tmp:
            files = download(version, Path(tmp))
            if command == 'verify':
                consumer(version, Path(tmp))
            else:
                require_push(version)
                body += f'\n\n[View {version} on pub.dev](https://pub.dev/packages/{PACKAGE}/versions/{version})'
                finish(f'v{version}', body, files)
    else:
        raise ValueError(command)


if __name__ == '__main__':
    main(sys.argv[1])
