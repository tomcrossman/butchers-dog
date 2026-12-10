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
 {n=5,sp=16,nm="tue"},
 {n=3,sp=15,nm="wed"},
 {n=6,sp=18,nm="thu"},
 {n=7,sp=20,nm="fri"},
 {n=8,sp=23,nm="sat"}}

-- bumped on every push, and printed on the title screen, so the copy
-- on the handheld can be told apart from the one on the desk
ver="b9"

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

-- a bit in a number, because the save is sixty-four numbers and the
-- shelf and the wall are both lists of yes or no
function getbit(v,i)
 return flr(v/2^i)%2>=1
end

function setbit(v,i)
 if getbit(v,i) then return v end
 return v+2^i
end

-- the till is in pounds and the pennies are kept beside it. a pico-8
-- number stops at 32767, so a bank in pence runs out at three hundred
-- and twenty-seven quid, which is about nine weeks
function readsave()
 cartdata("tomcrossman_bd8")
 bank=dget(0)
 pence=dget(1)
 weeks=dget(2)
 owned=dget(3)
 roses=dget(4)
 lifeperf=dget(5)
 graves=dget(6)
end

function writesave()
 dset(0,bank) dset(1,pence)
 dset(2,weeks) dset(3,owned)
 dset(4,roses) dset(5,lifeperf)
 dset(6,graves)
end

