pico-8 cartridge // http://www.pico-8.com
version 42
__lua__
-- butcher's dog
-- a demake

-- six days, the links on the
-- rail and how fast the dog
-- comes up them
days={
 {n=4,sp=14,nm="mon"},
 {n=5,sp=17,nm="tue"},
 {n=3,sp=16,nm="wed"},
 {n=7,sp=21,nm="thu"},
 {n=9,sp=24,nm="fri"},
 {n=11,sp=28,nm="sat"}}

-- bumped on every push, and printed on the title screen, so the copy
-- on the handheld can be told apart from the one on the desk
ver="b7"

top=14   -- the rail
gap=10   -- one link, twist and all

-- the twist above the bottom link is the one that matters: cutting it
-- frees the link the dog is climbing towards
-- pico-8 has one size of type, and nine characters at four pixels wide
-- is a label rather than a sign. the name is printed once into the top
-- of the screen, copied into the sprite sheet, and blitted back at
-- double size every frame after that
function bakename()
 cls()
 print("butcher's",0,0,7)
 print("dog",0,8,7)
 memcpy(0x0,0x6000,64*16)
 cls()
end

function _init()
 bakename()
 day=0
 week={}
 took=0
 tick=0
 mode="title"
end

-- the shopfront. red brick, the plaque screwed flat to it, and the two
-- of them stood behind the counter
function brick()
 cls(4)
 for y=-2,127,10 do
  line(0,y,127,y,6)
  for x=flr(y/10)%2*8,127,16 do
   line(x,y,x,y+9,6)
  end
 end
end

-- signwriting: letter-spaced, because a name set solid at four pixels a
-- character is a label and this is meant to be a sign
function spaced(s,y,c,sp,bold)
 local x=64-#s*sp/2
 for i=1,#s do
  local ch=sub(s,i,i)
  print(ch,x,y,c)
  if bold then print(ch,x+1,y,c) end
  x+=sp
 end
end

function plaque()
 rectfill(46,3,82,12,0)
 rectfill(52,1,76,3,0)
 rectfill(46,62,82,71,0)
 rectfill(52,71,76,73,0)
 rectfill(16,8,112,66,0)
 rectfill(12,22,116,52,0)
 for d=1,7 do
  line(12-d,24+d*2,12-d,50-d*2,0)
  line(116+d,24+d*2,116+d,50-d*2,0)
 end
 rect(20,12,108,62,7)
 rect(23,15,105,59,5)
 spaced("quality meats",18,6,6)
 sspr(0,0,36,6,28,25,72,12)
 sspr(0,8,12,6,52,39,24,12)
 line(44,51,84,51,5)
 for sx=0,1 do
  local x=40+sx*48
  pset(x,51,6)
  line(x-1,50,x-1,52,6)
  line(x+1,50,x+1,52,6)
  pset(x,49,6) pset(x,53,6)
 end
 spaced("est. 2026",55,5,5)
end

function title()
 brick()
 plaque()
 butcher(42,86)
 drawdog2(88,88)
 rectfill(0,98,127,112,0)
 line(0,97,127,97,4)
 line(0,98,127,98,2)
 rectfill(10,114,117,125,9)
 rectfill(10,114,117,123,10)
 if tick%60<42 then
  print("press x to open up",28,117,0)
 end
 print(ver,2,2,5)
end

-- the same head, but stood still and not climbing anything
function drawdog2(x,y)
 local d=dog
 dog=y
 camera(64-x,0)
 drawdog()
 camera(0,0)
 dog=d
end

function nextday()
 day+=1
 if day>#days then
  mode="week"
  return
 end
 local d=days[day]
 n=d.n
 sp=d.sp/60
 links={}
 cut={}
 for i=1,n do links[i]=true end
 for i=1,n-1 do cut[i]=false end
 blade=twy(n-1)
 dog=136
 sold=0
 ate=0
 cuts=0
 perf=0
 spoilt=0
 money=0
 loose={}
 fx={}
 slash={}
 kick=0
 mode="day"
 tick=0
end

-- where a link hangs, and the
-- twist under it
function liny(i) return top+gap*i end
function twy(k) return top+gap*k+gap/2 end

-- the lowest link still on
function lowest()
 for i=n,1,-1 do
  if links[i] then return i end
 end
end

