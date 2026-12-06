# RH38: the editor's own batch messages (work/fz_browser_editor/test_batch.cjs wrote them: three voices, Spread, bank
# MY DRUMS) into the emulated FZED: three new voices and a bank of them.   python3 bank38e.py BUILD MESSAGES.json
import os, sys, json
T = os.path.dirname(os.path.abspath(__file__))
J = json.load(open(sys.argv[2])); sys.argv = sys.argv[:2]
src = open(os.path.join(T, 'mrecv34.py')).read()
exec(src.split('# 1. an FZED voice file')[0])
seen = set(); msgs = []
for m in J['messages']:
    if m[4] == 0x11: seen = set()
    if m[4] == 0x12:
        q = m[5] | m[6] << 7
        if q in seen: continue
        seen.add(q)
    msgs.append(m)
used0 = [v for v in slots if c.rd16(v + 0x10)]
answers = []
mock = iter([5, 6, 7])       # (the editor's test model numbered the voices 5-7: the places get the emulator's numbers)
vmap = {}
for m in msgs:
    if m[4] == 0x15:
        body = m[5:-2]
        for j in range(body[1]): body[2 + 4 * j] = vmap.get(body[2 + 4 * j], body[2 + 4 * j])
        m = m[:5] + body + [sum(body) & 0x7f, 0xf7]
    feed(m); r = wait_reply(3_000_000 if m[4] in (0x11, 0x14, 0x15) else 400_000); answers += r
    if m[4] == 0x13 and r and r[-1][0] == 4: vmap[next(mock)] = r[-1][1]
    if m[4] == 0x14 and r: bankno = r[-1][1]
nv = [v for v in slots if c.rd16(v + 0x10) and v not in used0]
done = [q for s, q in answers if s == 4]
bk = [q for s, q in answers if s == 0][-2:]
B = 0xe08 + 0x290 * (bankno - 1)
check(len(nv) == 3 and len(done) == 3, 'three new voices: %r' % done)
check(B and c.rd16(B) == 3 and bytes(c.m[B + 0x282:B + 0x28e]) == b'MY DRUMS    ' and [c.rd16(B + 0x202 + 2 * i) for i in range(3)] == [0x2288 + 0xc0 * (v - 1) for v in done], 'bank MY DRUMS: its three places are the new voices')
check([(c.m[B + 2 + i], c.m[B + 0x42 + i], c.m[B + 0x102 + i]) for i in range(3)] == [(55, 36, 46), (75, 56, 66), (95, 76, 86)], 'Spread keys in the bank')
print('ALL PASS' if ok else 'SOME FAIL')
