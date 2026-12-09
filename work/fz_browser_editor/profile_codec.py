"""RH41: profile.js packed (about a third of its size) and read back.

outputs/FZED/profile.js used to carry, for each of its ~400 controls, 128 ready-made value texts ('CC074 VAL 000' ...)
and 0-127 raw value lists. Packed: a run of texts 'PREFIX000'..'PREFIXnnn' becomes {"$p": prefix, "$n": count}, 0..n-1
becomes {"$i": n}, other lists run-length {"$r": [[value, count], ...]}, and repeated long parts are shared through a
table ({"$k": i} -> "$t"[i]). profile.js keeps window.FZ_PROFILE exactly as before: a few lines of script expand it
before editor.js runs. read(path) gives the full profile in Python (build_presets.py, make_cc_appendix.py,
package_editor.py); write(path, profile) packs it.
"""
import json, re

PACKED = 'window.FZ_PROFILE_PACKED = '
EXPAND_JS = r'''window.FZ_PROFILE = (function (p) {   // RH41: profile_codec.py packs; this expands (same object as before)
  var t = p.$t || [];
  function x(v) {
    if (Array.isArray(v)) return v.map(x);
    if (v && typeof v == 'object') {
      if ('$k' in v) return x(t[v.$k]);
      if ('$p' in v) { var a = []; for (var i = 0; i < v.$n; i++) a.push(v.$p + String(i).padStart(3, '0')); return a; }
      if ('$i' in v) { var b = []; for (var j = 0; j < v.$i; j++) b.push(j); return b; }
      if ('$r' in v) { var c = []; x(v.$r).forEach(function (r) { for (var k = 0; k < r[1]; k++) c.push(r[0]); }); return c; }
      var o = {}; for (var key in v) if (key != '$t') o[key] = x(v[key]); return o;
    }
    return v;
  }
  return x(p);
})(window.FZ_PROFILE_PACKED);
'''

def _enc(v):
    if isinstance(v, list):
        n = len(v)
        if n >= 8 and all(isinstance(s, str) for s in v):
            m = [re.match(r'^(.*?)(\d{3})$', s) for s in v]
            if all(m) and len({x.group(1) for x in m}) == 1 and [int(x.group(2)) for x in m] == list(range(n)):
                return {'$p': m[0].group(1), '$n': n}
        if n >= 8 and all(isinstance(s, int) and not isinstance(s, bool) for s in v) and v == list(range(n)):
            return {'$i': n}
        e = [_enc(x) for x in v]
        if n >= 8:
            r = []
            for x in e:
                if r and r[-1][0] == x: r[-1][1] += 1
                else: r.append([x, 1])
            if len(json.dumps({'$r': r}, separators=(',', ':'))) < len(json.dumps(e, separators=(',', ':'))):
                return {'$r': r}
        return e
    if isinstance(v, dict):
        return {k: _enc(x) for k, x in v.items()}
    return v

def pack(profile):
    p = _enc(profile)
    # share long parts that occur more than once
    seen = {}
    def walk(v):
        if isinstance(v, (list, dict)):
            s = json.dumps(v, separators=(',', ':'), sort_keys=True)
            if len(s) >= 120: seen[s] = seen.get(s, 0) + 1
            for x in (v.values() if isinstance(v, dict) else v): walk(x)
    walk(p)
    table, index = [], {}
    def share(v):
        if isinstance(v, (list, dict)):
            s = json.dumps(v, separators=(',', ':'), sort_keys=True)
            if seen.get(s, 0) > 1:
                if s not in index: index[s] = len(table); table.append(None); table[index[s]] = inner(v)
                return {'$k': index[s]}
            return inner(v)
        return v
    def inner(v):
        return {k: share(x) for k, x in v.items()} if isinstance(v, dict) else [share(x) for x in v]
    out = inner(p)
    out['$t'] = table
    return out

def unpack(p):
    t = p.get('$t', [])
    def x(v):
        if isinstance(v, list): return [x(a) for a in v]
        if isinstance(v, dict):
            if '$k' in v: return x(t[v['$k']])
            if '$p' in v: return ['%s%03d' % (v['$p'], i) for i in range(v['$n'])]
            if '$i' in v: return list(range(v['$i']))
            if '$r' in v: return [a for a, k in x(v['$r']) for _ in range(k)]
            return {k: x(a) for k, a in v.items() if k != '$t'}
        return v
    return x(p)

def read(path):
    s = open(path, encoding='utf8').read()
    if PACKED in s:
        return unpack(json.loads(s.split(PACKED, 1)[1].split('\n', 1)[0].rstrip().rstrip(';')))
    return json.loads(s.split(' = ', 1)[1].rstrip().rstrip(';'))

def write(path, profile):
    p = pack(profile)
    assert unpack(p) == profile
    open(path, 'w', encoding='utf8').write('"use strict";\n' + PACKED + json.dumps(p, separators=(',', ':')) + ';\n' + EXPAND_JS)

if __name__ == '__main__':      # python3 profile_codec.py outputs/FZED/profile.js: pack it in place (it may be packed already)
    import sys
    f = sys.argv[1]; prof = read(f); before = len(open(f, encoding='utf8').read()); write(f, prof)
    print('%s: %d -> %d bytes' % (f, before, len(open(f, encoding='utf8').read())))
