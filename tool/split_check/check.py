#!/usr/bin/env python3
"""Proves a pure-move split changed nothing.

Usage (from the repo root):  DART=/path/to/dart python3 tool/split_check/check.py [ORIGINAL_COMMIT]

It compares the working tree with the commit from before any splitting
(default 7560256):
  1. Dart analyzer output for lib/ and test/ (message text only, not file or
     line). The Flutter packages are not installed, so there are thousands of
     'missing library' errors; they must be the SAME before and after.
  2. Every code line of lib/. The only lines allowed to appear are the closing
     braces of new `extension` blocks; none may disappear.
Exit code 0 means identical.
"""
import subprocess, sys, os, re, glob, collections, tempfile, shutil
DART = os.environ.get('DART', 'dart')
ORIG = sys.argv[1] if len(sys.argv) > 1 else '7560256'
ROOT = os.getcwd()
PKG = '{"configVersion":2,"packages":[{"name":"configsch_mobile_app","rootUri":"../","packageUri":"lib/","languageVersion":"3.10"}]}'

def analyze(root, target):
    os.makedirs(os.path.join(root, '.dart_tool'), exist_ok=True)
    open(os.path.join(root, '.dart_tool', 'package_config.json'), 'w').write(PKG)
    out = subprocess.run([DART, 'analyze', '--format=machine', target], capture_output=True, text=True, cwd=root).stdout
    c = collections.Counter()
    for l in out.splitlines():
        p = l.split('|')
        if len(p) >= 8: c[(p[0], p[2], '|'.join(p[7:]))] += 1
    return c

def code_lines(paths):
    c = collections.Counter()
    for p in paths:
        for l in open(p, encoding='utf8').read().split('\n'):
            s = l.strip()
            if not s or s.startswith(('part ', 'part of', '// ignore_for_file')): continue
            if re.match(r'^extension \w+(<[^>]*>)? on .+\{$', s): continue
            c[l.rstrip()] += 1
    return c

tmp = tempfile.mkdtemp()
try:
    wt = os.path.join(tmp, 'orig')
    subprocess.run(['git', 'worktree', 'add', '-f', '--detach', wt, ORIG], check=True, capture_output=True)
    base = {t: analyze(wt, t) for t in ('lib', 'test')}
    now = {t: analyze(ROOT, t) for t in ('lib', 'test')}
    ok = True
    for t in ('lib', 'test'):
        new, gone = now[t] - base[t], base[t] - now[t]
        print(f'analyzer {t}: {sum(now[t].values())} messages now, {sum(base[t].values())} before; new {sum(new.values())}, gone {sum(gone.values())}')
        for k, v in list(new.items())[:8]: print('   NEW ', v, k[1], k[2][:120]); ok = False
        for k, v in list(gone.items())[:3]: print('   GONE', v, k[1], k[2][:120]); ok = False
    old = code_lines(glob.glob(os.path.join(wt, 'lib/**/*.dart'), recursive=True))
    new = code_lines(glob.glob(os.path.join(ROOT, 'lib/**/*.dart'), recursive=True))
    lost, added = old - new, new - old
    print(f'code lines: lost {sum(lost.values())}, added {sum(added.values())} (allowed: only "}}" of new extensions)')
    for k, v in list(lost.items())[:8]: print('   LOST ', v, repr(k[:100])); ok = False
    for k, v in added.items():
        if k.strip() != '}': print('   ADDED', v, repr(k[:100])); ok = False
    print('RESULT:', 'IDENTICAL' if ok else 'DIFFERENT')
    sys.exit(0 if ok else 1)
finally:
    subprocess.run(['git', 'worktree', 'remove', '--force', os.path.join(tmp, 'orig')], capture_output=True)
    shutil.rmtree(tmp, ignore_errors=True)
