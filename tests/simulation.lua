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

-- Standalone panel uses virtual key codes and the same transactions as GameUI.
local drawn={}
vise.ui={viewport_size=function() return 1280,720 end,
    draw_rect=function() end,
    draw_text=function(_,_,s) table.insert(drawn,s) end}
local function press(k,want)
    drawn={}
    step(k)
    local screen=table.concat(drawn," / ")
    if want then assert(screen:find(want,1,true),want.." missing in "..screen) end
end
local enter,down,back,up=13,40,8,38
x=0 balance=1000
press("P") press(nil,"Mes logements")
press(enter) press(nil,"Porte")
press(enter) press(nil,"Louer")
press(enter) press(nil,">  Annuler")
press(enter) assert(balance==1000)
press(enter) press(down,">  Confirmer")
x=10 press(enter) assert(balance==1000)
press(nil,"[Verrouille] Louer")
x=0 press(nil) press(enter) press(down) press(enter)
assert(balance==850 and data.due1==data.hours+168)
press("P") press(enter) press(down) press(enter)
press(nil,"[Verrouille] Dormir")
press(enter) assert(not hash)
x=5 press(nil) press(enter) assert(hash==0xCCB80502)
press("P") press(nil,"Interrompre") press(down) press(enter) assert(not hash)
x=50 press("P") press(down) press(enter) press(enter)
press(up) press(up,">  Enregistrer ma position") press(enter)
press(down) press(enter)
assert(data["2_1"].x==50)
press(back) press(back) press(back)
step() assert(labels)
vise.input.pad_is_down=function(k) return k=="LB" end
vise.input.pad_just_pressed=function(k) return key==k end
press("DPAD_RIGHT") press(nil,"Mes logements")
press("A") press("DPAD_DOWN",">  Lit")
press("B") press(nil,"Mes logements")
mission=true press(nil) mission=false press(nil) assert(#drawn==0)
print("OK: keyboard, controller, placement, proximity, transaction cancellation, task interruption, mission exit")

-- No overlay, or a zero-size viewport. Simulate VISE's optional native list.
local choices,event,row,extension
package.loaded.list_menu_helpers={
    open=function(items) assert(#items<=12) choices=items return true end,
    close=function() choices=nil end,
    update=function()
        local e,r=event,row
        event,row=nil,nil
        return e,r
    end
}
vise.menu={sync=true,poll_cmd=true}
package.loaded.menu_bridge={new=function()
    return {add_menu=function() return {add_action=function(_,id,_,_,cb)
        if id=="open" then extension=cb end
    end} end,sync=function() return true end,poll=function() end}
end}
vise.ui=nil
loadmod()
step("P") step() assert(choices[1]:find("Cabane"))
event,row="picked",2 step() step() assert(choices[1]=="Porte")
event="back" step() step() assert(choices[1]:find("Cabane"))
step("P") assert(not choices)
vise.ui={viewport_size=function() return 0,0 end,draw_rect=function() end,draw_text=function() end}
step(80) step() assert(choices) step(80)
vise.input.pad_is_down=function(k) return k=="DPAD_RIGHT" end
step("LB") step() assert(choices)
mission=true step() assert(not choices)
mission=false
extension() step() step() assert(choices)
step("F10") assert(not choices)
vise.native.call=function(n,...)
    if n=="CLOCK::GET_CLOCK_HOURS" then error("clock unavailable",0) end
    return call(n,...)
end
loadmod() step("F10") step() assert(choices)
step("P") assert(not choices)
print("OK: native list, missing overlay, zero viewport, VK_P, reversed combo, Extensions, F10, clock error")

-- Underground integration: use real menu callbacks and simulated GameUI groups.
vise.native.call=call
data={hours=0}
x=100
balance=0
loadmod()
local function pick(label)
    step()
    for n,v in ipairs(choices or {}) do
        if v:find(label,1,true) then event,row="picked",n step() return end
    end
    error("Missing "..label.." in "..table.concat(choices or {},"|"))
end
step("F11") pick("Zones et") pick("Placer Zone") pick("Placer ici")
assert(data.zone1.x==100)
x=200 pick("Receleur : Cypress") pick("Placer Cypress") pick("Placer ici")
assert(data.buyer1.x==200)
step("F11")
x=300
step("F11") pick("Creer") pick("1 / Nouveau")
pick("Textes") pick("Titre") pick("Tout effacer") pick("abcdef") pick("a")
pick("Valider : a") step() event="back" step()
pick("Horaire") pick("Enregistrer")
assert(data.story1[1]=="a" and data.story1[8]==2)
pick("1 / a") pick("Tester ici")
choose("Examiner") choose("Garder")
assert(not data.cargo1 and not data.nextEvent and balance==0)
-- Make the last eligible card win and trigger a roll immediately on next tick.
local rand=math.random
math.random=function(n) return n==100 and 1 or n end
loadmod() x=100
choose("Examiner") choose("Garder")
assert(data.cargo1==1 and data.locals==-1 and data.nextEvent==3)
loadmod() step() assert(not labels)
x=200 choose("Vendre") choose("Annuler")
assert(data.cargo1==1 and balance==0)
choose("Vendre") failWrite=true choose("Vendre 1")
assert(data.pending and balance==172)
failWrite=false loadmod() step("F5") step("F5")
assert(data.rep1==1 and data.cargo1==0 and balance==172)
x=100 loadmod() step()
for n=1,3 do hour=(hour+1)%24 step() end
for n=1,12 do step() end
choose("Examiner")
step() step()
assert(labels and #labels==3)
slot=2 step() slot=nil
assert(data.locals==1 and balance>172)
math.random=rand
print("OK: zone, buyer, custom title, preview, cooldown, stock, sale recovery, reputation, help")

-- Tracked actors: late completion during a mission must be released.
local live,requested,deleted,released,waiting,protected=true,0,0,0,true,false
buffer={fromstring=function(s) return s end}
vise.native.handle_valid=function(h) return h=="player" or h=="npc" end
vise.native.call=function(n,s,a,...)
    if n=="STREAMING::IS_MODEL_IN_CDIMAGE" or n=="STREAMING::IS_MODEL_A_PED" then return true end
    if n=="VISE::_CREATE_PED_TRACKED" then requested=requested+1 live=true return 12 end
    if n=="VISE::_CREATE_RESULT" then if waiting then return 1 end return 2,"npc" end
    if n=="VISE::_CREATE_RELEASE" then released=released+1 return end
    if n=="ENTITY::DOES_ENTITY_EXIST" and a=="npc" then return live end
    if n=="ENTITY::GET_ENTITY_MODEL" then return "0x54F0EEC696D2072B" end
    if n=="PED::IS_PED_A_PLAYER" and a=="npc" then return protected end
    if n=="ENTITY::DELETE_ENTITY" then assert(a=="npc" and not protected) deleted=deleted+1 live=false return end
    return call(n,s,a,...)
end
loadmod() x=210 step() step() assert(requested==1)
mission=true waiting=false step() assert(deleted==1 and released==1)
mission=false protected=true step() step() step()
assert(deleted==1 and released==2)
print("OK: late spawn cleanup and protected actor")

-- Sweep every weighted roll across a daytime and a nighttime pool.
vise.native.call=call
local titles={}
vise.gameui.group=function(title,l)
    labels=l
    if l[1]=="Examiner" then titles[title]=true end
    return 1
end
mission=false x=100
for _,time in ipairs({12,23}) do
    hour=time
    local maxRoll=1
    local roll=1
    while roll<=maxRoll do
        math.random=function(n) if n==100 then return 1 end maxRoll=n return roll end
        data={hours=0,zone1={x=x,y=0,z=0}}
        loadmod() step()
        if labels and labels[1]=="Lire la note" then choose("Continuer sans lire") step() step() end
        assert(labels and labels[1]=="Examiner")
        choose("Examiner")
        step() step() assert(labels and #labels==3)
        slot=1 step() slot=nil
        local total=0
        for n=1,6 do total=total+(data["cargo"..n] or 0) end
        assert(total>=1 and total<=3 and data.nextEvent==3)
        roll=roll+1
    end
end
math.random=rand
local count=0
for _ in pairs(titles) do count=count+1 end
assert(count==15)
print("OK: 15 distinct encounters, all day and night rolls")

-- Edit a note, place it on the ground, read it, then reload the saved journal.
data={hours=0}
x=400 loadmod() step("F11")
pick("Ecrire ou placer") pick("2 / La glaciere") pick("1 / ...")
pick("abcdef") pick("b") pick("Valider : b")
pick("Enregistrer et placer") pick("Confirmer ici")
assert(data.lore2[1]=="b" and data.paper2.x==400)
choose("Lire la note") step() assert(choices[1]=="b")
pick("Refermer") assert(data.found2.lines[1]=="b")
x=480 loadmod() step("F11") pick("Carnet des") pick("2 / La glaciere")
step() assert(choices[1]=="b")
pick("Refermer") step("F11")
data={hours=0,zone1={x=x,y=0,z=0}}
math.random=function(n) return 1 end
hour=12 loadmod() step()
choose("Lire la note") step()
assert(choices[1]=="Le filet est encore dechire.")
pick("Refermer") choose("Examiner") choose("Garder")
assert(data.found1 and data.cargo1==1)
math.random=rand
print("OK: note editor, placement, reading, notebook reload and encounter continuation")
data={hours=0} loadmod() step("F11") pick("Ecrire ou placer") pick("2 / La glaciere") pick("1 / ...")
for _,k in ipairs({80,73,78,32,49,50,8,51}) do step(k) end
step() step()
pick("Valider : pin 13") pick("Enregistrer la note")
assert(data.lore2[1]=="pin 13")
print("OK: keyboard input including P, spaces, numbers and backspace")
