#!/usr/bin/env python3
"""Run a .p8 cart headless: real Lua (lupa) + just enough PICO-8.

Not an emulator - a test harness.  Enough of the API to drive _init /
_update60 / _draw and get a PNG out, so a cart can be looked at without
owning PICO-8.
"""
import re, sys, os, json, math, random, argparse
from lupa import LuaRuntime
from PIL import Image

PAL = [(0,0,0),(29,43,83),(126,37,83),(0,135,81),(171,82,54),(95,87,79),
       (194,195,199),(255,241,232),(255,0,77),(255,163,0),(255,236,39),
       (0,228,54),(41,173,255),(131,118,156),(255,119,168),(255,204,170)]

# a 3x5 font, written out as pictures so the glyphs can be checked by eye
GLYPHS = {
 'a':".#. #.# ### #.# #.#", 'b':"##. #.# ##. #.# ##.", 'c':".## #.. #.. #.. .##",
 'd':"##. #.# #.# #.# ##.", 'e':"### #.. ##. #.. ###", 'f':"### #.. ##. #.. #..",
 'g':".## #.. #.# #.# .##", 'h':"#.# #.# ### #.# #.#", 'i':"### .#. .#. .#. ###",
 'j':"..# ..# ..# #.# .#.", 'k':"#.# #.# ##. #.# #.#", 'l':"#.. #.. #.. #.. ###",
 'm':"#.# ### ### #.# #.#", 'n':"##. #.# #.# #.# #.#", 'o':".#. #.# #.# #.# .#.",
 'p':"##. #.# ##. #.. #..", 'q':".#. #.# #.# ### .##", 'r':"##. #.# ##. #.# #.#",
 's':".## #.. .#. ..# ##.", 't':"### .#. .#. .#. .#.", 'u':"#.# #.# #.# #.# .##",
 'v':"#.# #.# #.# #.# .#.", 'w':"#.# #.# ### ### #.#", 'x':"#.# #.# .#. #.# #.#",
 'y':"#.# #.# .#. .#. .#.", 'z':"### ..# .#. #.. ###",
 '0':"### #.# #.# #.# ###", '1':".#. ##. .#. .#. ###", '2':"##. ..# .#. #.. ###",
 '3':"### ..# .## ..# ###", '4':"#.# #.# ### ..# ..#", '5':"### #.. ### ..# ###",
 '6':".## #.. ### #.# ###", '7':"### ..# .#. .#. .#.", '8':"### #.# ### #.# ###",
 '9':"### #.# ### ..# ##.",
 '.':"... ... ... ... .#.", ',':"... ... ... .#. #..", ':':"... .#. ... .#. ...",
 '-':"... ... ### ... ...", '*':"#.# .#. #.# ... ...", '!':".#. .#. .#. ... .#.",
 '?':"##. ..# .#. ... .#.", '/':"..# ..# .#. #.. #..", '(':"..# .#. .#. .#. ..#",
 ')':"#.. .#. .#. .#. #..", '+':"... .#. ### .#. ...", '=':"... ### ... ### ...",
 "'":".#. .#. ... ... ...", ' ':"... ... ... ... ...", '%':"#.# ..# .#. #.. #.#",
 '<':"..# .#. #.. .#. ..#", '>':"#.. .#. ..# .#. #..",
}
F = {}
for ch, pic in GLYPHS.items():
    v = 0
    for row in pic.split():
        for b in row:
            v = (v << 1) | (1 if b == '#' else 0)
    F[ch] = v

