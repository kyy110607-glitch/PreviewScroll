"""Validate the local pre-release archives and public documentation."""
import hashlib
import plistlib
import re
import stat
import subprocess
import sys
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
dist = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else root / 'dist'
info = plistlib.loads((root / 'Resources/Info.plist').read_bytes())
version = info['CFBundleShortVersionString'] + '-beta.' + info['CFBundleVersion']
name = 'PreviewScroll-' + version
app = root / 'build/PreviewScroll.app'


def check(ok, message):
    if not ok:
        raise SystemExit(message)


def reviewed(path):
    data = path.read_bytes()
    for pattern in (rb'/[U]sers/[^/\s]+/', rb'/private/var/folders/[a-z0-9]{2}/', rb'-----BEGIN [A-Z ]*PRIVATE KEY-----',
                    rb'gh[pousr]_[a-zA-Z0-9]{30,}', rb'github_pat_[a-zA-Z0-9_]{30,}'):
        check(not re.search(pattern, data), 'Potential local path or credential in ' + path.name)
    return data


source, both = {}, {}
for line in (root / 'Scripts/manifest.txt').read_text().splitlines():
    kind, rel = line.split()
    check(kind in ('source', 'both') and rel not in source, 'Invalid manifest line ' + line)
    path = root / rel
    check(not path.is_symlink() and root in path.resolve().parents, 'Unsafe file ' + rel)
    source[rel] = reviewed(path)
    if kind == 'both':
        both[rel] = source[rel]

for rel, data in source.items():
    if not rel.endswith('.md'):
        continue
    text = data.decode()
    if rel.startswith('README'):
        check(name + '-universal.zip' in text and version in text, 'Stale download name in ' + rel)
    for anchor in re.findall(r'\]\(#([\w-]+)\)', text):
        check('id="' + anchor + '"' in text, 'Missing anchor ' + anchor)
    links = re.findall(r'\]\(([^)]+)\)|src="([^"]+)"', text)
    for md, image in links:
        url = md or image
        if url.startswith('https://'):
            continue
        if url.startswith('#'):
            continue
        target = (root / rel).parent.joinpath(url).resolve().relative_to(root).as_posix()
        check(target in both, 'Missing public file ' + url)

check(plistlib.loads((app / 'Contents/Info.plist').read_bytes()) == info, 'Bundle metadata mismatch')
subprocess.run(['codesign', '--verify', '--strict', '--all-architectures', str(app)], check=True)
exe = 'PreviewScroll.app/Contents/MacOS/PreviewScroll'
for arch in ('arm64', 'x86_64'):
    subprocess.run(['xcrun', 'lipo', str(app.parent / exe), '-verify_arch', arch], check=True)
bundle = {str(p.relative_to(app.parent)): reviewed(p) for p in app.rglob('*') if p.is_file()}
check(set(bundle) == {'PreviewScroll.app/Contents/' + x for x in (
    'Info.plist', 'MacOS/PreviewScroll', '_CodeSignature/CodeResources', 'Resources/PreviewScroll.icns',
    'Resources/en.lproj/Localizable.strings', 'Resources/zh-Hans.lproj/Localizable.strings')},
    'Unexpected app bundle contents')
sums = []
for suffix, expected in [('source', {name + '/' + k: v for k, v in source.items()}),
                         ('universal', {**both, **bundle})]:
    path = dist / (name + '-' + suffix + '.zip')
    with zipfile.ZipFile(path) as archive:
        entries = archive.infolist()
        check(len(entries) == len(set(archive.namelist())), 'Duplicate archive paths')
        for item in entries:
            key = item.filename
            check(not key.startswith('/') and '..' not in Path(key).parts and
                  not stat.S_ISLNK(item.external_attr >> 16), 'Unsafe archive entry')
            if item.is_dir():
                continue
            check(key in expected and archive.read(key) == expected.pop(key), 'Unexpected or modified ' + key)
            if key == exe:
                check(item.external_attr >> 16 & 0o111, 'Executable bit missing')
        check(not expected, 'Missing files ' + str(list(expected)))
    sums.append(hashlib.sha256(path.read_bytes()).hexdigest() + '  ' + path.name)
check((dist / 'SHA256SUMS.txt').read_text().splitlines() == sums, 'Checksums mismatch')
print('PASS: version, local links, architecture, signature, archive contents, path scan and checksums')