-- a link with both sides
-- severed comes off the rail
function freeup(q)
 for i=1,n do
  if links[i] then
   local a=(i==1) or cut[i-1]
   local b=(i==n) or cut[i]
   if a and b then
    links[i]=false
    sold+=1
    money+=price(q)
    add(loose,{x=64,y=liny(i),
      tx=8+sold%7*16,ty=9,t=0})
   end
  end
 end
end

-- what a link fetches, in
-- pence, off how good the cut
-- was. the shop's own sum
function price(q)
 return flr((55+q*1.12)/5+0.5)*5
end

-- how near the twist the blade has to be. past this it is going
-- through the middle of a sausage instead, which spoils it - otherwise
-- the whole game is holding the chop button down
reach=2

function chop()
 local best,bd=0,99
 for k=1,n-1 do
  if not cut[k] and links[k]
   and links[k+1] then
   local d=abs(blade-twy(k))
   if d<bd then bd=d best=k end
  end
 end
 if best==0 or bd>reach then
  spoil()
  return
 end
 cut[best]=true
 cuts+=1
 -- dead centre is a hundred,
 -- and it falls away fast
 local q=mid(35,flr(100-bd*9),100)
 if q>=92 then
  perf+=1
  money+=100
  add(fx,{x=64,y=twy(best)-8,
    s="perfect",t=0,c=10})
 end
 add(slash,{y=twy(best),t=0})
 kick=5
 sfx(0)
 freeup(q)
end

-- a cut through the body of a link. it comes off the rail in two
-- halves and nobody is buying either of them
function spoil()
 local lo,ld=0,99
 for i=1,n do
  if links[i] then
   local d=abs(blade-liny(i))
   if d<ld then ld=d lo=i end
  end
 end
 if lo==0 or ld>4 then return end
 links[lo]=false
 spoilt+=1
 cuts+=1
 add(slash,{y=liny(lo),t=0,bad=true})
 kick=5
 sfx(2)
 add(fx,{x=64,y=liny(lo)-8,
   s="spoilt",t=0,c=8})
end

function _update60()
 tick+=1
 if mode=="day" then
  if btn(2) then blade-=1 end
  if btn(3) then blade+=1 end
  blade=mid(top+4,blade,124)
  if btnp(5) then chop() end
  dog-=sp
  local lo=lowest()
  if lo and dog<=liny(lo)+5 then
   links[lo]=false
   ate+=1
   dog=136
   sfx(1)
  end
  for l in all(loose) do
   l.t=min(1,l.t+0.08)
  end
  for f in all(fx) do
   f.t+=1
   if f.t>40 then del(fx,f) end
  end
  for b in all(slash) do
   b.t+=1
   if b.t>9 then del(slash,b) end
  end
  if kick>0 then kick-=1 end
  if not lowest() then
   add(week,{nm=days[day].nm,
     took=money,sold=sold,
     ate=ate,
     star=(cuts>0 and
       perf==cuts and ate==0
       and spoilt==0)})
   took+=money
   mode="tally"
   tick=0
  end
 elseif mode=="tally" then
  if tick>70 or btnp(5) then
   nextday()
  end
 elseif mode=="week" then
  if btnp(5) then _init() end
 elseif mode=="title" then
  if btnp(5) then nextday() end
 end
end

-- the shop: tiled wall, brass
-- rail, a tray along the top
function wall()
 cls(3)
 for y=0,127,12 do
  line(0,y,127,y,1)
 end
 for x=0,127,16 do
  line(x,0,x,127,1)
 end
end

function shop()
 wall()
 rectfill(0,0,127,13,1)
 for i=0,6 do
  line(8+i*16,10,8+i*16,13,5)
 end
 rectfill(0,top-3,127,top,9)
 line(0,top-3,127,top-3,10)
end

function sausage(x,y)
 rectfill(x-3,y-3,x+3,y+2,2)
 rectfill(x-2,y-4,x+2,y+3,2)
 rectfill(x-3,y-3,x+2,y+1,8)
 rectfill(x-2,y-4,x+1,y+2,8)
 line(x-2,y-2,x-2,y+1,9)
end

-- the twist, which is the bit
-- you are aiming at
function twist(x,y)
 line(x-1,y-1,x+1,y-1,4)
 line(x-1,y,x+1,y,4)
 pset(x-1,y-1,9)
end