class P8:
    def __init__(self):
        self.fb = [[0]*128 for _ in range(128)]
        self.sheet = [[0]*128 for _ in range(128)]
        self.col, self.cx, self.cy = 6, 0, 0
        self.held, self.pressed = set(), set()
        self.data, self.hasdata = [0.0]*64, False
        self.frame = 0
    # ---- drawing -----------------------------------------------------
    def _p(self, x, y, c):
        x, y = int(x) - self.cx, int(y) - self.cy
        if 0 <= x < 128 and 0 <= y < 128:
            self.fb[y][x] = int(c) % 16
    def cls(self, c=0):
        c = int(c or 0) % 16
        self.fb = [[c]*128 for _ in range(128)]
    def pset(self, x, y, c=None): self._p(x, y, self.col if c is None else c)
    def rectfill(self, x0, y0, x1, y1, c=None):
        c = self.col if c is None else c
        x0, x1 = sorted((int(x0), int(x1))); y0, y1 = sorted((int(y0), int(y1)))
        for y in range(y0, y1+1):
            for x in range(x0, x1+1): self._p(x, y, c)
    def rect(self, x0, y0, x1, y1, c=None):
        c = self.col if c is None else c
        x0, x1 = sorted((int(x0), int(x1))); y0, y1 = sorted((int(y0), int(y1)))
        for x in range(x0, x1+1): self._p(x, y0, c); self._p(x, y1, c)
        for y in range(y0, y1+1): self._p(x0, y, c); self._p(x1, y, c)
    def line(self, x0, y0, x1, y1, c=None):
        c = self.col if c is None else c
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        dx, dy = abs(x1-x0), -abs(y1-y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self._p(x0, y0, c)
            if x0 == x1 and y0 == y1: break
            e2 = 2*err
            if e2 >= dy: err += dy; x0 += sx
            if e2 <= dx: err += dx; y0 += sy
    def circfill(self, cx, cy, r, c=None):
        c = self.col if c is None else c
        r = int(r)
        for y in range(-r, r+1):
            for x in range(-r, r+1):
                if x*x + y*y <= r*r + r: self._p(cx+x, cy+y, c)
    def ovalfill(self, x0, y0, x1, y1, c=None):
        c = self.col if c is None else c
        x0, x1 = sorted((int(x0), int(x1))); y0, y1 = sorted((int(y0), int(y1)))
        rx, ry = (x1-x0)/2, (y1-y0)/2
        mx, my = x0+rx, y0+ry
        for y in range(y0, y1+1):
            for x in range(x0, x1+1):
                dx = (x-mx)/(rx+0.5) if rx else 0
                dy = (y-my)/(ry+0.5) if ry else 0
                if dx*dx + dy*dy <= 1: self._p(x, y, c)
    def oval(self, x0, y0, x1, y1, c=None):
        c = self.col if c is None else c
        x0, x1 = sorted((int(x0), int(x1))); y0, y1 = sorted((int(y0), int(y1)))
        rx, ry = (x1-x0)/2, (y1-y0)/2
        mx, my = x0+rx, y0+ry
        for a in range(0, 360, 2):
            self._p(mx + rx*math.cos(math.radians(a)),
                    my + ry*math.sin(math.radians(a)), c)
    def circ(self, cx, cy, r, c=None):
        c = self.col if c is None else c
        r = int(r)
        for a in range(0, 360, 3):
            self._p(cx + r*math.cos(math.radians(a)),
                    cy + r*math.sin(math.radians(a)), c)
    def print(self, s, x=None, y=None, c=None):
        # pico-8 prints a whole number without a point on the end
        if isinstance(s, float) and s == int(s): s = int(s)
        s = str(s if s is not None else '')
        if x is None: x, y = 0, self.cy
        c = self.col if c is None else c
        px = int(x)
        for ch in s.lower():
            g = F.get(ch)
            if g is None: px += 4; continue
            for row in range(5):
                bits = (g >> (12 - row*3)) & 7
                for b in range(3):
                    if bits & (4 >> b): self._p(px+b, int(y)+row, c)
            px += 4
    def camera(self, x=0, y=0): self.cx, self.cy = int(x), int(y)
    # ---- the sprite sheet ---------------------------------------------
    # screen and sheet are both 128x128 at 4bpp, 64 bytes a row, the sheet
    # at 0x0 and the screen at 0x6000. only that one copy is modelled.
    def memcpy(self, dst, src, length):
        dst, src, length = int(dst), int(src), int(length)
        if src != 0x6000 or dst != 0x0:
            return
        rows = min(128, length // 64)
        for y in range(rows):
            self.sheet[y][:] = self.fb[y][:]
    def sspr(self, sx, sy, sw, sh, dx, dy, dw=None, dh=None, flip=False):
        sx, sy, sw, sh = int(sx), int(sy), int(sw), int(sh)
        dx, dy = int(dx), int(dy)
        dw = sw if dw is None else int(dw)
        dh = sh if dh is None else int(dh)
        if dw <= 0 or dh <= 0: return
        for y in range(dh):
            for x in range(dw):
                u = sx + (x * sw) // dw
                v = sy + (y * sh) // dh
                if 0 <= u < 128 and 0 <= v < 128:
                    c = self.sheet[v][u]
                    if c: self._p(dx + x, dy + y, c)   # 0 is transparent
    def color(self, c=6): self.col = int(c) % 16
    # ---- input / stubs -----------------------------------------------
    # ---- the save ------------------------------------------------------
    def cartdata(self, name=None): self.hasdata = True
    def dget(self, i): return self.data[int(i) % 64]
    def dset(self, i, v): self.data[int(i) % 64] = float(v)
    def btn(self, i=None, p=0):  return int(i) in self.held
    def btnp(self, i=None, p=0): return int(i) in self.pressed
    def sfx(self, *a): pass
    def music(self, *a): pass
    def spr(self, *a): pass
    def flip(self): pass
    def printh(self, s, *a): print('[printh]', s, file=sys.stderr)
    def png(self, path, scale=4):
        im = Image.new('RGB', (128, 128))
        im.putdata([PAL[self.fb[y][x]] for y in range(128) for x in range(128)])
        im.resize((128*scale, 128*scale), Image.NEAREST).save(path)

def preprocess(code):
    """PICO-8 shorthand -> plain Lua."""
    code = re.sub(r'(?<![:=~<>!])//(?!\])', '--', code)        # // comments
    code = code.replace('!=', '~=')
    # compound assignment:  a += b  ->  a = a + (b).  Anywhere in a line,
    # not just at the start of one: `if c then x+=1 end` is ordinary pico-8.
    LV = r'[A-Za-z_]\w*(?:\.[A-Za-z_]\w*|\[[^\]]*\])*'
    pat = re.compile(
        r'(?<![\w\.\]])(' + LV + r')\s*([+\-*/%^]|\.\.)=\s*'
        r'(.+?)(?=\s+end\b|\s+then\b|\s+else\b|\s*;'
        # pico-8 lets two statements share a line: a+=1 b+=2
        r'|\s+[A-Za-z_][\w.\[\]]*\s*(?:[+\-*/%^]|\.\.)?=|$)', re.M)
    for _ in range(8):
        new = pat.sub(lambda m: f'{m.group(1)} = {m.group(1)} '
                                f'{m.group(2)} ({m.group(3).rstrip()})', code)
        if new == code: break
        code = new
    # one-line if:  if (c) stmt   ->   if c then stmt end
    def oneline(m):
        head, cond, rest = m.group(1), m.group(2), m.group(3).strip()
        if rest == '' or rest.lower().startswith(('then', 'and', 'or')):
            return m.group(0)
        return f'{head}if {cond} then {rest} end'
    code = re.sub(r'^([ \t]*)if\s*\(([^\n]*?)\)\s*(.*)$', oneline, code, flags=re.M)
    return code

LUA_SHIM = '''
function add(t,v) t[#t+1]=v return v end
function del(t,v)
  for i=1,#t do if t[i]==v then table.remove(t,i) return v end end
end
function all(t)
  local i=0
  return function() i=i+1 if t[i]~=nil then return t[i] end end
end
function foreach(t,f) for _,v in ipairs(t) do f(v) end end
function count(t) return #t end
function music(n,a,b) end
function flr(x) return math.floor(x) end
function sub(s,i,j)
  s=tostring(s)
  if j==nil then j=#s end
  if i<0 then i=#s+i+1 end
  if j<0 then j=#s+j+1 end
  return string.sub(s,i,j)
end
function ceil(x) return math.ceil(x) end
function abs(x) return math.abs(x) end
function sgn(x) if x<0 then return -1 else return 1 end end
function mid(a,b,c)
  local lo=math.min(a,math.min(b,c))
  local hi=math.max(a,math.max(b,c))
  return a+b+c-lo-hi
end
function min(a,b) if b==nil then b=0 end return math.min(a,b) end
function max(a,b) if b==nil then b=0 end return math.max(a,b) end
function sqrt(x) return math.sqrt(x) end
function sin(x) return -math.sin(x*3.14159265*2) end
function cos(x) return math.cos(x*3.14159265*2) end
function atan2(x,y) return (math.atan(-y,x)/(3.14159265*2))%1 end
function rnd(x)
  if type(x)=="table" then return x[math.random(#x)] end
  return math.random()*(x or 1)
end
function srand(x) math.randomseed(math.floor(x or 0)) end
function tostr(x) return tostring(x) end
function tonum(x) return tonumber(x) end
function sub(s,a,b) return string.sub(s,a,b) end
function t() return _f/60 end
time=t
'''

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('cart')
    ap.add_argument('--frames', type=int, default=1)
    ap.add_argument('--shot', action='append', default=[],
                    help='frame:path - render a png at that frame')
    ap.add_argument('--press', action='append', default=[],
                    help='frame:button - btnp on that frame (0-5)')
    ap.add_argument('--hold', action='append', default=[],
                    help='from-to:button - btn held over that span')
    ap.add_argument('--save', help='json file to load and persist cartdata through')
    ap.add_argument('--eval', dest='evals', action='append', default=[],
                    help='frame:lua - run a snippet at that frame')
    ap.add_argument('--print', dest='watch', action='append', default=[],
                    help='lua expression to evaluate and print at the end')
    a = ap.parse_args()

    src = open(a.cart, encoding='utf-8', errors='replace').read()
    m = re.search(r'^__lua__\n(.*?)(?=^__\w+__\n|\Z)', src, re.S | re.M)
    code = preprocess(m.group(1) if m else src)

    L = LuaRuntime(unpack_returned_tuples=True)
    g, api = L.globals(), P8()
    if a.save and os.path.exists(a.save):
        api.data = json.load(open(a.save))
    for name in ('cls','pset','rectfill','rect','line','circfill','circ',
                 'print','camera','color','btn','btnp','sfx','music','spr',
                 'ovalfill','oval','memcpy','sspr',
                 'cartdata','dget','dset',
                 'flip','printh'):
        g[name] = getattr(api, name)
    L.execute(LUA_SHIM)
    try:
        L.execute(code)
    except Exception as e:
        print('LUA ERROR while loading:', e); sys.exit(1)

    shots = {}
    for s in a.shot:
        f, p = s.split(':', 1); shots.setdefault(int(f), []).append(p)
    presses = {}
    for s in a.press:
        f, b = s.split(':', 1); presses.setdefault(int(f), []).append(int(b))
    evals = {}
    for s in a.evals:
        f, code = s.split(':', 1); evals.setdefault(int(f), []).append(code)
    holds = []
    for s in a.hold:
        span, b = s.split(':', 1); lo, hi = span.split('-')
        holds.append((int(lo), int(hi), int(b)))

    if g['_init']: g['_init']()
    last = max([a.frames] + list(shots.keys()))
    for f in range(last + 1):
        g['_f'] = f; api.frame = f
        api.pressed = set(presses.get(f, []))
        api.held = set(api.pressed)
        for lo, hi, b in holds:
            if lo <= f <= hi: api.held.add(b)
        for code in evals.get(f, []):
            L.execute(code)
        want = f in shots or f == last
        try:
            if g['_update60']: g['_update60']()
            elif g['_update']: g['_update']()
            if want and g['_draw']: g['_draw']()
        except Exception as e:
            print(f'LUA ERROR on frame {f}:', e); sys.exit(1)
        for p in shots.get(f, []):
            api.png(p); print(f'frame {f} -> {p}')
    if a.save:
        json.dump(api.data, open(a.save, 'w'))
    for expr in a.watch:
        try:
            print(f'  {expr} = {L.eval(expr)}')
        except Exception as e:
            print(f'  {expr} -> error: {e}')
    print('ran', last + 1, 'frames clean')

main()
