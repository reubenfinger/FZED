#!/usr/bin/env python3
"""FZED regression: every test in TESTS against one build, in parallel lanes.

    python3 regress.py BUILD [--lanes N] [--smoke] [--log FILE] [--only a,b]

BUILD is a folder holding fzedflat.bin, fzed.map and FZ1_FZED.img (work/fzed after build.sh). The tests that compare
against an older build use baselines/ (fixed builds kept in the repo). Each test gets its own TMPDIR, so tests that
write a temporary image (_ext41.bin and the like) do not meet. Results are printed in the list's order, with each
test's time; the exit status is 0 only if every test printed ALL PASS (or only PASS lines) and nothing failed.
(RH41 stage 5: this replaces the old regall.sh, which lived outside the repo.)
"""
import os, sys, re, time, shutil, subprocess, argparse, concurrent.futures as cf

T = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(T, 'baselines')

# name, argument list ({N} = the build folder, {B} = baselines), timeout in s, environment, in the smoke set
TESTS = [
    ('lib20',       ['lib20.py', '{N}', '{N}/FZ1_FZED.img'],                     4000, {}, False),
    ('sched42',     ['sched42.py', '{N}'],                                        2400, {}, True),
    ('names43',     ['names43.py', '{N}'],                                        2400, {}, True),
    ('rate43',      ['rate43.py', '{N}'],                                         2400, {}, True),
    ('root43',      ['root43.py', '{N}'],                                         2400, {}, True),
    ('xfade43',     ['xfade43.py', '{N}'],                                        2400, {}, True),
    ('seq44',       ['seq44.py', '{N}'],                                          2400, {}, True),
    ('stp46',       ['stp46.py', '{N}'],                                          2400, {}, True),
    ('cc46b',       ['cc46b.py', '{N}'],                                          1200, {}, True),
    ('clk46c',      ['clk46c.py', '{N}'],                                         1200, {}, True),
    ('tim46g',      ['tim46g.py', '{N}'],                                         1800, {}, True),
    ('tr45',        ['tr45.py', '{N}'],                                           2400, {}, False),
    ('sw45',        ['sw45.py', '{N}'],                                           2400, {}, False),
    ('ts45',        ['ts45.py', '{N}'],                                           2400, {}, False),
    ('pp45',        ['pp45.py', '{N}'],                                           2400, {}, True),
    ('filt45',      ['filt45.py', '{N}'],                                         2400, {}, False),
    ('rs45',        ['rs45.py', '{N}'],                                           2400, {}, False),
    ('rep40',       ['rep40.py', '{N}'],                                          2400, {}, True),
    ('bank38',      ['bank38.py', '{N}'],                                         2400, {}, False),
    ('pick37',      ['pick37.py', '{N}'],                                         2400, {}, True),
    ('vtab37',      ['vtab37.py', '{N}'],                                         2400, {}, False),
    ('mrecv34',     ['mrecv34.py', '{N}'],                                        2400, {}, True),
    ('mdump33',     ['mdump33.py', '{N}'],                                        2400, {}, True),
    ('status41',    ['status41.py', '{N}'],                                       2400, {}, True),
    ('dis32',       ['dis32.py', '{N}'],                                          2400, {}, False),
    ('undo28',      ['undo28.py', '{N}'],                                         2400, {}, False),
    ('lfo3_29',     ['lfo3_29.py', '{N}'],                                        2400, {}, False),
    ('echofb30',    ['echofb30.py', '{N}'],                                       2400, {}, False),
    ('band27',      ['band27.py', '{N}'],                                         2400, {}, False),
    ('keep22',      ['keep22.py', '{N}'],                                         2400, {}, False),
    ('smp21',       ['smp21.py', '{N}'],                                          2400, {}, False),
    ('wt2',         ['wt2.py', '{N}'],                                            2400, {}, False),
    ('unison',      ['unison.py', '{N}'],                                         2400, {}, False),
    ('unfix25',     ['unfix25.py', '{N}'],                                        2400, {}, False),
    ('ext41',       ['ext41.py', '{N}'],                                          2400, {}, True),
    ('filt28b',     ['filt28b.py', '{B}/new28u', '{N}'],                          2400, {}, False),
    ('wfb31',       ['wfb31.py', '{B}/new30', '{N}'],                             2400, {}, False),
    ('startup41',   ['startup41.py', '{B}/new28/fzedflat.bin', '{B}/new28/fzed.map', '{N}/fzedflat.bin', '{N}/fzed.map'], 2400, {}, True),
    ('keep40 sound', ['keep40.py', 'sound'],                                      900, {'VER': 'fzed'}, True),
    ('esc26',       ['esc26.py'],                                                 900, {'VER': 'fzed'}, True),
    ('esc26 missing', ['esc26.py', 'missing'],                                    900, {'VER': 'fzed'}, False),
    # RH41: the chop tests (CHOP's slices moved to their own overlay), run against this build too
    ('layout41',    ['layout41.py'],                                              900, {'VER': 'fzed'}, True),
    ('chopto40',    ['chopto40.py'],                                              900, {'VER': 'fzed'}, False),
    ('perslice40',  ['perslice40.py'],                                            900, {'VER': 'fzed'}, False),
    ('stack40',     ['stack40.py'],                                               900, {'VER': 'fzed'}, False),
    ('tools40',     ['tools40.py'],                                               900, {'VER': 'fzed'}, True),
    ('lcd40',       ['lcd40.py'],                                                 900, {'VER': 'fzed'}, False),
    # RH41: older checks that still pass, now part of the regression
    ('mrecv34e',    ['mrecv34e.py', '{N}', 'fixtures/editor_put34.json'],          900, {}, False),
    ('bank38e',     ['bank38e.py', '{N}', 'fixtures/editor_batch38.json'],         900, {}, False),
    ('bend41',      ['bend41.py', '{N}'],                                          900, {'VER': 'fzed'}, False),
    ('down16',      ['down16.py', '{N}'],                                          900, {'VER': 'fzed'}, False),
    ('empty17',     ['empty17.py', '{N}'],                                         900, {'VER': 'fzed'}, False),
    ('glide41',     ['glide41.py', '{N}'],                                         900, {'VER': 'fzed'}, False),
    ('join41',      ['join41.py', '{N}'],                                          900, {'VER': 'fzed'}, False),
    ('newtk41',     ['newtk41.py', '{N}'],                                         900, {'VER': 'fzed'}, False),
    ('rh3',         ['rh3.py', '{N}'],                                             900, {'VER': 'fzed'}, False),
    ('rh6',         ['rh6.py', '{N}'],                                             900, {'VER': 'fzed'}, False),
    ('winfast',     ['winfast.py', '{N}'],                                         900, {'VER': 'fzed'}, False),
    ('leadin40m',   ['leadin40m.py', '{N}'],                                       900, {'VER': 'fzed'}, False),
    ('oneshot40n',  ['oneshot40n.py', '{N}'],                                      900, {'VER': 'fzed'}, False),
    ('original40',  ['original40.py', '{N}'],                                      900, {'VER': 'fzed'}, False),
    ('rec108_40k',  ['rec108_40k.py', '{N}'],                                      900, {'VER': 'fzed'}, False),
    ('stretch40l',  ['stretch40l.py', '{N}'],                                      900, {'VER': 'fzed'}, False),
    ('vinit40',     ['vinit40.py', '{N}'],                                         900, {'VER': 'fzed'}, False),
]

