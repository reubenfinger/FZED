# RH15: STATUS OUT's text coming back into the FZ (CC9 on channel 16) no longer loads a preset wave: only CC9 = 127 fires.
#   python3 echo15.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
sys.argv = [sys.argv[0], sys.argv[1]]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
lcd = lambda c: [x[2].strip() for x in c.log if x[0] == 'lcd']
g = boot(); c = g['c']; c.wr16(c.rd16(0xe04) + 0x10, 0)   # an empty edit voice: a preset wave gets new memory
cc(g, 111, 50)                                  # wave 6 (SINE) chosen
c.log.clear()
for ch in b'INPUT x010 ':                       # the echoed message, on channel 16 and on the FZ's own channel
    g['midi'](c, 0xbf, 9, ch); g['midi'](c, 0xb0, 9, ch)
g['midi'](c, 0xb0, 9, 0); g['run'](c, g['u'], 3_000_000)
check(not any('LOADED' in x for x in lcd(c)), "echoed 'INPUT x010' (a space, then 'x' = 120) loads nothing (%s)" % lcd(c)[-2:])
c.log.clear(); cc(g, 9, 0); cc(g, 9, 127); g['run'](c, g['u'], 3_000_000)
check(any('WAVE 06 LOADED' in x for x in lcd(c)), 'CC9 0 then 127 still loads it (%s)' % lcd(c)[-2:])
print('ALL PASS' if ok else 'SOME FAIL')
