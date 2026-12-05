# RH34: FAST MIDI RECEIVE. A model of the editor sends a voice to FZED as System Exclusive (header, 35-word data
# messages two at a time, end), reading FZED's answers from the FZ's MIDI OUT queue; the new voice is checked against
# what was sent, word for word: an FZED voice file (record given: its start, end and loops moved with the area) and a
# sound file (the edit voice as the template: start / end / loops on the whole sample, rate and name from the file).
# A damaged message is asked for again. Bytes go in at MIDI speed (one per ~207 emulator steps).
#   python3 mrecv34.py BUILD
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
g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
slots = [0x2288 + 0xc0 * i for i in range(64)]
d32 = lambda a: c.rd16(a) | (c.rd16(a + 2) << 16)

def pack(bs):
    bs = list(bs) + [0] * (-len(bs) % 7); out = []
    for k in range(0, len(bs), 7):
        grp = bs[k:k + 7]; out.append(sum(((b >> 7) & 1) << i for i, b in enumerate(grp))); out += [b & 0x7f for b in grp]
    return out
def msg(t, body): return [0xf0, 0x7d, 0x46, 0x5a, t] + body + [sum(body) & 0x7f, 0xf7]
def header(n, rec, given): return msg(0x11, [1, given if given > 1 else (1 if given else 0), n & 0x7f, (n >> 7) & 0x7f, (n >> 14) & 0x7f] + pack(list(rec) + [0] * (0xc4 - len(rec))))
def data(q, w):
    w = list(w) + [0] * (35 - len(w)); b = []
    for x in w: b += [x & 0xff, (x >> 8) & 0xff]
    return msg(0x12, [q & 0x7f, q >> 7] + pack(b))
def end(q): return msg(0x13, [q & 0x7f, q >> 7])
RX = {'cur': None}
def replies():              # the FZ's MIDI interrupt, modelled: what is queued goes out (a message may be half queued)
    out = []; r, w = c.m[0xada], c.m[0xadc]
    while r != w: out.append(c.m[0x9da + r]); r = (r + 1) & 0xff
    c.m[0xada] = w
    ms = []; cur = RX['cur']
    for b in out:
        if b == 0xf0: cur = [b]
        elif cur is not None:
            cur.append(b)
            if b == 0xf7: ms.append(cur); cur = None
    RX['cur'] = cur
    return [(m[5], m[6] | m[7] << 7) for m in ms if m[1:5] == [0x7d, 0x46, 0x5a, 0x21]]
def feed(bs, steps_per=207):
    for k in range(0, len(bs), 16):
        g['midi'](c, *bs[k:k + 16]); g['run'](c, g['u'], steps_per * len(bs[k:k + 16]))