-- square, flat on top, with the fur going off it in spikes rather than
-- easing into a curve. it is a head over a counter and never a whole dog
function butcher(x,y)
 rectfill(x-6,y-4,x+6,y+6,15)
 pset(x-7,y+1,15)
 pset(x+7,y+1,15)
 rectfill(x-9,y-5,x+9,y-4,10)
 rectfill(x-6,y-9,x+6,y-5,10)
 rectfill(x-6,y-7,x+6,y-6,12)
 rectfill(x-4,y-1,x-3,y,0)
 rectfill(x+3,y-1,x+4,y,0)
 rectfill(x-4,y+2,x+4,y+3,4)
 pset(x-5,y+2,4)
 pset(x+5,y+2,4)
 rectfill(x-7,y+7,x+7,y+16,7)
 for i=0,3 do
  rectfill(x-5+i*4,y+7,x-4+i*4,y+16,12)
 end
end

function drawdog()
 local y=dog
 ovalfill(53,y-1,59,y+9,4)
 ovalfill(69,y-1,75,y+9,4)
 rectfill(56,y-4,72,y+9,15)
 for i=0,3 do
  local x=57+i*4
  rectfill(x,y-7,x+1,y-4,15)
 end
 rectfill(58,y+3,70,y+11,7)
 rectfill(58,y-1,62,y+1,5)
 rectfill(66,y-1,70,y+1,5)
 rectfill(59,y+1,61,y+3,0)
 rectfill(67,y+1,69,y+3,0)
 rectfill(62,y+4,66,y+6,0)
 line(64,y+6,64,y+9,0)
 rectfill(55,y+12,73,y+14,2)
 for i=0,4 do
  pset(57+i*4,y+13,10)
 end
end

function _draw()
 if mode=="title" then
  title()
  return
 end
 shop()
 if mode=="week" then
  weekcard()
  return
 end
 -- the string, link by link
 for i=1,n do
  if links[i] then
   sausage(64,liny(i))
   if i<n and not cut[i]
    and links[i+1] then
    twist(64,twy(i))
   end
  end
 end
 -- the ones already off it
 for l in all(loose) do
  local e=l.t*l.t
  sausage(l.x+(l.tx-l.x)*e,
          l.y+(l.ty-l.y)*e)
 end
 -- the cut, opening out and gone
 for b in all(slash) do
  local w=14+b.t*4
  local c=7
  if b.bad then c=8 end
  if b.t>5 then
   c=b.bad and 2 or 6
  end
  rectfill(64-w,b.y-1,64+w,b.y,c)
  if b.t<5 then
   pset(64-w-2,b.y-2,c)
   pset(64+w+2,b.y+1,c)
  end
 end
 drawdog()
 -- the blade. it says, truthfully, whether a chop here would land
 if mode=="day" then
  local c=10
  for k=1,n-1 do
   if not cut[k] and links[k]
    and links[k+1]
    and abs(blade-twy(k))<=reach
    then c=7 end
  end
  local kx=kick*3
  line(46-kx,blade,80-kx,blade,c)
  rectfill(81-kx,blade-4,90-kx,blade+1,6)
  rectfill(91-kx,blade-3,97-kx,blade,4)
  pset(80-kx,blade,7)
 end
 for f in all(fx) do
  print(f.s,f.x-14,
    f.y-f.t/3,f.c)
 end
 -- the till
 print(days[day].nm,2,3,7)
 print(money,92,3,10)
 if mode=="tally" then
  tally()
 end
end

function tally()
 rectfill(24,48,104,78,0)
 rect(24,48,104,78,7)
 print(days[day].nm.." done",
   34,53,6)
 print(money,34,62,10)
 print(sold.." sold",34,70,6)
 if ate+spoilt>0 then
  print(ate+spoilt.." gone",70,70,8)
 end
end

function weekcard()
 rectfill(14,16,114,112,0)
 rect(14,16,114,112,7)
 print("the week",44,22,10)
 local y=34
 for r in all(week) do
  print(r.nm,22,y,6)
  print(r.took,46,y,7)
  if r.star then
   print("*",92,y,10)
  end
  y+=9
 end
 line(20,y+2,108,y+2,5)
 print("took",22,y+7,6)
 print(took,60,y+7,10)
end
__sfx__
000600002035028340302303812000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0009000018650126400c6300662002610000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b00000a63008640066300462000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