function _init()
 bakename()
 readsave()
 day=0
 week={}
 took=0
 tick=0
 newrose={}
 mode="title"
 music(0)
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
 if day==0 then
  boneday=1+flr(rnd(#days))
 end
 day+=1
 if day>#days then
  weeks+=1
  pence+=took
  bank+=flr(pence/100)
  pence%=100
  checkroses()
  writesave()
  music(0)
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
 edge=0
 if getbit(owned,1) then edge=4 end
 pud={}
 for i=1,n do
  pud[i]=getbit(owned,4)
   and rnd()<0.22
 end
 bonet=0
 if getbit(owned,2)
  and day==boneday then
  bonet=60+flr(rnd(150))
 end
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
 newrose={}
 kick=0
 mode="day"
 music(2)
 tick=0
 -- the lad takes the top one off before you start
 if getbit(owned,5) and n>1 then
  cut[1]=true
  freeup(100)
 end
 -- and the machine sends a few through already cut
 if getbit(owned,6) then
  for i=1,2+flr(rnd(2)) do
   sold+=1
   money+=135
   add(loose,{x=130,y=18,
     tx=8+sold%7*16,ty=9,t=0})
  end
 end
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
function quid(p)
 return flr(p/100).."."..sub("0"..p%100,-2)
end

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

-- ten of them, checked when a week is put to bed. the tenth is handed
-- out where it happens, which is not here
-- six things, and every one of them changes a week rather than a
-- number. prices are in pounds, which is what the till counts in
stock={
 {"boning knife",25,"a wider dead centre"},
 {"squeaky bone",45,"one day it chases that"},
 {"sawdust floor",75,"dropped ones still sell"},
 {"black pudding",110,"it spits those out"},
 {"an apprentice",170,"he does one a day"},
 {"ai butcher",300,"more, already cut"}}

function shopkeys()
 if btnp(2) then pick=max(1,pick-1) end
 if btnp(3) then pick=min(#stock+2,pick+1) end
 if not btnp(5) then return end
 if pick==#stock+1 then
  mode="wall"
  return
 end
 if pick>#stock then
  _init()
  return
 end
 local it=stock[pick]
 if getbit(owned,pick) then return end
 if bank<it[2] then
  sfx(2)
  return
 end
 bank-=it[2]
 owned=setbit(owned,pick)
 checkroses()
 writesave()
 sfx(0)
end

-- a stone, a name nobody gave it, and the week off the board
function gonescreen()
 cls(1)
 -- a cold clear night out the back
 circfill(103,21,8,6)
 circfill(99,18,8,1)
 for i=1,15 do
  pset(i*23%119+5,i*37%56+7,
    i%4==0 and 7 or 6)
 end
 rectfill(0,95,127,127,3)
 -- the earth, lately turned over
 ovalfill(38,99,90,115,4)
 -- and the tufts that got away
 for i=0,15 do
  local g=i*8+i*5%6
  line(g,96,g+1,92,11)
 end
 -- the stone: dark edge, lit face
 circfill(64,56,17,5)
 rectfill(47,56,81,101,5)
 circfill(64,56,15,6)
 rectfill(49,56,79,101,6)
 rectfill(43,99,85,106,5)
 rectfill(45,99,83,104,6)
 -- cut in, so the light sits under it
 carve("r.i.p.",52,46)
 line(54,56,74,56,5)
 carve("a very",52,62)
 carve("good dog",48,70)
 carve("no."..graves,56,84)
 -- its bone, left where it fell
 circfill(88,103,3,7)
 circfill(99,97,3,7)
 line(88,103,99,97,7)
 line(88,105,99,99,6)
 if tick>60 then
  print("the week is off",28,118,7)
 end
end

function carve(s,x,y)
 print(s,x,y+1,7)
 print(s,x,y,5)
end

function shopscreen()
 brick()
 rectfill(4,3,123,116,0)
 rect(6,5,121,114,7)
 print("the shop",46,9,10)
 print("till",10,18,5)
 print(bank,30,18,10)
 print("weeks",74,18,5)
 print(weeks,104,18,6)
 line(9,25,119,25,5)
 for i=1,#stock do
  local it=stock[i]
  local y=23+i*10
  local c=6
  local got=getbit(owned,i)
  if got then c=11
  elseif bank<it[2] then c=5 end
  if i==pick then
   rectfill(8,y-2,119,y+6,1)
  end
  print(it[1],12,y,c)
  if got then
   print("got",102,y,11)
  else
   print(it[2],102,y,c)
  end
 end
 if pick<=#stock then
  print(stock[pick][3],12,91,6)
 end
 line(9,96,119,96,5)
 if pick==#stock+1 then
  rectfill(8,98,119,105,1)
 end
 print("the wall",12,100,10)
 local nr=0
 for i=1,#rosen do
  if getbit(roses,i) then nr+=1 end
 end
 print(nr.."/"..#rosen,98,100,5)
 if pick==#stock+2 then
  rectfill(8,106,119,113,1)
 end
 print("open up again",12,108,7)
end

function wallscreen()
 brick()
 rectfill(4,3,123,116,0)
 rect(6,5,121,114,7)
 print("the wall",46,9,10)
 line(9,17,119,17,5)
 for i=1,#rosen do
  local y=14+i*9
  local got=getbit(roses,i)
  local c=5
  if got then c=7 end
  if got then
   circfill(14,y+2,3,10)
   circfill(14,y+2,1,9)
   line(12,y+5,11,y+7,8)
   line(16,y+5,17,y+7,8)
  else
   circ(14,y+2,3,1)
  end
  print(rosen[i],22,y,c)
 end
end

rosen={
 "open for business",
 "a day, nothing lost",
 "a week, nothing lost",
 "ten dead centre",
 "a hundred dead centre",
 "a day all dead centre",
 "a hundred in the till",
 "five hundred in the till",
 "every shelf bought",
 "a dog buried"}

function win(i)
 if getbit(roses,i) then return end
 roses=setbit(roses,i)
 add(newrose,rosen[i])
end

function checkroses()
 win(1)
 local clean,allstar=true,true
 for r in all(week) do
  if r.ate+r.sp>0 then clean=false end
  if not r.star then allstar=false end
  if r.ate+r.sp==0 then win(2) end
  if r.star then win(6) end
 end
 if clean then win(3) end
 if lifeperf>=10 then win(4) end
 if lifeperf>=100 then win(5) end
 if bank>=100 then win(7) end
 if bank>=500 then win(8) end
 local all6=true
 for i=1,6 do
  if not getbit(owned,i) then all6=false end
 end
 if all6 then win(9) end
end

-- how near the twist the blade has to be. past this it is going
-- through the middle of a sausage instead, which spoils it - otherwise
-- the whole game is holding the chop button down
reach=2

-- a fail state with no cost is not one: the week stops where it is,
-- nothing is banked, and there is a new dog on monday
function dogdown()
 graves+=1
 win(10)
 sfx(2)
 writesave()
 music(-1)
 mode="gone"
 tick=0
end

function chop()
 -- the dog has its head in the way. it is a cleaver, not a cursor
 if blade>dog-5 and blade<dog+11 then
  dogdown()
  return
 end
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
 if q>=92-edge then
  perf+=1
  lifeperf+=1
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
  if tick>30 then dog-=sp end
  local lo=lowest()
  if lo and dog<=liny(lo)+5 then
   links[lo]=false
   if pud[lo] then
    sold+=1
    money+=95
    add(loose,{x=64,y=liny(lo),
      tx=8+sold%7*16,ty=9,t=0})
    add(fx,{x=64,y=liny(lo)-8,
      s="spat out",t=0,c=11})
   elseif getbit(owned,3)
    and rnd()<0.34 then
    sold+=1
    money+=70
    add(loose,{x=64,y=liny(lo),
      tx=8+sold%7*16,ty=9,t=0})
    add(fx,{x=64,y=liny(lo)-8,
      s="dropped",t=0,c=6})
   else
    ate+=1
   end
   dog=136
   sfx(1)
  end
  if bonet>0 then
   bonet-=1
   if bonet==0 then
    dog+=34
    add(fx,{x=64,y=dog-14,
      s="the bone",t=0,c=7})
   end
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
     sp=spoilt,
     star=(cuts>0 and
       perf==cuts and ate==0
       and spoilt==0)})
   took+=money
   music(0)
   mode="tally"
   tick=0
  end
 elseif mode=="tally" then
  if tick>70 or btnp(5) then
   nextday()
  end
 elseif mode=="week" then
  if btnp(5) then
   mode="shop"
   pick=1
  end
 elseif mode=="shop" then
  shopkeys()
 elseif mode=="wall" then
  if btnp(4) or btnp(5) then mode="shop" end
 elseif mode=="gone" then
  if tick>60 and btnp(5) then
   mode="shop"
   pick=1
  end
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
-- the same shape, black and flecked
function pudding(x,y)
 rectfill(x-3,y-3,x+3,y+2,0)
 rectfill(x-2,y-4,x+2,y+3,0)
 rectfill(x-3,y-3,x+2,y+1,2)
 rectfill(x-2,y-4,x+1,y+2,2)
 pset(x-1,y-2,7)
 pset(x+1,y,7)
 pset(x,y+2,7)
end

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
 if mode=="shop" then
  shopscreen()
  return
 end
 if mode=="wall" then
  wallscreen()
  return
 end
 if mode=="gone" then
  gonescreen()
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
   if pud[i] then
    pudding(64,liny(i))
   else
    sausage(64,liny(i))
   end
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
 print(quid(money),34,62,10)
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
  print(quid(r.took),46,y,7)
  if r.star then
   print("*",92,y,10)
  end
  y+=9
 end
 line(20,y+2,108,y+2,5)
 print("took",22,y+7,6)
 print(quid(took),60,y+7,10)
 local ry=y+17
 for r in all(newrose) do
  print("* "..r,20,ry,11)
  ry+=8
 end
end
__sfx__
000600002035028340302303812000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0009000018650126400c6300662002610000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b00000a63008640066300462000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000900002205022050000000000000000000000000000000260502605000000000000000000000000000000024050240500000000000000000000000000000002105021050210500000000000000000000000000
0009000009130091300913009130091300913009130091300c1300c1300c1300c1300c1300c1300c1300c1300e1300e1300e1300e1300e1300e1300e1300e1300b1300b1300b1300b1300b1300b1300b1300b130
000600002135021350000002435024350000002335023350213502135000000000001f3501f350000002135021350000001d3501d3501d3501d35000000000000000000000000000000000000000000000000000
000600000923009230092300923009230092300923009230092300923009230092300923009230092300923007230072300723007230072300723007230072300723007230072300723007230072300723007230
__music__
01 03044040
02 03044040
01 05064040
02 05064040

