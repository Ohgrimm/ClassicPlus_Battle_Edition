local n=0
local function ck(v,msg)n=n+1;assert(v,msg or tostring(n))end
local function eq(a,b)ck(a==b,tostring(a).." != "..tostring(b))end
local entry=assert(loadfile("main.lua"))()
local function fixture(kind,choice,version)
 local opt,storage,hooks,events={},{},{},{}
 local mod={exports={},options={define=function()end,get=function(_,k)return opt[k]end},events={on=function(_,k,v)events[k]=v end},hooks={wrap=function(_,k,v)hooks[k]=v end},save={get=function(_,k,d)return storage[k] or d end,set=function(_,k,v)storage[k]=v end},log={info=function()end},ui={TextBox={new=function(_,msg,cb,o)return{msg=msg,choice=o and o.choice}end}}}
 entry(mod)
 local stack={};function stack:push(v)self[#self+1]=v end;function stack:top()return self[#self]end;function stack:pop()return table.remove(self)end
 local map=kind=="fossil" and "MT_MOON_B2F" or "FIGHTING_DOJO"
 local class=kind=="fossil" and "OPP_SUPER_NERD" or "OPP_BLACKBELT"
 local npc={id=map.."_obj_1",def={index=1,trainerClass=class,trainerParty=1,text=kind=="fossil" and "TEXT_MTMOONB2F_SUPER_NERD" or "TEXT_FIGHTINGDOJO_KARATE_MASTER"}}
 local ow={map={id=map},npcs={npc},runner={isRunning=function()return false end}}
 function ow:npcByIndex(i)if i==1 then return npc end end
 function ow:pushBattle(b)self.battle=b end;function ow:afterBattle(r)self.result=r end
 local data={pokemon={},trainers={[class]={parties={{{species="GRIMER",level=12}}}}}}
 for _,species in ipairs({"GRIMER","KOFFING","VOLTORB","MUK","PRIMEAPE","POLIWRATH","MACHAMP","HITMONLEE","HITMONCHAN"})do data.pokemon[species]={} end
 local save={version=version,flags={["EVENT_GOT_"..choice]=true},party={{hp=10}},inventory={},defeatedTrainers={[npc.id]=true}}
 local game={data=data,overworld=ow,stack=stack,save=save};stack:push(ow)
 local count=0;local full=true
 package.loaded["src.inventory.Bag"]={add=function(_,id,qty)if full then return false end;count=count+qty;save.inventory[id]=(save.inventory[id] or 0)+qty;return true end}
 function ow.runner:run(rows,opts)
  self.rows=rows;if not full then count=count+1;save.received=rows[1][2];save.flags[rows[3][2]]=true end
 end
 package.loaded["src.battle.BattleState"]={newTrainer=function(g,c,idx)
  local team=hooks["trainer.party"](function()return data.trainers[c].parties[idx]end,c,idx,data.trainers[c].parties[idx])
  return{kind="trainer",game=g,enemyParty=team}
 end}
 events["game.ready"]({game=game})
 local function talk()return hooks["world.talk"](function()return "native"end,ow,npc)end
 local function battle(yes)eq(talk(),nil);local box=stack:pop();ck(box.choice);box.choice(yes);return ow.battle end
 local function available(v)eq(mod.exports.rematchAvailable(ow,npc),v);eq(mod.exports.rematchMarkerAvailable(map,1),v)end
 return {mod=mod,ow=ow,game=game,npc=npc,stack=stack,storage=storage,talk=talk,battle=battle,available=available,count=function()return count end,room=function()full=false end}
end
for _,version in ipairs({"red","blue","yellow"})do
 for _,kind in ipairs({"fossil","dojo"})do
  local choices=kind=="fossil" and {"DOME_FOSSIL","HELIX_FOSSIL"} or {"HITMONLEE","HITMONCHAN"}
  for i,choice in ipairs(choices)do
   local f=fixture(kind,choice,version);local sv=f.game.save
   f.available(false);eq(f.talk(),"native")
   if kind=="fossil" then for _,id in ipairs({"BOULDERBADGE","CASCADEBADGE","THUNDERBADGE","RAINBOWBADGE"})do sv.inventory[id]=1 end
   else sv.flags.EVENT_BEAT_CHAMPION_RIVAL=true end
   f.available(true);f.battle(false);eq(f.ow.battle,nil)
   local b=f.battle(true);eq(#b.enemyParty,kind=="fossil" and 4 or 5);b.onFinish("lose");f.available(true)
   b=f.battle(true);b.onFinish("win");ck(sv.flags["mod:cpb_special_"..kind.."_won"]);eq(f.count(),0)
   if kind=="fossil" then f.stack:pop() end
   -- Winning once disables further rematches, but keeps the reward claim available.
   f.available(true);eq(f.mod.exports.specialRematchStatus(f.ow,f.npc),"reward")
   f.room();eq(f.talk(),nil);eq(f.count(),1)
   if kind=="fossil" then eq(sv.inventory[choices[3-i]],1);f.stack:pop()
   else eq(sv.received,choices[3-i]) end
   eq(f.mod.exports.specialRematchStatus(f.ow,f.npc),"complete");f.available(false)
   b.onFinish("win");eq(f.count(),1);eq(f.talk(),"native")
   eq(f.storage.rematchVictoryTimesV1,nil)
  end
 end
end
print("PASS: "..n.." R38 one-time rematch assertions")
