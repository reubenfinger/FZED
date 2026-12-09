# RH43: AUTO-NAMING. A finished take is named 'TAKE001 36K ' (count since FZED started, the rate) unless the voice has
# a name of its own; an earlier TAKE name is replaced by the next. CHOP's slices: the source's name (up to 9 characters)
# and the slice number, or 'SLICE nn' for a nameless source.
#   python3 names43.py BUILD
import os, sys
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
g = boot(); c = g['c']; run = lambda n: g['run'](c, g['u'], n)
EV = c.rd16(0xe04)
name = lambda v: bytes(c.m[v + 0xb2:v + 0xbe]).decode('latin1')
def setname(v, t): c.m[v + 0xb2:v + 0xbe] = t.ljust(12)[:12].encode('latin1')
def take(rate=0):
    c.m[EV + 0xb1] = rate
    g['midi'](c, 0xb0, 106, 0x50); run(300000)
    c.genplay = 1; g['u'].feed([0xb0, 107, 0x7f]); run(800000)
    c.genplay = 0; run(800000)
setname(EV, ''); c.wr16(EV + 0x10, 0)                 # an empty voice (a voice that holds sound is USED until a take)
take(0); n1 = name(EV)
check(n1 == 'TAKE001 36K ', 'a take into a nameless voice: %r' % n1)
take(3); n2 = name(EV)
check(n2 == 'TAKE002 4.5K', 'the next take replaces the TAKE name: %r' % n2)
setname(EV, 'MY PAD')
take(1); n3 = name(EV)
check(n3 == 'MY PAD      ', 'a voice with its own name keeps it: %r' % n3)
# CHOP: 4 even slices of the voice
def chop():
    for b in ((99, 20), (98, 0), (98, 127)): g['midi'](c, 0xb0, *b); run(400000)
    run(2000000)
    return [name(0x2288 + 0xc0 * k) for k in range(64) if 0x2288 + 0xc0 * k != EV and c.rd16(0x2288 + 0xc0 * k + 0x10)]
setname(EV, 'BREAKBEAT LOOP')
got = chop()
check(got[:2] == ['BREAKBEAT 01', 'BREAKBEAT 02'] and all(x.startswith('BREAKBEAT ') for x in got), 'slices named after the source: %r' % got[:4])
setname(EV, 'KICK')
for k in range(64):
    v = 0x2288 + 0xc0 * k
    if v != EV: c.m[v:v + 0xc0] = bytes(0xc0)
got = chop()
check(got[:2] == ['KICK 01     ', 'KICK 02     '], 'a short name: %r' % got[:2])
for k in range(64):
    v = 0x2288 + 0xc0 * k
    if v != EV: c.m[v:v + 0xc0] = bytes(0xc0)
setname(EV, '')
got = chop()
check(got[:2] == ['SLICE 01    ', 'SLICE 02    '], 'a nameless source: %r' % got[:2])
print('ALL PASS' if ok else 'SOME FAIL')
