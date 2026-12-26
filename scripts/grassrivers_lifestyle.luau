-- Grassrivers Underground 0.6.0 | standalone VISE Luau
vise.log("[Grassrivers] 0.6.0 init")
local N=vise.native or {}
local call=N.call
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
local loaded,state=pcall(function() return vise.storage.get("homes1") end)
if loaded and state==nil then state={hours=0} end
local writable=loaded and type(state)=="table" and type(state.hours)=="number"
if not writable then state={hours=0} log("Stockage indisponible : lecture seule") end
local function save(d)
    if not writable then log("Stockage indisponible") return false end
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
local lastHour
local function clock()
    local h=call("CLOCK::GET_CLOCK_HOURS","->i32")
    if lastHour and h~=lastHour then
        local elapsed=(h-lastHour)%24
        if not change({hours=state.hours+elapsed}) then return end
    end
    lastHour=h
end
-- Actor safeguards adapted from Wolgou/Leonida-Fire-Camp 0.9.0.
local SIT_HASH=0x74A70E3A -- sit_ground
local function valid(h) return h ~= nil and vise.native.handle_valid(h) end
local function exists(h)
    return valid(h) and vise.native.call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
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
local inviteNatives={"VISE::_CREATE_PED_TRACKED","VISE::_CREATE_RESULT","VISE::_CREATE_RELEASE",
    "STREAMING::IS_MODEL_IN_CDIMAGE","STREAMING::IS_MODEL_A_PED","PED::IS_PED_A_PLAYER",
    "PLAYER::_GET_PARTNER_PED","PERSCHAR::_GET_PERSCHAR_INDEX_FROM_PED_INDEX","PERSCHAR::_IS_PERSISTENT_CHARACTER_VALID",
    "TASK::TASK_START_SCENARIO_IN_PLACE_HASH","ENTITY::GET_ENTITY_MODEL","ENTITY::SET_ENTITY_VISIBLE","ENTITY::SET_ENTITY_ALPHA"}
local function gps(p)
    if p then call("HUD::_SET_NEW_WAYPOINT_AT_COORD","f32,f32,f32,i32->",p.x,p.y,p.z,0)
    else log("Point non enregistre") end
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
-- VISE world_poi_catalog.hpp, Leonida 1.0.2.1. These are area centres.
local function poi(name,x,y,z) return {name=name,x=x,y=y,z=z,area=true} end
local places={
    cafe=poi("Grassrivers Cafe & Deli",-2667.2,-4724.9,3),
    dock=poi("Kingfishers Dock",-3474,-4553,3),
    centre=poi("Grassrivers Center",-2531.3,-4598.6,2.7),
    royal=poi("Royal Bay Marina",-4582.9,-3290.2,2.7),
    marina=poi("Marina Building",-4946.1,-3182.2,3.7),
    marsh=poi("Marshland Burger Shack",-3585.9,-2911.1,2.7),
    xero=poi("Xero Gas Grassrivers",-6229.5,-761.2,8.5),
    garage=poi("Pay 'n' Spray Grassrivers",-6302.8,-665.8,8.6),
    snack=poi("Chihuahua Hotdogs",-3553.2,-2989.2,1.9),
}
local defaults={zone1=places.centre,zone2=places.royal,zone3=places.marsh,zone4=places.xero,
    buyer1=places.garage,buyer2=places.snack}
local function point(key)
    if state[key]~=nil then return state[key] end
    return defaults[key]
