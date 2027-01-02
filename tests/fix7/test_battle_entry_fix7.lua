local store,opts,events,hooks={},{},{},{}
local mod={exports={},events={on=function(_,k,f)events[k]=events[k] or {};table.insert(events[k],f)end},
hooks={wrap=function(_,k,f)hooks[k]=hooks[k] or {};table.insert(hooks[k],f)end},
options={define=function()end,get=function(_,k)return opts[k]end,set=function(_,k,v)opts[k]=v end},
save={get=function(_,k,d)return store[k]==nil and d or store[k]end,set=function(_,k,v)store[k]=v end},
log={info=function()end},supports=function()return true end,ui={TextBox={new=function(_,msg)return {msg=msg}end}}}
local function emit(k,e)for _,f in ipairs(events[k] or {})do f(e)end end
assert(loadfile("main.lua"))()(mod)
local n=0;local function eq(a,b)n=n+1;assert(a==b,"assertion "..n..": "..tostring(a).." ~= "..tostring(b))end
opts.preset="no_badge_boost";local cfg=mod.exports.rules();eq(cfg.preset,"no_badge_boost");eq(cfg.badges,"off");eq(cfg.items,"heal");eq(cfg.stats,"progressive");eq(cfg.rematch,true);eq(cfg.pp,"native")
opts.preset="balanced";eq(mod.exports.rules().badges,"half")
local game={data={pokemon={}},save={inventory={},party={}},overworld={map={id="TEST"}},stack={push=function()end}}
emit("game.ready",{game=game});eq(game.cpEditionBridgeV1.battle.nuzlocke~=nil,true)
local challenge=game.cpEditionBridgeV1.battle.nuzlocke;eq(challenge.get("mode"),"off")
opts.nuz_new_game="classic";emit("save.created",{save=game.save});eq(challenge.get("mode"),"classic")
local b={kind="wild",game=game,player={mon={species="X",hp=10,level=5,nickname="XENON"}},enemy={mon={species="A"}}}
emit("battle.started",{battle=b});eq(challenge.get("area"),"USED")
emit("battle.ended",{battle=b,result="run"})
local b2={kind="wild",game=game,player=b.player,enemy={mon={species="B"}}}
emit("battle.started",{battle=b2});local call=hooks["item.use"][#hooks["item.use"]];local invoked=false
call(function()invoked=true end,game,b2,"POKE_BALL");eq(invoked,false)
challenge.set("mode","off");call(function()invoked=true end,game,b2,"POKE_BALL");eq(invoked,true)
print("PASS actual Battle entrypoint: "..n.." checks; No Badge Boost and opt-in native hooks")
