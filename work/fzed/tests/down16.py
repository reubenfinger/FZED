# RH16: the loop window stepping down in two: the new start with the old end first, then the new end once no playing
# generator is in the frame being dropped (the GAA's current-address readback, command 80xx on port 06, the answer
# on ports 04 / 02 once port 1Ah bit 0 is set). Also: the preset waves (CC111 / CC9) are gone.
#   python3 down16.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
sys.argv = [sys.argv[0], sys.argv[1]]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
lcd = lambda c: [x[2].strip() for x in c.log if x[0] == 'lcd']
def setup():
    g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04); c.wr16(EV + 0x10, 0)
    for n, v in ((113, 3 * 32 + 8), (114, 9), (115, 30), (116, 127)): cc(g, n, v)   # MORPH, 8 frames of 164
    fzed(g, 19, 24); render(g); g['run'](c, g['u'], 20_000_000)
    cc(g, 10, 3); cc(g, 11, 96)                                                      # WHOLE FRAMES (no glide)
    d32 = lambda a: c.rd16(a) | (c.rd16(a + 2) << 16)
    st = d32(EV + 8) & 0x1fffff
    loop = lambda: ((d32(EV + 0x14) & 0x1fffff) - st, (d32(EV + 0x34) & 0x1fffff) - st)
    for k in range(8): c.m[0x5420 + k * 0x3a] = 0xff                                # generators idle
    return g, c, EV, st, loop
L = 164
# 1. up, then down by one frame with generator 0 in the frame being dropped for its first 40 looks
g, c, EV, st, loop = setup()
cc(g, 10, 4); cc(g, 11, 127); g['run'](c, g['u'], 800000)
top = loop()
c.m[0x5420] = 0                                  # generator 0 playing this voice, in loop 0
c.wr16(0x5420 + 0xa, EV); c.m[0x5420 + 0xe] = 0; c.m[0x5420 + 0xf] = 0x3f
def gacmds():                                    # RH17: the loop restart (GA1 41xx) / trigger (GA2 41xx) sent, in order
    out = []; pr = {}
    for x in c.log:
        if x[0] != 'outw': continue
        pr[x[1]] = x[2]
        if x[1] == 6 and x[2] >> 8 == 0x41: out.append(('restart', (pr.get(0, 0) | (pr.get(2, 0) & 0x1f) << 16) - st))
        if x[1] == 0xe and x[2] >> 8 == 0x41: out.append(('trigger', (pr.get(8, 0) | (pr.get(0xa, 0) & 0x1f) << 16) - st))
    return out
state = {'n': 0, 'seen': [], 'drop': 7, 'cmd': []}
def hook(p):
    if p == 0x1a: return 3
    if p in (2, 4):
        inside = state['n'] < 80                  # (two reads a look: ports 04 then 02)
        a = st + state['drop'] * L + (20 if inside else -L + 5)   # in the frame being dropped, or the one below
        if p == 2: state['n'] += 1; state['seen'].append(loop()); state['cmd'].append(len(gacmds()) if state['n'] in (1, 79) else None)
        return (a & 0xffff) if p == 2 else (a >> 16)
    return c.ports.get(p, 0)
c.inhook = hook
cc(g, 10, 4); cc(g, 11, 127 - 18); g['run'](c, g['u'], 3_000_000)   # 127 -> 109: frame 7 -> 6
mid = state['seen'][:40]
cm = gacmds(); k1 = state['cmd'][0]; k79 = state['cmd'][78]
check(k1 is not None and cm[:k1][-2:] == [('restart', 6 * L), ('trigger', 8 * L)] and k79 == k1, 'RH17: before the looks the playing note is sent the new start with the old end, and nothing more while it is in frame 7 (%s)' % (cm[:k1][-2:],))
check(('trigger', 7 * L) in cm[k1:] and ('trigger', 7 * L) not in cm[:k1], 'RH17: the new end is sent to it after the looks (%s)' % (cm[k1:][:4],))
check(top == (7 * L, 8 * L), 'Window Position 127: the last frame (%s)' % (top,))
check(loop() == (6 * L, 7 * L), 'one step down: the loop ends on frame 6 (%s)' % (loop(),))
check(state['n'] >= 41 and all(s == (6 * L, 8 * L) for s in mid), 'while generator 0 is in frame 7, the loop is frame 6 + 7 (the new start, the old end): %d looks, %s' % (state['n'], mid[:2]))
# 1b. RH18: a chord: each note gets the new end on its own, as it arrives in the first half of the new frame (generator 0
# after 40 looks, generator 1 after 120); one seen in the second half waits for its next time round
c.wr16(0x5420 + 0x3a + 0xa, EV); c.m[0x5420 + 0x3a] = 0; c.m[0x5420 + 0x3a + 0xe] = 0; c.m[0x5420 + 0x3a + 0xf] = 0x3f
cc(g, 10, 4); cc(g, 11, 127); g['run'](c, g['u'], 800000)          # back to the top frame
c.log.clear(); st2 = {'n': 0, 'g': 0, 'ev': []}
def hook2(p):
    if p == 0x1a: return 3
    if p == 6: pass
    if p in (2, 4):
        gen = next((x[2] for x in reversed(c.log) if x[0] == 'outw' and x[1] == 6), 0) & 0xff
        k = st2['n']
        if gen == 1: a = st + 7 * L + 20 if k < 80 else st + 6 * L + 5            # gen 0: arrives at look ~40
        else: a = st + 7 * L + 50 if k < 160 else (st + 6 * L + 120 if k < 200 else st + 6 * L + 3)   # gen 1: 2nd half first, then 1st
        if p == 2: st2['n'] += 1; st2['ev'].append((k, gen, len(c.log)))
        return (a & 0xffff) if p == 2 else (a >> 16)
    return c.ports.get(p, 0)
