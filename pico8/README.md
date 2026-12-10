# Butcher's Dog, demade

A PICO-8 spike of the core loop: the rail, the string, the cleaver, the
dog, and the week's receipt. Six days, no shop, no mini-games.

    bd.p8        the cart
    p8run.py     a headless harness - real Lua, enough PICO-8 to see it
    tok.py       a token counter

## The cart

Drop `bd.p8` in your PICO-8 carts folder and `load bd.p8` / `run`. It
also loads in picolove and zepto8, which are free and do not need a
PICO-8 licence.

## Running it without PICO-8

`p8run.py` runs a cart headless on real Lua (via `lupa`) with about two
hundred lines of the PICO-8 API behind it, and writes PNGs. It is a test
harness, not an emulator: no sprites, no sound, doubles instead of 16.16
fixed point.

    python3.13 p8run.py bd.p8 --frames 60 \
        --hold 2-11:3 --press 12:5 --shot 45:day.png

    --frames N          how long to run
    --shot F:FILE       write a png at frame F
    --press F:B         btnp(B) on frame F        (0..5 = l r u d o x)
    --hold A-B:BTN      btn(BTN) held from A to B
    --print EXPR        evaluate a lua expression at the end

Drawing is the slow part, so frames nobody asked for a picture of are
updated but not rasterised. A whole hands-off week - twenty-three
thousand frames - runs in about a minute.

## The token counter

    python3 tok.py bd.p8

PICO-8 allows 8192 tokens. The counter reports a band rather than one
number, because which tokens are free (`end`, `local`, commas) is the
part nobody agrees about and the manual was not reachable from the
machine this was written on. Real PICO-8 prints the exact figure when it
loads a cart; trust that over this.

## What the demake changed

The swipe is gone - six buttons cannot express the angle of one. It is a
cleaver on a line: up and down move it, X chops. That keeps the bargain
the original is actually about, which is accuracy against the clock: a
pixel a frame means landing dead centre costs you time while the dog
climbs. The perfect window is a pixel either side of a ten-pixel gap,
which is roughly what the bare butcher's knife gives you in the full
game, so the better knives have somewhere to go.

Saturday's eleven links set the layout. Rail at y=14, ten pixels a link,
the bottom one at 124. Two pixels spare.
