# RH38: MIDI RECEIVE's bank (sector 71): three sound files sent, then laid out as a new bank (14h: name and size; 15h: the
# places, with each voice's keys) as CHOP lays out its slices.
#   python3 bank38.py BUILD
import os, sys
T = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(T, 'mrecv34.py')).read()
exec(src.split('# 1. an FZED voice file')[0])
vs = []
for k in range(3):
    r = bytearray(0xc0); r[0xb1] = 2; r[0xb2:0xbe] = ('SLICE %d      ' % (k + 1)).encode()[:12]
    r[0x10:0x14] = (0x1d7).to_bytes(2, 'little') + bytes([8, 8])
    def sp(o, v): r[o:o + 4] = v.to_bytes(4, 'little')
    sp(8, 0); sp(0xc, 399)
    for j in range(8): sp(0x14 + 4 * j, 399); sp(0x34 + 4 * j, 399)
    r[0xae] = r[0xaf] = r[0xb0] = 60
    (st, q), _ = send([(x * (k + 3)) & 0xffff for x in range(400)], r, 2)
    vs.append(q)
check(all(vs) and len(set(vs)) == 3, 'three voices received: %r' % vs)
banks0 = [c.rd16(0xe08 + 0x290 * b) for b in range(8)]
feed(msg(0x14, [3] + list(b'TEST BANK   '))); r = wait_reply(3_000_000)
bn = r[0][1] if r else 0
check(r and r[0][0] == 0 and 1 <= bn <= 8 and banks0[bn - 1] == 0, 'a new bank: B%d (the first empty one; answer %r)' % (bn, r))
lay = [(36, 36, 36), (37, 37, 37), (50, 38, 44)]
feed(msg(0x15, [0, 3] + sum([[v, h, l, o] for v, (h, l, o) in zip(vs, lay)], []))); r = wait_reply(400_000)
B = 0xe08 + 0x290 * (bn - 1); ch = c.m[0xdeb] & 15
places = [(c.m[B + 2 + i], c.m[B + 0x42 + i], c.m[B + 0x102 + i], c.m[B + 0x82 + i], c.m[B + 0x182 + i], c.m[B + 0x142 + i], c.rd16(B + 0x202 + 2 * i)) for i in range(3)]
want = [(h, l, o, 0x7f, 0xff, ch, 0x2288 + 0xc0 * (v - 1)) for v, (h, l, o) in zip(vs, lay)]
check(r and r[-1] == (0, 3) and c.rd16(B) == 3 and places == want and bytes(c.m[B + 0x282:B + 0x28e]) == b'TEST BANK   ', 'three places: keys, level, outputs, channel %d, voices; name TEST BANK (answer %r)' % (ch, r))
check(all((c.m[0x2288 + 0xc0 * (v - 1) + 0xae], c.m[0x2288 + 0xc0 * (v - 1) + 0xaf], c.m[0x2288 + 0xc0 * (v - 1) + 0xb0]) == k for v, k in zip(vs, lay)), "each voice's own keys as its place's")
feed(msg(0x15, [3, 1, 99, 1, 1, 1])); r = wait_reply(400_000)
check(r and r[-1] == (0, 4) and c.rd16(B) == 3, 'a voice that is not there: left out (answer %r)' % r)
print('ALL PASS' if ok else 'SOME FAIL')
