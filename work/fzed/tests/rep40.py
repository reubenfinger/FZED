# RH40: REPLACE (16h t n) and SEND WHICH (FZED 47). The editor's model (from mrecv34.py) sends two voices, then asks the
# second to take the first's place: the first's slot then plays the new sound (a bank place pointing at it too), the
# second's slot is empty, the memory is right word for word. A voice sharing its wave with another lets go of it only
# for itself. Then MIDI SEND with SEND WHICH sends that voice (its number in the header's version byte: 40h + n - 1).
#   python3 rep40.py BUILD
import os, sys
T = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(T, 'mrecv34.py')).read()
exec(src.split('# 1. an FZED voice file')[0])
def rep(t, n):
    feed(msg(0x16, [t, n])); r = wait_reply(3_000_000); return r[-1] if r else (None, None)
def mk(N, seed, name):
    w = [((k * seed) >> 9) & 0xffff for k in range(N)]
    rec = bytearray(c.m[EV:EV + 0xc0]); rec[0xb2:0xbe] = name.ljust(12).encode(); rec[0x10:0x14] = bytes([0xd7, 1, 0, 0])
    rec[0:4] = (0).to_bytes(4, 'little'); rec[4:8] = N.to_bytes(4, 'little'); rec[8:12] = (0).to_bytes(4, 'little'); rec[12:16] = (N - 1).to_bytes(4, 'little')
    for k in range(8): rec[0x14 + 4 * k:0x18 + 4 * k] = (10).to_bytes(4, 'little'); rec[0x34 + 4 * k:0x38 + 4 * k] = (N - 10).to_bytes(4, 'little')
    (st, q), _ = send(w, rec, True); return st, q, w
def words(v, n): a0 = d32(v) & 0x1fffff; return [g['wv'](a0 + k) for k in range(n)]
sa, ta, wa = mk(1500, 2654435761, 'OLD ONE')
sb, nb, wb = mk(2000, 40503, 'NEW ONE')
check(sa == 4 and sb == 4, 'two voices received: V%02d, V%02d' % (ta, nb))
tv, nv = slots[ta - 1], slots[nb - 1]
bank = 0xe08; c.wr16(bank, 1) if hasattr(c, 'wr16') else None
c.m[bank] = 1; c.m[bank + 1] = 0; c.m[bank + 0x202] = tv & 0xff; c.m[bank + 0x203] = tv >> 8
s, q = rep(ta, nb)
check((s, q) == (4, ta), 'replace V%02d with V%02d: done, q = V%02d (%r)' % (ta, nb, ta, (s, q)))
check(c.rd16(tv + 0x10) != 0 and bytes(c.m[tv + 0xb2:tv + 0xbe]) == b'NEW ONE     ' and words(tv, 2000) == wb, 'V%02d now holds the new sound, word for word, its name NEW ONE' % ta)
check(c.rd16(nv + 0x10) == 0, 'V%02d is empty again' % nb)
check(c.rd16(bank + 0x202) == tv, 'the bank place still points at V%02d' % ta)
a0 = d32(tv) & 0x1fffff
check((d32(tv + 0x14) & 0x1fffff) - a0 == 10 and (d32(tv + 0x34) & 0x1fffff) - a0 == 1990, 'its loop 1 moved with it: 10 .. 1990')
# shared wave: V(s) copies V(t)'s record (as COPY VOICE); replacing V(s) leaves V(t) its sound
sc, nc, wc = mk(900, 97, 'THIRD')
sh = [v for v in slots if not c.rd16(v + 0x10)][0]; shn = (sh - 0x2288) // 0xc0 + 1
c.m[sh:sh + 0xc0] = c.m[tv:tv + 0xc0]
s, q = rep(shn, nc)
check((s, q) == (4, shn) and words(sh, 900) == wc and words(tv, 2000) == wb and c.rd16(slots[nc - 1] + 0x10) == 0, 'shared wave: V%02d replaced (%r), V%02d keeps its sound' % (shn, (s, q), ta))
# refusals
empty = [i + 1 for i, v in enumerate(slots) if not c.rd16(v + 0x10)][0]
check(rep(ta, empty)[0] == 8 and rep(ta, ta)[0] == 8 and rep(ta, 70)[0] == 8, "can't: an empty voice, itself, or no such voice (status 8)")
# SEND WHICH: FZED 47 = V(t) then MIDI SEND
exec(open(os.path.join(T, 'mdump33.py')).read().split("c.log.clear(); nl[0] = 0; sent.clear(); L0")[0].split("MDS = MAP['MDS']")[1].split('g = boot()')[0])
sent = []; nl = [0]
src33 = open(os.path.join(T, 'mdump33.py')).read()
i = src33.index('def logged()'); j = src33.index('c.m[0xada] = c.m[0xadc] = 0'); exec(src33[i:j])
i = src33.index('def unpack(d)'); j = src33.index('c.log.clear(); nl[0] = 0'); exec(src33[i:j])
def get(which):
    c.m[0xada] = c.m[0xadc] = 0; c.log.clear(); nl[0] = 0; sent.clear()
    if which is not None: fzed(g, 47, which)
    fzed(g, 45, 0); fzed(g, 45, 127)
    for k in range(400):
        run(100_000)
        if c.m[MAP['MDS']] == 0 and c.m[0xada] == c.m[0xadc]: break
    r, ms = decode(outbytes()); hd = [m for m in ms if m[4] == 1]
    return r, (hd[0][5] if hd else None)
r, ver = get(ta)
check(r['rec'] == list(c.m[tv:tv + 0xc0]) and r['words'][:2000] == wb and ver == 0x40 + ta - 1, 'SEND WHICH %d: V%02d sent (header version %r = 40h + %d)' % (ta, ta, ver, ta - 1))
check(c.m[MAP['MDWH']] == 0, 'SEND WHICH applies once')
r, ver = get(None); g['run'](c, g['u'], 300_000)
m = [x.rstrip() for x in lcds(g)]   # (get() clears the log)
check(ver is None and 'MIDI SEND: EMPTY' in m, 'then the edit voice again (here empty: MIDI SEND: EMPTY, %r)' % m[-2:])
print('ALL PASS' if ok else 'SOME FAIL')