def wait_reply(steps=400_000):
    got = []
    for _ in range(steps // 1000):
        g['run'](c, g['u'], 1000); got += replies()
        if got: break
    return got
def send(words, rec, given, damage=None):
    """the editor's sender: header, then data two messages ahead, go back on 'again'; returns (status, q, stats)"""
    feed(header(len(words), rec, given))
    r = wait_reply(3_000_000)           # (the first message loads the overlay from disk)
    if not r or r[0][0] != 0: return r[0] if r else (None, None), {}
    nmsg = (len(words) + 34) // 35; base = 0; nxt = 0; resent = 0; dmg = set(damage or [])
    t0 = c.steps
    while base < nmsg:
        while nxt < nmsg and nxt < base + 2:
            m = data(nxt, words[nxt * 35:nxt * 35 + 35])
            if nxt in dmg: m = m[:20] + [m[20] ^ 1] + m[21:]; dmg.discard(nxt)
            feed(m); nxt += 1
        r = replies() if nxt < base + 2 and nxt < nmsg else wait_reply()   # (window open: keep sending)
        if not r:
            if nxt < base + 2 and nxt < nmsg: continue
            nxt = base; resent += 1; continue
        for s, q in r:
            if s == 0: base = max(base, q)
            elif s == 1: base = q; nxt = q; resent += 1
            else: return (s, q), {}
    feed(end(nmsg))
    r = wait_reply(1_000_000)
    secs = (c.steps - t0) * 309e-6 / 200
    return (r[-1] if r else (None, None)), {'secs': secs, 'resent': resent, 'msgs': nmsg}

# 1. an FZED voice file: record given (from another FZ: its area at 40000h)
N = 3000
words = [((k * 2654435761) >> 11) & 0xffff for k in range(N)]
rec = bytearray(c.m[EV:EV + 0xc0])
A0 = 0x40000
def put(o, v): rec[o:o + 4] = (v | (rec[o + 2] | rec[o + 3] << 8) >> 5 << 21).to_bytes(4, 'little')
put(0, A0); put(4, A0 + N); put(8, A0 + 100); put(0xc, A0 + 2900)
for k in range(8): put(0x14 + 8 * k, A0 + 200 + k); put(0x18 + 8 * k, A0 + 2000 + k)
rec[0xb2:0xbe] = b'FROM EDITOR '
used0 = [v for v in slots if c.rd16(v + 0x10)]
L0 = len(lcds(g))
(st, q), stats = send(words, rec, True)
nv = [v for v in slots if c.rd16(v + 0x10) and v not in used0]
check(st == 4 and len(nv) == 1 and q == (nv[0] - 0x2288) // 0xc0 + 1, 'done: the new voice V%02d (status %r, %r)' % (q or 0, st, stats))
v = nv[0] if nv else EV
a0 = d32(v) & 0x1fffff
mv = lambda o: (d32(v + o) & 0x1fffff) - a0
check([g['wv'](a0 + k) for k in range(N)] == words, 'its %d words as sent, word for word' % N)
check(mv(8) == 100 and mv(0xc) == 2900 and all(mv(0x14 + 8 * k) == 200 + k and mv(0x18 + 8 * k) == 2000 + k for k in range(8)), 'start, end and the 8 loops moved with the area (start %d end %d)' % (mv(8), mv(0xc)))
check(bytes(c.m[v + 0x10:v + 0x14]) == bytes(rec[0x10:0x14]) and bytes(c.m[v + 0x54:v + 0xc0]) == bytes(rec[0x54:0xc0]), 'the rest of the record as sent (name %r)' % bytes(c.m[v + 0xb2:v + 0xbe]))
m = [x.rstrip() for x in lcds(g)[L0:]]
check(any('MIDI RECEIVE: V%02d' % q in x for x in m), 'FZ says MIDI RECEIVE: V%02d (%r)' % (q or 0, m[-2:]))
rate = N * 2 / stats['secs'] if stats.get('secs') else 0
check(rate > 2000, 'speed: %.0f data bytes/s (%d messages, %d sent again)' % (rate, stats.get('msgs', 0), stats.get('resent', 0)))

# 2. a sound file: the edit voice as the template
N2 = 1234
w2 = [(k * 37) & 0xffff for k in range(N2)]
r2 = bytearray(0xc0); r2[0xb1] = 2; r2[0xb2:0xbe] = b'MY WAV      '
used0 = [v for v in slots if c.rd16(v + 0x10)]
(st, q), stats = send(w2, r2, False, damage=[5])
nv = [v for v in slots if c.rd16(v + 0x10) and v not in used0]
v = nv[0] if nv else EV; a0 = d32(v) & 0x1fffff
check(st == 4 and len(nv) == 1 and [g['wv'](a0 + k) for k in range(N2)] == w2, 'sound file: V%02d holds its %d words (status %r; a damaged message sent again: %d)' % (q or 0, N2, st, stats.get('resent', 0)))
check(mv(8) == 0 and mv(0xc) == N2 - 1 and all(mv(0x14 + 4 * k) == 0 and mv(0x34 + 4 * k) == N2 - 1 for k in range(8)), 'start / end / every loop on the whole sample (loop n: +14h + 4n .. +34h + 4n)')
check(c.m[v + 0xb1] == 2 and bytes(c.m[v + 0xb2:v + 0xbe]) == b'MY WAV      ' and bytes(c.m[v + 0x10:v + 0x14]) == bytes(c.m[EV + 0x10:EV + 0x14]) and bytes(c.m[v + 0x54:v + 0xb0]) == bytes(c.m[EV + 0x54:EV + 0xb0]), 'rate 9K and name from the file, the rest from the edit voice')
# 2b. RH35: the edit voice empty: the first voice that holds a sound is the template
sv = bytes(c.m[EV + 0x10:EV + 0x12]); c.m[EV + 0x10] = c.m[EV + 0x11] = 0
first = [v for v in slots if c.rd16(v + 0x10)][0]
used0 = [v for v in slots if c.rd16(v + 0x10)]
(st, q), stats = send(w2[:200], r2, False)
nv = [v for v in slots if c.rd16(v + 0x10) and v not in used0]
check(st == 4 and len(nv) == 1 and bytes(c.m[nv[0] + 0x54:nv[0] + 0xb0]) == bytes(c.m[first + 0x54:first + 0xb0]), 'edit voice empty: V%02d made, settings from V%02d (status %r)' % (q or 0, (first - 0x2288) // 0xc0 + 1, st))
c.m[EV + 0x10:EV + 0x12] = sv
# 2c. RH36: a sound file with the editor's playing settings (flags bit 1)
r3 = bytearray(0xc0); r3[0xb1] = 1; r3[0xb2:0xbe] = b'KICK 808    '
r3[0x10:0x14] = (0x1d7).to_bytes(2, 'little') + bytes([0, 0])          # NORMAL, sustain = end = loop 1
def setp(o, v): r3[o:o + 4] = v.to_bytes(4, 'little')
setp(8, 12); setp(0xc, 1000)
for k in range(8): setp(0x14 + 4 * k, 300 + k); setp(0x34 + 4 * k, 900 + k)
r3[0xae] = 0x7f; r3[0xaf] = 0; r3[0xb0] = 43
used0 = [v for v in slots if c.rd16(v + 0x10)]
(st, q), stats = send(w2[:1100], r3, 2)
nv = [v for v in slots if c.rd16(v + 0x10) and v not in used0]
v = nv[0] if nv else EV; a0 = d32(v) & 0x1fffff
check(st == 4 and [g['wv'](a0 + k) for k in range(1100)] == w2[:1100] and mv(8) == 12 and mv(0xc) == 1000 and all(mv(0x14 + 4 * k) == 300 + k and mv(0x34 + 4 * k) == 900 + k for k in range(8)), 'editor settings: start 12, end 1000, loops 300 .. 900 (status %r)' % st)
check(c.rd16(v + 0x10) == 0x1d7 and c.m[v + 0x12] == 0 and c.m[v + 0x13] == 0 and c.m[v + 0xae] == 0x7f and c.m[v + 0xaf] == 0 and c.m[v + 0xb0] == 43 and c.m[v + 0xb1] == 1 and bytes(c.m[v + 0xb2:v + 0xbe]) == b'KICK 808    ', 'mode NORMAL, looping on loop 1, whole keyboard, key 43, 18K, name KICK 808')
check(bytes(c.m[v + 0x54:v + 0xae]) == bytes(c.m[EV + 0x54:EV + 0xae]), 'envelopes, filter, LFO ... from the template voice')
# 3. refused while recording; no memory
c.m[0x8010] = 2; feed(header(100, r2, False)); r = wait_reply(3_000_000); c.m[0x8010] = 0
check(r and r[0][0] == 3, 'refused while recording (%r)' % r)
feed(header(0x1fff00, r2, False)); r = wait_reply(3_000_000)
check(r and r[0][0] == 2, 'too big: no memory (%r)' % r)
print('ALL PASS' if ok else 'SOME FAIL')
