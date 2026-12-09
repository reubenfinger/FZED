# RH42: the timer hook and FZED 48 LOOP TIME. After start-up our handler is on the FZ's timer vector (20h) with the FZ's
# own kept; an interrupt with a MIDI clock byte (F8h) just in notes when it came; the main loop taking it later notes
# how long it waited; the main loop's longest pass is kept too; FZED 48 shows both ('L012.3  C004.5MS') and starts
# again; leaving FZED puts the FZ's handler back.
#   python3 sched42.py BUILD
import os, sys
os.environ['FZTIMER'] = '0'          # the test moves the FZ's tick counter (40Ah) itself
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
g = boot(); c = g['c']
M = lambda k: MAP[k]
STUB = 0xD7B0                         # the FZ's handler, as far as this test goes: an IRET in the overlay's spare top
check(c.rd16(0x80) == M('SCHISR') and c.rd16(0x82) == 0, 'start-up: our handler on vector 20h (%04X)' % c.rd16(0x80))
def irq():
    c.m[STUB] = 0xCF
    c.wr16(M('SCHOLD'), STUB); c.wr16(M('SCHOLD') + 2, 0)
    ip, sp = c.ip, c.r['sp']
    c.push(0x0202); c.push(0); c.push(ip); c.ip = c.rd16(0x80)
    for _ in range(5000):
        c.step()
        if c.ip == ip and c.r['sp'] == sp: return True
    return False
def setT(t): c.wr16(0x40a, t & 0xffff)
setT(0x1000)
g['midi'](c, 0xF8)
check(irq(), 'an interrupt runs our handler and returns through the FZ\'s')
check(c.rd16(M('SCHCT')) == 0x1000 and c.rd16(M('SCHCI')) != 0xffff, 'the clock byte noted when it came (40Ah %04X, place %d)' % (c.rd16(M('SCHCT')), c.rd16(M('SCHCI'))))
setT(0x1000 + 30 * 0x20)              # 30 ticks (9.3 ms) later the main loop gets to it
g['run'](c, g['u'], 300000)
check(c.rd16(M('SCHLM')) == 30 * 0x20 and c.rd16(M('SCHCI')) == 0xffff, 'the main loop took it 30 ticks later (%d)' % (c.rd16(M('SCHLM')) // 0x20))
# a long pass: at the top of the main loop, the pass that ends there is made to have begun 25 ticks ago
for _ in range(400000):
    if c.ip == M('LPMEAS'): break
    g['u'].tick(); c.step()
check(c.ip == M('LPMEAS'), 'the main loop measures each pass (LPMEAS reached)')
c.wr16(M('LPMX'), 0)                  # (RH44: the test's own timer jumps above may have landed inside a pass: not this check's)
c.wr16(M('LPT'), c.rd16(0x40a) - 25 * 0x20)
g['run'](c, g['u'], 50000)
lp = c.rd16(M('LPMX'))
check(lp == 25 * 0x20, 'the longest pass kept (%d ticks)' % (lp // 0x20))
def txt(v):
    t = min(9999, (v * 99) >> 10); return '%03d.%d' % (t // 10, t % 10)
n0 = len(lcds(g)); fzed(g, 48, 127); g['run'](c, g['u'], 300000)
want = 'L%s  C%sMS' % (txt(lp), txt(30 * 0x20))
got = lcds(g)[n0:]
check(any(x.startswith(want) for x in got), 'FZED 48 LOOP TIME shows %r (%r)' % (want, got[-2:]))
check(c.rd16(M('LPMX')) < 0x20 and c.rd16(M('SCHLM')) == 0, 'then both start again')
c.keyq = [0x15]; g['run'](c, g['u'], 600000)
check(c.exited and c.rd16(0x80) == STUB and c.rd16(0x82) == 0, 'leaving (ESC): the FZ\'s handler is back on vector 20h (%04X)' % c.rd16(0x80))
print('ALL PASS' if ok else 'SOME FAIL')
