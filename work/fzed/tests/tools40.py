# PERF40A tools: chop through the tools overlay, choke, slice keys, copy voice (shared wave), shared-wave guards
# RH41: the slice tools load from tools overlay 2 (sector 47) since RH41, tools overlay 1 (46) before: either is accepted.
import os
V = os.environ.get('VER', 'perf40e')
VC = 'perf99' if V.startswith('fzed') else V   # RH41: FZED builds are newer than every PERF version these checks name
exec(open('romfix.py').read())
src = romfix(open('cap_t.py').read()).replace('perf38t', V)
exec(src.split("cc(102, 64); cc(103, 5 * 8)")[0])
loads = []
prev3 = c.int3
def i3t():
    sp = c.r['sp']; fn = c.rd16(sp); a = [c.rd16(sp + 2 * i) for i in range(1, 5)]
    if fn == 0xbf: loads.append(a[0])
    if fn == 119: loads.append('DEL119')
    prev3()
c.int3 = i3t
def m(*b): midi(c, *b); run(c, u, 250000)
def lcd1(): return [x[2] for x in c.log if x[0] == 'lcd' and not x[2].startswith(('C=', 'P='))][-1]
def par(n, v, ch=0): m(0xb0 | ch, 10, n); m(0xb0 | ch, 11, v)
EVp = lambda: c.rd16(0xe04)
vn = lambda si: (si - 0x2288) // 0xc0 + 1
def res(name, ok, info=''): print(('PASS ' if ok else 'FAIL ') + name, info)
try:
    ev0 = EVp()
    c.wr16(ev0, 0x1000); c.wr16(ev0 + 4, 0x2008)       # its allocation (stored start / end)
    nxt = [0x30000]
    p117 = c.int3
    def i3a():
        sp = c.r['sp']; fn = c.rd16(sp); a = [c.rd16(sp + 2 * i) for i in range(1, 5)]
        if fn == 117 and a[2] == 1816 and a[3] == 0:     # the preset-wave allocation (tchop's model sizes chop slices)
            si = a[0]; s0 = nxt[0]; e0 = s0 + 1816; nxt[0] = e0 + 16
            for off, v in ((0, s0), (4, e0), (8, s0), (0xc, e0)): c.wr16(si + off, v & 0xffff); c.wr16(si + off + 2, v >> 16)
            c.r['ax'] = c.r['bx'] = 0; return
        p117()
    c.int3 = i3a
    par(126, 0); par(126, 127); cpa = EVp()
    loads.clear(); m(0xb0, 111, 1 * 8 + 4); m(0xb0, 9, 0); m(0xb0, 9, 127)
    res('RH16: CC111 + CC9 (the preset waves are removed) leave the voice and its copy alone', 'DEL119' not in loads and (c.rd16(ev0), c.rd16(ev0 + 4)) == (0x1000, 0x2008) and 'LOADED' not in lcd1(), '%r' % lcd1())
    m(0xb0, 16, 0); c.wr16(0xe04, ev0); c.wr16(0xe02, vn(ev0) - 1); c.wr16(MAP['RV'], ev0); c.wr16(MAP['CURV'], ev0)   # back to the original (as the FZ's voice select would)
    m(0xb0, 99, 40)                         # 8 slices
    m(0xb0, 98, 0); m(0xb0, 98, 127)        # chop
    B = c.rd16(MAP['CHBANK']); n = c.m[MAP['CHCNT']]
    res('chop through the overlay', n == 8 and 46 in loads, '%s slices, loads %s, LCD %r' % (n, loads, lcd1()))
    res('chop places output FFh (choke off)', all(c.m[B + 0x182 + i] == 0xff for i in range(n)))
    res('slice keys C2 up', [c.m[B + 0x102 + i] for i in range(n)] == list(range(36, 44)))
    par(121, 127)
    res('OUTPUT 8: every place 80h', all(c.m[B + 0x182 + i] == 0x80 for i in range(n)), repr(lcd1()))
    par(121, 20)
    res('OUTPUT 1: every place 01h', all(c.m[B + 0x182 + i] == 1 for i in range(n)), repr(lcd1()))
    par(121, 60)
    res('OUTPUT 4: every place 08h', all(c.m[B + 0x182 + i] == 8 for i in range(n)), repr(lcd1()))
    par(121, 0)
    res('OUTPUT OFF: FFh again', all(c.m[B + 0x182 + i] == 0xff for i in range(n)), repr(lcd1()))
    par(121, 30); m(0xb0, 98, 0); m(0xb0, 98, 127)
    res('a new chop uses the OUTPUT setting (2 = 02h)', all(c.m[B + 0x182 + i] == 2 for i in range(c.m[MAP['CHCNT']])), repr(lcd1()))
    for i in range(0x400): c.m[0xd400 + i] = 0x33          # live FX / curve build used D400h meanwhile
    loads.clear(); par(122, 40); par(127, 127)
    res('SLICE OUTPUT: only slice 3 on out 8 (overlay reloaded)', [c.m[B + 0x182 + i] for i in range(n)] == [2, 2, 0x80, 2, 2, 2, 2, 2] and loads in ([46], [47]), '%s %r' % (loads, lcd1()))
    loads.clear(); par(127, 0); res('SLICE OUTPUT OFF, no reload', c.m[B + 0x182 + 2] == 0xff and loads == [], repr(lcd1()))
    par(122, 0)
    res('SLICE 1 shown', lcd1().startswith('SL01 C_2-C_2-C_2' if VC >= 'perf40h' else 'SL01 036-036-036'), repr(lcd1()))
    for i in range(0x400): c.m[0xd400 + i] = 0x33          # live FX / curve build used D400h meanwhile
    loads.clear(); par(122, 0)
    res('overlay reloaded after D400h was reused', loads in ([46], [47]) and lcd1().startswith('SL01'), '%s %r' % (loads, lcd1()))
    loads.clear(); par(122, 0); res('no reload while it is still there', loads == [])
    par(124, 12 if VC >= 'perf40e' else 24)   # slice 1 lowest key C1 (40E: 12 semitones below)
    sv = c.rd16(MAP['CHV'])
    res('slice 1 lowest C1: place and voice', (c.m[B + 0x42], c.m[B + 0x102], c.m[B + 2]) == (24, 36, 36) and (c.m[sv + 0xaf], c.m[sv + 0xb0], c.m[sv + 0xae]) == (24, 36, 36), repr(lcd1()))
    par(122, 40)                            # slice 3 (40*8/128 = 2.5 -> 2)
    par(123, 38)                            # move slice 3 from D2 (38) .. it is 38 already: move to 50
    par(123, 50)
    s3 = c.rd16(MAP['CHV'] + 4)
    res('slice 3 moved to D3 (50)', (c.m[B + 2 + 2], c.m[B + 0x42 + 2], c.m[B + 0x102 + 2]) == (50, 50, 50) and c.m[s3 + 0xb0] == 50, repr(lcd1()))
    par(125, 5 if VC >= 'perf40e' else 55)
    res('slice 3 highest G3 (55)', c.m[B + 2 + 2] == 55 and c.m[s3 + 0xae] == 55, repr(lcd1()))
    if VC >= 'perf40e':
        par(125, 24); res('highest 24 semitones above (D5, 74)', c.m[B + 2 + 2] == 74, repr(lcd1()))
    else:
        par(125, 120)
        res('highest kept within 3 octaves of the original', c.m[B + 2 + 2] == 86, repr(lcd1()))
    # copy voice
    m(0xb0, 98, 0)                          # play the voice again
    src_v = EVp(); par(126, 0); par(126, 127)
    cp = EVp()
    res('COPY VOICE: new edit voice', cp != src_v and c.rd16(cp + 0x10) != 0, '%s -> %s %r' % (vn(src_v), vn(cp), lcd1()))
    res('copy shares the wave and keeps the sound', bytes(c.m[cp:cp + 0x10]) == bytes(c.m[src_v:src_v + 0x10]) and bytes(c.m[cp + 0x54:cp + 0xc0]) == bytes(c.m[src_v + 0x54:src_v + 0xc0]))
    par(126, 127); res('one copy per press', EVp() == cp)
    # shared guards
    m(0xb0, 100, 0); m(0xb0, 100, 127)
    res('DELETE UNUSED refused on a shared voice', 'SHARED' in lcd1(), repr(lcd1()))
    loads.clear()
    sv0 = (c.rd16(src_v), c.rd16(src_v + 4))
    m(0xb0, 106, 0); m(0xb0, 106, 127)     # arm on the used copy (127 = replace it)
    res('recording into the copy: no API 119, the original keeps its wave', 'DEL119' not in loads and c.rd16(src_v + 0x10) != 0 and (c.rd16(src_v), c.rd16(src_v + 4)) == sv0 and (c.rd16(cp), c.rd16(cp + 4)) != sv0, 'calls %s, copy wave %x-%x, original %x-%x %r' % (loads, c.rd16(cp), c.rd16(cp + 4), sv0[0], sv0[1], lcd1()))
except Exception as e:
    import traceback; traceback.print_exc()
    print(V, 'CRASH', type(e).__name__, e)
