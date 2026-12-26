-- Grassrivers Lifestyle 0.3.1 | VISE Luau | Solo
local homes={
    {"Cabane sur pilotis",15000,150},
    {"Mobil-home",8000,80},
    {"Maison de pecheur",25000,250},
    {"Maison rurale",45000,400}
}
local spots={"Porte","Lit","Cuisine","Douche","Salon","Ponton","Feu","Invite","Parking","Boutique"}
local N=vise.native
local call=N.call
local selected,point=1,1
local cooldown,notice,ttl=0,"",0
local function log(s)
    vise.log("[Grassrivers] "..s)
    notice,ttl=s,4
end
local function copy(t)
    local r={}
    for k,v in pairs(t) do r[k]=v end
    return r
end
local state=vise.storage.get("homes1") or {hours=0}
local function save(d)
    local ok,written=pcall(vise.storage.set,"homes1",d)
    if ok and written==true then state=d return true end
    log("Echec de sauvegarde VISE")
    return false
end
local function change(patch)
    if state.pending then log("Transaction interrompue : voir README") return false end
    local d=copy(state)
    for k,v in pairs(patch) do d[k]=v end
    return save(d)
end
local function cash(delta)
    if not vise.native.resolve("VISE::_ADD_CASH") then return nil end
    local ok,n=pcall(vise.native.call,"VISE::_ADD_CASH","u32,i64->i64",0x96F2DE61,delta)
    if ok and type(n)=="number" and n>=0 and n<=999999999 then return n end
end
-- Record both possible outcomes. Never repeat a wallet operation after a crash.
local function pay(delta,patch)
    if state.pending then return end
    local before=cash(0)
    if not before then log("Portefeuille indisponible") return end
    if before+delta<0 or before+delta>999999999 then log("Solde incompatible") return end
    local journal=copy(state)
    journal.pending={before=before,after=before+delta,patch=patch}
    if not save(journal) then return end
    local after=cash(delta)
    if after~=before+delta then log("Paiement incertain : voir README") return end
    local d=copy(state)
    d.pending=nil
    for k,v in pairs(patch) do d[k]=v end
    if save(d) then log("Solde : $"..after) return true end
end
local function recover()
    local p=state.pending
    if not p then return end
    local now=cash(0)
    local d=copy(state)
    if now==p.after then
        for k,v in pairs(p.patch) do d[k]=v end
    elseif now~=p.before then log("Solde ambigu : transaction bloquee") return end
    d.pending=nil
    if save(d) then log("Journal rapproche du solde") end
end
local function distance(a,b)
    if not a or not b then return math.huge end
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end
local function coords(h)
    local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    return {x=x,y=y,z=z}
end
local function active(i)
    return state["own"..i] or (state["due"..i] or 0)>state.hours
end
local function mark(i,j,pos)
    local key=i.."_"..j
    if j~=1 and j~=10 and distance(pos,state[i.."_1"])>85 then log("Porte requise a moins de 85 m") return end
    if j==1 and state[key] and distance(pos,state[key])>5 then log("Porte deja fixee") return end
    for a=1,4 do
        for b=1,#spots do
            local k=a.."_"..b
            if k~=key and distance(pos,state[k])<1.5 then log("Espacer les points de 1.5 m") return end
        end
    end
    if change({[key]=pos}) then log(homes[i][1].." / "..spots[j].." OK") end
end
local lastHour
local function clock()
    local h=call("CLOCK::GET_CLOCK_HOURS","->i32")
    if lastHour and h~=lastHour then
        local elapsed=(h-lastHour)%24
        if not change({hours=state.hours+elapsed}) then return end
        for i,v in ipairs(homes) do
            local due=state["due"..i]
            if due and due>state.hours-elapsed and due<=state.hours and not state["own"..i] then
                if not pay(-v[3],{["due"..i]=due+168}) then log(v[1].." : bail suspendu") end
            end
        end
    end
    lastHour=h
end
-- Actor safeguards and outfit transfer adapted from Wolgou/Leonida-Fire-Camp 0.9.0.
local guest
local CFG={spawnTimeout=12}
local SIT_HASH=0x74A70E3A -- sit_ground
-- Actual 64-bit model keys, not protagonist PERSCHAR identities.
-- Kerosene research: player_story000_00 (Lucia) / _01 (Jason).
local guestModels={
    lucia={name="player_story000_00",key="0x6B13B6B43F959856",character=0xD058819F}, -- vise-validate: model-hash
    jason={name="player_story000_01",key="0xFBF1DAE41545B75D",character=0x072B3FF4}, -- vise-validate: model-hash
}
local function valid(h) return h ~= nil and vise.native.handle_valid(h) end
local function exists(h)
    return valid(h) and vise.native.call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
end
local function signed32(n)
    if n >= 2147483648 then return n - 4294967296 end
    return n
end
local function player()
    local h = vise.native.call("PLAYER::PLAYER_PED_ID", "->h")
    if not exists(h) then return nil end
    return h
end
local function unsuitable(h)
    return vise.native.call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false,false,false)
        or vise.native.call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
        or vise.native.call("ENTITY::IS_ENTITY_IN_WATER", "h->b", h)
