-- lua5.4 tests/simulation.lua from the repository root
local data,tick,key,x,slot,hour,balance,hash,labels
local failWrite,refuse,mission
x,hour,balance=0,12,30000
local function call(n,s,a,b,c)
    if n=="PLAYER::PLAYER_PED_ID" then return "player" end
    if n=="ENTITY::DOES_ENTITY_EXIST" or n=="CAMERA::IS_SCREEN_FADED_IN" then return true end
    if n=="ENTITY::GET_ENTITY_COORDS" then return x,0,0 end
    if n=="CLOCK::GET_CLOCK_HOURS" then return hour end
    if n=="CLOCK::ADD_TO_CLOCK_TIME" then hour=(hour+a)%24 return end
    if n=="VISE::_ADD_CASH" then balance=balance+b return balance end
    if n=="TASK::TASK_START_SCENARIO_IN_PLACE_HASH" then if not refuse then hash=b end return end
    if n=="PED::IS_PED_USING_SCENARIO_HASH" then return hash==b end
    if n=="TASK::CLEAR_PED_TASKS" then hash=nil return end
    return false
end
vise={
    log=function(s) assert(not s:match("%.luau:%d+:"),s) end,
    on_tick=function(f) tick=f end,on_unload=function() end,
    storage={get=function() return data end,set=function(k,v)
        if failWrite and not v.pending and data and data.pending then return false end
        data=v return true
    end},
    native={call=call,available=function() return true end,resolve=function() return true end,handle_valid=function(h) return h=="player" end},
    input={just_pressed=function(k) return k==key end},
    gameui={group=function(t,l) assert(#l>0 and #l<=4) labels=l return 1 end,
        group_poll=function() if slot then labels=nil end return slot or 0 end,group_close=function() labels=nil return true end,
        mission_flag=function() return mission end}
}
local function loadmod() dofile("scripts/grassrivers_lifestyle.luau") end
local function step(k) key=k tick(1) key=nil end
local function choose(word)
    step() step()
    for i,label in ipairs(labels or {}) do
        if label:find(word,1,true) then slot=i step() slot=nil return end
    end
    error("Missing "..word)
end
loadmod()
step("F6") step("F3")
x=5 step("F2") step("F3")
x=10 step("F2") step("F3")
x=0 step("F6")
choose("Acheter") choose("Annuler") assert(balance==30000)
choose("Louer") choose("Confirmer") assert(balance==29850 and data.due1==168)
x=5 refuse=true
choose("Dormir 8") for i=1,7 do step() end assert(hour==12)
refuse=false
choose("Dormir 6") for i=1,4 do step() end assert(hour==12)
step() assert(hour==18)
for i=1,162 do hour=(hour+1)%24 step() end
assert(balance==29700 and data.due1==336)
x=0 choose("Acheter") failWrite=true choose("Confirmer")
assert(balance==14700 and data.pending)
failWrite=false loadmod() step() step("F5") step("F5")
assert(balance==14700 and data.own1 and not data.pending)
choose("Revendre") x=30 step() x=0 step() assert(data.own1)
choose("Revendre") choose("Confirmer") assert(balance==25200 and not data.own1)
balance=50 choose("Louer") choose("Confirmer") assert(balance==50 and data.due1==0)
step() mission=true step() assert(not labels)
print("OK: placement, contracts, sleep, renewal, recovery, cancellation, resale, low funds, mission")
mission=false balance=1000
choose("Louer") choose("Confirmer")
step("F6")
-- Boutique can be placed farther from home.
for i=1,9 do step("F2") end
x=125 step("F3") step("F6")
choose("provisions") choose("Confirmer") assert(data.raw1==3)
x=10 choose("Cuisiner") for i=1,6 do step() end
assert(data.raw1==2 and data.meal1==1)
choose("Manger") for i=1,4 do step() end
assert(data.meal1==0)
balance=20
for i=1,168 do hour=(hour+1)%24 step() end
assert(balance==20 and data.hours>=data.due1)
print("OK: shop, cooking, consumption, unpaid rent")
