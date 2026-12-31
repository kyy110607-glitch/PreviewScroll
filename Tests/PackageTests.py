"""Check failure paths in disposable copies, without modifying dist/."""
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
dist = root / 'dist'


def expect_rejection(folder, message):
    result = subprocess.run([sys.executable, 'Scripts/verify-release.py', str(folder)],
                            cwd=root, text=True, capture_output=True)
    if not result.returncode or message not in result.stderr:
        raise SystemExit('Expected rejection: ' + message + '\n' + result.stderr)
    print('PASS rejected', message)


with tempfile.TemporaryDirectory(dir=root / 'build') as scratch:
    target = Path(scratch)
    checksum = dist / 'SHA256SUMS.txt'
    for line in checksum.read_text().splitlines():
        filename = line.split()[1]
        if not filename.endswith('.zip') or Path(filename).name != filename:
            raise ValueError('Unexpected filename')
        shutil.copy2(dist / filename, target)
    (target / checksum.name).write_text('bad\n')
    expect_rejection(target, 'Checksums mismatch')
    shutil.copy2(checksum, target)
    out = next(target.glob('*-universal.zip'))
    for name, reason in [('debug.log', 'Unexpected or modified'), ('../escape', 'Unsafe archive entry')]:
        shutil.copy2(dist / out.name, out)
        with zipfile.ZipFile(out, 'a') as archive:
            archive.writestr(name, 'test')
        expect_rejection(target, reason)