KEEP = re.compile(r'FAIL|ALL PASS|SOME FAIL|Error|Traceback|^PASS')

def run(test, build):
    name, args, tmo, env, _ = test
    a = [x.replace('{N}', build).replace('{B}', B) for x in args]
    e = dict(os.environ, **env)
    e['TMPDIR'] = os.path.join('/tmp', 'fzed_regress', re.sub(r'\W+', '_', name))   # one per test: no shared temp files
    os.makedirs(e['TMPDIR'], exist_ok=True)
    t0 = time.time()
    try:
        p = subprocess.run([sys.executable] + a, cwd=T, env=e, capture_output=True, text=True, timeout=tmo)
        out = p.stdout + p.stderr
    except subprocess.TimeoutExpired as x:
        out = (x.stdout or b'').decode() if isinstance(x.stdout, bytes) else (x.stdout or '')
        out += '\nFAIL timeout after %d s' % tmo
    dt = time.time() - t0
    lines = [l for l in out.split('\n') if KEEP.search(l)]
    bad = any(re.search(r'FAIL|Error|Traceback', l) for l in lines) or not lines
    return name, dt, lines, bad

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('build'); ap.add_argument('--lanes', type=int, default=os.cpu_count() or 2)
    ap.add_argument('--smoke', action='store_true'); ap.add_argument('--log'); ap.add_argument('--only')
    o = ap.parse_args()
    build = os.path.abspath(o.build)
    if build == T:                                          # RH46i: the copies below would be tested, not a build
        sys.exit('regress.py: give the build folder (.. from here), not tests/')
    for f in ('fzedflat.bin', 'fzed.map'):                  # keep40 / esc26 (VER=fzed) read these from here
        shutil.copy(os.path.join(build, f), os.path.join(T, f))
    tests = [t for t in TESTS if (not o.smoke or t[4]) and (not o.only or t[0].split()[0] in o.only.split(','))]
    missing = [t[0] for t in tests if not os.path.exists(os.path.join(T, t[1][0]))]   # (the public repo lacks a few)
    if missing: print('not in this repository, skipped:', ', '.join(missing))
    tests = [t for t in tests if t[0] not in missing]
    t0 = time.time(); res = {}
    log = open(o.log, 'w') if o.log else None
    with cf.ThreadPoolExecutor(max_workers=o.lanes) as ex:   # longest first (lib20), the rest as lanes come free
        futs = {ex.submit(run, t, build): t for t in tests}
        for f in cf.as_completed(futs):
            name, dt, lines, bad = f.result(); res[name] = (dt, lines, bad)
            msg = '%-14s %5.0f s  %s' % (name, dt, 'FAIL' if bad else 'ok')
            print(msg, flush=True)
            if log: log.write(msg + '\n'); log.flush()
    out = []
    for t in tests:
        dt, lines, bad = res[t[0]]
        out.append('== %s (%.0f s)' % (t[0], dt)); out += ['   ' + l for l in lines[-8:]]
    nbad = sum(1 for t in tests if res[t[0]][2])
    out.append('== DONE %d tests, %d failed, %.0f s' % (len(tests), nbad, time.time() - t0))
    print('\n'.join(out))
    if log: log.write('\n'.join(out) + '\n'); log.close()
    for f in ('fzedflat.bin', 'fzed.map'):                  # RH46i: the copies go again, so none is left to be run by mistake
        try: os.remove(os.path.join(T, f))
        except OSError: pass
    sys.exit(1 if nbad else 0)

if __name__ == '__main__':
    main()
