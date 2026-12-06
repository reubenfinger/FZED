# RH37: FZED 46 VOICE TABLE: the 64 voice records go to MIDI OUT (type 5 messages, as MIDI SEND's header: the voice in
# the version byte, the area's words, the record packed), then the end message with status 2.
#   python3 vtab37.py BUILD
import os, sys
T = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(T, 'mdump33.py')).read()
exec(src.split("c.log.clear(); nl[0] = 0; sent.clear(); L0 = len(lcds(g))")[0])
c.log.clear(); nl[0] = 0; sent.clear(); L0 = len(lcds(g))
c.m[EV + 0x10 + 0xc0 * 0] = c.m[EV + 0x10]      # (as is)
fzed(g, 46, 0); fzed(g, 46, 127)
for k in range(300):
    run(100_000)
    if c.m[MDS] == 0 and c.m[0xada] == c.m[0xadc]: break
ms = []; cur = None
for b in outbytes():
    if b == 0xf0: cur = [b]
    elif cur is not None:
        cur.append(b)
        if b == 0xf7: ms.append(cur); cur = None
t5 = [m for m in ms if m[1:5] == [0x7d, 0x46, 0x5a, 5]]
end = [m for m in ms if m[1:5] == [0x7d, 0x46, 0x5a, 3]]
okck = all((sum(m[5:-2]) & 0x7f) == m[-2] for m in t5)
recs_ok = all(unpack(m[9:-2])[:0xc0] == list(c.m[0x2288 + 0xc0 * m[5]:0x2288 + 0xc0 * m[5] + 0xc0]) for m in t5)
check(len(t5) == 64 and [m[5] for m in t5] == list(range(64)) and okck and recs_ok, '64 records, voices 0-63 in order, checksums right, each as in memory')
check(end and end[-1][7] == 2, 'end message: status 2 (voice table)')
m_ = [x.rstrip() for x in lcds(g)[L0:]]
check('VOICE TABLE SENT' in m_, 'FZ says VOICE TABLE SENT (%r)' % m_[-2:])
print('ALL PASS' if ok else 'SOME FAIL')
if os.environ.get('VTAB_OUT'):
    import json; json.dump({'messages': ms}, open(os.environ['VTAB_OUT'], 'w'))