c.inhook = hook2
cc(g, 10, 4); cc(g, 11, 127 - 18); g['run'](c, g['u'], 6_000_000)
trig = []; pr = {}
for x in c.log:
    if x[0] != 'outw': continue
    pr[x[1]] = x[2]
    if x[1] == 0xe and x[2] >> 8 == 0x41: trig.append(((pr.get(8, 0) | (pr.get(0xa, 0) & 0x1f) << 16) - st, x[2] & 0xff))
n_at = lambda gen: next((k for k, gg, nt in st2['ev'] if gg == gen and k >= (80 if gen == 1 else 200)), None)
first = [t for t in trig if t[0] == 7 * L]
check(len(first) >= 2 and first[0][1] == 1 and first[1][1] == 2, 'RH18 chord: generator 0 gets the new end first, then generator 1 (%s)' % first[:3])
def trig_at(n):                                   # triggers sent before log entry n: (value, generator mask)
    out = []; pr = {}
    for x in c.log[:n]:
        if x[0] != 'outw': continue
        pr[x[1]] = x[2]
        if x[1] == 0xe and x[2] >> 8 == 0x41: out.append(((pr.get(8, 0) | (pr.get(0xa, 0) & 0x1f) << 16) - st, x[2] & 0xff))
    return out
mid1 = [n for k, gg, n in st2['ev'] if gg == 2 and k < 160]
check(mid1 and (7 * L, 1) in trig_at(mid1[-1]) and (7 * L, 2) not in trig_at(mid1[-1]), 'RH18 chord: generator 0 had its new end while generator 1 was still in the old frame, generator 1 not yet (%s; %s)' % (trig_at(mid1[-1])[-3:] if mid1 else None, [(k, gg) for k, gg, n in st2['ev']][:4]))
sh = [n for k, gg, n in st2['ev'] if gg == 2 and 160 <= k < 200]
check(sh and (7 * L, 2) not in trig_at(sh[-1]) and (7 * L, 2) in trig, 'RH18 chord: generator 1 seen in the second half of the new frame waits for its next time round, then gets it')
c.inhook = hook; state['n'] = 0
c.wr16(0x5420 + 0x3a + 0xa, 0); c.m[0x5420 + 0x3a] = 0xff
# 2. timed out: a generator that never leaves: the end goes in anyway
state['n'] = -10**9; state['seen'] = []; state['drop'] = 6
cc(g, 10, 4); cc(g, 11, 127 - 36); g['run'](c, g['u'], 30_000_000)
check(loop() == (5 * L, 6 * L) and len(state['seen']) >= 590, 'a note that never leaves: the end goes in after the looks run out (%d looks, %s)' % (len(state['seen']), loop()))
# 3. up steps need no looks
state['n'] = 10**9; state['seen'] = []
cc(g, 10, 4); cc(g, 11, 127); g['run'](c, g['u'], 1_000_000)
check(loop() == (7 * L, 8 * L) and state['seen'] == [], 'a step up: straight there, no looks (%d)' % len(state['seen']))
# 4. preset waves gone
g, c, EV, st, loop = setup(); c.log.clear()
before = [g['wv'](st + i) for i in range(64)]
cc(g, 111, 50); cc(g, 9, 0); cc(g, 9, 127); g['run'](c, g['u'], 3_000_000)
check(not any('LOADED' in x or 'REFUSED' in x for x in lcd(c)) and [g['wv'](st + i) for i in range(64)] == before, 'CC111 + CC9 0 / 127: nothing (preset waves removed) (%s)' % lcd(c)[-2:])
print('ALL PASS' if ok else 'SOME FAIL')
