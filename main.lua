-- Profile switch is launcher/restart-only. Preference namespaces are separate;
-- reward flags, native items, records, league counters and other progression are shared.
local function cpProfileAttach(raw,edition,defaults,preferenceKeys)
 local row={key="edition_profile",label="PROFILE (RESTART)",type="choice",default="ohgrimm",choices={{"ORIGINAL","original"},{"OHGRIMM","ohgrimm"},{"VIOLA","viola"}}}
 local native=raw.options or {}
 if type(native.define)=="function" then pcall(function()native:define({row})end) end
 local ok,selected=pcall(function()return native:get(row.key)end)
 if not ok or (selected~="original" and selected~="viola" and selected~="ohgrimm") then selected="ohgrimm" end
 local function clone(t) local a={} for k,v in pairs(t or {})do a[k]=v end return a end
 local prefix=selected=="viola" and "viola_" or ""
 local actualDefaults={}
 local opts={}
 function opts:define(rows)
  local out={row}
  for _,r in ipairs(rows or {}) do
   local x=clone(r);x.key=prefix..r.key
   if selected=="viola" and defaults[r.key]~=nil then x.default=defaults[r.key] end
   if r.visible_if and r.visible_if.key then x.visible_if=clone(r.visible_if);x.visible_if.key=prefix..r.visible_if.key end
   actualDefaults[r.key]=x.default
   out[#out+1]=x
  end
  if type(native.define)=="function" then return native:define(out) end
 end
 function opts:get(k)
  if k==row.key then return selected end
  local v
  if type(native.get)=="function" then v=native:get(prefix..k) end
  if v==nil and selected=="viola" then return actualDefaults[k] end
  return v
 end
 if type(native.set)=="function" then function opts:set(k,v)if k==row.key then return native:set(k,v) end return native:set(prefix..k,v)end end
 local save=raw.save
 if selected=="viola" and save then
  local original=save
  save={
   get=function(_,k,d)return original:get(preferenceKeys[k] and "viola."..k or k,d)end,
   set=function(_,k,v)return original:set(preferenceKeys[k] and "viola."..k or k,v)end,
  }
 end
 local mod=setmetatable({options=opts,save=save,cpEditionProfile=selected},{__index=raw})
 if raw.exports then raw.exports.editionProfile=function()return selected end end
 if selected=="original" then
  -- Original suppresses the module entirely. Keep custom IDs available as inert
  -- placeholders so a preexisting campaign can retain them.
  opts:define({})
  if edition=="items" and raw.content and raw.content.items and raw.content.item_effects then
   local registry=raw.content.items
   local effect="CP_ORIGINAL_RESERVED"
   raw.content.item_effects:register(effect,{field=true,battle=false,needsTarget=false,use=function()return "failed",{"CP item: switch profile to use."}end})
   for _,r in ipairs({{"LINK_CORD","LINK CORD"},{"BOTTLE_CAP","BOTTLE CAP"},{"GOLD_BOTTLE_CAP","GOLD B.CAP"}}) do
    if not registry:get(r[1]) then registry:register(r[1],{id=r[1],name=r[2],price=0,effect=effect,needsTarget=false,tossable=false}) end
   end
  end
  -- Explicit, irreversible conversion via launcher, only when requested.
  if edition=="items" then
   opts:define({{key="original_convert",label="CONVERT CP ITEMS (PERMANENT)",type="choice",default="off",choices={{"KEEP","off"},{"CONVERT","on"}}}})
   local seen=setmetatable({},{__mode="k"})
   local conversion={LINK_CORD={"RARE_CANDY",2},BOTTLE_CAP={"PP_UP",1},GOLD_BOTTLE_CAP={"RARE_CANDY",5}}
   local function convert(g)
    local s=g and g.save;if not s or seen[s] or opts:get("original_convert")~="on" then return end
    seen[s]=true
    local ok,Bag=pcall(require,"src.inventory.Bag");if not ok or not Bag then return end
    -- One source unit per operation; never remove it before receiving compensation.
    -- If native storage is full, keep the source untouched and retry on later reload.
    for _,spec in ipairs({{s.inventory,Bag.add,Bag.remove},{s.pcItems,Bag.pcAdd,Bag.pcRemove}}) do
     local inventory,add,remove=spec[1],spec[2],spec[3]
     if type(inventory)=="table" and type(add)=="function" and type(remove)=="function" then
      for _,src in ipairs({"LINK_CORD","BOTTLE_CAP","GOLD_BOTTLE_CAP"}) do
       local r=conversion[src];local n=math.min(9999,math.floor(tonumber(inventory[src]) or 0))
       if g.data and g.data.items and g.data.items[r[1]] then
        for _=1,n do
         local before=tonumber(inventory[src]) or 0;local dst=tonumber(inventory[r[1]]) or 0
         local added,res=pcall(add,s,r[1],r[2],g.data)
         if not added or (tonumber(inventory[r[1]]) or 0)~=dst+r[2] then break end
         local removed=pcall(remove,s,src,1,g.data)
         if not removed or (tonumber(inventory[src]) or 0)~=before-1 then
          pcall(remove,s,r[1],r[2],g.data);break
         end
        end
       end
      end
     end
    end
   end
   if raw.events and raw.events.on then raw.events:on("game.ready",function(ev)convert(ev and ev.game)end) end
   if raw.hooks and raw.hooks.wrap then raw.hooks:wrap("input.step",function(next,g,dt)convert(g);return next(g,dt)end)end
  end
 end
 return mod,selected
end

local cpViola=false
-- Classic Plus: original gameplay-rule add-on for Gen1Recomp. No bundled game data.
-- CP challenge controller: original, opt-in, non-destructive per-campaign rules.
local function cpNuzlocke(mod)
  local api={}
  local key="cpNuzlockeV1"
  local defaults={first=true,fallen=true,nickname=true,dupes=true,level=false,shiny=false,items=false,legendary=false,wipe=false,lock=false}
  local settings={
    {"first","FIRST ENCOUNTER","Only the first eligible wild encounter on a native map ID can be caught. Fleeing or defeating it consumes the chance."},
    {"fallen","FAINT = MEMORIAL","Record each player faint permanently. Never delete a creature or change its HP. Known fallen members used again invalidate the run."},
    {"nickname","NICKNAMES","Record an unnamed capture; use the existing party nickname editor to personalize it."},
    {"dupes","DUPES CLAUSE","Owned species and their evolutionary family do not consume the first encounter; catching duplicates is blocked."},
    {"level","LEVEL CAP","Audit the configured maximum level when a member enters battle. Does not alter XP."},
    {"shiny","SHINY CLAUSE","Recognized shiny wild encounters are exempt from route and duplicate restrictions."},
    {"items","NO BATTLE ITEMS","Block non-ball item use in ordinary trainer and wild battles."},
    {"legendary","NO LEGENDARIES","Block identified legendary wild captures."},
    {"wipe","WIPE = GAME OVER","Mark the challenge failed when an ordinary battle ends in defeat; the native save is retained."},
    {"lock","LOCK RULES","Lock configuration after the first tracked battle. Lock lasts for this challenge; no save is erased."}
  }
  local legend={ARTICUNO=true,ZAPDOS=true,MOLTRES=true,MEWTWO=true,MEW=true}
  local function new() return {mode="off",rules={},cap=15,areas={},owned={},memorial={},violations={},started=false,failed=false} end
  local function copy(v)
    if type(v)~="table" then return v end
    local t={};for k,x in pairs(v) do t[k]=copy(x) end;return t
  end
  local function read()
    if not mod.save or not mod.save.get then return new() end
    local ok,s=pcall(function()return mod.save:get(key,nil)end)
    if not ok or type(s)~="table" then return new() end
    local d=new();for k in pairs(d) do if type(s[k])==type(d[k]) then d[k]=copy(s[k]) end end
    return d
  end
  local function write(s)
    if not mod.save or not mod.save.set then return false end
    local ok,result=pcall(function()return mod.save:set(key,s)end)
    return ok and result~=false
  end
  local function enabled(s,k) return s.mode~="off" and s.rules[k]==true end
  local function locked(s) return s.started and s.rules.lock==true end
  local function addViolation(s,reason)
    s.violations[#s.violations+1]=reason
    if #s.violations>200 then table.remove(s.violations,1) end
  end
  local function applyPreset(s,mode)
    s.mode=mode
    if mode=="classic" or mode=="hardcore" then
      s.rules=copy(defaults)
      if mode=="hardcore" then s.rules.level=true;s.rules.items=true;s.rules.wipe=true;s.rules.legendary=true end
    elseif mode=="custom" and next(s.rules)==nil then s.rules=copy(defaults) end
  end
  local rows={
    {key="mode",label="NUZLOCKE MODE",choices={{"OFF","off"},{"CLASSIC","classic"},{"HARDCORE","hardcore"},{"CUSTOM","custom"}},help="Choose a preset or CUSTOM. All individual rules can be changed before the challenge is locked."},
    {key="status",label="RUN STATUS",help="READY: waits for a real battle. ACTIVE: recording. FAILED: wipe or a known fallen member was reused. LOCKED: rules cannot change."},
    {key="area",label="CURRENT AREA",help="OPEN: first eligible encounter still available. USED: encounter consumed. CAUGHT: eligible capture recorded."},
    {key="memorial",label="MEMORIAL",help="Number of recorded player faints. Native creatures and save data are never deleted."},
    {key="violations",label="VIOLATIONS",help="Number of recorded rule violations. Does not rewind or modify native progress."}
  }
  for _,r in ipairs(settings) do rows[#rows+1]={key=r[1],label=r[2],choices={{"OFF","off"},{"ON","on"}},help=r[3]} end
  local caps={};for n=5,100 do caps[#caps+1]={tostring(n),tostring(n)} end
  rows[#rows+1]={key="cap",label="CAP LEVEL",choices=caps,help="Manually choose the cap for your current campaign stage (5-100)."}
  local game, battles, fallenSession=nil,setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
  local function area(g,b)
    local origin=b and b.checkpointOrigin
    local map=origin and origin.map or (g and g.overworld and g.overworld.map and g.overworld.map.id)
    return type(map)=="string" and map or nil
  end
  local function status(s,g)
    local a=area(g);local entry=a and s.areas[a]
    return {mode=s.mode,started=s.started,locked=locked(s),failed=s.failed,fallen=#s.memorial,
      violations=#s.violations,area=a,areaStatus=entry and (entry.caught and "CAUGHT" or "USED") or (a and "OPEN" or "UNKNOWN")}
  end
  function api.rows()return rows end
  function api.get(k)
    local s=read()
    if k=="mode" then return s.mode end
    if k=="status" then return s.failed and "FAILED" or (s.mode=="off" and "OFF" or (locked(s) and "LOCKED" or (s.started and "ACTIVE" or "READY"))) end
    if k=="area" then return status(s,game).areaStatus end
    if k=="memorial" then return tostring(#s.memorial) end
    if k=="violations" then return tostring(#s.violations) end
    if k=="cap" then return tostring(s.cap) end
    return s.rules[k] and "on" or "off"
  end
  function api.set(k,v)
    local s=read();if locked(s) then return false end
    local valid=false;for _,r in ipairs(rows) do if r.key==k then for _,c in ipairs(r.choices or {}) do if c[2]==v then valid=true end end end end
    if not valid then return false end
    if k=="mode" then applyPreset(s,v)
    elseif k=="cap" then s.cap=tonumber(v);if s.mode~="off" then s.mode="custom" end
    else s.rules[k]=v=="on";if s.mode~="off" then s.mode="custom" end end
    return write(s)
  end
  function api.status(g)return status(read(),g or game) end
  function api.ledger()return read() end
  function api.resetRuntime() game=nil;battles=setmetatable({},{__mode="k"});fallenSession=setmetatable({},{__mode="k"}) end
  function api.attach(g)game=g end
  local function ordinary(b) return type(b)=="table" and (b.kind=="trainer" or b.kind=="wild") and not b.demo and not b.safari end
  local function mons(g)
    local out={};local s=g and g.save
    local function add(t)for _,m in ipairs(t or {}) do if type(m)=="table" and m.species then out[m]=true end end end
    if s then add(s.party);add(s.box);for _,b in pairs(s.boxes or {}) do if type(b)=="table" then add(b) end end end
    return out
  end
  local function markOwned(s,g)
    for m in pairs(mons(g)) do if type(m.species)=="string" then s.owned[m.species]=true end end
  end
  local function related(g,a,z)
    if a==z then return true end
    local defs=g and g.data and g.data.pokemon
    if type(defs)~="table" then return false end
    local seen={[a]=true};local changed=true
    while changed do changed=false
      for id,def in pairs(defs) do if type(def)=="table" then for _,ev in ipairs(def.evolutions or {}) do
        local to=ev.species
        if type(to)=="string" and (seen[id] or seen[to]) then
          if not seen[id] or not seen[to] then changed=true;seen[id]=true;seen[to]=true end
        end
      end end end
    end
    return seen[z]==true
  end
  local function duplicate(s,g,m)
    if not m or type(m.species)~="string" then return false end
    for id in pairs(s.owned) do if related(g,id,m.species) then return true end end
    return false
  end
  local function shiny(m)
    if not m then return false end
    if m.shiny==true or m.isShiny==true then return true end
    local d=m.dvs
    return type(d)=="table" and d.defense==10 and d.speed==10 and d.special==10
      and ({[2]=true,[3]=true,[6]=true,[7]=true,[10]=true,[11]=true,[14]=true,[15]=true})[d.attack]==true
  end
  local function legendary(g,m)
    local id=m and m.species;local def=id and g and g.data and g.data.pokemon and g.data.pokemon[id]
    return (id and legend[id]==true) or (def and def.legendary==true) or false
  end
  local function stable(m)
    -- A native unique identity is required for durable enforcement. Do not
    -- mistake same species/DVs or a party index for an individual identity.
    local id=m and (m.uid or m.uuid or m.uniqueId)
    if type(id)=="string" or type(id)=="number" then return tostring(id) end
  end
  local function isFallen(s,m)
    if not m then return false end
    if fallenSession[m] then return true end
    local id=stable(m)
    if id then for _,r in ipairs(s.memorial) do if r.uid==id then return true end end end
    return false
  end
  local function auditMember(s,b)
    local m=b and b.player and b.player.mon;if not m then return end
    if enabled(s,"fallen") and isFallen(s,m) and (m.hp or 0)>0 then
      s.failed=true;addViolation(s,"MEMORIAL MEMBER USED: "..tostring(m.species))
    end
    if enabled(s,"nickname") and (type(m.nickname)~="string" or m.nickname=="" or m.nickname==m.species) then addViolation(s,"NICKNAME REQUIRED: "..tostring(m.species)) end
    if enabled(s,"level") and type(m.level)=="number" and m.level>s.cap then addViolation(s,"LEVEL CAP: "..tostring(m.species).." "..m.level.."/"..s.cap) end
  end
  function api.begin(b)
    if not ordinary(b) or battles[b] then return end
    local s=read();if s.mode=="off" then return end
    local g=b.game or game;game=g;s.started=true;markOwned(s,g);auditMember(s,b)
    local info={area=area(g,b),allowed=true};battles[b]=info
    local m=b.kind=="wild" and b.enemy and b.enemy.mon
    if m and info.area then
      local exception=enabled(s,"shiny") and shiny(m)
      if enabled(s,"legendary") and legendary(g,m) then info.allowed=false;info.reason="LEGENDARY BLOCKED"
      elseif exception then info.exempt=true
      elseif enabled(s,"dupes") and duplicate(s,g,m) then info.allowed=false;info.reason="DUPLICATE BLOCKED"
      elseif enabled(s,"first") and s.areas[info.area] then info.allowed=false;info.reason="AREA ALREADY USED"
      else
        if enabled(s,"first") then s.areas[info.area]={species=m.species,caught=false} end
      end
      info.species=m.species
    end
    if not write(s) then battles[b]=nil end -- fail open when persistence is unavailable
  end
  function api.item(b,id,target)
    local s=read();if s.mode=="off" then return true end
    if id=="REVIVE" or id=="MAX_REVIVE" then
      if enabled(s,"fallen") and type(target)=="table" and isFallen(s,target.mon or target) then return false,"MEMORIAL: REVIVE BLOCKED" end
    end
    if not ordinary(b) then return true end
    local ball=id=="POKE_BALL" or id=="GREAT_BALL" or id=="ULTRA_BALL" or id=="MASTER_BALL" or id=="SAFARI_BALL"
    if ball and b.kind=="wild" then local info=battles[b];if info and not info.allowed then return false,info.reason end
    elseif enabled(s,"items") then return false,"NUZLOCKE: ITEMS BLOCKED" end
    return true
  end
  function api.caught(ev)
    local b=ev and ev.battle;local m=ev and ev.mon
    if not m or not ordinary(b) then return end
    local s=read();if s.mode=="off" then return end
    local info=battles[b]
    if info then
      if not info.allowed then addViolation(s,info.reason..": CAPTURE") end
      if info.allowed and not info.exempt and info.area and s.areas[info.area] then s.areas[info.area].caught=true end
    end
    if type(m.species)=="string" then s.owned[m.species]=true end
    write(s)
  end
  function api.fainted(ev)
    local b=ev and ev.battle;local battler=ev and ev.battler;local m=battler and battler.mon
    if not ordinary(b) or battler~=b.player or not m then return end
    local s=read();if not enabled(s,"fallen") or isFallen(s,m) then return end
    s.memorial[#s.memorial+1]={species=m.species or "UNKNOWN",nickname=m.nickname or "",level=m.level or 0,uid=stable(m),area=area(b.game or game,b)}
    if write(s) then fallenSession[m]=true end
  end
  function api.switched(b)
    if not ordinary(b) or not battles[b] then return end
    local s=read();if s.mode~="off" then auditMember(s,b);write(s) end
  end
  function api.finish(ev)
    local b=ev and ev.battle;if not ordinary(b) then return end
    local s=read()
    if enabled(s,"wipe") and (ev.result=="loss" or ev.result=="lose" or ev.result=="defeat") then s.failed=true;addViolation(s,"TEAM WIPE");write(s) end
    battles[b]=nil
  end
  return api
end

return function(mod)
  local raw=mod;local selected
  mod,selected=cpProfileAttach(raw,"battle",{preset="custom",custom_badges="half",custom_items="heal",custom_style="set",custom_stats="progressive",custom_ai="progressive",custom_rematch="on",custom_fair_pp="finite",diagnostics="off"},{dexnavBattleSettingsV1=true})
  if selected=="original" then return end
  cpViola=selected=="viola"
  local V = "0.1.0-alpha.13-fix.7-preview.1-fix.11-compat"
  local activeGame, pending, lastHallEntry, championPending, hallBefore
  local active = setmetatable({}, {__mode="k"})
  local firstVictoryRecorded=setmetatable({}, {__mode="k"})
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
      choices={{"CLASSIC","classic"},{"BALANCED","balanced"},{"NO BADGE BOOST","no_badge_boost"},{"COMPETITIVE","competitive"},{"CUSTOM","custom"}}},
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
    {key="catch_heal",label="FULL HEAL ON CAPTURE",type="choice",default="on",choices={{"ON","on"},{"OFF","off"}}},
    {key="catch_exp",label="XP ON CAPTURE",type="choice",default="on",choices={{"ON","on"},{"OFF","off"}}},
    {key="caught_marker",label="CAUGHT MARKER",type="choice",default="on",choices={{"ON","on"},{"OFF","off"}}},
    {key="xp_bar",label="BATTLE XP BAR",type="choice",default="on",choices={{"ON","on"},{"OFF","off"}}},
    {key="diagnostics",label="DIAGNOSTICS",type="choice",default="on",choices={{"ON","on"},{"OFF","off"}}},
    {key="nuz_new_game",label="NUZLOCKE (NEW GAME)",type="choice",default="off",choices={{"OFF","off"},{"CLASSIC","classic"},{"HARDCORE","hardcore"},{"CUSTOM","custom"}}}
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
  local nuz=cpNuzlocke(mod)
  local bridge={profile=selected,nuzlocke=nuz,rows=function() return rows end,get=function(k)
    for _,r in ipairs(rows) do if r.key==k then return option(k,r.default) end end
  end,set=setOption}
  local function registerBridge(g)
    if not g then return end
    activeGame=g;nuz.attach(g);g.cpEditionBridgeV1=g.cpEditionBridgeV1 or {};g.cpEditionBridgeV1.battle=bridge
  end
  local presets={
    classic={badges="full",items="all",style="native",stats="native",ai="native",rematch=true,pp="native"},
    balanced={badges="half",items="heal",style="native",stats="progressive",ai="progressive",rematch=true,pp="native"},
    no_badge_boost={badges="off",items="heal",style="native",stats="progressive",ai="progressive",rematch=true,pp="native"},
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
  -- Balance adapters use native move IDs and animation/engine paths.
  -- New numerical values and effect adapters are limited to existing moves.
  local balancedData=setmetatable({}, {__mode="k"})
  -- Mechanical facts only: modern move parameters, type matchup values and
  -- compatible move IDs, projected onto existing Generation I records.
  local Modern={
    moves={
      ["absorb"]={20,25,100,"GRASS",0},
      ["acid"]={40,30,100,"POISON",0},
      ["acidarmor"]={false,20,false,"POISON",0},
      ["agility"]={false,30,false,"PSYCHIC_TYPE",0},
      ["amnesia"]={false,20,false,"PSYCHIC_TYPE",0},
      ["aurorabeam"]={65,20,100,"ICE",0},
      ["barrage"]={15,20,85,"NORMAL",0},
      ["barrier"]={false,20,false,"PSYCHIC_TYPE",0},
      ["bide"]={false,10,false,"NORMAL",1},
      ["bind"]={15,20,85,"NORMAL",0},
      ["bite"]={60,25,100,false,0},
      ["blizzard"]={110,5,70,"ICE",0},
      ["bodyslam"]={85,15,100,"NORMAL",0},
      ["boneclub"]={65,20,85,"GROUND",0},
      ["bonemerang"]={50,10,90,"GROUND",0},
      ["bubble"]={40,30,100,"WATER",0},
      ["bubblebeam"]={65,20,100,"WATER",0},
      ["clamp"]={35,15,85,"WATER",0},
      ["cometpunch"]={18,15,85,"NORMAL",0},
      ["confuseray"]={false,10,100,"GHOST",0},
      ["confusion"]={50,25,100,"PSYCHIC_TYPE",0},
      ["constrict"]={10,35,100,"NORMAL",0},
      ["conversion"]={false,30,false,"NORMAL",0},
      ["counter"]={false,20,100,"FIGHTING",-5},
      ["crabhammer"]={100,10,90,"WATER",0},
      ["cut"]={50,30,95,"NORMAL",0},
      ["defensecurl"]={false,40,false,"NORMAL",0},
      ["dig"]={80,10,100,"GROUND",0},
      ["disable"]={false,20,100,"NORMAL",0},
      ["dizzypunch"]={70,10,100,"NORMAL",0},
      ["doubleedge"]={120,15,100,"NORMAL",0},
      ["doublekick"]={30,30,100,"FIGHTING",0},
      ["doubleslap"]={15,10,85,"NORMAL",0},
      ["doubleteam"]={false,15,false,"NORMAL",0},
      ["dragonrage"]={false,10,100,"DRAGON",0},
      ["dreameater"]={100,15,100,"PSYCHIC_TYPE",0},
      ["drillpeck"]={80,20,100,"FLYING",0},
      ["earthquake"]={100,10,100,"GROUND",0},
      ["eggbomb"]={100,10,75,"NORMAL",0},
      ["ember"]={40,25,100,"FIRE",0},
      ["explosion"]={250,5,100,"NORMAL",0},
      ["fireblast"]={110,5,85,"FIRE",0},
      ["firepunch"]={75,15,100,"FIRE",0},
      ["firespin"]={35,15,85,"FIRE",0},
      ["fissure"]={false,5,30,"GROUND",0},
      ["flamethrower"]={90,15,100,"FIRE",0},
      ["flash"]={false,20,100,"NORMAL",0},
      ["fly"]={90,15,95,"FLYING",0},
      ["focusenergy"]={false,30,false,"NORMAL",0},
      ["furyattack"]={15,20,85,"NORMAL",0},
      ["furyswipes"]={18,15,80,"NORMAL",0},
      ["glare"]={false,30,100,"NORMAL",0},
      ["growl"]={false,40,100,"NORMAL",0},
      ["growth"]={false,20,false,"NORMAL",0},
      ["guillotine"]={false,5,30,"NORMAL",0},
      ["gust"]={40,35,100,"FLYING",0},
      ["harden"]={false,30,false,"NORMAL",0},
      ["haze"]={false,30,false,"ICE",0},
      ["headbutt"]={70,15,100,"NORMAL",0},
      ["highjumpkick"]={130,10,90,"FIGHTING",0},
      ["hornattack"]={65,25,100,"NORMAL",0},
      ["horndrill"]={false,5,30,"NORMAL",0},
      ["hydropump"]={110,5,80,"WATER",0},
      ["hyperbeam"]={150,5,90,"NORMAL",0},
      ["hyperfang"]={80,15,90,"NORMAL",0},
      ["hypnosis"]={false,20,60,"PSYCHIC_TYPE",0},
      ["icebeam"]={90,10,100,"ICE",0},
      ["icepunch"]={75,15,100,"ICE",0},
      ["jumpkick"]={100,10,95,"FIGHTING",0},
      ["karatechop"]={50,25,100,"FIGHTING",0},
      ["kinesis"]={false,15,80,"PSYCHIC_TYPE",0},
      ["leechlife"]={80,10,100,"BUG",0},
      ["leechseed"]={false,10,90,"GRASS",0},
      ["leer"]={false,30,100,"NORMAL",0},
      ["lick"]={30,30,100,"GHOST",0},
      ["lightscreen"]={false,30,false,"PSYCHIC_TYPE",0},
      ["lovelykiss"]={false,10,75,"NORMAL",0},
      ["lowkick"]={false,20,100,"FIGHTING",0},
      ["meditate"]={false,40,false,"PSYCHIC_TYPE",0},
      ["megadrain"]={40,15,100,"GRASS",0},
      ["megakick"]={120,5,75,"NORMAL",0},
      ["megapunch"]={80,20,85,"NORMAL",0},
      ["metronome"]={false,10,false,"NORMAL",0},
      ["mimic"]={false,10,false,"NORMAL",0},
      ["minimize"]={false,10,false,"NORMAL",0},
      ["mirrormove"]={false,20,false,"FLYING",0},
      ["mist"]={false,30,false,"ICE",0},
      ["nightshade"]={false,15,100,"GHOST",0},
      ["payday"]={40,20,100,"NORMAL",0},
      ["peck"]={35,35,100,"FLYING",0},
      ["petaldance"]={120,10,100,"GRASS",0},
      ["pinmissile"]={25,20,95,"BUG",0},
      ["poisongas"]={false,40,90,"POISON",0},
      ["poisonpowder"]={false,35,75,"POISON",0},
      ["poisonsting"]={15,35,100,"POISON",0},
      ["pound"]={40,35,100,"NORMAL",0},
      ["psybeam"]={65,20,100,"PSYCHIC_TYPE",0},
      ["psychic"]={90,10,100,"PSYCHIC_TYPE",0},
      ["psywave"]={false,15,100,"PSYCHIC_TYPE",0},
      ["quickattack"]={40,30,100,"NORMAL",1},
      ["rage"]={20,20,100,"NORMAL",0},
      ["razorleaf"]={55,25,95,"GRASS",0},
      ["razorwind"]={80,10,100,"NORMAL",0},
      ["recover"]={false,5,false,"NORMAL",0},
      ["reflect"]={false,20,false,"PSYCHIC_TYPE",0},
      ["rest"]={false,5,false,"PSYCHIC_TYPE",0},
      ["roar"]={false,20,false,"NORMAL",-6},
      ["rockslide"]={75,10,90,"ROCK",0},
      ["rockthrow"]={50,15,90,"ROCK",0},
      ["rollingkick"]={60,15,85,"FIGHTING",0},
      ["sandattack"]={false,15,100,"GROUND",0},
      ["scratch"]={40,35,100,"NORMAL",0},
      ["screech"]={false,40,85,"NORMAL",0},
      ["seismictoss"]={false,20,100,"FIGHTING",0},
      ["selfdestruct"]={200,5,100,"NORMAL",0},
      ["sharpen"]={false,30,false,"NORMAL",0},
      ["sing"]={false,15,55,"NORMAL",0},
      ["skullbash"]={130,10,100,"NORMAL",0},
      ["skyattack"]={140,5,90,"FLYING",0},
      ["slam"]={80,20,75,"NORMAL",0},
      ["slash"]={70,20,100,"NORMAL",0},
      ["sleeppowder"]={false,15,75,"GRASS",0},
      ["sludge"]={65,20,100,"POISON",0},
      ["smog"]={30,20,70,"POISON",0},
      ["smokescreen"]={false,20,100,"NORMAL",0},
      ["softboiled"]={false,5,false,"NORMAL",0},
      ["solarbeam"]={120,10,100,"GRASS",0},
      ["sonicboom"]={false,20,90,"NORMAL",0},
      ["spikecannon"]={20,15,100,"NORMAL",0},
      ["splash"]={false,40,false,"NORMAL",0},
      ["spore"]={false,15,100,"GRASS",0},
      ["stomp"]={65,20,100,"NORMAL",0},
      ["strength"]={80,15,100,"NORMAL",0},
      ["stringshot"]={false,40,95,"BUG",0},
      ["struggle"]={50,1,false,"NORMAL",0},
      ["stunspore"]={false,30,75,"GRASS",0},
      ["submission"]={80,20,80,"FIGHTING",0},
      ["substitute"]={false,10,false,"NORMAL",0},
      ["superfang"]={false,10,90,"NORMAL",0},
      ["supersonic"]={false,20,55,"NORMAL",0},
      ["surf"]={90,15,100,"WATER",0},
      ["swift"]={60,20,false,"NORMAL",0},
      ["swordsdance"]={false,20,false,"NORMAL",0},
      ["tackle"]={40,35,100,"NORMAL",0},
      ["tailwhip"]={false,30,100,"NORMAL",0},
      ["takedown"]={90,20,85,"NORMAL",0},
      ["teleport"]={false,20,false,"PSYCHIC_TYPE",-6},
      ["thrash"]={120,10,100,"NORMAL",0},
      ["thunder"]={110,10,70,"ELECTRIC",0},
      ["thunderbolt"]={90,15,100,"ELECTRIC",0},
      ["thunderpunch"]={75,15,100,"ELECTRIC",0},
      ["thundershock"]={40,30,100,"ELECTRIC",0},
      ["thunderwave"]={false,20,90,"ELECTRIC",0},
      ["toxic"]={false,10,90,"POISON",0},
      ["transform"]={false,10,false,"NORMAL",0},
      ["triattack"]={80,10,100,"NORMAL",0},
      ["twineedle"]={25,20,100,"BUG",0},
      ["vicegrip"]={55,30,100,"NORMAL",0},
      ["vinewhip"]={45,25,100,"GRASS",0},
      ["waterfall"]={80,15,100,"WATER",0},
      ["watergun"]={40,25,100,"WATER",0},
      ["whirlwind"]={false,20,false,"NORMAL",-6},
      ["wingattack"]={60,35,100,"FLYING",0},
      ["withdraw"]={false,40,false,"WATER",0},
      ["wrap"]={15,20,90,"NORMAL",0},
    },
    types={"NORMAL","FIGHTING","FLYING","POISON","GROUND","ROCK","BUG","GHOST","FIRE","WATER","GRASS","ELECTRIC","PSYCHIC_TYPE","ICE","DRAGON"},
    pairs={
      {"NORMAL","ROCK",5},
      {"NORMAL","GHOST",0},
      {"FIGHTING","NORMAL",20},
      {"FIGHTING","FLYING",5},
      {"FIGHTING","POISON",5},
      {"FIGHTING","ROCK",20},
      {"FIGHTING","BUG",5},
      {"FIGHTING","GHOST",0},
      {"FIGHTING","PSYCHIC_TYPE",5},
      {"FIGHTING","ICE",20},
      {"FLYING","FIGHTING",20},
      {"FLYING","ROCK",5},
      {"FLYING","BUG",20},
      {"FLYING","GRASS",20},
      {"FLYING","ELECTRIC",5},
      {"POISON","POISON",5},
      {"POISON","GROUND",5},
      {"POISON","ROCK",5},
      {"POISON","GHOST",5},
      {"POISON","GRASS",20},
      {"GROUND","FLYING",0},
      {"GROUND","POISON",20},
      {"GROUND","ROCK",20},
      {"GROUND","BUG",5},
      {"GROUND","FIRE",20},
      {"GROUND","GRASS",5},
      {"GROUND","ELECTRIC",20},
      {"ROCK","FIGHTING",5},
      {"ROCK","FLYING",20},
      {"ROCK","GROUND",5},
      {"ROCK","BUG",20},
      {"ROCK","FIRE",20},
      {"ROCK","ICE",20},
      {"BUG","FIGHTING",5},
      {"BUG","FLYING",5},
      {"BUG","POISON",5},
      {"BUG","GHOST",5},
      {"BUG","FIRE",5},
      {"BUG","GRASS",20},
      {"BUG","PSYCHIC_TYPE",20},
      {"GHOST","NORMAL",0},
      {"GHOST","GHOST",20},
      {"GHOST","PSYCHIC_TYPE",20},
      {"FIRE","ROCK",5},
      {"FIRE","BUG",20},
      {"FIRE","FIRE",5},
      {"FIRE","WATER",5},
      {"FIRE","GRASS",20},
      {"FIRE","ICE",20},
      {"FIRE","DRAGON",5},
      {"WATER","GROUND",20},
      {"WATER","ROCK",20},
      {"WATER","FIRE",20},
      {"WATER","WATER",5},
      {"WATER","GRASS",5},
      {"WATER","DRAGON",5},
      {"GRASS","FLYING",5},
      {"GRASS","POISON",5},
      {"GRASS","GROUND",20},
      {"GRASS","ROCK",20},
      {"GRASS","BUG",5},
      {"GRASS","FIRE",5},
      {"GRASS","WATER",20},
      {"GRASS","GRASS",5},
      {"GRASS","DRAGON",5},
      {"ELECTRIC","FLYING",20},
      {"ELECTRIC","GROUND",0},
      {"ELECTRIC","WATER",20},
      {"ELECTRIC","GRASS",5},
      {"ELECTRIC","ELECTRIC",5},
      {"ELECTRIC","DRAGON",5},
      {"PSYCHIC_TYPE","FIGHTING",20},
      {"PSYCHIC_TYPE","POISON",20},
      {"PSYCHIC_TYPE","PSYCHIC_TYPE",5},
      {"ICE","FLYING",20},
      {"ICE","GROUND",20},
      {"ICE","FIRE",5},
      {"ICE","WATER",5},
      {"ICE","GRASS",20},
      {"ICE","ICE",5},
      {"ICE","DRAGON",20},
      {"DRAGON","DRAGON",20},
    },
    egg={
      ["abra"]={"barrier","confusion","firepunch","icepunch","lightscreen","thunderpunch"},
      ["aerodactyl"]={"whirlwind"},
      ["alakazam"]={"barrier","confusion","firepunch","icepunch","lightscreen","thunderpunch"},
      ["arbok"]={"disable","slam"},
      ["arcanine"]={"bodyslam","doubleedge","doublekick","firespin","thrash"},
      ["bellsprout"]={"leechlife","reflect","swordsdance"},
      ["blastoise"]={"confusion","haze","mist"},
      ["bulbasaur"]={"amnesia","lightscreen","petaldance","razorwind","skullbash","sludge","toxic"},
      ["chansey"]={"counter","metronome","seismictoss","substitute"},
      ["charizard"]={"bite","counter","rockslide","swordsdance","wingattack"},
      ["charmander"]={"bite","counter","rockslide","swordsdance","wingattack"},
      ["charmeleon"]={"bite","counter","rockslide","swordsdance","wingattack"},
      ["cloyster"]={"barrier","bubblebeam","screech","takedown","twineedle"},
      ["cubone"]={"doublekick","leer","rockslide","screech","skullbash","swordsdance"},
      ["dewgong"]={"disable","horndrill","lick","peck","slam"},
      ["diglett"]={"headbutt","rockslide","screech"},
      ["dodrio"]={"haze","mirrormove","quickattack","skyattack","supersonic","whirlwind"},
      ["doduo"]={"haze","mirrormove","quickattack","skyattack","supersonic","whirlwind"},
      ["dragonair"]={"haze","lightscreen","mist","supersonic"},
      ["dragonite"]={"haze","lightscreen","mist","supersonic"},
      ["dratini"]={"haze","lightscreen","mist","supersonic"},
      ["drowzee"]={"barrier","firepunch","icepunch","lightscreen","thunderpunch"},
      ["dugtrio"]={"headbutt","rockslide","screech"},
      ["eevee"]={"doublekick"},
      ["ekans"]={"disable","slam"},
      ["exeggcute"]={"megadrain","poisonpowder","reflect","sleeppowder","stunspore"},
      ["exeggutor"]={"megadrain","poisonpowder","reflect","sleeppowder","stunspore"},
      ["farfetchd"]={"gust","mirrormove","quickattack","skyattack"},
      ["fearow"]={"quickattack","razorwind","skyattack","triattack","whirlwind"},
      ["flareon"]={"doublekick"},
      ["gastly"]={"disable","explosion","firepunch","haze","icepunch","psywave","smog","thunderpunch","toxic"},
      ["gengar"]={"disable","explosion","firepunch","haze","icepunch","psywave","smog","thunderpunch","toxic"},
      ["geodude"]={"megapunch","rockslide"},
      ["gloom"]={"leechseed","razorleaf","swordsdance"},
      ["golbat"]={"gust","hypnosis","quickattack","whirlwind","wingattack"},
      ["goldeen"]={"bodyslam","haze","hydropump","psybeam","skullbash"},
      ["golduck"]={"confuseray","hypnosis","icebeam","lightscreen","psybeam","psychic"},
      ["golem"]={"megapunch","rockslide"},
      ["graveler"]={"megapunch","rockslide"},
      ["grimer"]={"explosion","haze","lick"},
      ["growlithe"]={"bodyslam","doubleedge","doublekick","firespin","thrash"},
      ["haunter"]={"disable","explosion","firepunch","haze","icepunch","psywave","smog","thunderpunch","toxic"},
      ["horsea"]={"aurorabeam","disable","dragonrage","razorwind","splash"},
      ["hypno"]={"barrier","firepunch","icepunch","lightscreen","thunderpunch"},
      ["ivysaur"]={"amnesia","lightscreen","petaldance","razorwind","skullbash","sludge","toxic"},
      ["jolteon"]={"doublekick"},
      ["kabuto"]={"aurorabeam","bubblebeam","confuseray","dig","megadrain","screech","takedown"},
      ["kabutops"]={"aurorabeam","bubblebeam","confuseray","dig","megadrain","screech","takedown"},
      ["kadabra"]={"barrier","confusion","firepunch","icepunch","lightscreen","thunderpunch"},
      ["kangaskhan"]={"counter","disable","doubleedge","focusenergy","stomp","substitute"},
      ["kingler"]={"agility","amnesia","bide","dig","haze","slam","slash","swordsdance"},
      ["koffing"]={"psybeam","psywave","screech"},
      ["krabby"]={"agility","amnesia","bide","dig","haze","slam","slash","swordsdance"},
      ["lapras"]={"aurorabeam","fissure","horndrill","substitute"},
      ["lickitung"]={"amnesia","bodyslam","substitute","thrash"},
      ["machamp"]={"counter","firepunch","icepunch","lightscreen","meditate","rockslide","rollingkick","submission","thunderpunch"},
      ["machoke"]={"counter","firepunch","icepunch","lightscreen","meditate","rockslide","rollingkick","submission","thunderpunch"},
      ["machop"]={"counter","firepunch","icepunch","lightscreen","meditate","rockslide","rollingkick","submission","thunderpunch"},
      ["magnemite"]={"explosion"},
      ["magneton"]={"explosion"},
      ["mankey"]={"counter","meditate","rockslide"},
      ["marowak"]={"doublekick","leer","rockslide","screech","skullbash","swordsdance"},
      ["meowth"]={"amnesia","hypnosis","tailwhip"},
      ["mrmime"]={"confuseray","hypnosis","mimic"},
      ["muk"]={"explosion","haze","lick"},
      ["nidoking"]={"amnesia","confusion","counter","disable","horndrill","supersonic","takedown","thrash"},
      ["nidoqueen"]={"counter","disable","focusenergy","skullbash","supersonic","takedown"},
      ["nidoranf"]={"counter","disable","focusenergy","skullbash","supersonic","takedown"},
      ["nidoranm"]={"amnesia","confusion","counter","disable","horndrill","supersonic","takedown","thrash"},
      ["nidorina"]={"counter","disable","focusenergy","skullbash","supersonic","takedown"},
      ["nidorino"]={"amnesia","confusion","counter","disable","horndrill","supersonic","takedown","thrash"},
      ["ninetales"]={"disable","hypnosis","roar"},
      ["oddish"]={"leechseed","razorleaf","swordsdance"},
      ["omanyte"]={"aurorabeam","bide","bite","bubblebeam","haze","rockslide","slam","supersonic"},
      ["omastar"]={"aurorabeam","bide","bite","bubblebeam","haze","rockslide","slam","supersonic"},
      ["onix"]={"defensecurl","explosion","rockslide"},
      ["paras"]={"agility","counter","leechseed","lightscreen","psybeam","screech"},
      ["parasect"]={"agility","counter","leechseed","lightscreen","psybeam","screech"},
      ["persian"]={"amnesia","hypnosis","tailwhip"},
      ["pinsir"]={"furyattack","quickattack","thrash"},
      ["poliwag"]={"bubblebeam","haze","mist","splash"},
      ["poliwhirl"]={"bubblebeam","haze","mist","splash"},
      ["poliwrath"]={"bubblebeam","haze","mist","splash"},
      ["ponyta"]={"doubleedge","doublekick","horndrill","hypnosis","lowkick","quickattack","thrash"},
      ["primeape"]={"counter","meditate","rockslide"},
      ["psyduck"]={"confuseray","hypnosis","icebeam","lightscreen","psybeam","psychic"},
      ["rapidash"]={"doubleedge","doublekick","horndrill","hypnosis","lowkick","quickattack","thrash"},
      ["raticate"]={"bite","counter","furyswipes","screech"},
      ["rattata"]={"bite","counter","furyswipes","screech"},
      ["rhydon"]={"counter","rockslide","skullbash","swordsdance","thrash"},
      ["rhyhorn"]={"counter","rockslide","skullbash","swordsdance","thrash"},
      ["sandshrew"]={"counter","rockslide","swordsdance"},
      ["sandslash"]={"counter","rockslide","swordsdance"},
      ["scyther"]={"counter","lightscreen","razorwind"},
      ["seadra"]={"aurorabeam","disable","dragonrage","razorwind","splash"},
      ["seaking"]={"bodyslam","haze","hydropump","psybeam","skullbash"},
      ["seel"]={"disable","horndrill","lick","peck","slam"},
      ["shellder"]={"barrier","bubblebeam","screech","takedown","twineedle"},
      ["slowbro"]={"stomp"},
      ["slowpoke"]={"stomp"},
      ["snorlax"]={"counter","doubleedge","fissure","lick","substitute","whirlwind"},
      ["spearow"]={"quickattack","razorwind","skyattack","triattack","whirlwind"},
      ["squirtle"]={"confusion","haze","mist"},
      ["tangela"]={"amnesia","confusion","leechseed","megadrain","reflect"},
      ["tentacool"]={"aurorabeam","bubble","confuseray","haze"},
      ["tentacruel"]={"aurorabeam","bubble","confuseray","haze"},
      ["vaporeon"]={"doublekick"},
      ["venomoth"]={"agility","screech"},
      ["venonat"]={"agility","screech"},
      ["venusaur"]={"amnesia","lightscreen","petaldance","razorwind","skullbash","sludge","toxic"},
      ["victreebel"]={"leechlife","reflect","swordsdance"},
      ["vileplume"]={"leechseed","razorleaf","swordsdance"},
      ["vulpix"]={"disable","hypnosis","roar"},
      ["wartortle"]={"confusion","haze","mist"},
      ["weepinbell"]={"leechlife","reflect","swordsdance"},
      ["weezing"]={"psybeam","psywave","screech"},
      ["zubat"]={"gust","hypnosis","quickattack","whirlwind","wingattack"},
    },
    dojo={
      ["abra"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["alakazam"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["arcanine"]={"doublekick"},
      ["blastoise"]={"counter","icepunch","seismictoss","submission"},
      ["chansey"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["charizard"]={"counter","firepunch","seismictoss","submission","thunderpunch"},
      ["charmander"]={"counter","firepunch","seismictoss","submission","thunderpunch"},
      ["charmeleon"]={"counter","firepunch","seismictoss","submission","thunderpunch"},
      ["clefable"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["clefairy"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["cubone"]={"counter","doublekick","firepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["dodrio"]={"jumpkick","lowkick"},
      ["doduo"]={"jumpkick","lowkick"},
      ["dragonite"]={"firepunch","icepunch","lowkick","thunderpunch"},
      ["drowzee"]={"counter","firepunch","icepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["eevee"]={"doublekick"},
      ["electabuzz"]={"counter","firepunch","icepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["exeggutor"]={"lowkick"},
      ["flareon"]={"doublekick"},
      ["gastly"]={"firepunch","icepunch","thunderpunch"},
      ["gengar"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["geodude"]={"counter","firepunch","seismictoss","submission","thunderpunch"},
      ["golduck"]={"counter","icepunch","lowkick","seismictoss","submission"},
      ["golem"]={"counter","firepunch","seismictoss","submission","thunderpunch"},
      ["graveler"]={"counter","firepunch","seismictoss","submission","thunderpunch"},
      ["grimer"]={"firepunch","icepunch","thunderpunch"},
      ["growlithe"]={"doublekick"},
      ["haunter"]={"firepunch","icepunch","thunderpunch"},
      ["hitmonchan"]={"counter","firepunch","icepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["hitmonlee"]={"counter","doublekick","highjumpkick","jumpkick","lowkick","rollingkick","seismictoss","submission"},
      ["hypno"]={"counter","firepunch","icepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["jigglypuff"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["jolteon"]={"doublekick"},
      ["jynx"]={"counter","icepunch","seismictoss","submission"},
      ["kabutops"]={"lowkick","seismictoss","submission"},
      ["kadabra"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["kangaskhan"]={"counter","firepunch","icepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["lickitung"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["machamp"]={"counter","firepunch","icepunch","karatechop","lowkick","rollingkick","seismictoss","submission","thunderpunch"},
      ["machoke"]={"counter","firepunch","icepunch","karatechop","lowkick","rollingkick","seismictoss","submission","thunderpunch"},
      ["machop"]={"counter","firepunch","icepunch","karatechop","lowkick","rollingkick","seismictoss","submission","thunderpunch"},
      ["magmar"]={"counter","firepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["mankey"]={"counter","firepunch","icepunch","karatechop","lowkick","seismictoss","submission","thunderpunch"},
      ["marowak"]={"counter","doublekick","firepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["mew"]={"counter","firepunch","icepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["mewtwo"]={"counter","firepunch","icepunch","lowkick","seismictoss","submission","thunderpunch"},
      ["mrmime"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["muk"]={"firepunch","icepunch","thunderpunch"},
      ["nidoking"]={"counter","doublekick","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["nidoqueen"]={"counter","doublekick","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["nidoranf"]={"counter","doublekick"},
      ["nidoranm"]={"counter","doublekick"},
      ["nidorina"]={"counter","doublekick"},
      ["nidorino"]={"counter","doublekick"},
      ["omastar"]={"seismictoss","submission"},
      ["paras"]={"counter"},
      ["parasect"]={"counter"},
      ["pikachu"]={"counter","seismictoss","submission","thunderpunch"},
      ["pinsir"]={"seismictoss","submission"},
      ["poliwag"]={"lowkick"},
      ["poliwhirl"]={"counter","icepunch","lowkick","seismictoss","submission"},
      ["poliwrath"]={"counter","icepunch","lowkick","seismictoss","submission"},
      ["ponyta"]={"doublekick","lowkick"},
      ["primeape"]={"counter","firepunch","icepunch","karatechop","lowkick","seismictoss","submission","thunderpunch"},
      ["psyduck"]={"counter","icepunch","lowkick","seismictoss","submission"},
      ["raichu"]={"counter","seismictoss","submission","thunderpunch"},
      ["rapidash"]={"doublekick","lowkick"},
      ["raticate"]={"counter"},
      ["rattata"]={"counter"},
      ["rhydon"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["rhyhorn"]={"counter"},
      ["sandshrew"]={"counter","lowkick","seismictoss","submission"},
      ["sandslash"]={"counter","lowkick","seismictoss","submission"},
      ["scyther"]={"counter"},
      ["slowbro"]={"counter","icepunch","seismictoss","submission"},
      ["snorlax"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
      ["squirtle"]={"counter","icepunch","seismictoss","submission"},
      ["vaporeon"]={"doublekick"},
      ["wartortle"]={"counter","icepunch","seismictoss","submission"},
      ["wigglytuff"]={"counter","firepunch","icepunch","seismictoss","submission","thunderpunch"},
    },
    machines={
      ["abra"]={"bide","bodyslam","counter","doubleedge","doubleteam","dreameater","firepunch","flash","headbutt","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","submission","substitute","swift","takedown","teleport","thunderpunch","thunderwave","toxic","triattack"},
      ["aerodactyl"]={"agility","bide","doubleedge","doubleteam","dragonrage","earthquake","fireblast","flamethrower","fly","headbutt","hyperbeam","mimic","rage","razorwind","reflect","rest","roar","rockslide","skyattack","strength","substitute","swift","takedown","toxic","whirlwind"},
      ["alakazam"]={"bide","bodyslam","counter","dig","doubleedge","doubleteam","dreameater","firepunch","flash","headbutt","hyperbeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","submission","substitute","swift","takedown","teleport","thunderpunch","thunderwave","toxic","triattack"},
      ["arbok"]={"bide","bodyslam","dig","doubleedge","doubleteam","earthquake","fissure","haze","headbutt","hyperbeam","leechlife","megadrain","mimic","rage","rest","rockslide","skullbash","strength","substitute","takedown","toxic"},
      ["arcanine"]={"agility","bide","bodyslam","dig","doubleedge","doubleteam","dragonrage","fireblast","firespin","flamethrower","headbutt","hyperbeam","mimic","rage","reflect","rest","roar","skullbash","solarbeam","strength","substitute","swift","takedown","teleport","toxic"},
      ["articuno"]={"agility","bide","blizzard","bubblebeam","doubleedge","doubleteam","fly","haze","hyperbeam","icebeam","lightscreen","mimic","rage","razorwind","reflect","rest","roar","skyattack","substitute","swift","takedown","toxic","watergun","whirlwind"},
      ["beedrill"]={"bide","cut","doubleedge","doubleteam","flash","hyperbeam","megadrain","mimic","rage","reflect","rest","skullbash","solarbeam","substitute","swift","swordsdance","takedown","toxic"},
      ["bellsprout"]={"bide","cut","doubleedge","doubleteam","flash","leechlife","megadrain","mimic","rage","reflect","rest","solarbeam","substitute","swordsdance","takedown","toxic"},
      ["blastoise"]={"bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","fissure","haze","headbutt","hydropump","hyperbeam","icebeam","icepunch","megakick","megapunch","mimic","rage","reflect","rest","roar","rockslide","seismictoss","skullbash","strength","submission","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["bulbasaur"]={"amnesia","bide","bodyslam","cut","defensecurl","doubleedge","doubleteam","flash","headbutt","lightscreen","megadrain","mimic","rage","reflect","rest","solarbeam","strength","substitute","swordsdance","takedown","toxic"},
      ["butterfree"]={"bide","doubleedge","doubleteam","dreameater","flash","hyperbeam","megadrain","mimic","psychic","psywave","rage","razorwind","reflect","rest","solarbeam","substitute","swift","takedown","teleport","toxic","whirlwind"},
      ["chansey"]={"bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","doubleedge","doubleteam","dreameater","earthquake","eggbomb","fireblast","firepunch","flamethrower","flash","headbutt","hyperbeam","icebeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","rockslide","seismictoss","skullbash","softboiled","solarbeam","strength","submission","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic","triattack","watergun"},
      ["charizard"]={"bide","bodyslam","counter","cut","defensecurl","dig","doubleedge","doubleteam","dragonrage","earthquake","fireblast","firepunch","firespin","fissure","flamethrower","fly","headbutt","hyperbeam","megakick","megapunch","mimic","rage","reflect","rest","roar","rockslide","seismictoss","skullbash","solarbeam","strength","submission","substitute","swift","swordsdance","takedown","thunderpunch","toxic"},
      ["charmander"]={"bide","bodyslam","counter","cut","defensecurl","dig","doubleedge","doubleteam","dragonrage","fireblast","firepunch","firespin","flamethrower","headbutt","megakick","megapunch","mimic","rage","reflect","rest","roar","rockslide","seismictoss","skullbash","strength","submission","substitute","swift","swordsdance","takedown","thunderpunch","toxic"},
      ["charmeleon"]={"bide","bodyslam","counter","cut","defensecurl","dig","doubleedge","doubleteam","dragonrage","fireblast","firepunch","firespin","flamethrower","headbutt","megakick","megapunch","mimic","rage","reflect","rest","roar","rockslide","seismictoss","skullbash","strength","submission","substitute","swift","swordsdance","takedown","thunderpunch","toxic"},
      ["clefable"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","dreameater","fireblast","firepunch","flamethrower","flash","headbutt","hyperbeam","icebeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","nightshade","psybeam","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","solarbeam","strength","submission","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic","triattack","watergun"},
      ["clefairy"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","dreameater","fireblast","firepunch","flamethrower","flash","headbutt","icebeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","nightshade","psybeam","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","solarbeam","strength","submission","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic","triattack","watergun"},
      ["cloyster"]={"bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","explosion","hydropump","hyperbeam","icebeam","lightscreen","mimic","pinmissile","rage","reflect","rest","screech","selfdestruct","substitute","surf","swift","takedown","teleport","toxic","triattack","waterfall","watergun"},
      ["cubone"]={"bide","blizzard","bodyslam","bubblebeam","counter","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","icebeam","lowkick","megakick","megapunch","mimic","rage","rest","rockslide","screech","seismictoss","skullbash","strength","submission","substitute","swift","swordsdance","takedown","thunderpunch","toxic","watergun"},
      ["dewgong"]={"bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","haze","headbutt","horndrill","hydropump","hyperbeam","icebeam","mimic","payday","rage","rest","skullbash","strength","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["diglett"]={"agility","bide","bodyslam","cut","dig","doubleedge","doubleteam","earthquake","fissure","mimic","rage","rest","rockslide","screech","substitute","swordsdance","takedown","toxic"},
      ["dodrio"]={"agility","bide","bodyslam","doubleedge","doubleteam","fly","hyperbeam","lowkick","mimic","rage","reflect","rest","skullbash","skyattack","substitute","swift","swordsdance","takedown","toxic","triattack","whirlwind"},
      ["doduo"]={"agility","bide","bodyslam","doubleedge","doubleteam","fly","lowkick","mimic","rage","reflect","rest","skullbash","skyattack","substitute","swift","swordsdance","takedown","toxic","triattack","whirlwind"},
      ["dragonair"]={"agility","bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","dragonrage","fireblast","firespin","flamethrower","haze","headbutt","horndrill","hydropump","hyperbeam","icebeam","lightscreen","mimic","rage","reflect","rest","skullbash","substitute","surf","swift","takedown","thunder","thunderbolt","thunderwave","toxic","waterfall","watergun"},
      ["dragonite"]={"agility","bide","blizzard","bodyslam","bubblebeam","cut","doubleedge","doubleteam","dragonrage","earthquake","fireblast","firepunch","firespin","flamethrower","fly","haze","headbutt","horndrill","hydropump","hyperbeam","icebeam","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","rage","razorwind","reflect","rest","roar","rockslide","skullbash","strength","substitute","surf","swift","takedown","thunder","thunderbolt","thunderpunch","thunderwave","toxic","waterfall","watergun"},
      ["dratini"]={"agility","bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","dragonrage","fireblast","firespin","flamethrower","haze","headbutt","hydropump","hyperbeam","icebeam","lightscreen","mimic","rage","reflect","rest","skullbash","substitute","surf","swift","takedown","thunder","thunderbolt","thunderwave","toxic","waterfall","watergun"},
      ["drowzee"]={"bide","bodyslam","counter","doubleedge","doubleteam","dreameater","firepunch","flash","haze","headbutt","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","nightshade","psybeam","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","submission","substitute","swift","takedown","teleport","thunderpunch","thunderwave","toxic","triattack"},
      ["dugtrio"]={"agility","bide","bodyslam","cut","dig","doubleedge","doubleteam","earthquake","fissure","hyperbeam","mimic","rage","rest","rockslide","screech","substitute","swordsdance","takedown","toxic","triattack"},
      ["eevee"]={"bide","bodyslam","dig","doubleedge","doubleteam","focusenergy","headbutt","mimic","payday","rage","reflect","rest","roar","skullbash","substitute","swift","takedown","toxic"},
      ["ekans"]={"bide","bodyslam","dig","doubleedge","doubleteam","earthquake","fissure","haze","headbutt","leechlife","megadrain","mimic","rage","rest","rockslide","skullbash","strength","substitute","takedown","toxic"},
      ["electabuzz"]={"bide","bodyslam","counter","doubleedge","doubleteam","firepunch","flash","headbutt","hyperbeam","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","screech","seismictoss","skullbash","strength","submission","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic"},
      ["electrode"]={"agility","bide","doubleedge","doubleteam","explosion","flash","headbutt","hyperbeam","lightscreen","mimic","rage","reflect","rest","selfdestruct","skullbash","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderwave","toxic"},
      ["exeggcute"]={"bide","doubleedge","doubleteam","dreameater","eggbomb","explosion","flash","lightscreen","mimic","psybeam","psychic","psywave","rage","reflect","rest","selfdestruct","solarbeam","strength","substitute","swordsdance","takedown","teleport","toxic"},
      ["exeggutor"]={"bide","bodyslam","doubleedge","doubleteam","dreameater","earthquake","eggbomb","explosion","flash","headbutt","hyperbeam","lightscreen","lowkick","megadrain","mimic","psybeam","psychic","psywave","rage","reflect","rest","selfdestruct","solarbeam","strength","substitute","swordsdance","takedown","teleport","toxic"},
      ["farfetchd"]={"agility","bide","bodyslam","cut","doubleedge","doubleteam","fly","focusenergy","headbutt","mimic","rage","razorwind","reflect","rest","skullbash","substitute","swift","swordsdance","takedown","toxic","whirlwind"},
      ["fearow"]={"bide","doubleedge","doubleteam","fly","hyperbeam","mimic","rage","razorwind","rest","skyattack","substitute","swift","takedown","toxic","whirlwind"},
      ["flareon"]={"bide","bodyslam","dig","doubleedge","doubleteam","fireblast","firespin","flamethrower","focusenergy","headbutt","hyperbeam","mimic","payday","rage","reflect","rest","roar","skullbash","strength","substitute","swift","takedown","toxic"},
      ["gastly"]={"bide","confuseray","doubleteam","dreameater","explosion","firepunch","haze","icepunch","megadrain","mimic","nightshade","psychic","psywave","rage","rest","selfdestruct","substitute","thunder","thunderbolt","thunderpunch","toxic"},
      ["gengar"]={"bide","bodyslam","confuseray","counter","doubleedge","doubleteam","dreameater","explosion","firepunch","haze","headbutt","hyperbeam","icepunch","megadrain","megakick","megapunch","metronome","mimic","nightshade","psychic","psywave","rage","rest","seismictoss","selfdestruct","skullbash","strength","submission","substitute","takedown","thunder","thunderbolt","thunderpunch","thunderwave","toxic"},
      ["geodude"]={"bide","bodyslam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","explosion","fireblast","firepunch","fissure","flamethrower","headbutt","megapunch","metronome","mimic","rage","rest","rockslide","seismictoss","selfdestruct","strength","submission","substitute","takedown","thunderpunch","toxic"},
      ["gloom"]={"bide","cut","doubleedge","doubleteam","flash","megadrain","mimic","rage","reflect","rest","solarbeam","substitute","swordsdance","takedown","toxic"},
      ["golbat"]={"agility","bide","doubleedge","doubleteam","fly","hyperbeam","leechlife","megadrain","mimic","rage","razorwind","rest","screech","substitute","swift","takedown","toxic","whirlwind"},
      ["goldeen"]={"agility","bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","horndrill","hydropump","icebeam","mimic","rage","rest","skullbash","substitute","surf","swift","swordsdance","takedown","toxic","waterfall","watergun"},
      ["golduck"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","confuseray","counter","dig","doubleedge","doubleteam","flash","haze","headbutt","hydropump","hyperbeam","icebeam","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","payday","psybeam","psychic","rage","rest","screech","seismictoss","skullbash","strength","submission","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["golem"]={"bide","bodyslam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","explosion","fireblast","firepunch","fissure","flamethrower","headbutt","hyperbeam","megakick","megapunch","metronome","mimic","rage","rest","roar","rockslide","seismictoss","selfdestruct","strength","submission","substitute","takedown","thunderpunch","toxic"},
      ["graveler"]={"bide","bodyslam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","explosion","fireblast","firepunch","fissure","flamethrower","headbutt","megapunch","metronome","mimic","rage","rest","rockslide","seismictoss","selfdestruct","strength","submission","substitute","takedown","thunderpunch","toxic"},
      ["grimer"]={"bide","bodyslam","confuseray","dig","doubleteam","explosion","fireblast","firepunch","flamethrower","haze","icepunch","megadrain","metronome","mimic","rage","rest","rockslide","selfdestruct","strength","substitute","takedown","thunder","thunderbolt","thunderpunch","toxic"},
      ["growlithe"]={"agility","bide","bodyslam","dig","doubleedge","doubleteam","dragonrage","fireblast","firespin","flamethrower","headbutt","mimic","rage","reflect","rest","roar","skullbash","strength","substitute","swift","takedown","toxic"},
      ["gyarados"]={"bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","dragonrage","earthquake","fireblast","flamethrower","headbutt","hydropump","hyperbeam","icebeam","mimic","rage","reflect","rest","roar","skullbash","strength","substitute","surf","takedown","thunder","thunderbolt","thunderwave","toxic","waterfall","watergun"},
      ["haunter"]={"bide","confuseray","doubleteam","dreameater","explosion","firepunch","haze","icepunch","megadrain","metronome","mimic","nightshade","psychic","psywave","rage","rest","selfdestruct","substitute","thunder","thunderbolt","thunderpunch","toxic"},
      ["hitmonchan"]={"agility","bide","bodyslam","counter","doubleedge","doubleteam","earthquake","firepunch","focusenergy","headbutt","icepunch","lowkick","megakick","megapunch","metronome","mimic","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","swift","swordsdance","takedown","thunderpunch","toxic"},
      ["hitmonlee"]={"bide","bodyslam","counter","doubleedge","doubleteam","earthquake","focusenergy","headbutt","lowkick","megakick","megapunch","metronome","mimic","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","swift","swordsdance","takedown","toxic"},
      ["horsea"]={"agility","bide","blizzard","bubblebeam","doubleedge","doubleteam","focusenergy","headbutt","hydropump","icebeam","mimic","rage","rest","skullbash","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["hypno"]={"bide","bodyslam","confuseray","counter","doubleedge","doubleteam","dreameater","firepunch","flash","haze","headbutt","hyperbeam","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","nightshade","psybeam","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","submission","substitute","swift","takedown","teleport","thunderpunch","thunderwave","toxic","triattack"},
      ["ivysaur"]={"amnesia","bide","bodyslam","cut","defensecurl","doubleedge","doubleteam","flash","headbutt","lightscreen","megadrain","mimic","rage","reflect","rest","roar","solarbeam","strength","substitute","swordsdance","takedown","toxic"},
      ["jigglypuff"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","dreameater","fireblast","firepunch","flamethrower","flash","headbutt","icebeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","screech","seismictoss","selfdestruct","skullbash","solarbeam","strength","submission","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic","triattack","watergun"},
      ["jolteon"]={"agility","bide","bodyslam","dig","doubleedge","doubleteam","flash","focusenergy","headbutt","hyperbeam","lightscreen","mimic","payday","pinmissile","rage","reflect","rest","roar","skullbash","strength","substitute","swift","takedown","thunder","thunderbolt","thunderwave","toxic"},
      ["jynx"]={"bide","blizzard","bodyslam","bubblebeam","counter","doubleedge","doubleteam","dreameater","flash","headbutt","hyperbeam","icebeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","submission","substitute","takedown","teleport","toxic","watergun"},
      ["kabuto"]={"bide","blizzard","bodyslam","bubblebeam","dig","doubleedge","doubleteam","hydropump","icebeam","leechlife","mimic","rage","reflect","rest","rockslide","screech","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["kabutops"]={"bide","blizzard","bodyslam","bubblebeam","cut","dig","doubleedge","doubleteam","headbutt","hydropump","hyperbeam","icebeam","leechlife","lowkick","megakick","mimic","rage","razorwind","reflect","rest","rockslide","screech","seismictoss","skullbash","submission","substitute","surf","swordsdance","takedown","toxic","waterfall","watergun"},
      ["kadabra"]={"bide","bodyslam","counter","dig","doubleedge","doubleteam","dreameater","firepunch","flash","headbutt","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","submission","substitute","swift","takedown","teleport","thunderpunch","thunderwave","toxic","triattack"},
      ["kangaskhan"]={"bide","blizzard","bodyslam","bubblebeam","counter","cut","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","hydropump","hyperbeam","icebeam","icepunch","lowkick","megakick","megapunch","mimic","rage","rest","roar","rockslide","seismictoss","skullbash","solarbeam","strength","submission","substitute","surf","takedown","thunder","thunderbolt","thunderpunch","toxic","watergun"},
      ["kingler"]={"agility","amnesia","bide","blizzard","bodyslam","bubblebeam","cut","dig","doubleedge","doubleteam","hydropump","hyperbeam","icebeam","mimic","rage","rest","rockslide","strength","substitute","surf","swordsdance","takedown","toxic","watergun"},
      ["koffing"]={"bide","bodyslam","doubleteam","explosion","fireblast","flamethrower","flash","haze","mimic","psybeam","rage","rest","screech","selfdestruct","substitute","takedown","thunder","thunderbolt","toxic"},
      ["krabby"]={"agility","amnesia","bide","blizzard","bodyslam","bubblebeam","cut","dig","doubleedge","doubleteam","icebeam","mimic","rage","rest","rockslide","strength","substitute","surf","swordsdance","takedown","toxic","watergun"},
      ["lapras"]={"bide","blizzard","bodyslam","bubblebeam","confuseray","doubleedge","doubleteam","dragonrage","dreameater","earthquake","haze","headbutt","horndrill","hydropump","hyperbeam","icebeam","mimic","psychic","psywave","rage","reflect","rest","roar","skullbash","solarbeam","strength","substitute","surf","takedown","thunder","thunderbolt","toxic","waterfall","watergun"},
      ["lickitung"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","cut","defensecurl","dig","doubleedge","doubleteam","dreameater","earthquake","fireblast","firepunch","fissure","flamethrower","headbutt","hydropump","hyperbeam","icebeam","icepunch","megakick","megapunch","mimic","rage","rest","rockslide","screech","seismictoss","skullbash","solarbeam","strength","submission","substitute","surf","swordsdance","takedown","thunder","thunderbolt","thunderpunch","toxic","watergun"},
      ["machamp"]={"bide","bodyslam","counter","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","hyperbeam","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","takedown","thunderpunch","toxic"},
      ["machoke"]={"bide","bodyslam","counter","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","takedown","thunderpunch","toxic"},
      ["machop"]={"bide","bodyslam","counter","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","takedown","thunderpunch","toxic"},
      ["magikarp"]={"hydropump"},
      ["magmar"]={"bide","bodyslam","confuseray","counter","doubleedge","doubleteam","fireblast","firepunch","firespin","flamethrower","focusenergy","headbutt","hyperbeam","lowkick","megakick","megapunch","metronome","mimic","psychic","psywave","rage","rest","roar","screech","seismictoss","skullbash","strength","submission","substitute","takedown","teleport","thunderpunch","toxic"},
      ["magnemite"]={"bide","confuseray","doubleedge","doubleteam","explosion","flash","lightscreen","mimic","rage","reflect","rest","screech","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderwave","toxic"},
      ["magneton"]={"bide","confuseray","doubleedge","doubleteam","explosion","flash","hyperbeam","lightscreen","mimic","rage","reflect","rest","screech","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderwave","toxic","triattack"},
      ["mankey"]={"bide","bodyslam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","firepunch","headbutt","icepunch","lowkick","megakick","megapunch","metronome","mimic","payday","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","swift","takedown","thunder","thunderbolt","thunderpunch","toxic"},
      ["marowak"]={"bide","blizzard","bodyslam","bubblebeam","counter","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","hyperbeam","icebeam","lowkick","megakick","megapunch","mimic","rage","rest","rockslide","screech","seismictoss","skullbash","strength","submission","substitute","swift","swordsdance","takedown","thunderpunch","toxic","watergun"},
      ["meowth"]={"agility","amnesia","bide","bodyslam","bubblebeam","cut","defensecurl","dig","doubleedge","doubleteam","dreameater","flash","headbutt","mimic","payday","rage","rest","screech","skullbash","substitute","swift","takedown","thunder","thunderbolt","thunderwave","toxic","watergun"},
      ["mew"]={"agility","amnesia","bide","blizzard","bodyslam","bubblebeam","confuseray","counter","cut","defensecurl","dig","doubleedge","doubleteam","dragonrage","dreameater","earthquake","eggbomb","explosion","fireblast","firepunch","firespin","fissure","flamethrower","flash","fly","focusenergy","haze","headbutt","horndrill","hydropump","hyperbeam","icebeam","icepunch","leechlife","lightscreen","lowkick","megadrain","megakick","megapunch","metronome","mimic","nightshade","payday","pinmissile","psybeam","psychic","psywave","rage","razorwind","reflect","rest","roar","rockslide","screech","seismictoss","selfdestruct","skullbash","skyattack","softboiled","solarbeam","strength","submission","substitute","superfang","surf","swift","swordsdance","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic","triattack","waterfall","watergun","whirlwind"},
      ["mewtwo"]={"agility","amnesia","bide","blizzard","bodyslam","bubblebeam","confuseray","counter","doubleedge","doubleteam","dreameater","earthquake","fireblast","firepunch","flamethrower","flash","headbutt","hyperbeam","icebeam","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","nightshade","payday","psybeam","psychic","psywave","rage","reflect","rest","rockslide","seismictoss","selfdestruct","skullbash","solarbeam","strength","submission","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic","triattack","watergun"},
      ["moltres"]={"agility","bide","doubleedge","doubleteam","fireblast","firespin","flamethrower","fly","hyperbeam","mimic","rage","razorwind","reflect","rest","roar","skyattack","solarbeam","substitute","swift","takedown","toxic","whirlwind"},
      ["mrmime"]={"bide","bodyslam","counter","doubleedge","doubleteam","dreameater","firepunch","flash","headbutt","hyperbeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","solarbeam","submission","substitute","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic"},
      ["muk"]={"bide","bodyslam","confuseray","dig","doubleteam","explosion","fireblast","firepunch","flamethrower","haze","hyperbeam","icepunch","megadrain","metronome","mimic","rage","rest","rockslide","selfdestruct","strength","substitute","swift","takedown","thunder","thunderbolt","thunderpunch","toxic"},
      ["nidoking"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","cut","defensecurl","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","horndrill","hyperbeam","icebeam","icepunch","megakick","megapunch","mimic","payday","rage","reflect","rest","roar","rockslide","seismictoss","skullbash","strength","submission","substitute","surf","takedown","thunder","thunderbolt","thunderpunch","toxic","watergun"},
      ["nidoqueen"]={"bide","blizzard","bodyslam","bubblebeam","counter","cut","defensecurl","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","focusenergy","headbutt","horndrill","hyperbeam","icebeam","icepunch","megakick","megapunch","mimic","payday","rage","reflect","rest","roar","rockslide","seismictoss","skullbash","strength","submission","substitute","surf","takedown","thunder","thunderbolt","thunderpunch","toxic","watergun"},
      ["nidoranf"]={"bide","blizzard","bodyslam","cut","defensecurl","dig","doubleedge","doubleteam","focusenergy","headbutt","icebeam","mimic","rage","reflect","rest","skullbash","strength","substitute","takedown","thunder","thunderbolt","toxic"},
      ["nidoranm"]={"amnesia","bide","blizzard","bodyslam","cut","defensecurl","dig","doubleedge","doubleteam","focusenergy","headbutt","horndrill","icebeam","mimic","rage","reflect","rest","skullbash","strength","substitute","takedown","thunder","thunderbolt","toxic"},
      ["nidorina"]={"bide","blizzard","bodyslam","bubblebeam","cut","defensecurl","dig","doubleedge","doubleteam","focusenergy","headbutt","horndrill","icebeam","mimic","rage","reflect","rest","skullbash","strength","substitute","takedown","thunder","thunderbolt","toxic","watergun"},
      ["nidorino"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","cut","defensecurl","dig","doubleedge","doubleteam","focusenergy","headbutt","horndrill","icebeam","mimic","rage","reflect","rest","skullbash","strength","substitute","takedown","thunder","thunderbolt","toxic","watergun"},
      ["ninetales"]={"agility","bide","bodyslam","confuseray","dig","doubleedge","doubleteam","dreameater","fireblast","firespin","flamethrower","headbutt","hyperbeam","mimic","nightshade","rage","reflect","rest","roar","skullbash","solarbeam","substitute","swift","takedown","toxic"},
      ["oddish"]={"bide","cut","doubleedge","doubleteam","flash","megadrain","mimic","rage","reflect","rest","solarbeam","substitute","swordsdance","takedown","toxic"},
      ["omanyte"]={"bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","headbutt","hydropump","icebeam","mimic","rage","reflect","rest","rockslide","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["omastar"]={"bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","headbutt","horndrill","hydropump","hyperbeam","icebeam","mimic","pinmissile","rage","reflect","rest","rockslide","seismictoss","skullbash","submission","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["onix"]={"bide","bodyslam","dig","doubleedge","doubleteam","earthquake","explosion","fissure","headbutt","mimic","rage","rest","roar","rockslide","screech","selfdestruct","skullbash","strength","substitute","takedown","toxic"},
      ["paras"]={"bide","bodyslam","cut","dig","doubleedge","doubleteam","flash","leechlife","lightscreen","megadrain","mimic","rage","reflect","rest","skullbash","solarbeam","substitute","swordsdance","takedown","toxic"},
      ["parasect"]={"bide","bodyslam","cut","dig","doubleedge","doubleteam","flash","hyperbeam","leechlife","lightscreen","megadrain","mimic","rage","reflect","rest","skullbash","solarbeam","substitute","swordsdance","takedown","toxic"},
      ["persian"]={"agility","amnesia","bide","bodyslam","bubblebeam","cut","defensecurl","dig","doubleedge","doubleteam","dreameater","flash","headbutt","hyperbeam","mimic","payday","rage","rest","roar","screech","skullbash","substitute","swift","takedown","thunder","thunderbolt","thunderwave","toxic","watergun"},
      ["pidgeot"]={"bide","doubleedge","doubleteam","fly","hyperbeam","mimic","rage","razorwind","reflect","rest","skyattack","substitute","swift","takedown","toxic","whirlwind"},
      ["pidgeotto"]={"bide","doubleedge","doubleteam","fly","mimic","rage","razorwind","reflect","rest","skyattack","substitute","swift","takedown","toxic","whirlwind"},
      ["pidgey"]={"bide","doubleedge","doubleteam","fly","mimic","rage","razorwind","reflect","rest","skyattack","substitute","swift","takedown","toxic","whirlwind"},
      ["pikachu"]={"agility","bide","bodyslam","defensecurl","dig","doubleedge","doubleteam","flash","headbutt","lightscreen","megakick","megapunch","mimic","payday","rage","reflect","rest","seismictoss","skullbash","strength","submission","substitute","surf","swift","takedown","thunder","thunderbolt","thunderpunch","thunderwave","toxic"},
      ["pinsir"]={"bide","bodyslam","cut","dig","doubleedge","doubleteam","earthquake","focusenergy","headbutt","hyperbeam","mimic","rage","rest","rockslide","seismictoss","strength","submission","substitute","swordsdance","takedown","toxic"},
      ["poliwag"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","defensecurl","dig","doubleedge","doubleteam","haze","headbutt","hydropump","icebeam","lowkick","mimic","psychic","psywave","rage","rest","skullbash","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["poliwhirl"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","fissure","haze","headbutt","hydropump","icebeam","icepunch","lowkick","megakick","megapunch","metronome","mimic","psychic","psywave","rage","rest","seismictoss","skullbash","strength","submission","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["poliwrath"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","fissure","haze","headbutt","hydropump","hyperbeam","icebeam","icepunch","lowkick","megakick","megapunch","metronome","mimic","psychic","psywave","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["ponyta"]={"agility","bide","bodyslam","doubleedge","doubleteam","fireblast","firespin","flamethrower","headbutt","horndrill","lowkick","mimic","rage","reflect","rest","skullbash","solarbeam","strength","substitute","swift","takedown","toxic"},
      ["porygon"]={"agility","bide","blizzard","doubleedge","doubleteam","dreameater","flash","hyperbeam","icebeam","mimic","psybeam","psychic","psywave","rage","reflect","rest","skullbash","solarbeam","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderwave","toxic","triattack"},
      ["primeape"]={"bide","bodyslam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","firepunch","headbutt","hyperbeam","icepunch","lowkick","megakick","megapunch","metronome","mimic","payday","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","swift","takedown","thunder","thunderbolt","thunderpunch","toxic"},
      ["psyduck"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","confuseray","counter","dig","doubleedge","doubleteam","flash","haze","headbutt","hydropump","icebeam","icepunch","lightscreen","lowkick","megakick","megapunch","metronome","mimic","payday","psybeam","psychic","rage","rest","screech","seismictoss","skullbash","strength","submission","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["raichu"]={"agility","bide","bodyslam","defensecurl","dig","doubleedge","doubleteam","flash","headbutt","hyperbeam","lightscreen","megakick","megapunch","mimic","payday","rage","reflect","rest","seismictoss","skullbash","strength","submission","substitute","surf","swift","takedown","thunder","thunderbolt","thunderpunch","thunderwave","toxic"},
      ["rapidash"]={"agility","bide","bodyslam","doubleedge","doubleteam","fireblast","firespin","flamethrower","headbutt","horndrill","hyperbeam","lowkick","mimic","payday","rage","reflect","rest","skullbash","solarbeam","strength","substitute","swift","swordsdance","takedown","toxic"},
      ["raticate"]={"bide","blizzard","bodyslam","bubblebeam","cut","defensecurl","dig","doubleedge","doubleteam","headbutt","hyperbeam","icebeam","mimic","rage","rest","roar","skullbash","strength","substitute","swift","swordsdance","takedown","thunder","thunderbolt","thunderwave","toxic","watergun"},
      ["rattata"]={"bide","blizzard","bodyslam","bubblebeam","cut","defensecurl","dig","doubleedge","doubleteam","headbutt","icebeam","mimic","rage","rest","skullbash","substitute","swift","takedown","thunder","thunderbolt","thunderwave","toxic","watergun"},
      ["rhydon"]={"bide","blizzard","bodyslam","bubblebeam","counter","cut","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","headbutt","horndrill","hydropump","hyperbeam","icebeam","icepunch","megakick","megapunch","mimic","payday","rage","rest","roar","rockslide","seismictoss","skullbash","strength","submission","substitute","surf","swordsdance","takedown","thunder","thunderbolt","thunderpunch","toxic","watergun"},
      ["rhyhorn"]={"bide","blizzard","bodyslam","dig","doubleedge","doubleteam","earthquake","fireblast","fissure","flamethrower","headbutt","horndrill","icebeam","mimic","rage","rest","roar","rockslide","skullbash","strength","substitute","swordsdance","takedown","thunder","thunderbolt","toxic"},
      ["sandshrew"]={"agility","amnesia","bide","bodyslam","cut","defensecurl","dig","doubleedge","doubleteam","earthquake","fissure","headbutt","leechlife","lowkick","mimic","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","superfang","swift","swordsdance","takedown","toxic"},
      ["sandslash"]={"agility","amnesia","bide","bodyslam","cut","defensecurl","dig","doubleedge","doubleteam","earthquake","fissure","headbutt","hyperbeam","leechlife","lowkick","mimic","pinmissile","rage","rest","rockslide","seismictoss","skullbash","strength","submission","substitute","superfang","swift","swordsdance","takedown","toxic"},
      ["scyther"]={"agility","bide","cut","doubleedge","doubleteam","focusenergy","headbutt","hyperbeam","lightscreen","mimic","rage","rest","skullbash","substitute","swift","swordsdance","takedown","toxic"},
      ["seadra"]={"agility","bide","blizzard","bubblebeam","doubleedge","doubleteam","focusenergy","headbutt","hydropump","hyperbeam","icebeam","mimic","rage","rest","skullbash","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["seaking"]={"agility","bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","horndrill","hydropump","hyperbeam","icebeam","mimic","rage","rest","skullbash","substitute","surf","swift","swordsdance","takedown","toxic","waterfall","watergun"},
      ["seel"]={"bide","blizzard","bodyslam","bubblebeam","doubleedge","doubleteam","haze","headbutt","horndrill","hydropump","icebeam","mimic","payday","rage","rest","skullbash","strength","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["shellder"]={"bide","blizzard","bubblebeam","doubleedge","doubleteam","explosion","hydropump","icebeam","mimic","rage","reflect","rest","screech","selfdestruct","substitute","surf","swift","takedown","teleport","toxic","triattack","waterfall","watergun"},
      ["slowbro"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","dig","doubleedge","doubleteam","dreameater","earthquake","fireblast","fissure","flamethrower","flash","headbutt","hydropump","hyperbeam","icebeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","payday","psybeam","psychic","psywave","rage","reflect","rest","seismictoss","skullbash","strength","submission","substitute","surf","swift","takedown","teleport","thunderwave","toxic","triattack","waterfall","watergun"},
      ["slowpoke"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","dig","doubleedge","doubleteam","dreameater","earthquake","fireblast","fissure","flamethrower","flash","headbutt","hydropump","icebeam","lightscreen","mimic","payday","psybeam","psychic","psywave","rage","reflect","rest","skullbash","strength","substitute","surf","swift","takedown","teleport","thunderwave","toxic","triattack","waterfall","watergun"},
      ["snorlax"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","earthquake","fireblast","firepunch","fissure","flamethrower","headbutt","hydropump","hyperbeam","icebeam","icepunch","megakick","megapunch","metronome","mimic","payday","psychic","psywave","rage","reflect","rest","rockslide","screech","seismictoss","selfdestruct","skullbash","solarbeam","strength","submission","substitute","surf","takedown","thunder","thunderbolt","thunderpunch","toxic","watergun"},
      ["spearow"]={"bide","doubleedge","doubleteam","fly","mimic","rage","razorwind","rest","skyattack","substitute","swift","takedown","toxic","whirlwind"},
      ["squirtle"]={"bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","haze","headbutt","hydropump","icebeam","icepunch","megakick","megapunch","mimic","rage","reflect","rest","seismictoss","skullbash","strength","submission","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["starmie"]={"agility","bide","blizzard","bubblebeam","doubleedge","doubleteam","dreameater","flash","hydropump","hyperbeam","icebeam","lightscreen","mimic","psychic","psywave","rage","reflect","rest","skullbash","substitute","surf","swift","takedown","teleport","thunder","thunderbolt","thunderwave","toxic","triattack","waterfall","watergun"},
      ["staryu"]={"bide","blizzard","bubblebeam","doubleedge","doubleteam","flash","hydropump","icebeam","lightscreen","mimic","psychic","psywave","rage","reflect","rest","skullbash","substitute","surf","swift","takedown","teleport","thunder","thunderbolt","thunderwave","toxic","triattack","waterfall","watergun"},
      ["tangela"]={"amnesia","bide","bodyslam","cut","doubleedge","doubleteam","flash","headbutt","hyperbeam","megadrain","mimic","rage","reflect","rest","skullbash","solarbeam","substitute","swordsdance","takedown","toxic"},
      ["tauros"]={"bide","blizzard","bodyslam","dig","doubleedge","doubleteam","earthquake","fireblast","fissure","flamethrower","headbutt","horndrill","hyperbeam","icebeam","mimic","rage","rest","rockslide","skullbash","solarbeam","strength","substitute","surf","takedown","thunder","thunderbolt","toxic"},
      ["tentacool"]={"bide","blizzard","bubblebeam","confuseray","cut","doubleedge","doubleteam","haze","hydropump","icebeam","megadrain","mimic","rage","reflect","rest","screech","skullbash","substitute","surf","swift","swordsdance","takedown","toxic","waterfall","watergun"},
      ["tentacruel"]={"bide","blizzard","bubblebeam","confuseray","cut","doubleedge","doubleteam","haze","hydropump","hyperbeam","icebeam","megadrain","mimic","rage","reflect","rest","screech","skullbash","substitute","surf","swift","swordsdance","takedown","toxic","waterfall","watergun"},
      ["vaporeon"]={"bide","blizzard","bodyslam","bubblebeam","dig","doubleedge","doubleteam","focusenergy","haze","headbutt","hydropump","hyperbeam","icebeam","mimic","payday","rage","reflect","rest","roar","skullbash","strength","substitute","surf","swift","takedown","toxic","waterfall","watergun"},
      ["venomoth"]={"agility","bide","confuseray","doubleedge","doubleteam","flash","hyperbeam","leechlife","megadrain","mimic","nightshade","psybeam","psychic","psywave","rage","razorwind","reflect","rest","solarbeam","substitute","swift","takedown","teleport","toxic","whirlwind"},
      ["venonat"]={"agility","bide","confuseray","doubleedge","doubleteam","flash","leechlife","megadrain","mimic","nightshade","psybeam","psychic","psywave","rage","reflect","rest","solarbeam","substitute","swift","takedown","toxic"},
      ["venusaur"]={"amnesia","bide","bodyslam","cut","defensecurl","doubleedge","doubleteam","earthquake","flash","headbutt","hyperbeam","lightscreen","megadrain","mimic","rage","reflect","rest","roar","solarbeam","strength","substitute","swordsdance","takedown","toxic"},
      ["victreebel"]={"bide","bodyslam","cut","doubleedge","doubleteam","flash","hyperbeam","leechlife","megadrain","mimic","rage","reflect","rest","solarbeam","substitute","swift","swordsdance","takedown","toxic"},
      ["vileplume"]={"bide","bodyslam","cut","doubleedge","doubleteam","flash","hyperbeam","megadrain","mimic","rage","reflect","rest","solarbeam","substitute","swordsdance","takedown","toxic"},
      ["voltorb"]={"agility","bide","doubleedge","doubleteam","explosion","flash","headbutt","lightscreen","mimic","rage","reflect","rest","selfdestruct","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderwave","toxic"},
      ["vulpix"]={"agility","bide","bodyslam","confuseray","dig","doubleedge","doubleteam","fireblast","firespin","flamethrower","headbutt","mimic","rage","reflect","rest","roar","skullbash","substitute","swift","takedown","toxic"},
      ["wartortle"]={"bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","haze","headbutt","hydropump","icebeam","icepunch","megakick","megapunch","mimic","rage","reflect","rest","seismictoss","skullbash","strength","submission","substitute","surf","takedown","toxic","waterfall","watergun"},
      ["weepinbell"]={"bide","bodyslam","cut","doubleedge","doubleteam","flash","leechlife","megadrain","mimic","rage","reflect","rest","solarbeam","substitute","swift","swordsdance","takedown","toxic"},
      ["weezing"]={"bide","bodyslam","doubleteam","explosion","fireblast","flamethrower","flash","haze","hyperbeam","mimic","psybeam","rage","rest","screech","selfdestruct","substitute","takedown","thunder","thunderbolt","toxic"},
      ["wigglytuff"]={"amnesia","bide","blizzard","bodyslam","bubblebeam","counter","defensecurl","dig","doubleedge","doubleteam","dreameater","fireblast","firepunch","flamethrower","flash","headbutt","hyperbeam","icebeam","icepunch","lightscreen","megakick","megapunch","metronome","mimic","psychic","psywave","rage","reflect","rest","screech","seismictoss","selfdestruct","skullbash","solarbeam","strength","submission","substitute","swift","takedown","teleport","thunder","thunderbolt","thunderpunch","thunderwave","toxic","triattack","watergun"},
      ["zapdos"]={"agility","bide","doubleedge","doubleteam","flash","fly","hyperbeam","lightscreen","mimic","rage","razorwind","reflect","rest","roar","skyattack","substitute","swift","takedown","thunder","thunderbolt","thunderwave","toxic","whirlwind"},
      ["zubat"]={"agility","bide","doubleedge","doubleteam","fly","leechlife","megadrain","mimic","rage","razorwind","rest","substitute","swift","takedown","toxic","whirlwind"},
    },
  }
  local function canonical(id)
    local k=tostring(id or ""):lower():gsub("[^a-z0-9]","")
    if k=="hijumpkick" then return "highjumpkick" elseif k=="psychicm" then return "psychic"
    elseif k=="visegrip" then return "vicegrip" elseif k=="nidoranfemale" then return "nidoranf"
    elseif k=="nidoranmale" then return "nidoranm" end
    return k
  end
  local function nativeMoveIndex(data)
    local out={}
    for id,def in pairs(data.moves or {}) do
      if type(id)=="string" and type(def)=="table" then out[canonical(id)]={id=id,def=def} end
    end
    return out
  end
  local function modernTypeChart(d)
    local chart=d.type_chart
    if type(chart)~="table" or type(chart.matchups)~="table" then return false end
    local base={}
    for _,t in ipairs(Modern.types) do base[t]=true end
    local modern={}
    for _,r in ipairs(Modern.pairs) do modern[r[1]..">"..r[2]]=r[3] end
    local out,seen={},{}
    -- Keep the engine's row order when possible; replace/remove old
    -- known-type pairs, preserve unrelated custom types and rows.
    for _,r in ipairs(chart.matchups) do
      local key=tostring(r.attacker)..">"..tostring(r.defender)
      if not (base[r.attacker] and base[r.defender]) then
        out[#out+1]=r
      elseif not seen[key] and modern[key]~=nil then
        local row=copied(r);row.multiplier=modern[key];out[#out+1]=row;seen[key]=true
      end
    end
    for _,r in ipairs(Modern.pairs) do
      local key=r[1]..">"..r[2]
      if not seen[key] then out[#out+1]={attacker=r[1],defender=r[2],multiplier=r[3]};seen[key]=true end
    end
    chart.matchups=out
    -- Retain the original by-type split, but reassign Ghost and Dragon.
    -- Copy the live registry records rather than modifying native defaults.
    local types=copied(chart.types)
    for id,cat in pairs({GHOST="special",DRAGON="physical"}) do
      local row=copied(types[id] or {name=id})
      row.category=cat;types[id]=row
    end
    chart.types=types
    local TypeChart=native("src.battle.TypeChart")
    if TypeChart and type(TypeChart.load)=="function" then TypeChart.load(d) end
    return true
  end
  local function modernMoveValues(d)
    local index=nativeMoveIndex(d)
    local originalTypes={};for _,t in ipairs(Modern.types) do originalTypes[t]=true end
    local changedType={}
    local special={FIRE=true,WATER=true,GRASS=true,ELECTRIC=true,PSYCHIC_TYPE=true,ICE=true,GHOST=true}
    local function retype(m,t)
      if m.type~=t then changedType[m]=true;m.type=t end
    end
    for key,row in pairs(Modern.moves) do
      local entry=index[key];local m=entry and entry.def
      if m then
        -- Unknown/absent canonical fields retain their native values.
        -- Do not assign m.category: Gen 1's category-by-type remains.
        if type(row[1])=="number" and row[1]>0 then m.power=row[1] end
        if type(row[2])=="number" and row[2]>0 then m.pp=row[2] end
        if type(row[3])=="number" and row[3]>0 then m.accuracy=row[3] end
        if row[4] and originalTypes[row[4]] then retype(m,row[4]) end
        if type(row[5])=="number" then m.priority=row[5] end
      end
    end
    -- Explicit Classic Plus balance always overrides the reference.
    local overrides={
      karatechop={type="FIGHTING",power=50,highCrit=true},
      gust={type="FLYING",power=40},
      razorwind={type="FLYING",power=80,effect="NO_ADDITIONAL_EFFECT"},
      dragonrage={type="DRAGON",power=75,effect="NO_ADDITIONAL_EFFECT",category="physical"},
      lick={type="GHOST",power=30},
      nightshade={type="GHOST",power=80,effect="NO_ADDITIONAL_EFFECT",category="special"},
      sonicboom={type="ELECTRIC",power=60,effect="NO_ADDITIONAL_EFFECT",category="special"},
      seismictoss={type="FIGHTING",power=75,effect="NO_ADDITIONAL_EFFECT",category="physical"},
      psywave={type="PSYCHIC_TYPE",power=65,effect="NO_ADDITIONAL_EFFECT",category="special"},
      leechlife={power=40},absorb={power=40},megadrain={power=60},
      tackle={power=40,accuracy=100},poisonsting={power=30},
      pinmissile={power=20},vinewhip={pp=25},rockthrow={accuracy=90},
      cut={power=75,accuracy=100,highCrit=true},
      sing={accuracy=75},supersonic={accuracy=75},
      twineedle={power=40},bind={power=25},wrap={power=25},
      firespin={power=25},clamp={power=25},
    }
    for key,fields in pairs(overrides) do
      local entry=index[key]
      if entry then for k,v in pairs(fields) do if k=="type" then retype(entry.def,v) else entry.def[k]=v end end end
    end
    -- Current damage engine prefers explicit move.category over its type
    -- category. Therefore align damaging Ghost/Dragon records as well.
    -- Status-only moves and all other types retain their category.
    for _,entry in pairs(index) do
      local m=entry.def
      if (tonumber(m.power) or 0)>0 and m.category~="status" then
        if m.type=="GHOST" then m.category="special"
        elseif m.type=="DRAGON" then m.category="physical"
        elseif changedType[m] and originalTypes[m.type] then m.category=special[m.type] and "special" or "physical" end
      end
    end
    -- These five moves use the ordinary damage pipeline, not the old
    -- ID-based fixed/level damage handler. Keep other custom damage effects.
    for _,id in ipairs({"dragonrage","nightshade","sonicboom","seismictoss","psywave"}) do
      local entry=index[id]
      if entry then entry.def.fixedDamage=nil end
    end
  end

  local machineData=setmetatable({}, {__mode="k"})
  local function modernMachineCompatibility(d)
    if type(d.items)~="table" or machineData[d] then return end
    local catalog={}
    for _,item in pairs(d.items) do
      local machine=type(item)=="table" and item.machine
      if type(machine)=="table" and type(machine.move)=="string" and d.moves[machine.move] then
        catalog[canonical(machine.move)]=machine.move
      end
    end
    if not next(catalog) then return end
    machineData[d]=true
    for id,def in pairs(d.pokemon) do
      local documented=Modern.machines[canonical(id)]
      if type(def)=="table" and type(def.tmhm)=="table" and documented then
        local seen={}
        for _,move in ipairs(def.tmhm) do seen[canonical(move)]=true end
        for _,key in ipairs(documented) do
          local move=catalog[key]
          if move and not seen[key] then def.tmhm[#def.tmhm+1]=move;seen[key]=true end
        end
      end
    end
  end
  local function installSandAttack(d)
    local index=nativeMoveIndex(d)
    local entry=index.sandattack
    local effects=d.move_effects
    local base=effects and effects.ACCURACY_DOWN1_EFFECT
    if not entry or not base or type(base.run)~="function" then return end
    -- Existing engine damage pipeline, then an unconditional native
    -- one-stage reduction on a landed hit. Preserve Mist/substitute.
    effects.CPB_SAND_ATTACK_EFFECT={kind="secondary",run=function(ctx)
      if ctx.brokeSub or ctx.target.substituteHP or ctx.target.mon.hp<=0 then return {} end
      return base.run(ctx)
    end}
    local m=entry.def
    m.type="GROUND";m.power=30;m.accuracy=100;m.category="physical";m.effect="CPB_SAND_ATTACK_EFFECT"
  end

  local function installFlashBalance(d)
    local entry=nativeMoveIndex(d).flash
    local effects=d.move_effects
    local base=effects and effects.ACCURACY_DOWN1_EFFECT
    if not entry or not base or type(base.run)~="function" then return end
    if cpViola then entry.def.power=0;entry.def.category="status";entry.def.effect="ACCURACY_DOWN1_EFFECT";return end
    -- Native primary accuracy check means the two effects only run
    -- on a landed Flash. Use the engine stage helper so Mist, Substitute,
    -- and the ordinary -6/+6 limits are respected.
    effects.CPB_FLASH_EFFECT={
      kind="primary",accuracyChecked=true,missText=base.missText,
      run=function(ctx)
        if type(ctx.changeStage)~="function" then return base.run(ctx) end
        local down=ctx.changeStage(ctx.target,"accuracy",-2,true) or {}
        local up=ctx.changeStage(ctx.user,"evasion",1,false) or {}
        local messages={}
        for _,m in ipairs(down) do messages[#messages+1]=m end
        for _,m in ipairs(up) do messages[#messages+1]=m end
        if down.failed and up.failed then messages.failed=true end
        return messages
      end
    }
    local m=entry.def
    m.power=0;m.category="status";m.effect="CPB_FLASH_EFFECT"
  end

  -- Modern partial traps are a separate transient battle state, never
  -- the native Gen-1 action-lock flag. Only voluntary switch/run is barred.
  local trapMoves={bind=true,wrap=true,firespin=true,clamp=true}
  local function trapBattle(b)
    return b and not b.demo and not b.safari and (b.kind=="wild" or b.kind=="trainer")
  end
  local function liveTrap(b,target)
    local traps=b and b.cpbPartialTraps
    local t=traps and target and traps[target]
    if not t then return end
    if t.turns<=0 or not target.mon or target.mon.hp<=0 or
       (target~=b.player and target~=b.enemy) or
       (t.source~=b.player and t.source~=b.enemy) or
       not t.source.mon or t.source.mon.hp<=0 then
      traps[target]=nil;return
    end
    return t
  end
  local function trapName(b)
    return tostring(b and (b.name or (b.mon and (b.mon.nickname or b.mon.species))) or "POKEMON")
  end
  local function blockTrapChoice(b)
    b.phase="messages";b.afterQueue="menu"
    if b.say then b:say(trapName(b.player).." IS TRAPPED!") end
  end
  local function trapFallbackAction(b)
    local AI=native("src.battle.TrainerAI")
    if AI and type(AI.chooseMove)=="function" then return AI.chooseMove(b.enemy,b.rng,b) end
  end
  local function attachPartialTrap(b)
    if not trapBattle(b) or b.cpbPartialTrapInstalled or type(b.tickTokens)~="function" then return false end
    b.cpbPartialTrapInstalled=true;b.cpbPartialTraps={}
    local tick=b.tickTokens
    b.tickTokens=function(self,...)
      local result=tick(self,...)
      if self.result then return result end
      for _,target in ipairs({self.player,self.enemy}) do
        local t=liveTrap(self,target)
        if t and not target.faintQueued then
          local mon=target.mon;local hp=mon.stats and tonumber(mon.stats.hp)
          if hp and hp>0 then
            local damage=math.min(mon.hp,math.max(1,math.floor(hp/8)))
            mon.hp=mon.hp-damage;t.turns=t.turns-1
            if self.sayNext then self:sayNext(trapName(target).." IS HURT BY "..t.move:gsub("_"," ").."!") end
            if damage>0 and self.drainNext then self:drainNext(target,mon.hp) end
            if mon.hp<=0 then
              self.cpbPartialTraps[target]=nil
              if self.onFaint then self:onFaint(target) end
            elseif t.turns<=0 then
              self.cpbPartialTraps[target]=nil
              if self.sayNext then self:sayNext(trapName(target).." WAS FREED!") end
            end
          end
        end
      end
      return result
    end
    local run=b.tryRun
    if type(run)=="function" then b.tryRun=function(self,...)
      if liveTrap(self,self.player) then return blockTrapChoice(self) end
      return run(self,...)
    end end
    local roll=b.runRoll
    if type(roll)=="function" then b.runRoll=function(self,...)
      if liveTrap(self,self.player) then return false end
      return roll(self,...)
    end end
    local switch=b.resolveSwitch
    if type(switch)=="function" then b.resolveSwitch=function(self,mon,...)
      if liveTrap(self,self.player) then return blockTrapChoice(self) end
      return switch(self,mon,...)
    end end
    local ai=b.trainerAIAction
    if type(ai)=="function" then b.trainerAIAction=function(self,...)
      local a=ai(self,...)
      if a and a.special=="aiSwitch" and liveTrap(self,self.enemy) then return nil end
      return a
    end end
    local enemy=b.enemyAction
    if type(enemy)=="function" then b.enemyAction=function(self,...)
      local a=enemy(self,...)
      if a and a.special=="aiSwitch" and liveTrap(self,self.enemy) then return trapFallbackAction(self) end
      return a
    end end
    local execute=b.executeAction
    if type(execute)=="function" then b.executeAction=function(self,user,target,a,...)
      if a and a.special=="aiSwitch" and liveTrap(self,user) then a=trapFallbackAction(self) end
      return execute(self,user,target,a,...)
    end end
    return true
  end
  local function installPartialTrap(d)
    local effects=d.move_effects
    local r=effects and effects.TRAPPING_EFFECT
    if r and type(r.afterDamage)=="function" then
      -- A successful original hit starts a four/five-turn residual.
      -- Never touch Hyper Beam recharge, lock the attacker or lock the victim's actions.
      local originalAfter,originalBefore=r.afterDamage,r.beforeAccuracy
      r.beforeAccuracy=function(ctx)
        if not (trapBattle(ctx.battle) and trapMoves[canonical(ctx.move and ctx.move.id)]) and originalBefore then
          return originalBefore(ctx)
        end
      end
      r.afterDamage=function(ctx,total)
        local b,target,user=ctx.battle,ctx.target,ctx.user
        local id=ctx.move and ctx.move.id
        if not (trapBattle(b) and trapMoves[canonical(id)]) then return originalAfter(ctx,total) end
        if not b.cpbPartialTrapInstalled and not attachPartialTrap(b) then return originalAfter(ctx,total) end
        if not target or not user or not target.mon or target.mon.hp<=0 or
           target.substituteHP or ctx.brokeSub or (tonumber(total) or 0)<=0 or liveTrap(b,target) then return end
        b.cpbPartialTraps[target]={source=user,turns=ctx.rng(4,5),move=id}
        if b.sayNext then b:sayNext(trapName(target).." WAS TRAPPED!") end
      end
    end
    local escape=effects and effects.SWITCH_AND_TELEPORT_EFFECT
    if escape and type(escape.perform)=="function" then
      local base=escape.perform
      escape.perform=function(ctx)
        if ctx.move and canonical(ctx.move.id)=="teleport" and liveTrap(ctx.battle,ctx.user) then
          if ctx.battle.cancelMoveAnim then ctx.battle:cancelMoveAnim() end
          if ctx.say then ctx.say(trapName(ctx.user).." IS TRAPPED!") end
          return
        end
        return base(ctx)
      end
    end
  end
  local function installMoveBalance(g)
    local d=g and g.data
    if not d or not d.moves or not d.pokemon then return end
    modernMachineCompatibility(d)
    if balancedData[d] then return end
    balancedData[d]=true
    modernMoveValues(d)
    modernTypeChart(d)
    installPartialTrap(d)
    installSandAttack(d)
    installFlashBalance(d)
    if cpViola then
      local index=nativeMoveIndex(d)
      for id,power in pairs({cut=60,nightshade=65,dragonrage=60,sonicboom=50,seismictoss=65,psywave=60,sandattack=20,lick=25,leechlife=35,absorb=30,megadrain=50,twineedle=30,bind=20,wrap=20,firespin=20,clamp=20,razorwind=75}) do
        if index[id] and (tonumber(index[id].def.power) or 0)>0 then index[id].def.power=power end
      end
    end
    local charizard=d.pokemon.CHARIZARD
    if charizard and type(charizard.tmhm)=="table" and d.moves.FLY then
      local found=false;for _,id in ipairs(charizard.tmhm) do if id=="FLY" then found=true;break end end
      if not found then charizard.tmhm[#charizard.tmhm+1]="FLY" end
    end
    -- Reuse the native Seed residual for healing, KO handling and text.
    -- Doubling the max-HP operand gives floor(maxHP/8) with its own minimum
    -- damage of 1. Remove Toxic from this one calculation so it cannot
    -- multiply or advance the seed tick. Restore all temporary inputs.
    local Status=native("src.battle.Status")
    if Status and type(Status.residualSeed)=="function" then
      local state=Status.cpSeedBalanceV1
      if not state then
        state={data=setmetatable({}, {__mode="k"}),base=Status.residualSeed}
        Status.cpSeedBalanceV1=state
        Status.residualSeed=function(battler,opponent,battle)
          local mon=battler and battler.mon
          if not (battle and not battle.demo and battle.kind~="link" and state.data[battle.data]
             and battler.leechSeeded and mon and mon.stats and type(mon.stats.hp)=="number") then
            return state.base(battler,opponent,battle)
          end
          local oldStats,oldCounter=mon.stats,battler.toxicCounter
          local stats=copied(oldStats);stats.hp=stats.hp*2
          mon.stats=stats;battler.toxicCounter=nil
          local ok,result=pcall(state.base,battler,opponent,battle)
          mon.stats=oldStats;battler.toxicCounter=oldCounter
          if not ok then error(result) end
          return result
        end
      end
      state.data[d]=true
    end
    -- Toxic changes only the badly-poisoned residual; ordinary poison
    -- and burn are left alone. Preserve the native poison message.
    local poison=d.statuses and d.statuses.PSN
    if poison and type(poison.residual)=="function" then
      local base=poison.residual
      poison.residual=function(battler,opponent,battle)
        local mon=battler and battler.mon
        if not (battle and not battle.demo and battle.kind~="link" and battler.toxicCounter
            and mon and mon.stats and type(mon.stats.hp)=="number") then return base(battler,opponent,battle) end
        local stats,counter=mon.stats,battler.toxicCounter
        local temp=copied(stats);temp.hp=temp.hp*2
        mon.stats=temp;battler.toxicCounter=1
        local ok,result=pcall(base,battler,opponent,battle)
        mon.stats=stats;battler.toxicCounter=counter
        if not ok then error(result) end
        return result
      end
    end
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
    if type(b.ruleset)=="table" then
      b.ruleset=copied(b.ruleset)
      b.ruleset.focusEnergyBug=false
      if c.badges~="full" then b.ruleset.badgeBoostReapplyBug=false end
      if c.pp=="finite" then b.ruleset.enemyUnlimitedPP=false end
    end
    applyBadge(b,c); trainEnemy(b,c,badges,wins,q,rematch); tuneAI(b,c,q);attachPartialTrap(b)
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
  -- Tutor menus use the existing party and list screens. No item or
  -- species creation, and the decision is revalidated before the write.
  local function tutorUnlocked(g,kind)
    local save=g and g.save
    if not save then return false end
    local flags=save.flags or {}
    if kind=="punch" then return flags["mod:cpb_special_dojo_won"]==true end
    return kind=="egg" and (moduleState()>0 or #(save.hallOfFame or {})>0 or flags.EVENT_BEAT_CHAMPION_RIVAL==true)
  end
  local function tutorRows(g,mon,kind)
    local out,known={},{}
    if not mon or type(mon.moves)~="table" or not g.data or not tutorUnlocked(g,kind) then return out end
    for _,m in ipairs(mon.moves) do known[canonical(m.id)]=true end
    local src=kind=="punch" and Modern.dojo or Modern.egg
    local index=nativeMoveIndex(g.data)
    local function add(key,onlyFighting)
      key=canonical(key)
      local entry=index[key]
      if entry and not known[key] and (tonumber(entry.def.pp) or 0)>0
          and (not onlyFighting or entry.def.type=="FIGHTING") then
        known[key]=true
        out[#out+1]={label=tostring(entry.def.name or entry.id:gsub("_"," ")),value=entry.id}
      end
    end
    for _,key in ipairs(src[canonical(mon.species)] or {}) do add(key,false) end
    if kind=="punch" then
      local def=g.data.pokemon and g.data.pokemon[mon.species]
      if def then
        for _,row in ipairs(def.learnset or {}) do if type(row)=="table" and type(row.move)=="string" then add(row.move,true) end end
        for _,move in ipairs(def.tmhm or {}) do if type(move)=="string" then add(move,true) end end
      end
    end
    return out
  end
  local function partyHas(save,mon)
    for _,m in ipairs(save and save.party or {}) do if m==mon then return true end end
    return false
  end
  local function tutorCommit(g,save,mon,kind,move,slot,old)
    if not g or g.save~=save or not partyHas(save,mon) or not tutorUnlocked(g,kind)
       or type(mon.moves)~="table" or slot<1 or slot>4
       or mon.moves[slot]~=old or (not old and slot~=#mon.moves+1) then return false,"PARTY CHANGED. TRY AGAIN." end
    local def
    for _,r in ipairs(tutorRows(g,mon,kind)) do if r.value==move then def=g.data.moves[move];break end end
    if not def then return false,"MOVE IS NOT AVAILABLE." end
    -- CP field moves also recognize stored HMs. Tutor permits replacing any move.
    local pp=old and math.min(math.max(0,tonumber(old.pp) or 0),def.pp) or def.pp
    mon.moves[slot]={id=move,pp=pp}
    return true,tostring(def.name or move:gsub("_"," ")).." LEARNED!"
  end
  local function openTutor(g,kind)
    if not tutorUnlocked(g,kind) then return false end
    local Party=native("src.ui.PartyMenu")
    local List=native("src.ui.ListMenu")
    if not Party or type(Party.new)~="function" or not List or type(List.new)~="function" or not g.stack then
      notify(g,"MOVE TUTOR UNAVAILABLE.");return false
    end
    if #(g.save.party or {})==0 then notify(g,"YOU HAVE NO POKEMON.");return true end
    local save=g.save
    local function pushList(title,rows,onChoose)
      local list=List.new(g,title,rows,{kind="cp_move_tutor",pageJump=true,wrap=true,onChoose=onChoose})
      if list then list.screenId=list.screenId or "ListMenu";g.stack:push(list) end
    end
    local function chooseMon(mon)
      if g.save~=save or not partyHas(save,mon) then return end
      local moves=tutorRows(g,mon,kind)
      if #moves==0 then notify(g,"NO ELIGIBLE MOVES FOR THAT POKEMON.");return end
      pushList(kind=="punch" and "DOJO MOVE TUTOR" or "EGG MOVE TUTOR",moves,function(row,list)
        if not row or not row.value then return end
        list:close()
        local move=row.value
        local function confirm(slot,old)
          local name=row.label
          local prompt=old and ("REPLACE "..tostring(old.id):gsub("_"," ").." WITH "..name.."?") or ("LEARN "..name.."?")
          notify(g,prompt,nil,function(yes)
            if not yes then return end
            local _,msg=tutorCommit(g,save,mon,kind,move,slot,old)
            notify(g,msg)
          end)
        end
        if #mon.moves<4 then confirm(#mon.moves+1,nil);return end
        local replace={}
        for i,m in ipairs(mon.moves) do
          local def=g.data.moves[m.id]
          replace[#replace+1]={label=tostring(def and def.name or m.id:gsub("_"," ")),value=i,old=m}
        end
        pushList("FORGET MOVE",replace,function(choice,picker)
          if not choice then return end
          picker:close();confirm(choice.value,choice.old)
        end)
      end)
    end
    local party=Party.new(g,{pickOnly=true,onSwitch=chooseMon})
    if not party then return false end
    party.screenId=party.screenId or "PartyMenu";g.stack:push(party)
    return true
  end
  local eggTutorText="CPB_INDIGO_EGG_TUTOR"
  local tutorRetries=setmetatable({}, {__mode="k"})
  local function tutorCell(ow)
    local map=ow and ow.map
    local w,h=map and map.widthCells,map and map.heightCells
    if not (w and h and map.isWalkableCell and map.def and w*h<=10000) then return end
    local blocked,protected={},{}
    local function key(x,y)return y*w+x end
    local function mark(o,set) if type(o.x)=="number" and type(o.y)=="number" then set[key(o.x,o.y)]=true end end
    for _,o in ipairs(map.def.objects or {}) do mark(o,blocked) end
    for _,o in ipairs(map.def.warps or {}) do mark(o,protected) end
    for _,o in ipairs(map.def.signs or {}) do mark(o,protected) end
    for _,n in ipairs(ow.npcs or {}) do if type(n.cellX)=="number" and type(n.cellY)=="number" then blocked[key(n.cellX,n.cellY)]=true end end
    local player=ow.player or {};local px,py=player.cellX,player.cellY
    local dirs={{1,0},{-1,0},{0,1},{0,-1}}
    local function valid(x,y)
      return x>=0 and x<w and y>=0 and y<h and not blocked[key(x,y)] and map:isWalkableCell(x,y)
    end
    local function around(x,y,excluded)
      local out={}
      for _,d in ipairs(dirs) do
        local a,z=x+d[1],y+d[2];local k=key(a,z)
        if valid(a,z) and k~=excluded then out[#out+1]={a,z} end
      end
      return out
    end
    local function reach(x,y,excluded)
      local seen={[key(x,y)]=true};local q={{x,y}};local i=1
      while i<=#q do local v=q[i];i=i+1
        for _,p in ipairs(around(v[1],v[2],excluded)) do local k=key(p[1],p[2]);if not seen[k] then seen[k]=true;q[#q+1]=p end end
      end
      return seen
    end
    if type(px)~="number" or type(py)~="number" or not valid(px,py) then return end
    local reachable=reach(px,py)
    local soleApproach={}
    for _,o in ipairs(map.def.objects or {}) do
      if type(o.x)=="number" and type(o.y)=="number" then
        local a=around(o.x,o.y);if #a==1 then soleApproach[key(a[1][1],a[1][2])]=true end
      end
    end
    for y=1,h-2 do for x=1,w-2 do
      local k=key(x,y)
      local near=false
      for dx=-1,1 do for dy=-1,1 do if protected[key(x+dx,y+dy)] then near=true end end end
      if valid(x,y) and reachable[k] and not protected[k] and not near and not soleApproach[k]
        and not (x==px and y==py) and not (player.targetX==x and player.targetY==y)
        and not (map.isWaterCell and map:isWaterCell(x,y)) and not (map.isCounterCell and map:isCounterCell(x,y))
        and not (map.isGrassCell and map:isGrassCell(x,y)) and not (ow.npcAtCell and ow:npcAtCell(x,y)) then
        local adjacent=around(x,y)
        if #adjacent>0 and #adjacent<4 then
          local after=reach(px,py,k);local connected=true
          for node in pairs(reachable) do if node~=k and not after[node] then connected=false;break end end
          if connected then return x,y end
        end
      end
    end end
  end
  local function ensureEggTutor(g)
    local ow=g and g.overworld;local map=ow and ow.map
    if not map or not map.def or map.id~="INDIGO_PLATEAU_LOBBY" or not tutorUnlocked(g,"egg")
      or not g.stack or g.stack:top()~=ow or not mod.world or not mod.world.spawnNpc or not g.data or not g.data.sprites then return end
    for _,o in ipairs(map.def.objects or {}) do if o.text==eggTutorText then return end end
    for _,n in ipairs(ow.npcs or {}) do if n.def and n.def.text==eggTutorText then return end end
    if ow.player and ow.player.moving or ow.runner and ow.runner.isRunning and ow.runner:isRunning() then return end
    if (tutorRetries[map] or 0)>0 then tutorRetries[map]=tutorRetries[map]-1;return end
    tutorRetries[map]=60
    local sprite
    for _,id in ipairs({"SPRITE_COOLTRAINER_M","SPRITE_SCIENTIST","SPRITE_HIKER","SPRITE_GENTLEMAN"}) do if g.data.sprites[id] then sprite=id;break end end
    if not sprite then return end
    local x,y=tutorCell(ow)
    if not x then return end
    local ok,npc=pcall(function() return mod.world:spawnNpc(map.id,{x=x,y=y,sprite=sprite,movement="STAY",range="DOWN",text=eggTutorText,passable=false}) end)
    if ok and npc and mod.world.npc then pcall(function() local h=mod.world:npc(map.id,npc);if h and h.setPassable then h:setPassable(false) end end) end
  end
  local fieldPoisonWrapped=setmetatable({}, {__mode="k"})
  local function installFieldPoison(g)
    local ow=g and g.overworld
    if not ow or fieldPoisonWrapped[ow] or type(ow.applyFieldPoison)~="function" then return end
    fieldPoisonWrapped[ow]=true
    local original=ow.applyFieldPoison
    ow.applyFieldPoison=function(self,...)
      local save=g.save
      if not save or not save.party then return original(self,...) end
      local Defaults=native("src.world.FieldDefaults")
      local damage,interval=1,4
      if Defaults and type(Defaults.world)=="function" then
        damage=tonumber(Defaults.world(g.data,"poisonDamage")) or damage
        interval=tonumber(Defaults.world(g.data,"poisonStepInterval")) or interval
      end
      if damage<=0 or interval<1 or ((save.poisonSteps or 0)+1)%interval~=0 then return original(self,...) end
      -- Bump only the native tick's at-risk targets to damage+1 for the
      -- synchronous call. Native effects run, but no faint/happiness/blackout
      -- side effect is triggered. The resulting HP is exactly one.
      local guarded={}
      for _,mon in ipairs(save.party) do
        if mon.status=="PSN" and type(mon.hp)=="number" and mon.hp>0 and mon.hp<=damage then
          guarded[#guarded+1]={mon=mon,hp=mon.hp};mon.hp=damage+1
        end
      end
      local ok,result=pcall(original,self,...)
      for _,r in ipairs(guarded) do r.mon.hp=ok and math.min(r.hp,math.max(1,r.mon.hp)) or r.hp end
      if not ok then error(result) end
      return result
    end
  end
  if mod.exports then
    mod.exports.tutorUnlocked=tutorUnlocked
    mod.exports.tutorRows=tutorRows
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
  register("events","game.ready",function(ev) registerBridge(ev and ev.game);installMoveBalance(ev and ev.game);installFieldPoison(ev and ev.game);log("ready") end)
  register("hooks","input.step",function(next,g,dt) registerBridge(g);installMoveBalance(g);installFieldPoison(g);ensureEggTutor(g);return next(g,dt) end)
  register("events","save.loaded",function() nuz.resetRuntime();active=setmetatable({}, {__mode="k"}); pending=nil; lastHallEntry=nil; championPending=nil; hallBefore=nil end)
  register("events","save.created",function() nuz.resetRuntime();local seed=nativeOption("nuz_new_game","off");if seed~="off" then nuz.set("mode",seed) end;active=setmetatable({}, {__mode="k"}); pending=nil; lastHallEntry=nil; championPending=nil; hallBefore=nil end)
  register("events","battle.started",begin)
  register("events","battle.started",function(ev) nuz.begin(ev and ev.battle) end)
  register("events","battle.fainted",nuz.fainted)
  register("events","battle.battler_switched",function(ev) nuz.switched(ev and ev.battle) end)
  register("events","pokemon.caught",nuz.caught)
  register("events","battle.ended",nuz.finish)
  -- Native capture award uses the SAME awardExp path as a KO, before
  -- adding the caught Pokémon. Keep Safari/demo/link out: no combatant.
  -- The native event is emitted after storing the exact same mon in the
  -- party or PC box. Heal that instance, never the player's whole team.
  register("events","pokemon.caught",function(ev)
    if not ev or not ev.mon or not ev.battle or ev.battle.demo
      or (ev.destination~="party" and ev.destination~="box")
      or option("catch_heal","on")~="on" then return end
    local ok,Pokemon=pcall(require,"src.pokemon.Pokemon")
    if ok and type(Pokemon.heal)=="function" and ev.mon.stats and ev.mon.moves then
      Pokemon.heal(ev.mon);ev.mon.sleepTurns=nil
    end
  end)
  register("hooks","battle.catch_exp",function(next,ctx)
    local b=ctx and ctx.battle
    if b and b.kind=="wild" and not b.safari and not b.demo
      and b.player and b.player.mon and option("catch_exp","on")=="on" then return true end
    return next(ctx)
  end)
  register("hooks","battle.caught_marker_visible",function(next,b)
    if b and not b.demo and option("caught_marker","on")=="on" then return true end
    return next(b)
  end)
  -- Draw only inside the unused left half of the level/status row of the
  -- native player HUD, after the normal HUD draw. Growth is engine-owned.
  local xpWrapped=setmetatable({},{__mode="k"})
  local function xpProgress(b)
    local mon=b and b.player and b.player.mon
    local data=b and b.data
    local def=data and data.pokemon and mon and data.pokemon[mon.species]
    if not def or type(mon.level)~="number" or type(mon.exp)~="number" then return end
    local cap=data.constants and data.constants.levelCap or 100
    if mon.level>=cap then return 1 end
    local ok,Growth=pcall(require,"src.pokemon.Growth")
    if not ok or type(Growth.expForLevel)~="function" then return end
    local success,low,high=pcall(function()
      return Growth.expForLevel(def.growthRate,mon.level,data.growth_rates),
        Growth.expForLevel(def.growthRate,mon.level+1,data.growth_rates)
    end)
    if not success or type(low)~="number" or type(high)~="number" or high<=low then return end
    return clamp((mon.exp-low)/(high-low),0,1)
  end
  register("events","battle.started",function(ev)
    local b=ev and ev.battle
    if not b or xpWrapped[b] or type(b.drawHUDs)~="function" then return end
    xpWrapped[b]=true
    local base=b.drawHUDs
    b.drawHUDs=function(self,slide,...)
      base(self,slide,...)
      if option("xp_bar","on")~="on" or self.fieldCleared or self.safari or self.demo
        or self.showPlayerBack or slide~=0 or not self.player or self.player.fainted
        or type(self.statusHUDVisible)~="function" or not self:statusHUDVisible()
        or not (love and love.graphics) then return end
      local ratio=xpProgress(self);if ratio==nil then return end
      local g=love.graphics
      g.push("all")
      g.setColor(.15,.15,.15,1);g.rectangle("fill",80,66,30,4)
      g.setColor(.88,.88,.88,1);g.rectangle("fill",81,67,28,2)
      local w=math.floor(28*ratio+.5)
      if w>0 then g.setColor(.35,.35,.35,1);g.rectangle("fill",81,67,w,2) end
      g.pop()
    end
  end)

  register("events","battle.battler_switched",function(ev) local b=ev.battle; if active[b] then applyBadge(b,active[b]) end end)
  register("events","battle.ended",function(ev)
    local b=ev and ev.battle
    if not b then return end
    if b.kind=="trainer" and ev.result=="win" and not b.cpbRematch and not b.demo and not firstVictoryRecorded[b] then
      local origin=b.checkpointOrigin
      local g=b.game or activeGame
      if origin and origin.kind=="trainer_encounter" and regular[origin.trainerClass]
        and type(origin.map)=="string" and type(origin.npcId)=="string"
        and origin.npcId:sub(1,#origin.map+5)==origin.map.."_obj_"
        and g and g==activeGame and g.save then
        firstVictoryRecorded[b]=true;recordRematchVictory(origin.npcId)
      end
    end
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
  register("hooks","catch.rate",function(next,ball,mon,def,ctx)
    local b=ctx and ctx.battle
    if b and b.kind=="wild" and trapBattle(b) and b.enemy and (mon==b.enemy.mon or mon==b.enemy) then
      local t=liveTrap(b,b.enemy)
      local rate=ctx.rateOverride or (def and def.catchRate)
      local factor=(t and t.source==b.player) and (cpViola and 1.25 or 1.5) or 1
      local status=b.enemy.mon and b.enemy.mon.status
      if status=="PSN" or status=="TOX" or status=="TOXIC" then if cpViola then factor=math.max(factor,1.15) else factor=factor*1.25 end end
      if factor>1 and type(rate)=="number" then
        local c=copied(ctx);c.rateOverride=math.min(255,math.floor(rate*factor))
        return next(ball,mon,def,c)
      end
    end
    return next(ball,mon,def,ctx)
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
    local ok,why=nuz.item(b,itemId(id),target)
    if not ok then notify(g,why);return nil end
    if b and id=="POKE_DOLL" and liveTrap(b,b.player) then notify(g,"YOUR POKEMON IS TRAPPED!");return end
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
    local g=activeGame
    local spec=specialSpec(ow,npc)
    if g and g.overworld==ow and g.stack and g.stack:top()==ow and npc and npc.def and ow.map then
      if npc.def.text==eggTutorText and ow.map.id=="INDIGO_PLATEAU_LOBBY" then
        if tutorUnlocked(g,"egg") then openTutor(g,"egg") else notify(g,"WIN THE POKEMON LEAGUE FIRST.") end
        return
      elseif spec and spec.id=="dojo" and tutorUnlocked(g,"punch") and specialStatus(g,spec)=="complete" then
        if openTutor(g,"punch") then return end
        return next()
      end
    end
    if not canRematch(ow,npc) then return next() end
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
    mod.exports.nuzlocke=nuz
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
