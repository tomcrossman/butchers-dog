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

top=14   -- the rail
gap=10   -- one link, twist and all

function _init()
 day=0
 week={}
 took=0
 mode="in"
 tick=0
 nextday()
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
 blade=top+gap+4
 dog=136
 sold=0
 ate=0
 cuts=0
 perf=0
 money=0
 loose={}
 fx={}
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

function chop()
 local best,bd=0,99
 for k=1,n-1 do
  if not cut[k] and links[k]
   and links[k+1] then
   local d=abs(blade-twy(k))
   if d<bd then bd=d best=k end
  end
 end
 if best==0 then return end
 cut[best]=true
 cuts+=1
 -- dead centre is a hundred,
 -- and it falls away fast
 local q=mid(35,flr(100-bd*9),100)
 if q>=92 then
  perf+=1
  money+=100
  add(fx,{x=64,y=twy(best),
    s="perfect",t=0,c=10})
 end
 sfx(0)
 freeup(q)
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
  if not lowest() then
   add(week,{nm=days[day].nm,
     took=money,sold=sold,
     ate=ate,
     star=(cuts>0 and
       perf==cuts and ate==0)})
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
 end
end

-- the shop: tiled wall, brass
-- rail, a tray along the top
function shop()
 cls(3)
 for y=0,127,12 do
  line(0,y,127,y,1)
 end
 for x=0,127,16 do
  line(x,0,x,127,1)
 end
 rectfill(0,0,127,13,1)
 for i=0,6 do
  line(8+i*16,10,8+i*16,13,5)
 end
 rectfill(0,top-3,127,top,9)
 line(0,top-3,127,top-3,10)
end

function sausage(x,y)
 ovalfill(x-4,y-3,x+4,y+3,2)
 ovalfill(x-4,y-4,x+3,y+2,8)
 line(x-2,y-2,x+1,y-2,9)
end

-- the twist, which is the bit
-- you are aiming at
function twist(x,y)
 line(x-1,y-1,x+1,y-1,4)
 line(x-1,y,x+1,y,4)
 pset(x,y-1,9)
end

function drawdog()
 local y=dog
 circfill(64,y+5,7,5)
 circfill(64,y+2,6,6)
 rectfill(58,y-3,60,y+1,6)
 rectfill(68,y-3,70,y+1,6)
 pset(62,y,0) pset(66,y,0)
 circfill(64,y+4,2,0)
 rectfill(60,y+7,68,y+9,2)
end

function _draw()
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
 drawdog()
 -- the blade
 if mode=="day" then
  local c=10
  for k=1,n-1 do
   if not cut[k] and links[k]
    and links[k+1]
    and abs(blade-twy(k))<2
    then c=7 end
  end
  line(46,blade,80,blade,c)
  rectfill(81,blade-4,90,blade+1,6)
  rectfill(91,blade-3,97,blade,4)
  pset(80,blade,7)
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
 if ate>0 then
  print(ate.." gone",70,70,8)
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
 print("x - again",38,y+20,6)
end
__sfx__
000100000c6530e65311653156531a6531e65322653276532b6532f6530060300603006030060300603006030060300603006030060300603006030060300603006030060300603006030060300603006030060300603
000200001865314653106530c6530865306653046530265300653006030060300603006030060300603006030060300603006030060300603006030060300603006030060300603006030060300603006030060300603
