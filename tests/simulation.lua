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
    log=function(s) assert(s:find("scenarios externes ignores",1,true) or not s:match("%.luau:%d+:"),s) end,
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
step("F11") pick("Zones et") pick("Deplacer Zone") pick("Placer ici")
assert(data.zone1.x==100)
x=200 pick("Receleur : Cypress") pick("Deplacer Cypress") pick("Placer ici")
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

-- No HUD, native list or menu bridge: use only the game's group prompts.
package.loaded.list_menu_helpers=nil
package.preload.list_menu_helpers=function() error("module missing",0) end
data={hours=0,due1=1,own2=true}
local initial=balance
loadmod() step()
choose("Ouvrir Underground") step() step()
assert(labels[1]:find("Ecrire"))
choose("Suivant") step() step() assert(labels[1]:find("Carnet"))
step("F10") hour=(hour+1)%24 step()
assert(data.due1==1 and data.own2 and balance==initial)
step("F10") step() assert(labels[1]:find("Ecrire"))
step("F10")
print("OK: startup prompt, GameUI fallback, F10 and no rent")
local hud={}
vise.ui={viewport_size=function() return 1920,1080 end,draw_rect=function() end,
    draw_text=function(_,_,s) table.insert(hud,s) end}
local function expectHud(k,want)
    hud={} step(k) step()
    assert(table.concat(hud,"|"):find(want,1,true),table.concat(hud,"|"))
end
loadmod()
expectHud("F11","Grassrivers Underground")
step("F11")
expectHud(122,"Zones et receleurs")
step("F11")
expectHud("P","Ecrire ou placer")
step("P")
vise.input.pad_is_down=function(k) return k=="LB" end
vise.input.pad_just_pressed=function(k) return key==k end
expectHud("DPAD_RIGHT","Inventaire")
step("F11")
vise.input.pad_just_pressed=nil
vise.input.pad_is_down=function() return true end
expectHud(nil,"Inventaire")
step("F11")
vise.input.pad_is_down=nil
mission=true
expectHud("F11","Mission en cours")
mission=false step()
vise.native.available=function() return false end
expectHud("P","Natives VISE indisponibles")
vise.native.available=function() return true end
step()
vise.storage.get=function() error("read failed",0) end
loadmod()
expectHud("F11","Stockage VISE indisponible")
print("OK: F11, numeric VK, P, pad edges, held combo, mission, native and storage diagnostics")
vise.storage.get=function() return data end
loadmod() step("F11") step() step("F10") step()
assert(labels[1]:find("Ecrire"))
step(40) step() assert(labels[1]:find("Carnet"))
step(13) step() assert(labels[1]:find("Aucune note"))
step(8) step() assert(labels[1]:find("Ecrire"))
step("F10") assert(not labels)
print("OK: switch to fallback, arrow navigation, enter, back and close")
loadmod() step("F11") step() expectHud(13,"Mes notes")
expectHud(8,"Grassrivers Underground")
print("OK: HUD submenu default row and back")

-- Load exactly the external module shipped with this version.
local external=dofile("scripts/lib/grassrivers_stories.luau")
package.loaded.grassrivers_stories=external
package.loaded.list_menu_helpers={
    open=function(items) choices=items return true end,
    close=function() choices=nil end,
    update=function() local e,r=event,row event,row=nil,nil return e,r end
}
vise.ui=nil
x=600 hour=12 balance=0 data={hours=0,story1={"legacy"}}
loadmod() step("F11") pick("externes (12)") pick("Test : Dimanche")
choose("Lire la note") step() assert(choices[1]:find("débranché"))
pick("Refermer") choose("Examiner") choose("Rendre")
assert(not data.done_ext_roy_june and not data.foundext_roy_june and balance==0)
math.random=function(n) return n==100 and 1 or n end
local function play(t,answer,result)
    hour=t data.hours=data.hours+4
    loadmod() step()
    choose("Continuer sans lire") choose("Examiner") choose(answer)
    assert(data.lastCard=="ext_roy_"..result)
end
data.zone1={x=x,y=0,z=0}
loadmod() step() choose("Lire la note") step() pick("Refermer")
choose("Examiner") choose("Garder la radio")
assert(data.done_ext_roy_radio==1 and data.foundext_roy_radio and data.story1[1]=="legacy")
play(22,"La confier","bande")
play(10,"Rendre les","june")
assert(data.done_ext_roy_june==2 and not data.done_ext_roy_silence)
data={hours=0,zone1={x=x,y=0,z=0},done_ext_roy_radio=2}
play(23,"Prendre la cassette","bande")
play(10,"Accepter la mallette","silence")
assert(data.done_ext_roy_silence==1 and not data.done_ext_roy_june)
math.random=rand
external.scenarios[1].zone=45
loadmod() step("F11") pick("externes (0)") pick("Aucun fichier valide")
print("OK: imported UTF-8 module, preview, notes, both endings, local slots and invalid data fallback")

-- Quest through the actual GPS and interaction endpoints. No manual placement.
external.scenarios[1].zone=nil
local y,z,target
vise.native.call=function(n,s,a,b,c)
    if n=="ENTITY::GET_ENTITY_COORDS" then return x,y,z end
    if n=="HUD::_SET_NEW_WAYPOINT_AT_COORD" then target={a,b,c} return end
    return call(n,s,a,b,c)
end
local function travel(label)
    target=nil
    step("F11") pick(label)
    assert(target,label)
    x,y,z=target[1],target[2],target[3]
    for i=1,10 do step() end
end
local function investigate(label,answer,i)
    travel(label)
    if i~=1 then choose("Lire la note") step() pick("Refermer") end
    choose("Examiner") choose(answer)
    assert(data["done_ext_serra_0"..i])
end
for ending=7,8 do
    x,y,z=0,0,0 hour=12 data={hours=0} loadmod()
    travel("GPS Cypress") assert(x==-6302.8 and labels[1]:find("Vendre"))
    travel("GPS Blackwater") assert(x==-3553.2 and labels[1]:find("Vendre"))
    travel("GPS : Note") assert(x==-2667.2)
    choose("Lire la note") step() pick("Refermer")
    assert(data.foundext_serra_01 and not data.done_ext_serra_01)
    loadmod() travel("Kingfishers") assert(labels[1]=="Voir le lieu")
    hour=22
    investigate("Kingfishers","Prévenir",1)
    investigate("Grassrivers Center","Écouter",2)
    investigate("Royal Bay","Montrer",3)
    investigate("Marshland","Comparer",4)
    investigate("Marina Building","Transmettre",5)
    investigate("Kingfishers",ending==7 and "Couper" or "Frapper",6)
    investigate(ending==7 and "Grassrivers Center" or "Cafe & Deli",ending==7 and "Rester" or "Reconduire",ending)
    assert(not data["done_ext_serra_0"..(15-ending)])
end
print("OK: default buyers, start note, reload, time gate, GPS on both quest routes")
