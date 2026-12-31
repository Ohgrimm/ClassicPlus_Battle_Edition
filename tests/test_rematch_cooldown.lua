-- Real Battle entrypoint + optional real Exploration marker functions.
-- Original synthetic fixture; no engine/assets. Controlled wall clock.
-- From Battle root: texlua tests/test_rematch_cooldown.lua ../r32/main.lua
local n=0
local function check(v,msg) n=n+1;assert(v,msg or tostring(n)) end
local function eq(a,b,msg) check(a==b,(msg or "").." expected "..tostring(b).." got "..tostring(a)) end
local time=2000000000
local nativeTime=os.time
os.time=function()return time end
local entry=assert(loadfile("main.lua"))()
local function fixture(storage,options)
 local hooks,events,logs={},{},{}
 local mod={exports={},options={define=function(_,rows)options.schema=rows end,get=function(_,k)return options[k]end},
  events={on=function(_,k,fn)events[k]=fn end},hooks={wrap=function(_,k,fn)hooks[k]=fn end},
  save={get=function(_,k,d)if storage[k]==nil then return d end;return storage[k]end,
   set=function(_,k,v)storage[k]=v end},
  supports=function()return true end,log={info=function(_,_,s)logs[#logs+1]=s end},
  ui={TextBox={new=function(g,msg,cb,o)return {msg=msg,choice=o and o.choice} end}}}
 entry(mod)
 local stack={states={}}
 function stack:push(s)self.states[#self.states+1]=s end
 function stack:top()return self.states[#self.states]end
 function stack:pop()return table.remove(self.states)end
 local obj={index=1,trainerClass="OPP_YOUNGSTER",trainerParty=1}
 local npc={id="TEST_obj_1",def=obj}
 local obj2={index=2,trainerClass="OPP_YOUNGSTER",trainerParty=1}
 local npc2={id="TEST_obj_2",def=obj2}
 local ow={map={id="TEST"},npcs={npc,npc2},runner={isRunning=function()return false end}}
 function ow:npcByIndex(i)for _,v in ipairs(self.npcs)do if v.def.index==i then return v end end end
 function ow:pushBattle(b)self.battle=b end
 function ow:afterBattle(result,b)self.finished=result end
 local data={pokemon={A={id="A",types={"NORMAL"},baseStats={hp=30,attack=30,defense=30,speed=30,special=30},
  evolutions={},level1Moves={"A"},learnset={},tmhm={}}},moves={A={pp=20,power=40,type="NORMAL",accuracy=100}},
  trainers={OPP_YOUNGSTER={parties={{{species="A",level=7}}}}}}
 local game={save={party={{hp=10}},inventory={},defeatedTrainers={[npc.id]=true,[npc2.id]=true},flags={}},
  data=data,overworld=ow,stack=stack}
 stack:push(ow)
 local function run(h,base,...)
  local args={...};local count=select("#",...)
  return hooks[h](function(...)if select("#",...)==0 then return base(table.unpack(args,1,count))end;return base(...)end,...)
 end
 package.loaded["src.battle.BattleState"]={newTrainer=function(g,class,index)
  local raw=g.data.trainers[class].parties[index]
  local team=run("trainer.party",function(_,_,v)return v end,class,index,raw)
  local party={};for i,m in ipairs(team)do party[i]={species=m.species,level=m.level}end
  return{kind="trainer",game=g,enemyParty=party}
 end}
 events["game.ready"]({game=game})
 local function talk(who)return run("world.talk",function()return "original"end,ow,who)end
 local function start(who,accept)
  eq(talk(who),nil);local dialog=stack:pop();check(dialog and dialog.msg:find("REMATCH",1,true))
  dialog.choice(accept);return ow.battle
 end
 return {mod=mod,game=game,ow=ow,npc=npc,npc2=npc2,stack=stack,events=events,options=options,talk=talk,start=start,logs=logs}
end
-- Extract exact current R32 marker classification and colors if supplied.
local mark,provider,colors
if arg[1] then
 local f=assert(io.open(arg[1],"rb"));local src=f:read("*a");f:close()
 local a=assert(src:find("  local gymSpecs={",1,true));local b=assert(src:find("  local function warpColor",a,true))
 local factory=assert(load("return function(mod)\n"..src:sub(a,b-1).."\nreturn battleMarker,rematchProvider,trainerMarkerColors end"))()
 mark=function(f,npc,available)
  local marker,p,ink=factory({find=function(id)eq(id,"classic_plus_battle");return{exports=f.mod.exports}end})
  local _,done,isAvailable=marker(f.game,"TEST",npc.def,p())
  eq(done,true);eq(isAvailable,available)
  if available then local c,border=ink(isAvailable);eq(c[1],1);eq(c[2],1);check(c[3]<.2);check(border[1]<.4)end
 end
end
local storage,options={},{}
local f=fixture(storage,options)
local key="rematchVictoryTimesV1"
local history
local function avail(f,npc,v)
 eq(f.mod.exports.rematchAvailable(f.ow,npc),v)
 eq(f.mod.exports.rematchMarkerAvailable("TEST",npc.def.index),v)
 if mark then mark(f,npc,v)end
end
local ready=f.game.cpEditionBridgeV1.battle
eq(#ready.rows(),10);eq(ready.get("rematch_cooldown"),"24")
local row;for _,r in ipairs(ready.rows())do if r.key=="rematch_cooldown" then row=r end end
check(row and not row.visible_if);eq(#row.choices,4)
avail(f,f.npc,true);avail(f,f.npc2,true)
eq(f.mod.exports.rematchCooldownRemaining(f.npc.id),0)
f.start(f.npc,false);eq(storage[key],nil);eq(f.ow.battle,nil)
local lost=f.start(f.npc,true);check(lost.cpbRematch);lost.onFinish("lose");eq(storage[key],nil)
avail(f,f.npc,true)
local win=f.start(f.npc,true);win.onFinish("win")
eq(f.ow.finished,"win");eq(storage[key][f.npc.id],time);eq(storage[key][f.npc2.id],nil)
history=storage[key]
eq(f.mod.exports.rematchCooldownRemaining(f.npc.id),86400)
avail(f,f.npc,false);avail(f,f.npc2,true)
eq(f.talk(f.npc),"original") -- while waiting, normal NPC dialogue.
f.stack:push({isMenu=true});eq(f.mod.exports.rematchMarkerAvailable("TEST",1),false)
eq(f.mod.exports.rematchMarkerAvailable("TEST",2),true);f.stack:pop()
-- Independent real-time windows, not tied to connected time or map.
time=time+3600
win.onFinish("win");eq(storage[key],history) -- duplicate callback cannot extend cooldown
local win2=f.start(f.npc2,true);win2.onFinish("win")
eq(storage[key][f.npc2.id],time)
eq(f.mod.exports.rematchCooldownRemaining(f.npc.id),82800)
eq(f.mod.exports.rematchCooldownRemaining(f.npc2.id),86400)
-- Reinitialize the actual mod with a copied durable save and a fresh game.
local persisted={};for k,v in pairs(storage)do persisted[k]=v end
f=fixture(persisted,{})
avail(f,f.npc,false);avail(f,f.npc2,false)
time=2000000000+86399
eq(f.mod.exports.rematchCooldownRemaining(f.npc.id),1)
avail(f,f.npc,false)
time=time+1;avail(f,f.npc,true);avail(f,f.npc2,false)
eq(f.mod.exports.rematchCooldownRemaining(f.npc2.id),3600)
time=time+3600;avail(f,f.npc2,true)
-- Changing the configured interval applies to last win, no timer reset.
time=2000000000+21600-1
ready=f.game.cpEditionBridgeV1.battle
check(ready.set("rematch_cooldown","6"));eq(ready.get("rematch_cooldown"),"6")
eq(f.mod.exports.rematchCooldownRemaining(f.npc.id),1);avail(f,f.npc,false)
time=time+1;avail(f,f.npc,true)
check(ready.set("rematch_cooldown","12"));avail(f,f.npc,false)
time=2000000000+43200;avail(f,f.npc,true)
check(ready.set("rematch_cooldown","24"));avail(f,f.npc,false)
check(not ready.set("rematch_cooldown","invalid"))
check(ready.set("rematch_cooldown","unlimited"));avail(f,f.npc,true)
local unlimited=f.start(f.npc,true);unlimited.onFinish("win");avail(f,f.npc,true)
eq(persisted[key][f.npc.id],time)
check(ready.set("rematch_cooldown","24"));avail(f,f.npc,false)
eq(f.mod.exports.rematchCooldownRemaining(f.npc.id),86400)
time=time-60;eq(f.mod.exports.rematchCooldownRemaining(f.npc.id),86460)
avail(f,f.npc,false)
-- Custom disabling still gates action and display, even unlimited.
check(ready.set("rematch_cooldown","unlimited"))
check(ready.set("preset","custom"));check(ready.set("custom_rematch","off"));avail(f,f.npc,false)
check(ready.set("custom_rematch","on"));avail(f,f.npc,true)
-- New campaign has its own empty save namespace, regardless of previous wins.
local fresh=fixture({},{});avail(fresh,fresh.npc,true)
fresh.game.save.defeatedTrainers[fresh.npc.id]=nil;eq(fresh.mod.exports.rematchAvailable(fresh.ow,fresh.npc),false)
fresh.game.save.defeatedTrainers[fresh.npc.id]=true
-- Missing/failed clock never bypasses enabled cooldown; explicit unlimited works.
os.time=function()error("clock unavailable")end
eq(fresh.mod.exports.rematchCooldownRemaining(fresh.npc.id),nil);avail(fresh,fresh.npc,false)
check(fresh.game.cpEditionBridgeV1.battle.set("rematch_cooldown","unlimited"));avail(fresh,fresh.npc,true)
os.time=function()return time end
-- Native defeat state and data unchanged; wrapper only records actual rematch wins.
for _,x in ipairs({f,fresh})do check(x.game.save.rematchAvailable==nil);check(x.npc.def.rematchAvailable==nil)end
-- Old battle callbacks cannot write into a different save object after reload.
local stale=fixture({},{});local b=stale.start(stale.npc,true)
stale.game.save={};b.onFinish("win");eq(stale.mod.exports.rematchCooldownRemaining(stale.npc.id),0)
os.time=nativeTime
print("PASS: "..n.." rematch cooldown assertions"..(mark and " including actual R32 marker queries" or "").."; synthetic wall-clock, no Android")
