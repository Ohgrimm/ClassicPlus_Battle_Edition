-- Synthetic stubs, no game data or ROM. Run from ZIP root with texlua.
local checks=0
local function check(x,msg) checks=checks+1; assert(x,msg or tostring(checks)) end
local function eq(a,b,msg) check(a==b,(msg or "").." expected="..tostring(b).." got="..tostring(a)) end
local listeners,hooks,opts,save,logs={},{},{},{},{}
local mod={exports={},events={on=function(_,n,fn) listeners[n]=fn end},
  hooks={wrap=function(_,n,fn) hooks[n]=fn end},
  options={define=function(_,r) opts.schema=r end,get=function(_,k) return opts[k] end},
  save={get=function(_,k,d) if save[k]==nil then return d end return save[k] end,set=function(_,k,v) save[k]=v end},
  log={info=function(_,fmt,s) logs[#logs+1]=s end},
  supports=function() return true end,
  ui={TextBox={new=function(g,msg,cb,o) return {msg=msg,choice=o and o.choice} end}}}
local f=assert(loadfile("main.lua"))()
f(mod)
local function emit(n,ev) listeners[n](ev) end
local function call(n,default,...)
  local args={...}; local nArgs=select("#",...)
  local unpack=table.unpack or unpack
  return hooks[n](function(...) if select("#",...)>0 then return default(...) end return default(unpack(args,1,nArgs)) end,...)
end
local function run(n,...) return call(n,function() return "native" end,...) end
local stack={states={}}
function stack:push(x) self.states[#self.states+1]=x end
function stack:top() return self.states[#self.states] end
function stack:pop() return table.remove(self.states) end
local data={pokemon={},moves={},trainers={}}
local function species(id,level)
  return {id=id,types={"A"},baseStats={hp=30,attack=30,defense=30,speed=30,special=30},
    evolutions={},level1Moves={"A","B"},learnset={{level=level or 15,move="C"}},tmhm={"D"}}
end
data.pokemon.A=species("A")
data.pokemon.B=species("B")
data.pokemon.C=species("C")
data.pokemon.A.evolutions={{species="B",level=22}}
data.pokemon.X=species("X")
data.moves.A={pp=20,power=40,type="A",accuracy=100}
data.moves.B={pp=15,power=0,type="A",accuracy=100}
data.moves.C={pp=10,power=70,type="B",accuracy=90}
data.moves.D={pp=5,power=100,type="C",accuracy=80}
data.trainers.OPP_YOUNGSTER={parties={{{species="A",level=7}},{{species="C",level=12}}}}
data.trainers.OPP_LORELEI={parties={{{species="B",level=55}}}}
local playerMon={stats={hp=31,attack=9},hp=31}
local game={data=data,save={party={playerMon},inventory={},defeatedTrainers={T1=true}},stack=stack}
local ow={map={id="TEST"},runner={isRunning=function() return false end}}
game.overworld=ow; stack:push(ow)
function ow:pushBattle(b) self.battle=b end
function ow:afterBattle(r,b) self.finished=r end
function ow:makeNpcFacePlayer() end
package.loaded["src.pokemon.Stats"]={calc=function(def,lv,dvs,exp) return {hp=lv+def.baseStats.hp+dvs.hp,attack=lv+dvs.attack,defense=1,speed=1,special=1} end}
package.loaded["src.core.Timing"]={hpBarPixels=function(h,m) return 48 end}
package.loaded["src.battle.BattleState"]={newTrainer=function(g,class,index)
  local orig=g.data.trainers[class].parties[index]
  local p=call("trainer.party",function(_,_,p) return p end,class,index,orig)
  local party={}
  for i,slot in ipairs(p) do party[i]={species=slot.species,level=slot.level,stats={hp=7},hp=7,moves={{id="A",pp=10}}} end
  return {kind="trainer",game=g,data=g.data,oppClass=class,enemyParty=party,enemy={mon=party[1]},
    player={mon=playerMon,badges={BOULDERBADGE=true}},ruleset={enemyUnlimitedPP=true,badgeBoostReapplyBug=true},
    trainerAIAction=function() return {special="aiItem",item="X_ATTACK"} end}
end}
emit("game.ready",{game=game})
eq(mod.exports.rules().preset,"competitive","default")
eq(mod.exports.rules().style,"set")
eq(mod.exports.rules().stats,"max")
eq(#opts.schema,10)
check(mod.exports.permits("POKE_BALL"),"capture allowed")
check(not mod.exports.permits("POTION"))
check(not mod.exports.permits("X_ATTACK"))
check(not mod.exports.permits("REVIVE"))
eq(run("battle.style",{kind="trainer"}),"set")
eq(run("battle.style",{kind="link"}),"native")
local rows={{id="battleStyle",step=function() return true end,value=function() return "SHIFT" end}}
local locked=call("ui.options.rows",function() return rows end,game,rows)
eq(locked[1].value(),"SET (LOCK)")
eq(locked[1].step(),false); eq(rows[1].value(),"SHIFT")
local function battle(kind)
  local m={species="A",level=10,hp=10,stats={hp=10},moves={{id="A",pp=12}}}
  return {kind=kind,game=game,data=data,player={mon=playerMon,badges={BOULDERBADGE=true}},enemy={mon=m},enemyParty={m},
    ruleset={enemyUnlimitedPP=true,badgeBoostReapplyBug=true},trainerAIAction=function() return {special="aiItem",item="X_ATTACK"} end}
end
local b=battle("trainer"); local r=b.ruleset
emit("battle.started",{battle=b})
eq(b.enemy.mon.dvs.attack,15); eq(b.enemy.mon.dvs.hp,15); eq(b.enemy.mon.statExp.hp,65535)
eq(b.enemy.curStats,b.enemy.mon.stats); eq(b.enemy.shownHP,b.enemy.mon.hp)
eq(b.ruleset.enemyUnlimitedPP,false); eq(r.enemyUnlimitedPP,true)
eq(next(b.player.badges),nil); eq(playerMon.hp,31); eq(playerMon.stats.attack,9)
eq(b:trainerAIAction(),nil)
local consumed=0
local function use() consumed=consumed+1; return "used" end
eq(call("item.use",use,game,b,"POTION"),nil); eq(consumed,0)
check(stack:top().msg:find("BLOCKED")); stack:pop()
for _,id in ipairs({"X_SPEED","REVIVE","FULL_RESTORE","ETHER"}) do
  eq(call("item.use",use,game,b,id),nil,"trainer blocked "..id)
  eq(consumed,0); check(stack:top().msg:find("BLOCKED")); stack:pop()
end
eq(call("item.use",use,game,b,"POKE_BALL"),"used"); eq(consumed,1) -- engine controls catch legality
emit("battle.ended",{battle=b,result="win"})
eq(mod.exports.leagueWins(),0)
local w=battle("wild"); emit("battle.started",{battle=w}); eq(w.enemy.mon.dvs,nil); eq(w.enemy.mon.hp,10)
local beforeWild=#stack.states
for _,id in ipairs({"X_SPEED","POTION","REVIVE","FULL_RESTORE","ETHER","POKE_BALL"}) do
  local before=consumed
  eq(call("item.use",use,game,w,id),"used","wild native "..id)
  eq(consumed,before+1); eq(#stack.states,beforeWild)
  check(mod.exports.permits(id,w),"wild inspection "..id)
end
local before=consumed
eq(call("item.use",use,game,nil,"POTION"),"used"); eq(consumed,before+1)
for _,special in ipairs({{kind="wild",safari=true},{kind="wild",demo=true},{kind="link"}}) do
  eq(call("item.use",use,game,special,"X_SPEED"),"used")
end
emit("battle.ended",{battle=w,result="run"})
opts.preset="balanced"
eq(mod.exports.rules().badges,"half")
check(mod.exports.permits("FULL_RESTORE")); check(mod.exports.permits("ANTIDOTE"))
check(not mod.exports.permits("REVIVE")); check(not mod.exports.permits("ETHER")); check(not mod.exports.permits("DIRE_HIT"))
local v=battle("trainer"); emit("battle.started",{battle=v})
eq(v.player.badgeBoosts[1].num,17); eq(v.player.badgeBoosts[1].den,16)
eq(v.ruleset.badgeBoostReapplyBug,false); eq(v.enemy.mon.statExp.hp,0)
v.player={mon=playerMon,badges={BOULDERBADGE=true}}; emit("battle.battler_switched",{battle=v})
eq(v.player.badgeBoosts[1].num,17)
local balanceStack=#stack.states
for _,b0 in ipairs({v,battle("wild")}) do
  if b0~=v then emit("battle.started",{battle=b0}) end
  local before=consumed
  eq(call("item.use",use,game,b0,"POTION"),"used")
  eq(call("item.use",use,game,b0,"FULL_HEAL"),"used")
  eq(consumed,before+2)
  eq(call("item.use",use,game,b0,"X_SPEED"),nil); eq(consumed,before+2)
  check(stack:top().msg:find("BLOCKED")); stack:pop()
  eq(#stack.states,balanceStack)
  emit("battle.ended",{battle=b0,result="win"})
end
opts.preset="classic"; local cl=battle("trainer"); emit("battle.started",{battle=cl})
eq(cl.enemy.mon.dvs,nil); eq(cl.ruleset.enemyUnlimitedPP,true); check(cl.player.badges.BOULDERBADGE)
eq(run("battle.style",cl),"native"); check(mod.exports.permits("X_ATTACK"))
emit("battle.ended",{battle=cl,result="win"})
opts.preset="custom"; opts.custom_badges="half"; opts.custom_items="heal"; opts.custom_rematch="off"
eq(mod.exports.rules().badges,"half"); eq(mod.exports.rules().rematch,false)
local cw=battle("wild"); emit("battle.started",{battle=cw})
eq(call("item.use",use,game,cw,"POTION"),"used")
eq(call("item.use",use,game,cw,"X_SPEED"),nil); stack:pop()
emit("battle.ended",{battle=cw,result="run"})
opts.preset="competitive"
local function hof()
  game.save.hallOfFame=game.save.hallOfFame or {}
  game.save.hallOfFame[#game.save.hallOfFame+1]={}
  emit("screen.pushed",{state={screenId="HallOfFame",game=game}})
end
for i=1,10 do
  emit("battle.ended",{battle={kind="trainer",oppClass="OPP_RIVAL3",musicKind="final",game=game},result="win"})
  -- A screen open with no new HOF entry should not count.
  emit("screen.pushed",{state={screenId="HallOfFame",game=game}})
  eq(mod.exports.leagueWins(),i-1)
  hof()
  eq(mod.exports.leagueWins(),i)
end
check(mod.exports.postgameEligible())
hof(); eq(mod.exports.leagueWins(),10) -- cannot count without new Champion win
emit("screen.pushed",{state={screenId="Other",game=game}})
eq(mod.exports.leagueWins(),10)
emit("save.loaded",{save=game.save}); eq(mod.exports.leagueWins(),10)
local team=mod.exports.preview(data,"OPP_YOUNGSTER",data.trainers.OPP_YOUNGSTER.parties[1],8,10)
eq(#team,6)
for _,slot in ipairs(team) do eq(slot.level,100); check(slot.species~="X") end
local early=mod.exports.preview(data,"OPP_YOUNGSTER",data.trainers.OPP_YOUNGSTER.parties[1],0,0)
eq(early[1].species,"A"); eq(#early,1); eq(early[1].level,9)
local npc={id="T1",def={trainerClass="OPP_YOUNGSTER",trainerParty=1}}
check(mod.exports.rematchAvailable(ow,npc))
-- The map query reads the actual live current-map NPC and ignores only
-- transient UI locks, never the underlying eligibility rules.
local mapNpc={id="TEST_obj_1",def={index=1,trainerClass="OPP_YOUNGSTER",trainerParty=1}}
game.save.defeatedTrainers[mapNpc.id]=true
ow.npcs={mapNpc}
function ow:npcByIndex(index) for _,n in ipairs(self.npcs) do if n.def.index==index then return n end end end
check(mod.exports.rematchMarkerAvailable("TEST",1))
check(not mod.exports.rematchMarkerAvailable("OTHER",1))
check(not mod.exports.rematchMarkerAvailable("TEST",2))
check(not mod.exports.rematchMarkerAvailable("TEST","1"))
stack:push({isMenu=true})
check(mod.exports.rematchMarkerAvailable("TEST",1),"available under START")
check(not mod.exports.rematchAvailable(ow,mapNpc),"no action through START")
stack:pop()
ow.engaging=true
check(not mod.exports.rematchAvailable(ow,mapNpc))
check(mod.exports.rematchMarkerAvailable("TEST",1))
ow.engaging=nil
opts.preset="custom"; opts.custom_rematch="off"
check(not mod.exports.rematchMarkerAvailable("TEST",1))
opts.preset="competitive"
game.save.defeatedTrainers[mapNpc.id]=nil
check(not mod.exports.rematchMarkerAvailable("TEST",1))
game.save.defeatedTrainers[mapNpc.id]=true
playerMon.hp=0; check(not mod.exports.rematchMarkerAvailable("TEST",1)); playerMon.hp=31
local c=mapNpc.def.trainerClass; mapNpc.def.trainerClass="OPP_LORELEI"
check(not mod.exports.rematchMarkerAvailable("TEST",1))
mapNpc.def.trainerClass=c
mapNpc.def.trainerParty=99; check(not mod.exports.rematchMarkerAvailable("TEST",1))
mapNpc.def.trainerParty=1
ow.npcs={}; check(not mod.exports.rematchMarkerAvailable("TEST",1)); ow.npcs={mapNpc}
local nativeLookup=ow.npcByIndex; ow.npcByIndex=nil
check(mod.exports.rematchMarkerAvailable("TEST",1),"live NPC list fallback")
ow.npcByIndex=nativeLookup
check(game.save.rematchAvailable==nil and mapNpc.def.rematchAvailable==nil,"no old flag written")
eq(run("world.talk",ow,{id="UNDEFEATED",def=npc.def}),"native")
eq(run("world.talk",ow,npc),nil)
local dialog=stack:pop(); check(dialog.choice~=nil); dialog.choice(false); eq(ow.battle,nil)
run("world.talk",ow,npc); dialog=stack:pop(); dialog.choice(true)
check(ow.battle and ow.battle.cpbRematch); eq(#ow.battle.enemyParty,6)
local rem=ow.battle; emit("battle.started",{battle=rem})
for _,mon in ipairs(rem.enemyParty) do
  eq(mon.level,100); eq(mon.dvs.attack,15); check(#mon.moves>=1 and #mon.moves<=4)
  local seen={}; for _,mv in ipairs(mon.moves) do check(not seen[mv.id]); seen[mv.id]=true; eq(mv.pp,data.moves[mv.id].pp) end
end
rem.onFinish("win"); eq(ow.finished,"win"); check(game.save.defeatedTrainers.T1)
eq(mod.exports.leagueWins(),10)
local elite=call("trainer.party",function(_,_,p) return p end,"OPP_LORELEI",1,data.trainers.OPP_LORELEI.parties[1]); eq(#elite,6)
for _,mon in ipairs(elite) do eq(mon.level,100) end
for _,l in ipairs(logs) do check(not l:find("ERROR",1,true),l) end
-- No registration of absent capability (older API): safe fallback.
local oldReady
local old={exports={},events={on=function(_,n,fn) if n=="game.ready" then oldReady=fn end end},hooks={wrap=function() end},
supports=function(_,_,n) return n~="trainer.party" and n~="battle.style" and n~="world.talk" end,
log=mod.log,options=mod.options,save=mod.save}
f(old)
eq(old.exports.status().capabilities["trainer.party"],false)
eq(old.exports.status().capabilities["battle.style"],false)
eq(old.exports.status().capabilities["world.talk"],false)
oldReady({game=game})
check(not old.exports.rematchMarkerAvailable("TEST",1),"unsupported action cannot show marker")
print("PASS: "..checks.." assertions; synthetic fixtures, not Android")