end
local function site(n) return point("zone"..n) end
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
-- Optional authored stories live outside the save and the ten in-game slots.
local pack,byKey,packPage={},{},1
local function readPack()
    local raw=require("grassrivers_stories")
    assert(type(raw)=="table" and raw.version==1,"version")
    local function count(t,max)
        assert(type(t)=="table","liste")
        local n=0
        for k in pairs(t) do
            assert(type(k)=="number" and k%1==0 and k>=1 and k<=max,"index")
            n=n+1
        end
        assert(n>0 and n==#t,"liste vide ou discontinue")
        return n
    end
    local function str(s,max)
        assert(type(s)=="string" and s:find("%S") and not s:find("%c"),"texte")
        local len=utf8.len(s)
        assert(len and len<=max,"texte trop long ou UTF-8 invalide : "..s)
        return s
    end
    local function num(v,default,min,max)
        if v==nil then return default end
        assert(type(v)=="number" and v%1==0 and v>=min and v<=max,"nombre hors limites")
        return v
    end
    local function enum(t,v)
        assert(t[v],"valeur inconnue : "..tostring(v))
        return t[v]
    end
    local cards,index={},{}
    for i=1,count(raw.scenarios,24) do
        local r=raw.scenarios[i]
        assert(type(r)=="table","scenario "..i)
        local id=str(r.id,32)
        assert(id:match("^[a-z0-9_]+$") and not index[id],"id invalide ou double : "..id)
        local pre,need
        if r.apres~=nil then
            local prior=index[r.apres]
            assert(prior and not prior.repeatable,"prerequis absent ou repetable : "..id)
            pre=prior.key
        end
        if r.si~=nil then
            assert(pre,"si sans apres")
            need=enum({prendre=1,aider=2},r.si)
        end
        assert(r.repetable==nil or type(r.repetable)=="boolean","repetable")
        local lines
        if r.note~=nil then
            lines={}
            for j=1,count(r.note,6) do lines[j]=str(r.note[j],36) end
        end
        local c={str(r.titre,28),str(r.situation,42),str(r.prendre,28),str(r.aider,28),
            enum({pecheur=1,habitant=2,intermediaire=3},r.personnage),
            enum({tabac=1,alcool=2,electronique=3,bijoux=4,colis=5,mallette=6},r.objet),
            num(r.quantite,1,1,3),enum({jour=1,tous=2,nuit=3},r.horaire or "tous"),
            num(r.poids,5,1,10),num(r.prime,100,0,1000),num(r.zone,0,0,10)}
        local entry={key="ext_"..id,c=c,lines=lines,pre=pre,need=need,repeatable=r.repetable}
        if r.lieu then
            entry.place=enum(places,r.lieu)
            assert(not entry.repeatable,"lieu avec repetable")
        end
        if r.depart then
            assert(lines and entry.place and not pre,"depart requiert une note et un lieu")
            entry.start=enum(places,r.depart)
        end
        index[id]=entry
        cards[i]=entry
    end
    return cards
end
local imported,result=pcall(readPack)
if imported then
    pack=result
    for _,v in ipairs(pack) do byKey[v.key]=v end
    vise.log("[Grassrivers] scenarios externes : "..#pack)
else
    vise.log("[Grassrivers] scenarios externes ignores : "..tostring(result))
end
local function unlocked(v)
    if not v.repeatable and state["done_"..v.key] then return false end
    if not v.pre then return true end
    local previous=state["done_"..v.pre]
    return previous~=nil and (not v.need or previous==v.need)
end
local function objective()
    for _,v in ipairs(pack) do
        if v.place and unlocked(v) then
            if v.start and not state["found"..v.key] then return v,v.start,true end
            return v,v.place,false
        end
    end
end
local function guidance()
    local v,p,first=objective()
    if not v then return "Enquete terminee" end
    return (first and "Note" or periods[v.c[8]]).." / "..p.name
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
    for _,v in ipairs(pack) do
        if not v.place and unlocked(v) and (v.c[11]==0 or v.c[11]==n) then include(v.c,v.key) end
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
        if p.area then
            if not buffer or not N.resolve("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD") then return end
            local z,normal=buffer.create(4),buffer.create(16)
            if not call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",p.x,p.y,p.z+1.5,z,normal) then return end
            local ground=buffer.readf32(z,0)
            if not (math.abs(ground-p.z)<2 and buffer.readf32(normal,8)>0.88) then return end
            p={x=p.x,y=p.y,z=ground}
        end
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
        local r=distance(pos,point("buyer"..n))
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
    local v,target,first=objective()
    local nearby=distance(pos,target)<38
    if nearby and scene and not scene.preview and not scene.quest then finish() end
    if not scene and nearby and not first and fits(v.c) and not paused and timer<=0 then
        scene={p=target,c=v.c,key=v.key,quest=true,read=v.start~=nil,time=110}
        log(v.c[1])
    end
    if scene then
        if not paused then scene.time=scene.time-dt end
        if scene.time<=0 or distance(pos,scene.p)>70 then finish() end
    elseif not nearby and timer<=0 and not paused and d>6 and (state.nextEvent or 0)<=state.hours then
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
    elseif b then drawActor(b,point("buyer"..b),models[b+1],pos,dt)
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
    if byKey[s.key] and choice~=3 then patch["done_"..s.key]=choice end
    local result="Rencontre ignoree"
    if choice==1 then
        if item(c[6])+c[7]>99 then log("Stock plein") return end
        patch["cargo"..c[6]]=item(c[6])+c[7]
        patch.locals=clamp((state.locals or 0)-1)
        result=goods[c[6]].." x"..c[7]
    elseif choice==2 then
        patch.locals=clamp((state.locals or 0)+2)
        local amount=c[10]+5*math.max(0,state.locals or 0)
        if pay(amount,patch) then finish() if s.quest then timer=0 log(guidance()) end end
        return
    end
    if change(patch) then
        finish()
        if s.quest and choice~=3 then timer=0 log(guidance()) else log(result) end
    end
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
    if byKey[id] then return byKey[id].lines end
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
    local v,dest,first=objective()
    if not state.offlineEvents and not s and distance(pos,dest)<20 then
        if first then
            return "Un ticket tache de sang",{"Lire la note","GPS du cafe"},{function()
                reader(v.key,v.lines,v.c[1],"world",h,false)
                if state["found"..v.key] then log(guidance()) end
            end,function() gps(dest) end}
        elseif not fits(v.c) then
            return v.c[8]==3 and "Revenir entre 19 h et 6 h" or "Revenir entre 6 h et 19 h",
                {"Voir le lieu"},{function() gps(dest) end}
        end
    end
    if s and distance(pos,s.p)<(s.p.area and 20 or 5) then
        deal=nil
        local id=s.noteId or (byKey[s.key] and s.key) or (s.key>100 and s.key-85 or s.key)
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
    local bp=b and point("buyer"..b)
    if state.offlineEvents or not bp or d>=(bp.area and 18 or 3) then deal=nil return end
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
local parents={external="ug",noteDelete="noteEdit",notebook="ug",noteIndex="ug",noteEdit="noteIndex",notePlace="noteEdit",readNote="notebook",ug="world",stock="ug",map="ug",slots="ug",writer="slots",erase="writer",placeUG="map",words="writer",letters="words"}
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
        local _,dest=objective()
        if dest then add("GPS : "..guidance(),function() gps(dest) leave() end) end
        for n,buyer in ipairs(buyers) do
            local spot=point("buyer"..n)
            if spot then add("GPS "..buyer.." / "..(spot.name or "Perso"),function() gps(spot) leave() end) end
        end
        add("Scenarios externes ("..#pack..")",function() packPage=1 go("external") end)
        if scene then add("GPS : "..scene.c[1],function() gps(scene.p) leave() end) end
        return "Grassrivers Underground","Habitants : "..(state.locals or 0),dest and guidance() or "Zones et receleurs"
    elseif stage=="external" then
        local pages=math.max(1,math.ceil(#pack/9))
        if #pack==0 then add("Aucun fichier valide / vise.log",function() go("ug") end) end
        for n=(packPage-1)*9+1,math.min(#pack,packPage*9) do
            local v=pack[n]
            add("Test : "..v.c[1],function()
                if state.offlineEvents or scene then log("Activer ou terminer la rencontre en cours") return end
                scene={preview=true,key=v.key,p=pos,c=v.c,time=110}
                leave()
            end)
        end
        if pages>1 then add("Page suivante",function() packPage=packPage%pages+1 go("external") end) end
        return "Scenarios externes","Essai sur place, sans progression","Le test ignore les conditions"
    elseif stage=="noteIndex" or stage=="notebook" then
        local book=stage=="notebook"
        local pageNumber=book and bookPage or notePage
        local ids={}
        for n=1,25 do
            if not book or state["found"..n] then table.insert(ids,n) end
        end
        if book then
            local extra={}
            for k in pairs(state) do
                if type(k)=="string" and k:match("^foundext_") then table.insert(extra,k:sub(6)) end
            end
            table.sort(extra)
            for _,id in ipairs(extra) do table.insert(ids,id) end
        end
        local pages=math.max(1,math.ceil(#ids/9))
        for j=(pageNumber-1)*9+1,math.min(#ids,pageNumber*9) do
            local id=ids[j]
            local old=state["found"..id]
            local title=book and old.title or noteName(id)
            add((type(id)=="string" and "Import" or id>15 and "Perso "..(id-15) or tostring(id)).." / "..title,function()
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
            add(name.." : "..rep(b).." / GPS",function() gps(point("buyer"..b)) leave() end)
        end
        add("Habitants : "..(state.locals or 0),function() go("ug") end)
        return "Inventaire","Prix Cypress / Blackwater","Vente sur place uniquement"
    elseif stage=="map" or stage=="placeUG" then
        local key=location<=10 and "zone"..location or "buyer"..(location-10)
        local chosen=point(key)
        local name=location<=10 and "Zone "..location or buyers[location-10]
        if stage=="placeUG" then
            add("Annuler",function() go("map") end)
            add((which=="restore" and "Retablir " or which=="remove" and "Effacer " or "Placer ici : ")..name,function()
                if which=="restore" then
                    if not state.pending then
                        local d=copy(state)
                        d[key]=nil
                        if save(d) then finish() deal=nil go("map") end
                    end
                    return
                end
                if which~="remove" then
                    for a=1,12 do
                        local k=a<=10 and "zone"..a or "buyer"..(a-10)
                        if key~=k and distance(pos,point(k))<12 then log("Espacer les sites de 12 m") return end
                    end
                end
                local value=false
                if which~="remove" then value=pos end
                if change({[key]=value}) then finish() deal=nil go("map") end
            end)
        else
            add("Zone suivante : "..(location%10+1),function() location=location%10+1 go("map") end)
            for b,label in ipairs(buyers) do add("Receleur : "..label,function() location=10+b go("map") end) end
            add((chosen and "Deplacer " or "Placer ")..name,function() which="set" go("placeUG") end)
            if defaults[key] and state[key]~=nil then
                add("Retablir le lieu initial",function() which="restore" go("placeUG") end)
            end
            if chosen then
                add("GPS : "..name,function() gps(chosen) leave() end)
                add("Supprimer "..name,function() which="remove" go("placeUG") end)
            end
        end
        return name,chosen and (chosen.name or "Enregistre") or "Non place","Sur un sol plat et sec, hors des maisons"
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

local group
local ui=vise.gameui or {}
local function close()
    if group then
        local ok,done,err=pcall(ui.group_close,group.id)
        if ok and (done or err=="not_found") then group=nil
        else group.stale=true end
    end
end
local function dispatch(h,dt,title,labels,actions)
    if not ui.group or not ui.group_poll then return end
    local gen=ui.generation and ui.generation()
    if group and group.gen~=gen then group=nil end
    local key=title..table.concat(labels,"|")
    if group and (group.stale or group.key~=key or group.h~=h or group.age>22) then close() return end
    if cooldown>0 then return end
    if not group then
        local id,why=ui.group(title,labels)
        if type(id)=="number" and id>0 then group={id=id,key=key,h=h,age=0,gen=gen}
        else
            if h=="panel" then
                vise.log("[Grassrivers] GameUI: "..tostring(why or id))
                if vise.ui and vise.ui.draw_text then
                    pcall(vise.ui.draw_text,30,120,"GameUI indisponible : fermer avec F10 puis F11",1,1,1,1)
                end
            end
            cooldown=2
        end
        return
    end
    group.age=group.age+dt
    local slot,err=ui.group_poll(group.id)
    if slot==0 then return end
    if actions[slot] then
        group=nil
        cooldown=0.4
        actions[slot]()
    elseif err=="not_found" then group=nil
    else close() cooldown=1 end
end
local MENU_KEY="P"
local panel
local list,preferList,openedList
local function releaseList()
    if openedList then
        openedList=nil
        pcall(list.close)
    end
end

local forced,brokenUI=false,false
local function pressed(key)
    local ok,v=pcall(vise.input.just_pressed,key)
    return ok and v==true
end
local function pad(key,held)
    local f=held and vise.input.pad_is_down or vise.input.pad_just_pressed
    if not f then return false end
    local ok,v=pcall(f,key)
    return ok and v==true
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
    return not brokenUI and ok and ready
end
local function hide()
    releaseList()
    close()
    panel=nil
    cooldown=0.4
end
show=function(stage,row,h)
    panel={stage=stage,row=row or 1,h=h}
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
    line(8,"GRASSRIVERS   /   UNDERGROUND                         "..m.row.." / "..#rows)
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

local function browse(h,pos,event,index,reason,dt)
    local m=panel
    local writing=m.stage=="words" and underground.typing()
    if writing then underground.writeKeys() end
    local rows={}
    local function add(label,fn) table.insert(rows,{label,fn}) end
    local function back()
        local parent=underground.parent(m.stage)
        if not parent or parent=="world" then hide() return end
        if m.stage=="words" then underground.clearText() end
        show(parent,1,h)
    end
    local title,detail,hint
    if reason then
        title,detail,hint="Grassrivers 0.6.0",reason,"Diagnostic : vise.log"
        add(reason,hide)
        add("Fermer",hide)
    else
        title,detail,hint=underground.menu(m.stage,h,pos,add,function(stage,row) show(stage,row,h) end,hide)
    end
    -- A changed action list must not redirect a validation to another item.
    local sig={}
    for k,r in ipairs(rows) do sig[k]=r[1] end
    local signature=table.concat(sig,"|")
    local changed=m.signature and m.signature~=signature and (not writing or preferList or not overlay())
    m.signature=signature
    if changed then m.row=1 end
    if not forced and list and (preferList or not overlay()) then
        if group then close() return end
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

            local ok,shown=pcall(list.open,choices,{highlight=m.row})
            if ok and shown then openedList=m preferList=true return end
            preferList=false
            if not overlay() then forced=true end
        else return end
    end
    if forced or not overlay() then
        local n=#rows
        if not writing and (pressed(8) or pressed(27)) then close() back() return end
        if pressed(38) or pressed(40) then
            local delta=pressed(38) and -1 or 1
            close()
            m.row=(m.row-1+delta)%n+1
            return
        end
        local r=m.row
        local heading=title.." "..r.."/"..n
        local labels={rows[r][1],"Suivant","Precedent","Retour"}
        if group and group.h=="panel" and group.key==heading..table.concat(labels,"|")
            and not changed and pressed(13) then
            close()
            rows[r][2]()
            return
        end
        local function shift(delta)
            return function() m.row=(r+delta-1)%n+1 end
        end
        if not ui.group then hide() log("Affichage VISE et GameUI absents") return end
        dispatch("panel",dt,heading,labels,
            {rows[r][2],shift(1),shift(-1),back})
        return
    end
    local key=pressed
    if (not writing and key(8)) or key(27) or pad("B") then back() return end
    if key(38) or pad("DPAD_UP") then m.row=m.row-1
    elseif key(40) or pad("DPAD_DOWN") then m.row=m.row+1 end
    m.row=(m.row-1)%#rows+1
    local ok,drawn=pcall(render,m,title,detail,rows,hint)
    if not ok or not drawn then brokenUI=true log("HUD indisponible, passage GameUI") return end
    if group then close() return end
    if changed then return end
    if key(13) or pad("A") then rows[m.row][2]() end
end

-- Read shortcuts before polling world state. No menu_bridge dependency.
local held,attempted=false,false
local function shortcut()
    local writing=panel and panel.stage=="words" and underground.typing()
    local lb=pad("LB",true)
    local right=pad("DPAD_RIGHT",true)
    local combo=lb and right
    local edge=(combo and not held) or (lb and pad("DPAD_RIGHT")) or (right and pad("LB"))
    held=combo
    if pressed("F10") or pressed(121) then return "F10" end
    if pressed("F11") or pressed(122) then return "F11" end
    if not writing and (pressed("P") or pressed(80)) then return "P" end
    if edge then return "LB+RIGHT" end
end
local function loadList()
    if attempted then return end
    attempted=true
    local ok,mod=pcall(function() return require("list_menu_helpers") end)
    if ok and type(mod)=="table" and mod.open and mod.close and mod.update then list=mod end
end
local function world()
    if not N.available or not N.available() then return nil,nil,"Natives VISE indisponibles" end
    local h=player()
    if not h then return nil,nil,"Personnage indisponible" end
    if ui.mission_flag and ui.mission_flag()==true then return nil,nil,"Mission en cours" end
    if unsuitable(h) then return nil,nil,"Se mettre a pied au sec" end
    if not call("CAMERA::IS_SCREEN_FADED_IN","->b") or call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b") then
        return nil,nil,"Chargement ou cinematique"
    end
    return h,coords(h)
end
local welcome=12
local previous,started,clockError,lastReason
local function tick(dt)
    dt=math.min(1,math.max(0,dt or 0))
    cooldown=math.max(0,cooldown-dt)
    ttl=math.max(0,ttl-dt)
    local source=shortcut()
    if source then
        welcome=0
        vise.log("[Grassrivers] input="..source.." HUD="..tostring(overlay()).." GameUI="..tostring(ui.group~=nil))
        underground.reset()
        close()
        if panel then
            local switch=source=="F10" and not forced
            hide()
            if not switch then return end
        end
        forced=source=="F10" and ui.group~=nil
        preferList=false
        if not forced and not overlay() then loadList() end
        underground.clearText()
        show("ug",1,nil)
        ttl=0
        cooldown=0
    end
    local event,index
    if list then
        local ok,e,n=pcall(list.update)
        if ok then event,index=e,n else releaseList() list=nil end
    end
    local ok,h,pos,reason=pcall(world)
    if not ok then
        reason="Erreur native : "..tostring(h)
        h=nil pos=nil
    elseif not writable then reason="Stockage VISE indisponible"
    elseif state.pending then
        if h and pressed("F5") then recover() end
        reason="Paiement interrompu : voir F5"
    end
    if reason~=lastReason or source then
        lastReason=reason
        if reason then vise.log("[Grassrivers] "..reason) end
    end
    if h and not reason then
        if not started then
            started=true
            log("Grassrivers 0.6.0 | F11 / P / L1 + droite | F10 secours")
        end
        local good,err=pcall(clock)
        if not good and clockError~=err then clockError=err log("Horloge : "..tostring(err)) end
    end
    if panel then
        if not forced and not overlay() then loadList() end
        if panel.h and (panel.h~=h or reason) then hide() return end
        if not panel.h then
            if reason then panel.blocked=true
            elseif panel.blocked then hide() return
            else panel.h=h end
        end
        if source then return end
        browse(h,pos,event,index,reason,dt)
        return
    end
    if reason then
        close()
        underground.reset()
        if N.available and N.available() then underground.tick(nil,dt,true) end
    else
        underground.tick(pos,dt,false)
        local title,labels,actions=underground.context(pos,h)
        if title then
            welcome=0
            dispatch(h,dt,title,labels,actions)
        elseif welcome>0 and not state.zone1 then
            welcome=welcome-dt
            dispatch(h,dt,"Grassrivers 0.6.0",{"Ouvrir Underground","Ignorer"},{
                function()
                    welcome=0
                    forced=true
                    underground.clearText()
                    show("ug",1,h)
                end,
                function() welcome=0 end})
        else close() end
    end
    if ttl>0 and overlay() then pcall(vise.ui.draw_text,30,120,notice,1,1,1,1) end
end
vise.on_tick(function(dt)
    local ok,err=pcall(tick,dt)
    if not ok then
        hide()
        if previous~=err then log(tostring(err)) previous=err end
        if overlay() then pcall(vise.ui.draw_text,30,120,"Grassrivers : voir vise.log",1,1,1,1) end
    else previous=nil end
end)
if vise.on_unload then
    vise.on_unload(function(reason)
        hide()
        if reason~="shutdown" and N.available and N.available() then pcall(underground.unload) end
    end)
end
vise.log("[Grassrivers] 0.6.0 ready | F11 / F10 / P")
