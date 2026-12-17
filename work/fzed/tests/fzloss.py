# RH46g: the FZ's clock losing ticks, as measured on the FZ (tempo 61 / 120 / 187, single notes and 4-note chords):
# 2.9 ms in each note call (FZ call 33h), 8.8 ms more each step, and while notes sound (5 + 4 a note) / 256 of the
# time. The emulator's FZ calls cost nothing, so a test adds these to a real-time count 40Ah never sees.
#   L = FZLoss(c, run); L.on = True; L.run(n) ... L.real (40Ah units, 103,680 a second); L.steps: real times of steps
class FZLoss:
    def __init__(s, c, run):
        s.c = c; s._run = run; s.on = False; s.real = 0; s.last = s.t40(); s.lastcall = -10 ** 9
        s.n = 0; s.newstep = True; s.steps = []; s.calls = 0
        prev = c.int3
        def i3():
            sp = c.r['sp']
            if c.rd16(sp) == 0x33:          # (the call's own time and the step's come after it starts: a test's
                stt, vel = c.rd16(sp + 2), c.rd16(sp + 6)   # hook sees the call when it starts)
                s.tick(); prev()
                gap = s.real - s.lastcall > 2074          # (20 ms after the last call: a new step; a chord's notes come a pass apart)
                if gap: s.newstep = True
                if s.on: s.lose(304)
                s.lastcall = s.real; s.calls += 1
                if stt == 0x90 and vel:
                    if s.newstep:
                        if s.on: s.lose(912)
                        s.n = 0; s.newstep = False; s.steps.append(s.real)
                    s.n += 1
            else: prev()
        c.int3 = i3
    def t40(s): return s.c.m[0x40a] | (s.c.m[0x40b] << 8)
    def tick(s):            # (the share lost while notes sound, as 40Ah moves: right inside a long run too)
        r = s.t40(); d = (r - s.last) & 0xffff; s.last = r; s.real += d
        if s.on and s.n: s.real += d * (5 + 4 * min(s.n, 8)) / 256
        return d
    def lose(s, units):     # real time passes that 40Ah never sees (as on the FZ: its ticks missed)
        s.tick(); s.real += units
    def run(s, n):
        s._run(n); s.tick()
