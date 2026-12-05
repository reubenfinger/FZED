# RH33: FAST MIDI SEND (FZED 45). The edit voice's record and memory area go to MIDI OUT as FZED's System Exclusive;
# decoded here as the editor decodes them, against the FZ's memory word for word. The 8251 is modelled as taking one
# byte per MIDI byte time (320 us, about 207 emulator steps at 3,240 timer ticks a second) to measure the speed.
#   python3 mdump33.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]
sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
MDS = MAP['MDS']
g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
for w in range(g['S'], g['E']):
    v = (w * 2654435761 >> 7) & 0xffff
    c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = v >> 8
gs = c.rd16(0x80E8) | (c.rd16(0x80EA) << 16); ae = c.rd16(0x80F0) | (c.rd16(0x80F2) << 16)
a0 = gs & 0x1fffff; a1 = (ae & 0x1fffff) + 1
for k, v in ((0, a0 & 0xffff), (2, a0 >> 16), (4, a1 & 0xffff), (6, a1 >> 16)):   # the voice's memory area
    c.m[EV + k] = v & 0xff; c.m[EV + k + 1] = v >> 8
# the FZ's MIDI interrupt, modelled: the queue at 9DAh ([0ADAh] read, [0ADCh] write) loses one byte per MIDI byte time
# (320 us, about 207 emulator steps) to MIDI OUT
sent = []; nl = [0]
def logged():               # bytes the code wrote to the 8251 itself (STATUS OUT), in order with the queue's
    L = c.log
    while nl[0] < len(L):
        e = L[nl[0]]; nl[0] += 1
        if e[0] == 'out' and e[1] == 0xd0: sent.append(e[2])
def run(n):
    while n > 0:
        k = min(n, 2070); g['run'](c, g['u'], k); n -= k
        logged()
        for _ in range(k // 207):
            r, w = c.m[0xada], c.m[0xadc]
            if r == w: break
            sent.append(c.m[0x9da + r]); c.m[0xada] = (r + 1) & 0xff
def outbytes(): logged(); return list(sent)
c.m[0xada] = c.m[0xadc] = 0

def unpack(d):
    out = []
    for k in range(0, len(d), 8):
        top = d[k]
        for i, b in enumerate(d[k + 1:k + 8]): out.append(b | (0x80 if top >> i & 1 else 0))
    return out
def decode(bs):
    msgs = []; cur = None
    for b in bs:
        if b == 0xf0: cur = [b]
        elif cur is not None:
            cur.append(b)
            if b == 0xf7: msgs.append(cur); cur = None
    msgs = [m for m in msgs if m[1:4] == [0x7d, 0x46, 0x5a]]
    r = {'bad': [], 'words': [], 'rec': None, 'n': None, 'end': None, 'q': []}
    for m in msgs:
        t = m[4]; body = m[5:-2]; ck = m[-2]
        if t in (1, 2) and (sum(body) & 0x7f) != ck: r['bad'].append(t)
        if t == 1: r['n'] = body[1] | body[2] << 7 | body[3] << 14; r['rec'] = unpack(body[4:])[:0xc0]
        elif t == 2:
            r['q'].append(body[0] | body[1] << 7); u = unpack(body[2:])
            r['words'] += [u[i] | u[i + 1] << 8 for i in range(0, 98, 2)]
        elif t == 3: r['end'] = (m[5] | m[6] << 7, m[7])
    return r, msgs

c.log.clear(); nl[0] = 0; sent.clear(); L0 = len(lcds(g))
fzed(g, 45, 127)
t0 = c.steps; b0 = len(sent)
for k in range(400):
    run(100_000)
    if c.m[MDS] == 0 and c.m[0xada] == c.m[0xadc]: break
dt = c.steps - t0
bs = outbytes(); r, msgs = decode(bs)
n = a1 - a0
rec = list(c.m[EV:EV + 0xc0])
mem = [g['wv'](a0 + i) for i in range(n)]
check(r['rec'] == rec and r['n'] == n, 'header: the voice record and %d words (%r)' % (n, r['n']))
check(not r['bad'], 'every checksum right (%r)' % r['bad'][:4])
check(r['q'] == list(range(len(r['q']))) and r['end'] == (len(r['q']), 0), 'data messages numbered 0 .. %d, end message says %r' % (len(r['q']) - 1, r['end']))
check(r['words'][:n] == mem and all(w == 0 for w in r['words'][n:]), 'the words as in memory, word for word (%d words, %d data messages)' % (n, len(r['q'])))
secs = dt * 309e-6 / 200
rate = (len(bs) - b0) * (n * 2 / len(bs)) / secs if secs else 0
check(rate > 2200, 'speed: %d bytes in %.1f s of FZ time = %.0f data bytes/s (MIDI byte time 320 us: limit ~2,700; the FZ\'s own ~1,400)' % (len(bs), secs, rate))
if os.environ.get('MDUMP_OUT'):            # for the editor's test: the bytes and what they must give
    import json
    a0r = c.rd16(EV) | (c.rd16(EV + 2) & 0x1f) << 16
    st_ = (c.rd16(EV + 8) | (c.rd16(EV + 10) & 0x1f) << 16) - a0r; en_ = (c.rd16(EV + 12) | (c.rd16(EV + 14) & 0x1f) << 16) - a0r
    json.dump({'bytes': bs, 'words': [w - 65536 if w > 32767 else w for w in mem], 'start': st_, 'end': en_, 'rate': [36000, 18000, 9000, 4500][c.m[EV + 0xb1] & 3]}, open(os.environ['MDUMP_OUT'], 'w'))
m = [x.rstrip() for x in lcds(g)[L0:]]
check('MIDI SEND: DONE' in m, 'FZ says MIDI SEND: DONE (%r)' % m[-2:])

# STATUS OUT waits while sending, and nothing else lands inside the messages
fzed(g, 24, 127); fzed(g, 45, 0)
c.log.clear(); nl[0] = 0; sent.clear()
fzed(g, 45, 127)
run(3_000_000)
mid = outbytes()
inside = 0; insys = False
for b in mid:
    if b == 0xf0: insys = True
    elif b == 0xf7: insys = False
    elif insys and b & 0x80: inside += 1
check(inside == 0, 'STATUS OUT on: no status bytes inside the System Exclusive (%d)' % inside)
# cancel: a second press while sending
fzed(g, 45, 0); fzed(g, 45, 127)
for k in range(400):
    run(100_000)
    if c.m[MDS] == 0 and c.m[0xada] == c.m[0xadc]: break
r2, _ = decode(outbytes())
check(r2['end'] is not None and r2['end'][1] == 1 and len(r2['q']) < len(r['q']), 'a second press cancels: end message says cancelled after %d of %d' % (len(r2['q']), len(r['q'])))
fzed(g, 45, 0)
# refused while recording
c.m[0x8010] = 2; L0 = len(lcds(g)); fzed(g, 45, 127); g['run'](c, g['u'], 300_000)
check(c.m[MDS] == 0 and c.m[MAP['MDARM']] == 1, 'refused while waiting to record (pressed: %d, sending: %d)' % (c.m[MAP['MDARM']], c.m[MDS]))
c.m[0x8010] = 0
print('ALL PASS' if ok else 'SOME FAIL')
