# Butcher's Dog, demade

A PICO-8 demake of the core loop: the rail, the string, the cleaver,
the dog, and the week's receipt. Six days, then the shop, then Monday
again. No mini-games.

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

## What carries between weeks

Six days bank into a till that survives the cart being switched off, and
Monday starts where Saturday left it. There is no high score; there is a
shop, which is the same thing wearing an apron.

    cartdata slot   what it holds
    0 / 1           the till, in whole pounds and then pence
    2               weeks served
    3               which shelves you have bought
    4               which rosettes are on the wall
    5               perfect cuts, all time
    6               dogs buried

The till is split because PICO-8 numbers stop at 32767 and a till kept
in pence would run out at about three hundred pounds.

Six things to buy, cheapest first, each about a week and a half apart:

    boning knife    25    a wider dead centre
    squeaky bone    45    one day it chases that
    sawdust floor   75    dropped ones still sell
    black pudding  110    it spits those out
    an apprentice  170    he does one a day
    ai butcher     300    more, already cut

A good week takes somewhere near sixty quid, so the shop is about
thirteen weeks' work end to end, and each thing you buy shortens the
wait for the next.

Ten rosettes behind the shop's counter - open the shop and go down past
the last shelf. Nine are for doing well. The tenth is for burying a dog,
which is a thing that happens: the dog reaching the top ends the week
where it stands, banks nothing, and puts a new dog on Monday. A fail
state that costs nothing is not one.

## What the demake changed

The swipe is gone - six buttons cannot express the angle of one. It is a
cleaver on a line: up and down move it, X chops. That keeps the bargain
the original is actually about, which is accuracy against the clock: a
pixel a frame means landing dead centre costs you time while the dog
climbs. The perfect window is a pixel either side of a ten-pixel gap,
which is roughly what the bare butcher's knife gives you in the full
game, so the better knives have somewhere to go.

Saturday's links set the layout. Rail at y=14, ten pixels a link. It
used to run to eleven, which put the last one at y=124 and left the dog
spawning four pixels under it with a quarter of a second on the clock -
Saturday was not hard, it was rigged. Eight links stop the rail at y=94
and leave the dog thirty-odd pixels of visible runway, and it now waits
half a second at the bell on every day. Saturday still only gives you
two seconds before the bottom one goes, which is a button press, which
is the point.

## The music

Two of the original's tunes, transcribed by ear into the tracker:
`jar` - a shop after dark with one lamp on - over the title, the shop
and the week's card, and `cats` - quick, low and up to no good - over
the working day. The web game builds them from frequencies and seconds;
PICO-8 wants semitones and ticks, so each note was converted with
`12*log2(f/65.4)` and each bar laid over thirty-two slots. Sound costs
no tokens, only characters, of which there are plenty.
