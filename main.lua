-- Classic Plus: original gameplay-rule add-on for Gen1Recomp. No bundled game data.
return function(mod)
  local V = "0.1.0-alpha.4"
  local activeGame, pending, lastHallEntry, championPending, hallBefore
  local active = setmetatable({}, {__mode="k"})
  local capabilities = {}
  local function log(s) pcall(function() mod.log:info("%s", "[CPB "..V.."] "..s) end) end
  local function copied(t) local a={} for k,v in pairs(t or {}) do a[k]=v end return a end
  local function clamp(n,a,b) return math.max(a, math.min(b, n)) end
  local function count(n) return math.max(0, math.floor(tonumber(n) or 0)) end
  local function nativeOption(k, default)
    local ok,v=pcall(function() return mod.options:get(k) end)
    if ok and v~=nil then return v end
    return default
  end
  local fallback={}
  local function savedOptions()
    if mod.save and mod.save.get then
      local ok,t=pcall(function() return mod.save:get("dexnavBattleSettingsV1",{}) end)
      if ok and type(t)=="table" then return t end
    end
    return fallback
  end
  local function option(k, default)
    local native=nativeOption(k,default)
    local entry=savedOptions()[k]
    if type(entry)=="table" and entry.native==native then return entry.value end
    return native
  end
  local rows = {
    {key="preset",label="RULESET",type="choice",default="competitive",
      choices={{"CLASSIC","classic"},{"BALANCED","balanced"},{"COMPETITIVE","competitive"},{"CUSTOM","custom"}}},
    {key="custom_badges",label="CUSTOM BADGES",type="choice",default="off",
      choices={{"ORIGINAL","full"},{"HALF","half"},{"OFF","off"}}},
    {key="custom_items",label="CUSTOM ITEMS",type="choice",default="none",
      choices={{"ORIGINAL","all"},{"HP / STATUS","heal"},{"NONE","none"}}},
    {key="custom_style",label="CUSTOM STYLE",type="choice",default="set",
      choices={{"GAME OPTION","native"},{"SET","set"}}},
    {key="custom_stats",label="CUSTOM TRAINING",type="choice",default="max",
      choices={{"ORIGINAL","native"},{"PROGRESSIVE","progressive"},{"MAX","max"}}},
    {key="custom_ai",label="CUSTOM AI",type="choice",default="progressive",
      choices={{"ORIGINAL","native"},{"PROGRESSIVE","progressive"},{"MAX","max"}}},
    {key="custom_rematch",label="CUSTOM REMATCH",type="choice",default="on",
      choices={{"ON","on"},{"OFF","off"}}},
    {key="rematch_cooldown",label="REMATCH COOLDOWN",type="choice",default="24",
      choices={{"6 HOURS","6"},{"12 HOURS","12"},{"24 HOURS","24"},{"UNLIMITED","unlimited"}}},
    {key="custom_fair_pp",label="CUSTOM FOE PP",type="choice",default="finite",
      choices={{"ORIGINAL","native"},{"FINITE","finite"}}},
    {key="diagnostics",label="DIAGNOSTICS",type="choice",default="on",choices={{"ON","on"},{"OFF","off"}}}
  }
  for _,row in ipairs(rows) do if row.key:find("^custom_") then row.visible_if={key="preset",equals="custom"} end end
  local function setOption(k,v)
    local row;for _,r in ipairs(rows) do if r.key==k then row=r;break end end
    local valid=false;for _,c in ipairs(row and row.choices or {}) do if c[2]==v then valid=true end end
    if not valid then return false end
    if mod.options and type(mod.options.set)=="function" then pcall(function() mod.options:set(k,v) end) end
    local native=nativeOption(k,row.default);local t=copied(savedOptions())
    t[k]=native~=v and {native=native,value=v} or nil
    if mod.save and mod.save.set then
      local ok=pcall(function() mod.save:set("dexnavBattleSettingsV1",t) end);if not ok then return false end
    else fallback=t end
    return true
  end
  local bridge={rows=function() return rows end,get=function(k)
    for _,r in ipairs(rows) do if r.key==k then return option(k,r.default) end end
  end,set=setOption}
  local function registerBridge(g)
    if not g then return end
    activeGame=g;g.cpEditionBridgeV1=g.cpEditionBridgeV1 or {};g.cpEditionBridgeV1.battle=bridge
  end
  local presets={
    classic={badges="full",items="all",style="native",stats="native",ai="native",rematch=true,pp="native"},
    balanced={badges="half",items="heal",style="native",stats="progressive",ai="progressive",rematch=true,pp="native"},
    competitive={badges="off",items="none",style="set",stats="max",ai="progressive",rematch=true,pp="finite"}
  }
  local function config()
    local p=option("preset","competitive")
    if p=="custom" then
      return {preset=p,badges=option("custom_badges","off"),items=option("custom_items","none"),
        style=option("custom_style","set"),stats=option("custom_stats","max"),
        ai=option("custom_ai","progressive"),rematch=option("custom_rematch","on")=="on",
        pp=option("custom_fair_pp","finite")}
    end
    if not presets[p] then p="competitive" end
    local c=copied(presets[p]); c.preset=p; return c
  end
  local function available(surface,name)
    if type(mod.supports)~="function" then return true end
    local ok, yes=pcall(function() return mod:supports(surface,name) end)
    return not ok or yes~=false
  end
  local function register(surface,name,fn)
    if not available(surface,name) then capabilities[name]=false; log("UNSUPPORTED "..name); return false end
    local ok,err=pcall(function()
      if surface=="events" then
        mod.events:on(name,function(ev)
          local success, why=pcall(fn,ev)
          if not success then log("ERROR "..name..": "..tostring(why)) end
        end)
      else mod.hooks:wrap(name,fn) end
    end)
    capabilities[name]=ok
    log((ok and "registered " or "UNAVAILABLE ")..name..(ok and "" or " "..tostring(err)))
    return ok
  end
  local function native(name)
    local ok,v=pcall(require,name); if ok then return v end
    return nil
  end
  local function moduleState()
    if not mod.save or not mod.save.get then return 0 end
    local ok,v=pcall(function() return mod.save:get("leagueWinsV1",0) end)
    return ok and count(v) or 0
  end
  local function setWins(n)
    local ok=pcall(function() mod.save:set("leagueWinsV1",count(n)) end)
    if not ok then log("league counter write unavailable") end
    return ok
  end
  local function badgeCount(game)
    local save=game and game.save
    local inventory=save and save.inventory
    if type(inventory)~="table" then return 0 end
    local ids={"BOULDERBADGE","CASCADEBADGE","THUNDERBADGE","RAINBOWBADGE","SOULBADGE","MARSHBADGE","VOLCANOBADGE","EARTHBADGE"}
    local n=0
    for _,id in ipairs(ids) do local v=inventory[id]; if v==true or (type(v)=="number" and v>0) then n=n+1 end end
    return n
  end
  local function progress(game)
    local wins=moduleState()
    local badges=badgeCount(game)
    return badges,wins,wins>0 and clamp(0.5+wins/20,0,1) or badges/16
  end
  local HEAL={}
  for _,id in ipairs({"POTION","SUPER_POTION","HYPER_POTION","MAX_POTION","FULL_RESTORE",
    "FRESH_WATER","SODA_POP","LEMONADE","ANTIDOTE","BURN_HEAL","ICE_HEAL","AWAKENING",
    "PARLYZ_HEAL","PARALYZE_HEAL","FULL_HEAL"}) do HEAL[id]=true end
  local BALL={}
  for _,id in ipairs({"POKE_BALL","GREAT_BALL","ULTRA_BALL","MASTER_BALL","SAFARI_BALL"}) do BALL[id]=true end
  local function itemId(id)
    if type(id)=="table" then id=id.id or id.name end
    if type(id)~="string" then return nil end
    return id:upper():gsub("^ITEM_","")
  end
  local function permits(c,id,b)
    -- Competitive item restrictions apply only to trainer battles.
    -- Wild item legality/consumption remains entirely native.
    if c.preset=="competitive" and b and b.kind=="wild" then return true end
    id=itemId(id)
    if c.items=="all" then return true end
    if BALL[id] then return true end -- native rules still govern whether capture is possible
    return c.items=="heal" and HEAL[id]==true
  end
  local function eligibleBattle(b)
    return type(b)=="table" and (b.kind=="trainer" or b.kind=="wild")
       and not b.demo and not b.safari and b.kind~="link"
  end
  local function battleConfig(b) return active[b] or config() end
  local function notify(game,message,callback,choice)
    local ok,result=pcall(function()
      local TextBox=mod.ui and mod.ui.TextBox or native("src.render.TextBox")
      if not TextBox or not TextBox.new or not game or not game.stack or not game.stack.push then return false end
      local box=TextBox.new(game,message,callback,choice and {choice=choice} or nil)
      if not box then return false end
      game.stack:push(box); return true
    end)
    return ok and result==true
  end
  -- Deterministic progress; random rosters/move sets use the Lua RNG, not battle.rng.
  local function uniform(n) return math.random(1,n) end
  local function levelTarget(base,badges,wins)
    local camp=math.max(base+2, math.floor(base+(math.max(50,base)-base)*badges/8))
    return clamp(wins>0 and math.max(base,50+5*wins) or camp,1,100)
  end
  local function teamSize(original,badges,wins)
    if wins>=5 then return 6 end
    if wins>0 then return clamp(math.max(original,3)+wins,1,6) end
    return clamp(original+math.floor(badges/2),1,6)
  end
  -- A pool is derived from the eligible class's live rosters, plus their native evolutions.
  local function poolFor(data,class,target)
    local rec=data and data.trainers and data.trainers[class]
    local mons=data and data.pokemon or {}
    local minLevels={}
    local function add(id,lv)
      if type(id)=="string" and mons[id] and (not minLevels[id] or lv<minLevels[id]) then minLevels[id]=lv end
    end
    for _,party in ipairs(rec and rec.parties or {}) do
      for _,slot in ipairs(party) do
        if type(slot.level)=="number" then add(slot.species,slot.level) end
      end
    end
    -- Expand only direct descendants; threshold for non-level evolutions is a design default.
    for _=1,3 do
      local prev=copied(minLevels)
      for id,lv in pairs(prev) do
        for _,e in ipairs(mons[id].evolutions or {}) do
          add(e.species,math.max(lv,tonumber(e.level) or 35))
        end
      end
    end
    local pool={}
    for id,lv in pairs(minLevels) do
      if lv<=target then pool[#pool+1]=id end
    end
    table.sort(pool)
    return pool,minLevels
  end
  local function generate(data,class,original,badges,wins)
    local base=1
    for _,slot in ipairs(original or {}) do base=math.max(base,tonumber(slot.level) or 1) end
    local level=levelTarget(base,badges,wins)
    local pool,minLevels=poolFor(data,class,level)
    if #pool==0 or #original==0 then return nil end
    local size=teamSize(#original,badges,wins)
    local order=copied(pool)
    local party={}
    for i=1,size do
      if #order==0 then order=copied(pool) end
      local index=uniform(#order); local species=table.remove(order,index)
      local lv=level==100 and 100 or clamp(math.max(minLevels[species],level-(size-i)),1,100)
      party[i]={species=species,level=lv}
    end
    return party
  end
  local function movesFor(data,mon,quality)
    local def=data.pokemon[mon.species]; if not def then return nil end
    local candidates, seen={},{}
    local function add(id)
      local m=data.moves[id]
      if not seen[id] and m and (m.pp or 0)>0 then
        seen[id]=true
        local stab=false; for _,t in ipairs(def.types or {}) do if t==m.type then stab=true end end
        local damage=(m.power or 0)>0
        local score=damage and (m.power or 0)*(m.accuracy or 100)/100*(stab and 1.35 or 1) or 16
        candidates[#candidates+1]={id=id,damage=damage,type=m.type,score=score}
      end
    end
    for _,m in ipairs(def.level1Moves or {}) do add(m) end
    for _,e in ipairs(def.learnset or {}) do if (e.level or 999)<=mon.level then add(e.move) end end
    -- Include compatible machines only in progressed teams; no illegal moves and no inventory writes.
    if quality>=0.5 then for _,m in ipairs(def.tmhm or {}) do add(m) end end
    if #candidates==0 then return nil end
    -- A different offensive/utility profile and weighted variety per battle.
    local utility=uniform(2)==1
    for _,m in ipairs(candidates) do
      m.rank=m.score + uniform(24) - (m.damage and 0 or (utility and -35 or 18))
    end
    table.sort(candidates,function(a,b) if a.rank==b.rank then return a.id<b.id end return a.rank>b.rank end)
    local picked, used, types={},{},{}
    local function choose(m)
      if #picked>=4 or used[m.id] then return end
      local defm=data.moves[m.id]; picked[#picked+1]={id=m.id,pp=defm.pp}; used[m.id]=true
      if m.damage then types[m.type or ""]=true end
    end
    -- Ensure at least one attack when possible, then a contrasting attack and utility.
    for _,m in ipairs(candidates) do if m.damage then choose(m); break end end
    for _,m in ipairs(candidates) do if m.damage and not types[m.type or ""] then choose(m); break end end
    if utility then for _,m in ipairs(candidates) do if not m.damage then choose(m); break end end end
    for _,m in ipairs(candidates) do choose(m) end
    return #picked>0 and picked or nil
  end
  local STATS={"hp","attack","defense","speed","special"}
  local function trainEnemy(b,c,badges,wins,q,rematch)
    if b.kind~="trainer" or not b.enemyParty or not b.data then return end
    local Stats=native("src.pokemon.Stats")
    if not Stats or not Stats.calc then log("Stats.calc unavailable; enemy training skipped"); return end
    local dv=c.stats=="max" and 15 or clamp(8+math.floor(7*q),0,15)
    local exp=c.stats=="max" and 65535 or math.floor(65535*q)
    -- Native party only; never mutate player or a catchable wild creature.
    for _,mon in ipairs(b.enemyParty) do
      local def=b.data.pokemon and b.data.pokemon[mon.species]
      if def and c.stats~="native" then
        local dvs,statExp={},{}
        for _,k in ipairs(STATS) do dvs[k]=dv; statExp[k]=exp end
        dvs.hp=(dv%2)*15
        local ok,stats=pcall(Stats.calc,def,mon.level,dvs,statExp)
        if ok and type(stats)=="table" and type(stats.hp)=="number" then
          mon.dvs,mon.statExp,mon.stats,mon.hp=dvs,statExp,stats,stats.hp
        end
      end
      if rematch then local moves=movesFor(b.data,mon,q); if moves then mon.moves=moves end end
    end
    if b.enemy and b.enemy.mon then
      local m=b.enemy.mon
      b.enemy.curStats=m.stats; b.enemy.curMoves=m.moves
      b.enemy.shownHP=m.hp
      b.lastSwitchInEnemyHP=m.hp
      local Timing=native("src.core.Timing")
      if Timing and Timing.hpBarPixels then b.enemy.shownPx=Timing.hpBarPixels(m.hp, math.max(1,m.stats.hp)) end
    end
  end
  local BADGES={
    {badge="BOULDERBADGE",stat="attack"},{badge="THUNDERBADGE",stat="defense"},
    {badge="SOULBADGE",stat="speed"},{badge="VOLCANOBADGE",stat="special"}
  }
  local function applyBadge(b,c)
    local who=b.player
    if not who or c.badges=="full" then return end
    -- Isolate on the battle battler. No writes to player.stats or inventory.
    if c.badges=="off" then who.badges={}; who.badgeBoosts={}; who.badgeExtraBoosts={}
    elseif c.badges=="half" then
      local rows={}
      for i,r in ipairs(BADGES) do rows[i]={badge=r.badge,stat=r.stat,num=17,den=16} end
      who.badgeBoosts=rows; who.badgeExtraBoosts={}
    end
  end
  local function tuneAI(b,c,q)
    if b.kind~="trainer" then return end
    if c.ai~="native" then
      local grade=c.ai=="max" and 3 or (q>=0.75 and 3 or q>=0.35 and 2 or q>0 and 1 or 0)
      if grade>0 then
        local layers=copied(b.enemyAIMods or {})
        for i=1,grade do
          local found=false; for _,existing in ipairs(layers) do if existing==i or existing=="LAYER_"..i then found=true end end
          if not found then layers[#layers+1]=i end
        end
        b.enemyAIMods=layers
      end
    end
    -- Local instance only. Guard class item actions without suppressing AI switches.
    if c.items~="all" and type(b.trainerAIAction)=="function" then
      local original=b.trainerAIAction
      b.trainerAIAction=function(self)
        local action=original(self)
        if type(action)=="table" and action.special=="aiItem" and not permits(c,action.item) then return nil end
        return action
      end
    end
  end
  local function leagueClass(class)
    return class=="OPP_LORELEI" or class=="OPP_BRUNO" or class=="OPP_AGATHA" or class=="OPP_LANCE" or class=="OPP_RIVAL3"
  end
  local function inLeague(class, game)
    if not leagueClass(class) then return false end
    if class~="OPP_RIVAL3" then return true end
    local map=game and game.overworld and game.overworld.map
    return map and tostring(map.id):upper():find("CHAMPION",1,true)~=nil
  end
  local function begin(ev)
    local b=ev and ev.battle
    if not eligibleBattle(b) then return end
    if active[b] then return end
    local c=config(); active[b]=c
    championPending=nil; hallBefore=nil
    activeGame=b.game or activeGame
    local badges,wins,q=progress(activeGame)
    local rematch=b.cpbRematch==true or (c.rematch and wins>0 and b.kind=="trainer" and inLeague(b.oppClass,activeGame))
    if type(b.ruleset)=="table" and (c.badges~="full" or c.pp=="finite") then
      b.ruleset=copied(b.ruleset)
      if c.badges~="full" then b.ruleset.badgeBoostReapplyBug=false end
      if c.pp=="finite" then b.ruleset.enemyUnlimitedPP=false end
    end
    applyBadge(b,c); trainEnemy(b,c,badges,wins,q,rematch); tuneAI(b,c,q)
    if option("diagnostics","on")=="on" then log("start "..c.preset.." "..tostring(b.kind).." badges="..badges.." wins="..wins.." rematch="..tostring(rematch)) end
  end
  -- Keep scripted bosses out of ordinary NPC rematches. Roster derived at runtime.
  local regular={}
  for _,id in ipairs({"YOUNGSTER","BUG_CATCHER","LASS","SAILOR","JR_TRAINER_M","JR_TRAINER_F",
    "POKEMANIAC","SUPER_NERD","HIKER","BIKER","BURGLAR","ENGINEER","FISHER","FISHERMAN",
    "SWIMMER","CUE_BALL","GAMBLER","BEAUTY","PSYCHIC","ROCKER","JUGGLER","TAMER",
    "BIRD_KEEPER","BLACKBELT","COOLTRAINER_M","COOLTRAINER_F","GENTLEMAN","CHANNELER"}) do regular["OPP_"..id]=true end
  -- Fix 3: one persistent timestamp per actual defeated trainer ID.
  -- The engine's safe os.time is real wall time, independent of game uptime.
  -- Use the normal per-campaign mod save namespace, never a global file.
  local cooldownSeconds={["6"]=21600,["12"]=43200,["24"]=86400,unlimited=0}
  local function rematchInterval()
    return cooldownSeconds[option("rematch_cooldown","24")] or 86400
  end
  local function clockNow()
    if type(os)~="table" or type(os.time)~="function" then return nil end
    local ok,t=pcall(os.time)
    if not ok or type(t)~="number" or t~=t or t<=0 or t==math.huge then return nil end
    return math.floor(t)
  end
  local function rematchHistory()
    if not mod.save or type(mod.save.get)~="function" or type(mod.save.set)~="function" then return nil end
    local ok,history=pcall(function() return mod.save:get("rematchVictoryTimesV1",{}) end)
    return ok and type(history)=="table" and history or nil
  end
  local function validTimestamp(t)
    return type(t)=="number" and t==t and t>0 and t<math.huge
  end
  local function remainingRematchSeconds(id)
    local interval=rematchInterval()
    if interval==0 then return 0 end
    local now,history=clockNow(),rematchHistory()
    -- An unsupported/failed clock or save API must not silently bypass a rule.
    if not now or not history or type(id)~="string" then return nil end
    local last=history[id]
    if last==nil then return 0 end -- existing campaigns: first rematch is available
    if not validTimestamp(last) then return nil end
    return math.max(0,math.ceil(interval-(now-last)))
  end
  local function recordRematchVictory(id)
    local now,history=clockNow(),rematchHistory()
    if not now or not history or type(id)~="string" then
      log("rematch timestamp unavailable"); return false
    end
    local last=history[id]
    local updated=copied(history)
    -- Never move a recorded timestamp backwards if wall time was adjusted.
    updated[id]=validTimestamp(last) and math.max(now,last) or now
    local ok,result=pcall(function() return mod.save:set("rematchVictoryTimesV1",updated) end)
    if not ok or result==false then log("rematch timestamp write unavailable");return false end
    return true
  end
  -- R38: deliberately finite story rematches. Native original choices remain
  -- untouched, so trading, revival and Game Corner ownership don't affect them.
  local specialSpecs={
    TEXT_MTMOONB2F_SUPER_NERD={map="MT_MOON_B2F",id="fossil",names={"DOME_FOSSIL","HELIX_FOSSIL"},
      team={{species="GRIMER",level=25},{species="VOLTORB",level=26},{species="KOFFING",level=27},{species="MUK",level=30}}},
    TEXT_FIGHTINGDOJO_KARATE_MASTER={map="FIGHTING_DOJO",id="dojo",names={"HITMONLEE","HITMONCHAN"},
      team={{species="PRIMEAPE",level=55},{species="POLIWRATH",level=55},{species="MACHAMP",level=58},{species="HITMONLEE",level=57},{species="HITMONCHAN",level=57}}}
  }
  local function specialSpec(ow,npc)
    local d=npc and npc.def
    local spec=d and specialSpecs[d.text]
    if spec and ow and ow.map and ow.map.id==spec.map then return spec end
  end
  local function specialStatus(g,spec)
    if not g or not g.save or not spec then return "locked" end
    local f=g.save.flags or {}
    local prefix="mod:cpb_special_"..spec.id
    if f[prefix.."_claimed"] then return "complete" end
    local a,b=not not f["EVENT_GOT_"..spec.names[1]],not not f["EVENT_GOT_"..spec.names[2]]
    if a==b then return "locked" end
    local reward=a and spec.names[2] or spec.names[1]
    if f[prefix.."_won"] then return "reward",reward,prefix end
    if spec.id=="fossil" then
      if badgeCount(g)<4 then return "locked" end
    else
      if not (f.EVENT_BEAT_CHAMPION_RIVAL or moduleState()>0 or #(g.save.hallOfFame or {})>0) then return "locked" end
    end
    -- Choice flags already imply original victories; reject inconsistent
    -- custom data or broken trainer-party registration before launching.
    for _,m in ipairs(spec.team) do if not (g.data and g.data.pokemon and g.data.pokemon[m.species]) then return "locked" end end
    return "battle",reward,prefix
  end
  local function grantSpecial(g,ow,spec)
    local status,reward,prefix=specialStatus(g,spec)
    if status~="reward" then return false end
    if g.overworld~=ow or not g.stack or g.stack:top()~=ow then return false end
    if spec.id=="fossil" then
      local bag=native("src.inventory.Bag")
      if not bag or not bag.add or not bag.add(g.save,reward,1,g.data) then
        notify(g,"MAKE ROOM IN YOUR BAG.\nYOUR FOSSIL IS WAITING.");return false
      end
      g.save.flags[prefix.."_claimed"]=true
      notify(g,"WELL FOUGHT!\nYOU RECEIVED "..reward:gsub("_"," ").."!")
      return true
    end
    if not ow.runner or type(ow.runner.run)~="function" then
      notify(g,"YOUR PRIZE IS WAITING.");return false
    end
    ow.runner:run({{"give_pokemon",reward,30,false,true},{"jump_if_false","full"},
      {"set_flag",prefix.."_claimed"},{"jump","out"},{"label","full"},
      {"show_text","_BoxIsFullText"},{"label","out"}},{})
    return true
  end
  local function eligibleRematch(ow,npc)
    local c=config()
    if not c.rematch or not capabilities["trainer.party"] or not capabilities["battle.started"] or not capabilities["world.talk"] then return false end
    local g=activeGame; local d=npc and npc.def
    if not g or not g.save or not g.data or not ow or not d then return false end
    if g.overworld and g.overworld~=ow then return false end
    local spec=specialSpec(ow,npc)
    if spec then
      local status=specialStatus(g,spec)
      if status=="reward" then return true end
      if status~="battle" then return false end
    else
      if not regular[d.trainerClass] then return false end
      -- Only explicit defeated trainer records for ordinary rematches.
      if not (g.save.defeatedTrainers and g.save.defeatedTrainers[npc.id]) then return false end
    end
    local rec=g.data.trainers and g.data.trainers[d.trainerClass]
    if not (rec and rec.parties and rec.parties[d.trainerParty or 1]) then return false end
    if not spec and remainingRematchSeconds(npc.id)~=0 then return false end
    for _,m in ipairs(g.save.party or {}) do if (m.hp or 0)>0 then return true end end
    return false
  end
  local function canRematch(ow,npc)
    if not eligibleRematch(ow,npc) then return false end
    local g=activeGame
    if not g.stack or not g.stack.top or g.stack:top()~=ow or ow.transitioning or ow.engaging or (ow.runner and ow.runner.isRunning and ow.runner:isRunning()) then return false end
    return true
  end
  local function rematchMarkerAvailable(mapId,index)
    local g=activeGame
    local ow=g and g.overworld
    if not ow or not ow.map or ow.map.id~=mapId or type(index)~="number" then return false end
    -- Inspect the actual live NPC, never fabricate a defeated object or write
    -- data into the original save. Missing/hidden actors fail closed.
    local npc
    if type(ow.npcByIndex)=="function" then
      local ok,value=pcall(ow.npcByIndex,ow,index)
      if ok then npc=value end
    elseif type(ow.npcs)=="table" then
      for _,candidate in ipairs(ow.npcs) do
        if candidate.def and candidate.def.index==index then npc=candidate; break end
      end
    end
    if not npc or not npc.def or npc.def.index~=index or npc.id~=tostring(mapId).."_obj_"..tostring(index) then return false end
    return eligibleRematch(ow,npc)
  end
  local function startRematch(ow,npc)
    if not canRematch(ow,npc) then return end
    local g,d=activeGame,npc.def
    local spec=specialSpec(ow,npc)
    local status,_,prefix=specialStatus(g,spec)
    if spec and status=="reward" then grantSpecial(g,ow,spec);return end
    local Battle=native("src.battle.BattleState")
    if not Battle or type(Battle.newTrainer)~="function" or type(ow.pushBattle)~="function" or type(ow.afterBattle)~="function" then
      log("rematch engine unavailable"); notify(g,"REMATCH UNAVAILABLE."); return
    end
    local badges,wins=progress(g)
    local original=g.data.trainers[d.trainerClass].parties[d.trainerParty or 1]
    local team=spec and spec.team or generate(g.data,d.trainerClass,original,badges,wins)
    if not team then notify(g,"REMATCH UNAVAILABLE."); return end
    pending={class=d.trainerClass,index=d.trainerParty or 1,team=team}
    local ok,b=pcall(Battle.newTrainer,g,d.trainerClass,d.trainerParty or 1)
    pending=nil
    if not ok or not b or not b.enemyParty then log("rematch construction failed "..tostring(b)); notify(g,"REMATCH UNAVAILABLE."); return end
    -- Refuse if normalized API or another mod did not deliver the intended roster.
    if #b.enemyParty~=#team then log("rematch team hook did not apply"); notify(g,"REMATCH UNAVAILABLE."); return end
    for i,m in ipairs(b.enemyParty) do if m.species~=team[i].species or m.level~=team[i].level then log("rematch roster mismatch"); notify(g,"REMATCH UNAVAILABLE."); return end end
    b.cpbRematch=true
    local rematchId=npc.id
    local rematchSave=g.save
    local cooldownRecorded=false
    b.onFinish=function(result)
      -- Start only on victory in this actual rematch. A refusal, loss, or
      -- failed construction never consumes the opportunity. Also record
      -- wins in unlimited mode, so re-enabling a duration uses the last win.
      local justWon=result=="win" and not cooldownRecorded and activeGame==g and g.save==rematchSave
      if justWon then
        cooldownRecorded=true
        if spec then
          g.save.flags=g.save.flags or {}
          g.save.flags[prefix.."_won"]=true
        else recordRematchVictory(rematchId) end
      end
      ow:afterBattle(result,b)
      if spec and justWon then
        grantSpecial(g,ow,spec)
      end
    end
    if ow.makeNpcFacePlayer then pcall(ow.makeNpcFacePlayer,ow,npc) end
    ow:pushBattle(b,npc)
  end
  if mod.options and mod.options.define then
    local ok,err=pcall(function() mod.options:define(rows) end)
    capabilities.options=ok; if not ok then log("options failed "..tostring(err)) end
  end
  register("events","game.ready",function(ev) registerBridge(ev and ev.game);log("ready") end)
  register("hooks","input.step",function(next,g,dt) registerBridge(g);return next(g,dt) end)
  register("events","save.loaded",function() active=setmetatable({}, {__mode="k"}); pending=nil; lastHallEntry=nil; championPending=nil; hallBefore=nil end)
  register("events","save.created",function() active=setmetatable({}, {__mode="k"}); pending=nil; lastHallEntry=nil; championPending=nil; hallBefore=nil end)
  register("events","battle.started",begin)
  register("events","battle.battler_switched",function(ev) local b=ev.battle; if active[b] then applyBadge(b,active[b]) end end)
  register("events","battle.ended",function(ev)
    local b=ev and ev.battle
    if not b then return end
    if b.kind=="trainer" and ev.result=="win" and not b.cpbRematch
      and (b.oppClass=="OPP_RIVAL3" or b.trainer and b.trainer.id=="OPP_RIVAL3")
      and (b.musicKind=="final" or inLeague("OPP_RIVAL3",b.game or activeGame)) then
      championPending=true
      local g=b.game or activeGame
      local hall=g and g.save and g.save.hallOfFame
      hallBefore=hall and hall[#hall]
    end
    if active[b] and option("diagnostics","on")=="on" then log("end "..tostring(ev.result)) end
    active[b]=nil
  end)
  register("events","battle.move_used",function(ev)
    if ev and active[ev.battle] and option("diagnostics","on")=="on" then
      local m=ev.move; log("move "..tostring(m and (m.id or m.name) or "unknown"))
    end
  end)
  register("events","battle.damage_dealt",function(ev)
    if ev and active[ev.battle] and option("diagnostics","on")=="on" then log("damage "..tostring(ev.damage).." type="..tostring(ev.typeMult)) end
  end)
  register("hooks","battle.style",function(next,b)
    if eligibleBattle(b) and battleConfig(b).style=="set" then return "set" end
    return next()
  end)
  register("hooks","ui.options.rows",function(next,g,r)
    local out=next()
    if type(out)~="table" or config().style~="set" or not capabilities["battle.style"] then return out end
    local copy={}
    for i,row in ipairs(out) do
      if row.id=="battleStyle" then
        local x=copied(row); x.value=function() return "SET (LOCK)" end; x.step=function() return false end; copy[i]=x
      else copy[i]=row end
    end
    return copy
  end)
  register("hooks","item.use",function(next,g,b,id,target,list,moveIndex,picker)
    if not eligibleBattle(b) or permits(battleConfig(b),id,b) then return next() end
    -- Do not invoke vanilla use: no consumption, healing, or spent turn.
    if not notify(g,"ITEM BLOCKED BY RULESET.") then log("item blocked "..tostring(id)) end
    return nil
  end)
  register("hooks","trainer.party",function(next,class,index,party)
    local base=next()
    if pending and pending.class==class and pending.index==index then return pending.team end
    local c=config(); local w=moduleState()
    if c.rematch and w>0 and activeGame and activeGame.data and inLeague(class,activeGame) then
      -- Only native League rematches; the first run and campaign teams stay intact.
      -- RIVAL3 occurs at the champion; later rival scripts must not be extended.
      local rec=activeGame.data.trainers and activeGame.data.trainers[class]
      local original=rec and rec.parties and rec.parties[index]
      if original then
        local b=badgeCount(activeGame); local team=generate(activeGame.data,class,original,b,w)
        if team then return team end
      end
    end
    return base
  end)
  register("hooks","world.talk",function(next,ow,npc)
    if not canRematch(ow,npc) then return next() end
    local g=activeGame
    local spec=specialSpec(ow,npc)
    if spec and specialStatus(g,spec)=="reward" then grantSpecial(g,ow,spec);return nil end
    local message=spec and (spec.id=="fossil" and "ONE LAST REMATCH?\nWIN THE OTHER FOSSIL!" or "FINAL DOJO CHALLENGE?\nWIN THE OTHER POKEMON!") or "REMATCH?\nREADY TO BATTLE?"
    if not notify(g,message,nil,function(yes)
      if yes then startRematch(ow,npc) end
    end) then return next() end
    return nil
  end)
  register("events","screen.pushed",function(ev)
    -- Native record_hall_of_fame appends the entry before pushing HallOfFame
    -- and yields until credits end. Count at screen entry, BEFORE native save.
    -- Require a confirmed, unconsumed Champion victory in the same session.
    local state=ev and ev.state
    if not championPending or not state or state.screenId~="HallOfFame" then return end
    local g=state.game or activeGame
    local entries=g and g.save and g.save.hallOfFame
    local entry=entries and entries[#entries]
    if entry and entry~=hallBefore and entry~=lastHallEntry then
      if setWins(moduleState()+1) then
        championPending=nil; hallBefore=nil; lastHallEntry=entry
        log("complete League wins="..moduleState())
      end
    end
  end)
  if mod.exports then
    mod.exports.apiVersion=1
    mod.exports.leagueWins=function() return moduleState() end
    mod.exports.status=function() local c=config(); local b,w,q=progress(activeGame); return {preset=c.preset,badges=b,wins=w,progress=q,capabilities=copied(capabilities)} end
    mod.exports.postgameEligible=function() return moduleState()>=10 end
    mod.exports.rematchAvailable=function(ow,npc) return canRematch(ow,npc) end
    mod.exports.rematchMarkerAvailable=rematchMarkerAvailable -- additive API v1; no save mutation
    mod.exports.rematchCooldownRemaining=remainingRematchSeconds -- seconds or nil if unavailable
    mod.exports.specialRematchStatus=function(ow,npc)
      local spec=specialSpec(ow,npc)
      if not spec then return nil end
      return specialStatus(activeGame,spec)
    end

    -- Pure test/inspection interface (no save writes).
    mod.exports.rules=config
    mod.exports.permits=function(id,b) return permits(b and battleConfig(b) or config(),id,b) end
    mod.exports.preview=function(data,class,party,badges,wins) return generate(data,class,party,badges,wins) end
  end
  log("loaded; experimental; hook support varies by port")
end
