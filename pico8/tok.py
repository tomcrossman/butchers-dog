#!/usr/bin/env python3
"""Count PICO-8 tokens in a .p8 cart's __lua__ section.

PICO-8 counts every name, number, string literal, operator and keyword
as one token.  Comments and whitespace are free, and so are closing
brackets.  Whether `end`, `local` and `,` are free is the part the
community disagrees about, so this reports a band rather than a number
it cannot stand behind.
"""
import re, sys

KEYWORDS = {'and','break','do','else','elseif','end','false','for','function',
            'goto','if','in','local','nil','not','or','repeat','return',
            'then','true','until','while'}
# longest first so != is not read as ! then =
OPS = ['...','..','==','~=','!=','<=','>=','+=','-=','*=','/=','%=','^=','..=',
       '<<','>>','//','\\','+','-','*','/','%','^','#','<','>','=','(',')',
       '{','}','[',']',';',':',',','.','?','@','$','&','|','~','!']

def lua_of(path):
    src = open(path, encoding='utf-8', errors='replace').read()
    m = re.search(r'^__lua__\n(.*?)(?=^__\w+__\n|\Z)', src, re.S | re.M)
    return m.group(1) if m else src

def tokens(code):
    i, n, out = 0, len(code), []
    while i < n:
        c = code[i]
        if c in ' \t\r\n':
            i += 1; continue
        # long comment / long string
        if code.startswith('--', i):
            m = re.match(r'--\[(=*)\[', code[i:])
            if m:
                close = ']' + m.group(1) + ']'
                j = code.find(close, i)
                i = n if j < 0 else j + len(close)
            else:
                j = code.find('\n', i)
                i = n if j < 0 else j
            continue
        if code.startswith('//', i):            # pico-8 line comment
            j = code.find('\n', i)
            i = n if j < 0 else j
            continue
        m = re.match(r'\[(=*)\[', code[i:])     # long string
        if m:
            close = ']' + m.group(1) + ']'
            j = code.find(close, i)
            i = n if j < 0 else j + len(close)
            out.append(('str', '[[...]]')); continue
        if c in '"\'':                          # short string
            j, esc = i + 1, False
            while j < n:
                if esc: esc = False
                elif code[j] == '\\': esc = True
                elif code[j] == c: break
                j += 1
            out.append(('str', code[i:j+1])); i = j + 1; continue
        m = re.match(r'0[xX][0-9a-fA-F.]+|0[bB][01.]+|\d*\.?\d+([eE][-+]?\d+)?',
                     code[i:])
        if m and (c.isdigit() or (c == '.' and i+1 < n and code[i+1].isdigit())):
            out.append(('num', m.group(0))); i += len(m.group(0)); continue
        m = re.match(r'[A-Za-z_][A-Za-z0-9_]*', code[i:])
        if m:
            w = m.group(0)
            out.append(('kw' if w in KEYWORDS else 'name', w))
            i += len(w); continue
        for op in OPS:
            if code.startswith(op, i):
                out.append(('op', op)); i += len(op); break
        else:
            i += 1
    return out

def count(toks, free_endlocal=True, free_commas=False):
    free = {')', ']', '}'}
    if free_commas: free |= {',', ';'}
    else: free |= {';'}
    n = 0
    for kind, v in toks:
        if kind == 'op' and v in free: continue
        if kind == 'op' and v == '.': continue     # a.b is one token's worth
        if free_endlocal and kind == 'kw' and v in ('end', 'local'): continue
        n += 1
    return n

if __name__ == '__main__':
    for path in sys.argv[1:]:
        code = lua_of(path)
        t = tokens(code)
        lo = count(t, True, True)
        mid = count(t, True, False)
        hi = count(t, False, False)
        chars = len(code)
        print(f'{path}')
        print(f'  chars            {chars:>6}  / 65536   ({chars/65536:5.1%})')
        print(f'  tokens  likely   {mid:>6}  / 8192    ({mid/8192:5.1%})')
        print(f'          range    {lo}-{hi}   (depending on how end/local/, are counted)')
        print(f'  headroom         {8192-mid:>6} tokens left')