end
local function deleteOwned(h)
    if exists(h) then
        vise.native.call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h,true,true)
        vise.native.call("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
    end
end
local function protectedActor(h)
    if h==player() or vise.native.call("PED::IS_PED_A_PLAYER","h->b",h) then return true end
    local partner=vise.native.call("PLAYER::_GET_PARTNER_PED","->h")
    if valid(partner) and h==partner then return true end
    local record=vise.native.call("PERSCHAR::_GET_PERSCHAR_INDEX_FROM_PED_INDEX","h->h",h)
    return valid(record) and vise.native.call("PERSCHAR::_IS_PERSISTENT_CHARACTER_VALID","h->b",record)
end
-- Only collections allocated here are released. A remembered outfit is single-use.
local remembered={}
local function releaseLook(c)
    if c~=nil then
        local ok=pcall(vise.native.call,"MISC::_RELEASE_OUTFIT_COLLECTION","i32->",c)
        if not ok then log("LOOK: liberation impossible.") end
    end
end
local function copyLook(h,model)
    if not exists(h) then return nil end
    local actual=vise.native.call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    if type(actual)~="string" or actual:upper()~=model:upper() then return nil end
    for _,n in ipairs({"MISC::_REQUEST_OUTFIT_COLLECTION","MISC::_RELEASE_OUTFIT_COLLECTION",
        "MISC::_COPY_PED_OUTFIT_TO_COLLECTION","VISE::_LOAD_OUTFIT_COLLECTION",
        "MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION","MISC::_HAS_OUTFIT_REQUEST_LOADED",
        "INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED"}) do
        if not vise.native.resolve(n) then log("LOOK: API absente "..n); return nil end
    end
    local c=vise.native.call("MISC::_REQUEST_OUTFIT_COLLECTION","->i32")
    if type(c)~="number" or c==-1 then return nil end
    local ok,copied=pcall(vise.native.call,"MISC::_COPY_PED_OUTFIT_TO_COLLECTION","h,i32->b",h,c)
    if ok and copied then return c end
    releaseLook(c)
end
local function rememberLook()
    local h=player()
    if not h then return end
    for name,m in pairs(guestModels) do
        local c=copyLook(h,m.key)
        if c then
            releaseLook(remembered[name])
            remembered[name]=c
            log("LOOK: tenue memorisee pour "..name)
            return
        end
    end
    log("LOOK: copie impossible.")
end
local function clearLook(g)
    releaseLook(g.look)
    g.look=nil
    g.lookReq=nil
end
local function startLook(g)
    g.look=remembered[g.name]
    remembered[g.name]=nil
    if not g.look then
        local src=vise.native.call("PLAYER::_GET_PARTNER_PED","->h")
        if src~=g.handle and src~=player() then g.look=copyLook(src,g.model) end
    end
    if not g.look or not vise.native.call("VISE::_LOAD_OUTFIT_COLLECTION","i32->b",g.look) then
        clearLook(g)
        log("LOOK: tenue par defaut. Memoriser la tenue avant de changer de personnage.")
    end
end
local function pollLook(g)
    if g.elapsed>=5 then log("LOOK: delai depasse."); return true end
    g.lookReq=g.lookReq or vise.native.call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION","i32->h",g.look)
    if not vise.native.call("MISC::_HAS_OUTFIT_REQUEST_LOADED","h->b",g.lookReq) then return false end
    local actual=vise.native.call("ENTITY::GET_ENTITY_MODEL","h->u64",g.handle)
    if type(actual)~="string" or actual:upper()~=g.model:upper() then return true end
    local applied=vise.native.call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED","h,h,b->b",g.handle,g.lookReq,false)
    log("LOOK: application "..g.name.."="..tostring(applied))
    return true
end
local function guestTick(dt)
    local g=guest
    if not g then return true end
    g.elapsed=g.elapsed+math.min(math.max(dt,0),1)
    if g.req then
        local status,h=vise.native.call("VISE::_CREATE_RESULT","u32->i32,h",g.req)
        if status==1 then
            if g.elapsed>CFG.spawnTimeout and not g.dismiss then g.dismiss=true; log("INVITE_TIMEOUT: requete "..g.req.." ; attente du handle pour nettoyage.") end
            return false
        end
        vise.native.call("VISE::_CREATE_RELEASE","u32->",g.req)
        g.req=nil
        if status~=2 or not valid(h) then guest=nil; log("INVITE_RESULT: etat="..tostring(status).." handle valide="..tostring(valid(h))); return true end
        g.handle=h; g.elapsed=0
        -- Never mutate or delete a playable/persistent story actor even if the host returns one.
        if not exists(h) or protectedActor(h) then
            guest=nil; log("INVITE_PROTECTED: acteur non garanti temporaire ; aucune modification."); return true
        end
        local returnedModel=vise.native.call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        if type(returnedModel)~="string" or returnedModel:upper()~=g.model:upper() then
            guest=nil; log("INVITE_MODEL_MISMATCH: attendu="..g.model.." obtenu="..tostring(returnedModel).."; acteur laisse intact.")
            return true
        end
        if not g.dismiss and not unsuitable(h) then
            if not pcall(startLook,g) then clearLook(g); log("LOOK: copie refusee.") end
            -- Async spawned peds can remain invisible unless explicitly shown.
            vise.native.call("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,true)
            vise.native.call("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",h,255,false)
            vise.native.call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",h,SIT_HASH,30000,true,0,-1.0,false)
            g.sitting=true
            log("INVITE_READY: "..g.name.." modele="..g.model.." ; scenario assis demande.")
        else g.dismiss=true end
    end
    if g.handle then
        if not exists(g.handle) then clearLook(g); guest=nil; return true end
        if protectedActor(g.handle) then
            clearLook(g); guest=nil; log("Invite devenu personnage protege : aucune suppression."); return true
        end
        if g.dismiss or unsuitable(g.handle) or g.elapsed>900 then
            clearLook(g)
            local actual=vise.native.call("ENTITY::GET_ENTITY_MODEL","h->u64",g.handle)
            if type(actual)~="string" or actual:upper()~=g.model:upper() then
                guest=nil; log("INVITE_MODEL_MISMATCH: suppression annulee.")
                return true
            end
            deleteOwned(g.handle)
            if not exists(g.handle) then clearLook(g); guest=nil; return true end
            return false
        elseif g.look then
            local ok,done=pcall(pollLook,g)
            if not ok then log("LOOK: erreur "..tostring(done)) end
            if not ok or done then clearLook(g) end
        end
    end
    return guest==nil
end
local function currentLead()
    if not vise.native.resolve("PLAYER::_GET_PLAYER_CHARACTER_HASH") or not vise.native.resolve("PLAYER::GET_PLAYER_INDEX") then return nil end
    local idx=vise.native.call("PLAYER::GET_PLAYER_INDEX","->i32")
    if type(idx)~="number" or idx<0 then return nil end
    local hash=vise.native.call("PLAYER::_GET_PLAYER_CHARACTER_HASH","i32->u32",idx)
    for name,model in pairs(guestModels) do if hash==model.character then return name end end
    return nil
end
local inviteNatives={"VISE::_CREATE_PED_TRACKED","VISE::_CREATE_RESULT","VISE::_CREATE_RELEASE",
    "STREAMING::IS_MODEL_IN_CDIMAGE","STREAMING::IS_MODEL_A_PED","PED::IS_PED_A_PLAYER",
    "PLAYER::_GET_PARTNER_PED","PERSCHAR::_GET_PERSCHAR_INDEX_FROM_PED_INDEX","PERSCHAR::_IS_PERSISTENT_CHARACTER_VALID",
    "TASK::TASK_START_SCENARIO_IN_PLACE_HASH","ENTITY::GET_ENTITY_MODEL","ENTITY::SET_ENTITY_VISIBLE","ENTITY::SET_ENTITY_ALPHA"}
local function invite(name,anchor)
    if not guestModels[name] then return end
    for _,native in ipairs(inviteNatives) do
        if not vise.native.resolve(native) then log("INVITE_API_MISSING: "..native); return end
    end
    local model=guestModels[name].key
    local h=player()
    local own=vise.native.call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    local lead=currentLead()
    log("INVITE_CHECK: nom="..name.." model="..model.." lead="..tostring(lead).." joueur="..tostring(own))
    if lead==name or (type(own)=="string" and own:upper()==model:upper()) then
        log("INVITE_SELF: choisir l'autre personnage."); return
    end
    if not lead and type(own)~="string" then log("INVITE_ID_UNKNOWN: identite du joueur non verifiable."); return end
    local present=vise.native.call("STREAMING::IS_MODEL_IN_CDIMAGE","u64->b",model)
    local isPed=vise.native.call("STREAMING::IS_MODEL_A_PED","u64->b",model)
    log("INVITE_MODEL: cdimage="..tostring(present).." ped="..tostring(isPed))
    if not present or not isPed then log("INVITE_MODEL_UNAVAILABLE: "..model); return end
    local px,py,pz=vise.native.call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    local x,y,z=anchor.x,anchor.y,anchor.z
    local dx,dy=x-px,y-py
    if dx*dx+dy*dy<0.7 then log("Reculer du siege invite") return end
    -- Heading zero is north. Face the player from the marked spot.
    local angle=math.atan2 and math.atan2(dx,-dy) or math.atan(dx,-dy)
    local heading=math.deg(angle)%360
    local req=vise.native.call("VISE::_CREATE_PED_TRACKED","u64,v3,f32->u32",model,x,y,z+0.1,heading)
    log("INVITE_REQUEST: "..tostring(req))
    if not req or req==0 then log("INVITE_REFUSED: demande VISE refusee, verifier version/chargeur et vise.log."); return end
    guest={req=req,name=name,model=model,elapsed=0}
end

local task,fire,group,confirm
local function stop()
    local t=task
    task=nil
    if t and player()==t.h and call("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",t.h,t.hash) then
        call("TASK::CLEAR_PED_TASKS","h,b->",t.h,false)
    end
end
local function start(h,i,hash,duration,effect)
    if task or call("PED::IS_PED_USING_ANY_SCENARIO","h,b->b",h,false) then return end
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",h,hash,(duration+7)*1000,true,0,-1.0,false)
    task={h=h,i=i,hash=hash,duration=duration,effect=effect,pos=coords(h),wait=0,seen=0}
end
local function advance(h,pos,dt)
    local t=task
    if not t then return end
    if t.h~=h or distance(t.pos,pos)>3 or not active(t.i) then stop() return end
    if call("PED::IS_PED_USING_SCENARIO_HASH","h,u32->b",h,t.hash) then
        t.seen=t.seen+dt
        if t.seen>=t.duration then
            stop()
            if t.effect then t.effect() end
        end
    else
        t.wait=t.wait+dt
        if t.wait>5 or t.seen>0 then stop() log("Animation indisponible ou interrompue") end
    end
end
local function extinguish()
    if not fire then return end
    if fire.fx then call("GRAPHICS::STOP_PARTICLE_FX_LOOPED","i32->",fire.fx) end
    call("STREAMING::REMOVE_NAMED_PTFX_ASSET","u32->",fire.asset)
    fire=nil
end
local function flames(pos,dt)
    local f=fire
    if not f then return end
    local p=f.pos
    f.age=f.age+dt
    if distance(pos,p)>60 or not active(f.i) then extinguish() return end
    if not f.fx then
        if f.age>8 then extinguish() log("Effet indisponible") return end
        if not call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED","u32->b",f.asset) then return end
        call("GRAPHICS::USE_PARTICLE_FX_ASSET","i32->",signed32(f.asset))
        local fx=call("GRAPHICS::_START_PTFX_LOOPED_AT_COORD","i32,v3,v3,f32,b,b,b,b,i32->i32",
            signed32(vise.joaat("ent_amb_fire_campfire")),p.x,p.y,p.z,0,0,0,1,false,false,false,false,0)
        if not fx or fx<=0 then extinguish() return end
        f.fx=fx
    end
    call("GRAPHICS::DRAW_LIGHT_WITH_RANGE","v3,i32,i32,i32,f32,f32->",p.x,p.y,p.z+0.5,255,124,49,6,2+0.25*math.sin(11*f.age))
end
local function visit(i,h)
    local p=state[i.."_8"]
    if distance(p,coords(h))>35 and p then log("Point Invite trop loin") return end
    if not p then log("Marquer un point Invite") return end
    local lead=currentLead()
    if not lead then log("Personnage inconnu") return end
    local partner=call("PLAYER::_GET_PARTNER_PED","->h")
    if exists(partner) and distance(coords(partner),p)<40 then log("Partenaire deja sur place") return end
    invite(lead=="jason" and "lucia" or "jason",p)
    if guest then guest.home=i guest.owner=h guest.next=30 end
end
local function routine(h,pos,dt)
    if not guest then return end
    if guest.owner~=h or not active(guest.home) or distance(pos,state[guest.home.."_8"])>65 then guest.dismiss=true end
    guestTick(dt)
    local g=guest
    if not g or g.dismiss or not g.handle or g.elapsed<g.next then return end
    g.next=g.elapsed+30
    local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",g.handle)
    if type(model)~="string" or model:upper()~=g.model:upper() then guest=nil return end
    local hour=lastHour or 12
    local hash=(hour>=23 or hour<6) and 0xCCB80502 or ({SIT_HASH,0xCC094284,0x9074D356})[math.random(3)]
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",g.handle,hash,28000,true,0,-1.0,false)
end
local function gps(p)
    if p then call("HUD::_SET_NEW_WAYPOINT_AT_COORD","f32,f32,f32,i32->",p.x,p.y,p.z,0)
    else log("Point non enregistre") end
end
local function options(i,j,h)
    local v=homes[i]
    local labels,actions={},{}
    local function add(label,fn)
        table.insert(labels,label)
        table.insert(actions,fn)
    end
    local title=v[1].." / "..spots[j]
    local own,due="own"..i,"due"..i
    local raw,meal,water="raw"..i,"meal"..i,"water"..i
    local function count(k) return state[k] or 0 end
    local function transaction(label,amount,patch)
        add(label,function() confirm={i=i,j=j,h=h,label=label,run=function() pay(amount,patch) end} end)
    end
    local function cook()
        if count(raw)<1 then log("Pecher ou acheter des provisions") return end
        start(h,i,0x53DFBB0E,6,function()
            change({[raw]=count(raw)-1,[meal]=count(meal)+1})
        end)
    end
    if task then
        add("Interrompre",stop)
    elseif confirm then
        title=confirm.label
        add("Confirmer",confirm.run)
        add("Annuler",function() end)
    elseif j==1 then
        if not active(i) then transaction("Louer $"..v[3].." / semaine",-v[3],{[due]=state.hours+168}) end
        if state[own] then
            local price=math.floor(v[2]*0.7)
            transaction("Revendre $"..price,price,{[own]=false,[due]=0})
        else
            transaction("Acheter $"..v[2],-v[2],{[own]=true,[due]=0})
            if active(i) then transaction("Resilier ("..(state[due]-state.hours).." h)",0,{[due]=0}) end
        end
        if active(i) then
            add(guest and "Terminer la visite" or "Inviter mon partenaire",function()
                if guest then guest.dismiss=true else visit(i,h) end
            end)
            add("GPS boutique",function() gps(state[i.."_10"]) end)
        end
    elseif j==2 then
        for _,hours in ipairs({3,6,8}) do
            add("Dormir "..hours.." h",function()
                start(h,i,0xCCB80502,5,function()
                    call("CLOCK::ADD_TO_CLOCK_TIME","i32,i32,i32->",hours,0,0)
                end)
            end)
        end
        add("Telephone",function() start(h,i,0x9074D356,30) end)
    elseif j==3 then
        add("Cuisiner ("..count(raw)..")",cook)
        local function consume(k,name,hash)
            add(name.." ("..count(k)..")",function()
                if count(k)<1 then log("Stock vide") return end
                start(h,i,hash,4,function() change({[k]=count(k)-1}) end)
            end)
        end
        consume(meal,"Manger",0xA399EA23)
        consume(water,"Boire",0x68AA60CB)
    elseif j==4 then
        add("Prendre une douche",function() start(h,i,0x5B1C6AD5,12) end)
    elseif j==5 then
        add("Regarder la television",function() start(h,i,0xA16BAC02,40) end)
        add("Se reposer",function() start(h,i,0xC244946D,30) end)
        add("Memoriser ma tenue",rememberLook)
        if guest and guest.home==i and guest.handle then
            add("Boire ensemble",function()
                if distance(coords(guest.handle),coords(h))>5 then log("Rapprochez-vous") return end
                if protectedActor(guest.handle) then return end
                start(h,i,0xCC094284,12)
                if task then
                    guest.next=guest.elapsed+15
                    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",guest.handle,0xCC094284,14000,true,0,-1.0,false)
                end
            end)
        end
    elseif j==6 then
        add("Pecher",function()
            if not state.rod then log("Acheter une canne a la boutique") return end
            start(h,i,0x9BD450A8,12,function()
                if math.random(4)==1 then log("Le poisson a file")
                elseif change({[raw]=count(raw)+1}) then log("Poisson range en cuisine") end
            end)
        end)
        add("GPS parking",function() gps(state[i.."_9"]) end)
    elseif j==7 then
        add(fire and "Eteindre le feu" or "Allumer le feu",function()
            if fire then extinguish() return end
            local asset=vise.joaat("ent_core_amb")
            call("STREAMING::REQUEST_NAMED_PTFX_ASSET","u32->",asset)
            fire={i=i,pos=state[i.."_7"],asset=asset,age=0}
        end)
        if fire and fire.i==i then add("Griller un poisson",cook) end
        add("S'asseoir",function() start(h,i,SIT_HASH,40) end)
    elseif j==9 then
        add("GPS ponton",function() gps(state[i.."_6"]) end)
        add("GPS maison",function() gps(state[i.."_1"]) end)
    elseif j==10 then
        transaction("3 provisions $12",-12,{[raw]=count(raw)+3})
        transaction("6 eaux $6",-6,{[water]=count(water)+6})
        if not state.rod then transaction("Canne $45",-45,{rod=true}) end
    end
    return title,labels,actions
end

-- Underground: editable story cards. See README for the field order.
local underground={}
local show
do
local stories={
    {"Le filet dechire","Un pecheur a remonte un sac scelle","Garder le sac","Rendre le filet",1,1,1,1,6,80},
    {"La glaciere rouge","Deux bouteilles sous la glace","Prendre les bouteilles","Rendre la glaciere",2,2,2,1,5,120},
    {"Dernier bac","Un passeur attend son frere","Accepter son paquet","Prevenir sa famille",3,3,1,2,4,150},
    {"La bague du ponton","Un bijou porte deux initiales","Garder la bague","Chercher le proprietaire",2,4,1,1,2,180},
    {"La ligne morte","Un radioamateur capte un appel","Prendre le poste","Relayer le message",2,3,1,3,4,120},
    {"Les bottes vides","Un guide a retrouve un sac","Fouiller le sac","Aider le guide",1,1,2,1,5,100},
    {"Le colis de minuit","Le destinataire ne viendra plus","Accepter le colis","Annuler la remise",3,5,1,3,1,220},
    {"La lanterne verte","Un inconnu signale une cache","Ouvrir la cache","Partager la trouvaille",3,2,3,3,3,190},
    {"La maison inondee","Un voisin vide sa remise","Emporter le carton","Sauver les meubles",2,1,2,2,6,110},
    {"Le moteur cale","Un pecheur cherche du renfort","Accepter sa caisse","Aider au remorquage",1,2,1,1,6,90},
    {"Le pari perdu","Un joueur offre sa montre","Garder la montre","Proposer un arrangement",3,4,1,3,2,200},
    {"La valise des roseaux","Un ancien reconnait la valise","Prendre la valise","La rendre au village",2,6,1,2,1,280},
    {"Le dernier bulletin","Un veilleur a perdu le signal","Emporter les radios","Reparer son antenne",2,3,2,3,2,210},
    {"Retour de tempete","Un filet retient une cargaison","Recuperer le lot","Le signaler au port",1,1,3,2,3,130},
    {"Le rendez-vous manque","Un intermediaire veut disparaitre","Prendre sa mallette","Le laisser repartir",3,6,1,3,1,300},
}
local goods={"Tabac","Alcool","Electronique","Bijoux","Colis scelle","Mallette"}
local prices={150,250,450,750,1200,900}
local faces={"Pecheur","Habitant","Intermediaire"}
local models={"0xF219DFE10CD04895","0x54F0EEC696D2072B","0xCFEB96B30B150631"}
local periods={"Jour","Toute heure","Nuit"}
local buyers={"Cypress","Blackwater"}
local scene,actor,draft,slot,location,which
local timer=0
local function site(n) return state["zone"..n] end
local function item(n) return state["cargo"..n] or 0 end
local function rep(n) return state["rep"..n] or 0 end
local function clamp(n) return math.max(-20,math.min(20,n)) end
local function price(b,j)
    local bonus=(b==1 and j<=3 or b==2 and j>=4) and 15 or 0
    return math.floor(prices[j]*(100+bonus+rep(b)*2)/100)
end
local function fits(c)
    local day=lastHour and lastHour>=6 and lastHour<19
    return c[8]==2 or (lastHour~=nil and ((c[8]==1)==day))
end
local function pick(n)
    local pool,total={},0
    local function include(c,key)
        if c and fits(c) and key~=state.lastCard then
            total=total+c[9]
            table.insert(pool,{card=c,key=key,limit=total})
        end
    end
    for a,c in ipairs(stories) do include(c,a) end
    for a=1,10 do
        local c=state["story"..a]
        if c and (c[11]==0 or c[11]==n) then include(c,100+a) end
    end
    if total==0 then return end
    local roll=math.random(total)
    for _,v in ipairs(pool) do if roll<=v.limit then return v end end
end
local function finish()
    scene=nil
    timer=30
    if actor then actor.remove=true end
end
-- Own only one tracked ambient actor. Keep polling late results for cleanup.
local function visual(wanted,p,model,pos,dt)
    local a=actor
    if not a then
        if not wanted or distance(pos,p)<1.5 or distance(pos,p)>45 then return end
        for _,name in ipairs(inviteNatives) do if not N.resolve(name) then return end end
        if not call("STREAMING::IS_MODEL_IN_CDIMAGE","u64->b",model)
            or not call("STREAMING::IS_MODEL_A_PED","u64->b",model) then return end
        local dx,dy=p.x-pos.x,p.y-pos.y
        local heading=math.deg(math.atan2 and math.atan2(dx,-dy) or math.atan(dx,-dy))%360
        local req=call("VISE::_CREATE_PED_TRACKED","u64,v3,f32->u32",model,p.x,p.y,p.z+0.1,heading)
        if req and req~=0 then actor={id=wanted,req=req,model=model,age=0} end
        return
    end
    a.age=a.age+dt
    if wanted~=a.id or a.age>115 then a.remove=true end
    if a.req then
        local status,h=call("VISE::_CREATE_RESULT","u32->i32,h",a.req)
        if status==1 then return end
        call("VISE::_CREATE_RELEASE","u32->",a.req)
        a.req=nil
        if status~=2 or not valid(h) then actor=nil return end
        a.h=h
    end
    if not exists(a.h) or protectedActor(a.h) then actor=nil return end
    local actual=call("ENTITY::GET_ENTITY_MODEL","h->u64",a.h)
    if type(actual)~="string" or actual:upper()~=a.model:upper() then actor=nil return end
    if a.remove then
        deleteOwned(a.h)
        if not exists(a.h) then actor=nil end
    elseif not a.shown then
        a.shown=true
        call("ENTITY::SET_ENTITY_VISIBLE","h,b->",a.h,true)
        call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH","h,u32,i32,b,u32,f32,b->",a.h,SIT_HASH,120000,true,0,-1.0,false)
    end
end
local failed,retry=false,0
local function drawActor(id,p,model,pos,dt)
    retry=math.max(0,retry-dt)
    if not actor and (failed or not id or retry>0) then return end
    if not actor then retry=2 end
    local ok,err=pcall(visual,id,p,model,pos,dt)
    if not ok and not failed then failed=true log("PNJ : "..tostring(err)) end
end
local function nearest(pos)
    local b,d=nil,45
    for n=1,2 do
        local r=distance(pos,state["buyer"..n])
        if r<d then b,d=n,r end
    end
    return b,d
end
function underground.tick(pos,dt,paused)
    timer=math.max(0,timer-dt)
    if not pos or state.offlineEvents then
        if scene then finish() end
        drawActor(nil,nil,nil,nil,dt)
        return
    end
    local b,d=nearest(pos)
    if scene then
        if not paused then scene.time=scene.time-dt end
        if scene.time<=0 or distance(pos,scene.p)>70 then finish() end
    elseif timer<=0 and not paused and d>6 and (state.nextEvent or 0)<=state.hours then
        timer=8
        for n=1,10 do
            local p=site(n)
            if p and distance(pos,p)<35 and math.random(100)<=40 then
                local v=pick(n)
                if v then
                    scene={p=p,c=v.card,key=v.key,time=110}
                    log("Rencontre : "..v.card[1])
                    break
                end
            end
        end
    end
    if scene then drawActor(scene,scene.p,models[scene.c[5]],pos,dt)
    elseif b then drawActor(b,state["buyer"..b],models[b+1],pos,dt)
    else drawActor(nil,nil,nil,pos,dt) end
end
function underground.unload()
    drawActor(nil,nil,nil,nil,0)
    if actor and actor.req then pcall(call,"VISE::_CREATE_RELEASE","u32->",actor.req) end
end
local function resolve(s,choice)
    if scene~=s or state.pending then return end
    local c=s.c
    if s.preview then log("Essai termine, aucun gain") finish() return end
    local patch={nextEvent=state.hours+3,lastCard=s.key}
    local result="Rencontre ignoree"
    if choice==1 then
        if item(c[6])+c[7]>99 then log("Stock plein") return end
        patch["cargo"..c[6]]=item(c[6])+c[7]
        patch.locals=clamp((state.locals or 0)-1)
        result=goods[c[6]].." x"..c[7]
    elseif choice==2 then
        patch.locals=clamp((state.locals or 0)+2)
        local amount=c[10]+5*math.max(0,state.locals or 0)
        if pay(amount,patch) then finish() end
        return
    end
    if change(patch) then finish() log(result) end
end
-- Editable note examples, indexed by story number. A saved note overrides these.
local examples={
    [1]={"Le filet est encore dechire.","Papa disait que les helices","ne laissent pas de traces droites.","Ce matin, le sac etait sec."},
    [8]={"Deux coups de lampe, puis rien.","Si tu revois la lumiere verte,","reviens sans attendre Roy.","Il a vendu son bateau mardi."},
    [12]={"Pour ma soeur.","La cle est dans le double fond.","Ne laisse personne te dire","que la maison etait vide."},
}
local noteId,noteDraft,reading,returnTo,bookPage,notePage=1,{},nil,nil,1,1
local function noteName(id)
    local c
    if id<=15 then c=stories[id] else c=state["story"..(id-15)] end
    return c and c[1] or ("Note libre "..(id-15))
end
local function noteLines(id)
    local value=state["lore"..id]
    if value~=nil then return value end
    return examples[id]
end
local function reader(id,lines,title,origin,h,preview)
    reading={title=title,lines=lines}
    returnTo=origin
    if origin=="world" and not preview then change({["found"..id]=reading}) end
    show("readNote",1,h)
end
local deal
function underground.context(pos,h)
    local s=scene
    if s and distance(pos,s.p)<5 then
        deal=nil
        local id=s.noteId or (s.key>100 and s.key-85 or s.key)
        local lines=noteLines(id)
        if lines and not s.read then
            return s.c[1],{"Lire la note","Continuer sans lire"},{
                function() s.read=true reader(id,lines,s.c[1],"world",h,s.preview) end,
                function() s.read=true end}
        end
        if not s.open then
            return (s.preview and "TEST " or "")..s.c[1],{"Examiner","Passer"},{function() s.open=true end,function() resolve(s,3) end}
        end
        return s.c[2],{s.c[3].." x"..s.c[7],s.c[4].." $"..(s.c[10]+5*math.max(0,state.locals or 0)),"Partir"},
            {function() resolve(s,1) end,function() resolve(s,2) end,function() resolve(s,3) end}
    end
    for id=1,25 do
        if distance(pos,state["paper"..id])<2.5 and noteLines(id) then
            return noteName(id),{"Lire la note"},{function() reader(id,noteLines(id),noteName(id),"world",h,false) end}
        end
    end
    local b,d=nearest(pos)
    if state.offlineEvents or not b or d>=3 then deal=nil return end
    if not deal or deal.b~=b then deal={b=b,j=1} end
    local j=deal.j
    local value=price(b,j)
    if deal.ask then
        return buyers[b].." / "..goods[j],{"Annuler","Vendre 1 pour $"..value},{
            function() deal.ask=false end,
            function()
                deal.ask=false
                if item(j)>0 then pay(value,{["cargo"..j]=item(j)-1,["rep"..b]=clamp(rep(b)+1)}) end
            end}
    end
    return buyers[b].." / "..goods[j].." x"..item(j),{"Vendre $"..value,"Suivant","Precedent"},{
        function() if item(j)>0 then deal.ask=true else log("Aucun stock") end end,
        function() deal.j=j%6+1 end,function() deal.j=(j+4)%6+1 end}
end
function underground.reset() deal=nil end
local parents={noteDelete="noteEdit",notebook="ug",noteIndex="ug",noteEdit="noteIndex",notePlace="noteEdit",readNote="notebook",ug="homes",stock="ug",map="ug",slots="ug",writer="slots",erase="writer",placeUG="map",words="writer",letters="words"}
local field,alphabet,bufferText
local abc={"abcdef","ghijkl","mnopqr","stuvwx","yz0123","456789"," .,!?'","-/"}
function underground.parent(stage)
    if stage=="readNote" then return returnTo end
    if stage=="words" and field and field>10 then return "noteEdit" end
    return parents[stage]
end
function underground.menu(stage,h,pos,add,go,leave)
    if stage=="ug" then
        add("Ecrire ou placer une note",function() notePage=1 go("noteIndex") end)
        add("Carnet des notes trouvees",function() bookPage=1 go("notebook") end)
        add("Inventaire et reputation",function() go("stock") end)
        add("Zones et receleurs",function() location=1 go("map") end)
        add("Creer ou modifier un scenario",function() go("slots") end)
        add(state.offlineEvents and "Activer les rencontres" or "Suspendre les rencontres",function()
            change({offlineEvents=not state.offlineEvents}) go("ug")
        end)
        if scene then add("GPS : "..scene.c[1],function() gps(scene.p) leave() end) end
        return "Grassrivers Underground","Habitants : "..(state.locals or 0),"Commencer par Zones et receleurs"
    elseif stage=="noteIndex" or stage=="notebook" then
        local book=stage=="notebook"
        local pageNumber=book and bookPage or notePage
        local ids={}
        for n=1,25 do
            if not book or state["found"..n] then table.insert(ids,n) end
        end
        local pages=math.max(1,math.ceil(#ids/9))
        for j=(pageNumber-1)*9+1,math.min(#ids,pageNumber*9) do
            local id=ids[j]
            local old=state["found"..id]
            local title=book and old.title or noteName(id)
            add((id>15 and "Perso "..(id-15) or tostring(id)).." / "..title,function()
                if book then reader(id,old.lines,title,"notebook",h,true)
                else noteId=id noteDraft=copy(noteLines(id) or {}) go("noteEdit") end
            end)
        end
        if #ids==0 then add("Aucune note trouvee",function() go("ug") end) end
        if pages>1 then add("Page suivante",function()
            if book then bookPage=pageNumber%pages+1 else notePage=pageNumber%pages+1 end
            go(stage)
        end) end
        return book and "Carnet" or "Mes notes","Page "..pageNumber.." / "..pages,"Perso 1 a 10 suit tes scenarios"
    elseif stage=="noteEdit" then
        for n=1,6 do
            add(n.." / "..(noteDraft[n] or "..."),function()
                field=n+10 bufferText=noteDraft[n] or "" go("words")
            end)
        end
        local function storeNote()
            local lines={}
            for n=1,6 do
                local line=noteDraft[n]
                if line and line:find("%S") then table.insert(lines,line) end
            end
            if #lines==0 then log("Ecris une ligne avant de sauvegarder") return end
            local patch={["lore"..noteId]=lines}
            if change(patch) then noteDraft=lines go("noteIndex") log("Note enregistree") end
        end
        add("Enregistrer la note",function() storeNote() end)
        add("Enregistrer et placer ici",function() go("notePlace") end)
        if state["paper"..noteId] then
            add("Retirer du terrain",function() change({["paper"..noteId]=false}) go("noteEdit") end)
        end
        if noteLines(noteId) then add("Detacher la note",function() go("noteDelete") end) end
        return noteName(noteId),"6 lignes de 36 caracteres","Sauvegarder avant de quitter"
    elseif stage=="noteDelete" then
        add("Annuler",function() go("noteEdit") end)
        add("Confirmer le retrait",function()
            if change({["lore"..noteId]=false,["paper"..noteId]=false}) then go("noteIndex") end
        end)
        return "Retirer la note",noteName(noteId),"Le carnet conserve sa copie"
    elseif stage=="notePlace" then
        add("Annuler",function() go("noteEdit") end)
        add("Confirmer ici",function()
            for n=1,25 do
                if n~=noteId and distance(pos,state["paper"..n])<5 then log("Espacer les notes de 5 m") return end
            end
            local lines={}
            for n=1,6 do if noteDraft[n] and noteDraft[n]:find("%S") then table.insert(lines,noteDraft[n]) end end
            if #lines==0 then log("Note vide") return end
            if change({["lore"..noteId]=lines,["paper"..noteId]=pos}) then leave() end
        end)
        return "Placer la note",noteName(noteId),"Une position par note"
    elseif stage=="readNote" then
        local function done()
            if returnTo=="world" then leave() else go("notebook") end
        end
        for _,line in ipairs(reading.lines) do add(line,done) end
        add("Refermer",done)
        return reading.title,"Note manuscrite","Valider pour refermer"
    elseif stage=="stock" then
        for n,name in ipairs(goods) do
            add(name.." x"..item(n).."  /  $"..price(1,n).." - $"..price(2,n),function() go("ug") end)
        end
        for b,name in ipairs(buyers) do
            add(name.." : "..rep(b).." / GPS",function() gps(state["buyer"..b]) leave() end)
        end
        add("Habitants : "..(state.locals or 0),function() go("ug") end)
        return "Inventaire","Prix Cypress / Blackwater","Vente sur place uniquement"
    elseif stage=="map" or stage=="placeUG" then
        local key=location<=10 and "zone"..location or "buyer"..(location-10)
        local name=location<=10 and "Zone "..location or buyers[location-10]
        if stage=="placeUG" then
            add("Annuler",function() go("map") end)
            add((which=="remove" and "Effacer " or "Placer ici : ")..name,function()
                if which~="remove" then
                    for a=1,12 do
                        local k=a<=10 and "zone"..a or "buyer"..(a-10)
                        if key~=k and distance(pos,state[k])<12 then log("Espacer les sites de 12 m") return end
                    end
                end
                local value=false
                if which~="remove" then value=pos end
                if change({[key]=value}) then finish() deal=nil go("map") end
            end)
        else
            add("Zone suivante : "..(location%10+1),function() location=location%10+1 go("map") end)
            for b,label in ipairs(buyers) do add("Receleur : "..label,function() location=10+b go("map") end) end
            add((state[key] and "Deplacer " or "Placer ")..name,function() which="set" go("placeUG") end)
            if state[key] then
                add("GPS : "..name,function() gps(state[key]) leave() end)
                add("Supprimer "..name,function() which="remove" go("placeUG") end)
            end
        end
        return name,state[key] and "Enregistre" or "Non place","Sur un sol plat et sec, hors des maisons"
    elseif stage=="slots" then
        for n=1,10 do
            local c=state["story"..n]
            add(n.." / "..(c and c[1] or "Nouveau scenario"),function()
                slot=n draft=copy(c or stories[1]) draft[11]=draft[11] or 0
                go("writer")
            end)
        end
        return "Mes scenarios","10 emplacements","Retour sans enregistrer annule les changements"
    elseif stage=="writer" then
        local function cycle(n,label,values,max)
            add(label.." : "..tostring(values and values[draft[n]] or draft[n]),function()
                draft[n]=draft[n]%max+1
                go("writer",n-3)
            end)
        end
        add("Textes : "..draft[1],function() go("words") end)
        cycle(5,"Personnage",faces,3)
        cycle(6,"Objet",goods,6)
        cycle(7,"Quantite",nil,3)
        cycle(8,"Horaire",periods,3)
        cycle(9,"Frequence",nil,10)
        add("Prime : $"..draft[10],function() draft[10]=math.floor(draft[10]/50)%20*50+50 go("writer",7) end)
        add(draft[11]==0 and "Toutes les zones" or "Zone "..draft[11],function() draft[11]=(draft[11]+1)%11 go("writer",8) end)
        add("Tester ici / sans gains",function()
            if state.offlineEvents or scene then log("Activer ou terminer la rencontre en cours") return end
            scene={preview=true,noteId=slot+15,c=copy(draft),p=pos,time=110}
            leave()
        end)
        add("Enregistrer le scenario",function()
            if change({["story"..slot]=copy(draft)}) then go("slots",slot) log("Scenario enregistre") end
        end)
        if state["story"..slot] then add("Supprimer",function() go("erase") end) end
        return "Scenario "..slot,draft[1],"Frequence 1 a 10, poids relatif du tirage"
    elseif stage=="erase" then
        add("Annuler",function() go("writer") end)
        add("Confirmer la suppression",function() if change({["story"..slot]=false}) then go("slots",slot) end end)
        return "Suppression",draft[1],""
    elseif stage=="words" and not field then
        for n,label in ipairs({"Titre","Situation","Prendre","Aider"}) do
            add(label.." : "..draft[n],function() field=n bufferText=draft[n] go("words") end)
        end
        return "Dialogues","Choisis un texte","Prendre donne un objet, Aider donne une prime"
    elseif stage=="words" then
        for n,chunk in ipairs(abc) do
            add(chunk,function() alphabet=chunk go("letters") end)
        end
        add("Effacer la fin",function() bufferText=bufferText:sub(1,-2) go("words",9) end)
        add("Tout effacer",function() bufferText="" go("words") end)
        add("Valider : "..bufferText,function()
            if field>10 then
                noteDraft[field-10]=bufferText field=nil go("noteEdit")
            elseif bufferText:find("%S") then draft[field]=bufferText field=nil go("words") end
        end)
        return "Saisie",bufferText,"Valider puis enregistrer le scenario"
    elseif stage=="letters" then
        for n=1,#alphabet do
            local ch=alphabet:sub(n,n)
            add(ch==" " and "Espace" or ch,function()
                if #bufferText<(field>10 and 36 or field==2 and 42 or 28) then bufferText=bufferText..ch end
                go("words")
            end)
        end
        return "Ajouter une lettre",bufferText,""
    end
end
function underground.clearText() field=nil end
function underground.typing() return field~=nil end
function underground.writeKeys()
    local key=vise.input.just_pressed
    local upper=vise.input.is_key_down and vise.input.is_key_down(16)
    local limit=field>10 and 36 or field==2 and 42 or 28
    local function append(ch)
        if #bufferText<limit then bufferText=bufferText..ch end
    end
    for code=65,90 do
        if key(code) then append(string.char(upper and code or code+32)) end
    end
    for code=48,57 do if key(code) then append(string.char(code)) end end
    if key(32) then append(" ") end
    if key(8) then bufferText=bufferText:sub(1,-2) end
end
end

local ui=vise.gameui or {}
local function close()
    if group then
        local ok,done,err=pcall(ui.group_close,group.id)
        if ok and (done or err=="not_found") then group=nil
        else group.stale=true end
    end
end
local function prompt(h,pos,dt)
    local i,j,best=nil,nil,2.1
    for a=1,4 do
        for b=1,#spots do
            if b~=8 and (b==1 or active(a)) then
                local d=distance(pos,state[a.."_"..b])
                if d<best then i,j,best=a,b,d end
            end
        end
    end
    if task then i,j=task.i,2 end
    if confirm and (confirm.i~=i or confirm.j~=j or confirm.h~=h) then confirm=nil end
    if not ui.group then return end
    local gen=ui.generation and ui.generation()
    if group and group.gen~=gen then group=nil confirm=nil end
    if ui.available and not ui.available() then close() return end
    local title,labels,actions
    if i then
        underground.reset()
        title,labels,actions=options(i,j,h)
    else
        title,labels,actions=underground.context(pos,h)
        if not title then close() return end
    end
    local key=(i or 0).."_"..(j or 0)..title..table.concat(labels,"|")
    if group and (group.stale or group.key~=key or group.h~=h or group.age>22) then close() return end
    if cooldown>0 then return end
    if not group then
        local id=ui.group(title,labels)
        if type(id)=="number" and id>0 then group={id=id,key=key,h=h,age=0,gen=gen}
        else cooldown=1 end
        return
    end
    group.age=group.age+dt
    local slot,err=ui.group_poll(group.id)
    if slot==0 then return end
    if actions[slot] then
        group=nil
        confirm=nil
        cooldown=0.4
        actions[slot]()
    elseif err=="not_found" then group=nil
    else close() cooldown=1 end
end
local edit=false
-- Standalone browser. Native groups and this panel never consume the same input.
local MENU_KEY="P"
local panel
local list,bridge,request,preferList,openedList
local function releaseList()
    if openedList then
        openedList=nil
        pcall(list.close)
    end
end
local function installAccess()
    local ok,mod=pcall(function() return require("list_menu_helpers") end)
    if ok and type(mod)=="table" and mod.open and mod.close and mod.update then list=mod end
    if not vise.menu or not vise.menu.sync or not vise.menu.poll_cmd then return end
    local b=require("menu_bridge").new()
    local entry=b:add_menu("grassrivers_lifestyle","Grassrivers Lifestyle","Logements et activites")
    entry:add_action("open","Ouvrir les logements","Fermer le menu VISE apres selection.",function() request="Extensions" end)
    entry:add_action("diagnostic","Diagnostic","Voir les lignes Grassrivers de vise.log.",function() request="Diagnostic" end)
    b:sync(true)
    bridge=b
end
local installed,problem=pcall(installAccess)
if not installed then vise.log("[Grassrivers] Extensions: "..tostring(problem)) end
local function pad(key)
    return vise.input.pad_just_pressed and vise.input.pad_just_pressed(key)
end
local function displayReady()
    local u=vise.ui
    if not (u and u.draw_rect and u.draw_text and u.viewport_size) then return false end
    if u.available and not u.available() then return false end
    local w,h=u.viewport_size()
    return w and h and w>0 and h>0
end
local function overlay()
    local ok,ready=pcall(displayReady)
    return ok and ready
end
local function signal(msg)
    log(msg)
    if overlay() then pcall(vise.ui.draw_text,30,120,msg,1,1,1,1) end
end
local function hide()
    releaseList()
    panel=nil
    confirm=nil
    cooldown=0.4
end
show=function(stage,row,h)
    panel={stage=stage,row=row,h=h}
    confirm=nil
end
local function status(i)
    if i==5 then return "Rencontres, cargaisons et receleurs" end
    if state["own"..i] then return "Proprietaire" end
    if active(i) then return "Bail : "..(state["due"..i]-state.hours).." h" end
    return "$"..homes[i][2].."  /  $"..homes[i][3].." par semaine"
end
local function render(m,title,detail,rows,hint)
    local u=vise.ui
    local w,h=u.viewport_size()
    if not w or not h or w<1 or h<1 then return false end
    local x,y=math.floor(w*0.04),math.floor(h*0.1)
    local width=math.min(470,w-2*x)
    local count=math.min(#rows,math.max(1,math.floor((h*0.85-158)/32)))
    local first=math.max(1,math.min(m.row-3,#rows-count+1))
    local function line(offset,s)
        u.draw_text(x+16,y+offset,s,0.96,0.98,0.96,1)
    end
    u.draw_rect(x,y,width,154+32*count,0.035,0.075,0.075,0.96)
    u.draw_rect(x,y,width,36,0.08,0.34,0.27,1)
    line(8,"GRASSRIVERS   /   LIFESTYLE                         "..m.row.." / "..#rows)
    line(44,title)
    line(66,detail)
    for k=first,first+count-1 do
        local top=94+(k-first)*32
        if k==m.row then u.draw_rect(x+6,y+top,width-12,31,0.12,0.43,0.34,1) end
        line(top+5,(k==m.row and ">  " or "    ")..rows[k][1])
    end
    line(98+count*32,(ttl>0 and notice or hint):sub(1,50))
    line(122+count*32,"Haut/Bas   Entree / A   Retour / B   "..MENU_KEY.." Fermer")
    return true
end
local function browse(h,pos,event,index)
    close()
    local m=panel
    if m.h~=h then hide() return end
    local i,j=selected,point
    local p=state[i.."_"..j]
    local near=distance(pos,p)<2.1
    local allowed=near and (j==1 or active(i))
    local writing=m.stage=="words" and underground.typing()
    if writing then underground.writeKeys() end
    local rows={}
    local function add(label,fn) table.insert(rows,{label,fn}) end
    local function back()
        local parent=underground.parent(m.stage)
        if parent=="world" then hide() return end
        if parent then
            if m.stage=="words" then underground.clearText() end
            show(parent,1,h)
        elseif confirm then show("actions",1,h)
        elseif m.stage=="homes" or m.stage=="busy" then hide()
        elseif m.stage=="spots" then show("homes",i,h)
        elseif m.stage=="actions" then show("spots",j,h)
        else show("actions",1,h) end
    end
    local title,detail,hint=homes[i][1].." / "..spots[j],status(i),"Choisir une action"
    if task then
        m.stage="busy"
        title,detail="Activite en cours",homes[task.i][1]
        add("Continuer",hide)
        add("Interrompre",function() stop() hide() end)
    elseif m.stage=="busy" then hide() return
    elseif m.stage=="homes" then
        title="Mes logements"
        detail=status(m.row)
        hint="Choisir un logement pour voir ses activites"
        for a,v in ipairs(homes) do
            local door=state[a.."_1"]
            local tag=not door and "A placer" or state["own"..a] and "Achete" or active(a) and "Loue" or "Disponible"
            add(v[1].."   /   "..tag,function()
                selected=a point=1 show("spots",1,h)
            end)
        end
        add("Grassrivers Underground",function() underground.clearText() show("ug",1,h) end)
    elseif underground.parent(m.stage) then
        title,detail,hint=underground.menu(m.stage,h,pos,add,function(stage,row) show(stage,row or 1,h) end,hide)
    elseif m.stage=="spots" then
        title=homes[i][1]
        hint="Stock : "..(state["raw"..i] or 0).." provisions, "..(state["meal"..i] or 0).." repas, "..(state["water"..i] or 0).." eaux"
        for b,name in ipairs(spots) do
            local dest=state[i.."_"..b]
            local tag=dest and (math.floor(distance(pos,dest)).." m") or "A placer"
            add(name.."   /   "..tag,function() point=b show("actions",1,h) end)
        end
    elseif m.stage=="place" then
        detail="Confirmer la position actuelle ?"
        add("Annuler",back)
        add(p and "Remplacer le point" or "Enregistrer ici",function()
            mark(i,j,pos) back()
        end)
    elseif confirm then
        if not allowed or confirm.h~=h or confirm.i~=i or confirm.j~=j then
            back() log("Confirmation annulee") return
        end
        detail=confirm.label
        add("Annuler",back)
        add("Confirmer",function()
            local run=confirm.run
            hide()
            run()
        end)
    else
        local _,labels,actions=options(i,j,h)
        hint=not p and "Enregistrer ce point pour l'utiliser" or not near and "Approche-toi a moins de 2,1 m" or
            not allowed and "Louer ou acheter a la porte" or j==8 and "Les invitations se font a la porte" or hint
        for k,label in ipairs(labels) do
            add((allowed and "" or "[Verrouille] ")..label,function()
                if not allowed then log(hint) return end
                actions[k]()
                if confirm then m.row=1 m.signature=nil else hide() end
            end)
        end
        if p then add("Placer le GPS",function() gps(p) hide() end) end
        add(p and "Deplacer ce point" or "Enregistrer ma position",function() show("place",1,h) end)
        if j==1 then add("Memoriser ma tenue",function() rememberLook() hide() end) end
    end
    -- A changed action list must not redirect a validation to another item.
    local sig={}
    for k,r in ipairs(rows) do sig[k]=r[1] end
    local signature=table.concat(sig,"|")
    local changed=m.stage~="spots" and m.signature and m.signature~=signature and (not writing or preferList or not overlay())
    m.signature=signature
    if changed then m.row=1 end
    if list and (preferList or not overlay()) then
        if group then return end
        if openedList and (openedList~=m or changed) then
            releaseList()
            return
        end
        if openedList and event=="back" then
            releaseList()
            back()
            return
        elseif openedList and event=="picked" then
            releaseList()
            if rows[index] then rows[index][2]() end
            return
        end
        if not openedList then
            local choices={}
            for n,row in ipairs(rows) do choices[n]=row[1] end
            if m.stage=="spots" then
                -- Keep labels stable until the list is reopened.
                for n,name in ipairs(spots) do choices[n]=name..(state[i.."_"..n] and "" or " / A placer") end
            elseif confirm then choices[2]="Confirmer : "..confirm.label end
            local ok,shown,why=pcall(list.open,choices,{highlight=m.row})
            if ok and shown then openedList=m preferList=true return end
            preferList=false
            signal("Liste native indisponible : "..tostring(why or shown))
        else return end
    end
    if not overlay() then hide() signal("Affichage absent : verifier VISE et list_menu_helpers") return end
    local key=vise.input.just_pressed
    if (not writing and key(8)) or key(27) or pad("B") then back() return end
    if key(38) or pad("DPAD_UP") then m.row=m.row-1
    elseif key(40) or pad("DPAD_DOWN") then m.row=m.row+1 end
    m.row=(m.row-1)%#rows+1
    if m.stage=="homes" then detail=status(m.row) end
    if not render(m,title,detail,rows,hint) or group or changed then return end
    if key(13) or pad("A") then rows[m.row][2]() end
end

local clockError
local function sampleInput()
    local input=vise.input
    local key=input.just_pressed
    local writing=panel and panel.stage=="words" and underground.typing()
    if not writing and (key(MENU_KEY) or (MENU_KEY=="P" and key(0x50))) then return MENU_KEY end
    if key("F11") then return "F11" end
    if key("F10") then return "F10" end
    if input.pad_is_down then
        local right=pad("DPAD_RIGHT")
        local shoulder=pad("LB")
        if (right and input.pad_is_down("LB")) or (shoulder and input.pad_is_down("DPAD_RIGHT")) then
            return "LB+RIGHT"
        end
    end
end
local function tick(dt)
    dt=math.min(1,math.max(0,dt))
    cooldown=math.max(0,cooldown-dt)
    ttl=math.max(0,ttl-dt)
    if bridge then
        local ok,err=pcall(function() bridge:poll() end)
        if not ok then bridge=nil log("Extensions : "..tostring(err)) end
    end
    local source=request or sampleInput()
    request=nil
    if source then
        vise.log("[Grassrivers] input="..source.." overlay="..tostring(overlay()).." list="..tostring(list~=nil))
    end
    local event,index
    if list then
        local ok,e,n=pcall(list.update)
        if ok then event,index=e,n
        else releaseList() list=nil log("Liste native : "..tostring(e)) end
    end
    if not N.available() then
        underground.reset()
        hide() close() lastHour=nil
        if source then signal("Natives VISE indisponibles") end
        return
    end
    local h=player()
    local mission=ui.mission_flag and ui.mission_flag()
    local reason
    if not h then reason="Personnage indisponible"
    elseif mission then reason="Mission en cours"
    elseif unsuitable(h) then reason="Se mettre a pied, au sec"
    elseif not call("CAMERA::IS_SCREEN_FADED_IN","->b") then reason="Chargement en cours"
    elseif call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b") then reason="Cinematique en cours" end
    if h and not mission and not state.pending and call("CAMERA::IS_SCREEN_FADED_IN","->b") then
        local ok,err=pcall(clock)
        if not ok and clockError~=err then
            clockError=err log("Horloge indisponible : "..tostring(err))
        elseif ok then clockError=nil end
    end
    if reason then
        underground.reset()
        underground.tick(nil,dt,true)
        if source then signal(reason) end
        if panel then hide() end
        close() confirm=nil task=nil
        flames(nil,dt)
        routine(nil,nil,dt)
        return
    end
    local pressed=vise.input.just_pressed
    if source=="Diagnostic" then signal("Diagnostic VISE dans vise.log") return end
    if source and not state.pending then
        underground.reset()
        edit=false
        close()
        if panel then hide()
        else
            ttl=0
            preferList=list and (source=="F10" or source=="Extensions" or not overlay())
            underground.clearText()
            if source=="F11" then show("ug",1,h) else show("homes",selected,h) end
        end
        return
    end
    local pos=coords(h)
    if pressed("F6") then underground.reset() releaseList() panel=nil edit=not edit confirm=nil close() end
    if state.pending then
        releaseList() panel=nil close() confirm=nil
        flames(nil,dt)
        routine(nil,nil,dt)
        underground.reset()
        underground.tick(nil,dt,true)
        if pressed("F5") then recover() end
        notice="Paiement interrompu. Lire README avant F5"
        ttl=1
    else
        advance(h,pos,dt)
        flames(pos,dt)
        routine(h,pos,dt)
        underground.tick(pos,dt,panel or edit or task)
        if panel then browse(h,pos,event,index)
        elseif edit then
            close()
            if pressed("F1") then selected=selected%4+1 end
            if pressed("F2") then point=point%#spots+1 end
            if pressed("F3") then mark(selected,point,pos) end
            if pressed("F4") then gps(state[selected.."_"..point]) end
        elseif not state.pending then prompt(h,pos,dt) end
    end
    if overlay() then
        if edit then
            vise.ui.draw_text(30,90,"F1 "..homes[selected][1].."  F2 "..spots[point].."  F3 Placer  F4 GPS  F6 Quitter",1,1,1,1)
        end
        if not panel and ttl>0 then vise.ui.draw_text(30,120,notice,1,1,1,1) end
    end
end
local previous
vise.on_tick(function(dt)
    local ok,err=pcall(tick,dt)
    if not ok then
        releaseList() panel=nil confirm=nil close()
        if previous~=err then log(tostring(err)) previous=err end
    else previous=nil end
end)
vise.on_unload(function(reason)
    releaseList()
    close()
    if reason=="shutdown" or not N.available() then return end
    pcall(stop)
    pcall(underground.unload)
    pcall(extinguish)
    for _,c in pairs(remembered) do releaseLook(c) end
    if guest then
        guest.dismiss=true
        pcall(guestTick,0)
        if guest and guest.req then pcall(call,"VISE::_CREATE_RELEASE","u32->",guest.req) end
    end
end)
log("Grassrivers Lifestyle 0.3.1 | F11 Underground | P / F10")
vise.log("[Grassrivers] list="..tostring(list~=nil).." extensions="..tostring(bridge~=nil))

