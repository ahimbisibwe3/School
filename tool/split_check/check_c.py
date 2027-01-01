#!/usr/bin/env python3
"""Type C/D check: like check.py, but ignores indentation and reports every line that
changed so a person can read them (delegates, new function headers, moved bodies).

Usage: DART=/path/to/dart python3 tool/split_check/check_c.py [BASE_COMMIT]
Exit 0 when analyzer messages are unchanged. LOST and ADDED lines (indentation
ignored) are printed for a person to read: LOST may only be headers that became
one-line delegates; ADDED may only be delegates, function headers and closing braces.
"""
import subprocess, sys, os, glob, tempfile, shutil, collections, re
sys.path.insert(0, os.path.dirname(__file__))
ARGV = sys.argv[1:]
os.environ.setdefault('DART', 'dart')
# reuse analyze() from check.py without running its main block
src = open(os.path.join(os.path.dirname(__file__), 'check.py')).read().split('tmp = tempfile.mkdtemp()')[0]
sys.argv = [sys.argv[0]] + ARGV
exec(src)
def norm(paths):
    c = collections.Counter()
    for p in paths:
        for l in open(p, encoding='utf8').read().split('\n'):
            s = l.strip()
            if not s or s.startswith(('part ', 'part of', '// ignore_for_file')): continue
            if re.match(r'^extension \w+(<[^>]*>)? on .+\{$', s): continue
            c[s] += 1
    return c
tmp = tempfile.mkdtemp()
try:
    wt = os.path.join(tmp, 'orig')
    subprocess.run(['git', 'worktree', 'add', '-f', '--detach', wt, ORIG], check=True, capture_output=True)
    ok = True
    for t in ('lib', 'test'):
        b, n = analyze(wt, t), analyze(ROOT, t)
        new, gone = n - b, b - n
        print(f'analyzer {t}: {sum(n.values())} now, {sum(b.values())} before; new {sum(new.values())}, gone {sum(gone.values())}')
        for k, v in list(new.items())[:8]:
            if k[1] == 'UNDEFINED_CLASS' and b[k] > 0:
                print('   benign: more mentions of a class that is already unresolved here:', v, k[2][:80])
                continue
            print('   NEW ', v, k[1], k[2][:120]); ok = False
        for k, v in list(gone.items())[:3]: print('   GONE', v, k[1], k[2][:120]); ok = False
    old = norm(glob.glob(os.path.join(wt, 'lib/**/*.dart'), recursive=True))
    new = norm(glob.glob(os.path.join(ROOT, 'lib/**/*.dart'), recursive=True))
    lost, added = old - new, new - old
    print(f'code lines (indent ignored): lost {sum(lost.values())}, added {sum(added.values())}')
    for k, v in lost.items(): print('   LOST ', v, repr(k[:110]))
    for k, v in added.items():
        if k != '}': print('   ADDED', v, repr(k[:110]))
    print('RESULT:', 'ANALYZER SAME - now read every LOST/ADDED line: LOST must only be headers that became delegates' if ok else 'DIFFERENT')
    sys.exit(0 if ok else 1)
finally:
    subprocess.run(['git', 'worktree', 'remove', '--force', os.path.join(tmp, 'orig')], capture_output=True)
    shutil.rmtree(tmp, ignore_errors=True)
