# RH34: the editor's own messages (work/fz_browser_editor/test_mput.cjs wrote them) into the emulated FZED: the new voice
# must hold the file's words, its start and end moved with the area.
#   python3 mrecv34e.py BUILD MESSAGES.json
import os, sys, json
T = os.path.dirname(os.path.abspath(__file__))
J = json.load(open(sys.argv[2])); sys.argv = sys.argv[:2]
src = open(os.path.join(T, 'mrecv34.py')).read()
exec(src.split('# 1. an FZED voice file')[0])
seen = set(); msgs = []
for m in J['messages']:
    if m[4] == 0x12:
        q = m[5] | m[6] << 7
        if q in seen: continue
        seen.add(q)
    msgs.append(m)
used0 = [v for v in slots if c.rd16(v + 0x10)]
r = []
for m in msgs:
    feed(m); r += wait_reply(3_000_000 if m[4] == 0x11 else 400_000)
nv = [v for v in slots if c.rd16(v + 0x10) and v not in used0]
v = nv[0] if nv else EV; a0 = d32(v) & 0x1fffff; n = len(J['words'])
got = [g['wv'](a0 + k) for k in range(n)]
want = [w & 0xffff for w in J['words']]
check(r and r[-1][0] == 4 and got == want, 'the editor\'s messages: V%02d holds the %d words (last answer %r)' % (r[-1][1] if r else 0, n, r[-1:] ))
check((d32(v + 8) & 0x1fffff) - a0 == 10 and (d32(v + 12) & 0x1fffff) - a0 == n - 1 and bytes(c.m[v + 0xb2:v + 0xbe]) == b'ROUND TRIP  ', 'start 10, end %d, name ROUND TRIP' % (n - 1))
print('ALL PASS' if ok else 'SOME FAIL')
