# RH17: a wavetable made with nothing in the edit voice straight after FZED starts, as a preset wave could be.
# Start-up (the start-up overlay, fx/ov7.asm) now sets an empty edit voice up as NEW VOICE does (PREADY), so Render's
# check (CHOK) takes it; before, PREADY stayed 0 until a voice was made and Render did nothing.
#   python3 empty17.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
# 1. the real start-up (startup41.py's fixture): an empty edit voice is set up, the EMPTY-REC READY line as before
sys.argv = [sys.argv[0]]
cwd = os.getcwd(); os.chdir(T); sys.path.insert(0, T)
exec(open(os.path.join(T, 'startup41.py')).read().split('ok = True')[0])
os.chdir(cwd)
for ev, name in ((0, 'empty edit voice'), (0x1d7, 'voice in the edit buffer')):
    c, _, _ = boot(os.path.join(B, 'fzedflat.bin'), ev)
    lcd = [x[2].strip() for x in c.log if x[0] == 'lcd']
    check(c.m[0x8014] == 1 and ('EMPTY-REC READY' in lcd) == (ev == 0), '%s: set up at start-up (PREADY %d, %r)' % (name, c.m[0x8014], lcd[-2:]))
# 2. so set up, Render makes the table in it (WAVETABLE MORPH, 8 frames of 164)
sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = ok if 'ok' in dir() else True
for ready in (1, 0):
    g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
    c.wr16(EV + 0x10, 0); c.m[0x8014] = ready
    for n, v in ((113, 3 * 32 + 8), (114, 9), (115, 30), (116, 127)): cc(g, n, v)
    fzed(g, 19, 24); render(g); g['run'](c, g['u'], 20_000_000)
    L2 = [x[2].rstrip() for x in c.log if x[0] == 'lcd']
    made = 'TABLE READY' in L2 and c.rd16(EV + 0x10) != 0
    check(made == bool(ready), 'empty voice, %s: %s (%r)' % ('set up (RH17 start-up)' if ready else 'not set up (RH16 start-up)', 'table made' if made else 'Render does nothing', L2[-1:]))
print('ALL PASS' if ok else 'SOME FAIL')
