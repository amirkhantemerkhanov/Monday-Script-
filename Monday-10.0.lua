-- Monday | M or Right Shift. Settings > Расстановка HUD. Local profiles by UserId.
-- Monday V10.0 | Roblox client. Requires the project's original modules.
-- A client chunk may not have a parent LocalScript. Unload also follows the GUI.
-- Dump_112832411017399, client snapshot, revision unknown (archive SHA-256
-- 15e5009e53e0e5995dbd9fa7f2ad0766b5dc1788d0a27cde24be58bb2efae7d9).
-- CameraController 466-496,584: look is the pick ray, yaw/pitch drive the view.
-- InputController 522-568,619-770,1789-1821,1964-1987: synchronous attack vs queued press.
-- HitPrediction 73-145 and AttackOutcome 24-94: smash and crit are independent.
-- Classic charge rule from the original client.
-- DamageCalculation 360, ClientState 14-36,408-413,471-490, FireOverlay 487-493.
-- MovementController 3766-3776,3815-3821. HP and fire affect sampling only.
-- KeyBindings 22-28,299-304,370-421; MovementController 1655-1729,2329-2367.
-- ClientState 471-490 runs MCTick at Input+1 before the camera update.
-- Client selection and swing only. The server decides whether damage applies.
local LOW_HEALTH_FRACTION = 0.25 -- UI and scan policy, not a game threshold
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
if not me then error("[Monday] Client LocalPlayer required", 0) end
local gui = me:WaitForChild("PlayerGui", 15)
if not gui then warn("[Monday] PlayerGui unavailable") return end
local id = "Monday_KillAura"
if gui:FindFirstChild(id) or gui:FindFirstChild("MixHack_KillAura") then
    warn("[Monday V10.0] Уже запущена другая копия. Сначала нажми «Выйти» в её меню.")
    return
end

local screen = Instance.new("ScreenGui")
screen.Name, screen.ResetOnSpawn = id, false
screen.Parent = gui
local menuOpen, sprintAssist, ui = false, true, nil
-- Classic waits for full charge. Crit-only remains an explicit menu choice.
local critOnly = false
local ready, active, focused, closed = false, false, true, false
local bound, loading = false, false
local swap={enabled=false,bound=false,key=Enum.KeyCode.G,count=1,down=false}
local combo={key=Enum.KeyCode.X,down=false}
local wind={key=Enum.KeyCode.V,down=false}
local auto={pot=false,totem=false,busy=false,pending={},potionCache={},nextPotion=0,retryTotem=0}
local visual={style=1,power=2,strength=1,x=3,y=3,z=3,tilt=3,retry=0}
-- Local options from the reference. Speeds are degrees per 1/20 s, lead in ms.
-- KillAura covers all directions. Rotation speeds only affect the local model.
local aim={yawSpeed=48.5,pitchSpeed=44.5,lead=0,range=3,point=1,
    priority=3,vertical=false,rotate=true}
local pose={}
-- Cycle remembers only local swings. A replacement character starts fresh.
local swungAt=setmetatable({}, {__mode="k"})
local cycleOwner
local function resetCycle()
    table.clear(swungAt)
    cycleOwner=nil
end
local function restoreAngles()
    local c=pose.camera
    if not c then return end
    pose.camera=nil
    if c.yaw==pose.writtenYaw then c.yaw=pose.oldYaw end
    if c.pitch==pose.writtenPitch then c.pitch=pose.oldPitch end
end
local function clearAim()
    restoreAngles()
    table.clear(pose)
end
local loadTimer
local function cancelTimer()
    if loadTimer then
        pcall(task.cancel,loadTimer)
        loadTimer=nil
    end
end
local connections = {}
local function listen(signal, fn)
    table.insert(connections, signal:Connect(fn))
end
local riskLabel
local keys, blindness
local brakeTarget, brakeChar, brakeTick, resumeTick, pulse, pulseTick, restoreRun
local function releasePulse()
    if pulse then
        keys.setVirtual(pulse,false)
        pulse = nil
    end
end
local function cancelRunChange()
    releasePulse()
    brakeTarget, brakeChar, brakeTick, resumeTick, restoreRun = nil, nil, nil, nil, nil
end
local function display(note)
    if ui and not closed then ui.render(note) end
end
local ext={
    cfg={targetHud=true,hudColor=1,hudDigits=1,strafeRate=3,runSpeed=false,runRate=3,noSlow=false,noWeb=false,flight=false,flightRate=4,liftRate=3,pursuit=true,side=2,orbitGap=4,chaseRange=3,breaker=false,autoFly=true,fly=false,engine=3,policy=1,interval=2,threshold=2,power=2,criticals=false,hold=false,esp=false,seek=2,gap=3,steer=3,fall=2,style=1,color=1,size=2,speed=2,arc=3,fade=2,thick=2},
    max={},images={},time=0,
    colors={Color3.fromRGB(75,240,211),Color3.fromRGB(199,144,255),Color3.fromRGB(255,90,121),Color3.new(1,1,1)}
}
local function unbind()
    if ext.clear then ext.clear() end
    resetCycle()
    clearAim()
    cancelRunChange()
    if not bound then return end
    bound = false
    Run:UnbindFromRenderStep(id .. "_Pose")
    Run:UnbindFromRenderStep(id .. "_BeforeMove")
    Run:UnbindFromRenderStep(id .. "_AfterMove")
    Run:UnbindFromRenderStep(id)
end
local function cleanup()
    if closed then return end
    closed, active, loading, ready = true, false, false, false
    if ext.destroy then ext.destroy() end
    cancelTimer()
    for _, c in ipairs(connections) do c:Disconnect() end
    connections={}
    if auto.stop then auto.stop() end
    if visual.stop then visual.stop() end
    if wind.stop then wind.stop() end
    if swap.stop then swap.stop() end
    unbind()
    if ui then ui.dispose() end
end
listen(screen.Destroying, cleanup)
if script and script.Destroying then
    listen(script.Destroying, function()
        if not closed then cleanup() screen:Destroy() end
    end)
end

local state, camera, inputs, inventory, melee, spear, menu, remote, world
local teams, boxes, attributes, blocks, prediction, movement, damage
local dummy
local function loadModules()
    local deadline = os.clock() + 15
    local function get(parent, name)
        local child = parent:FindFirstChild(name) or parent:WaitForChild(name, math.max(0,deadline-os.clock()))
        assert(child, parent.Name .. "." .. name .. " unavailable")
        return child
    end
    local function module(parent, name, ...)
        local source = get(parent, name)
        assert(source:IsA("ModuleScript"), name .. " is not a ModuleScript")
        local api = require(source)
        assert(type(api) == "table", name .. " invalid")
        for _, fn in ipairs({...}) do
            assert(type(api[fn]) == "function", name .. "." .. fn .. " unavailable")
        end
        return api
    end
    local root = get(me,"PlayerScripts")
    local shared = get(RS,"Shared")
    local input = get(root,"input")
    state = module(root,"ClientState","hasEffect")
    keys = module(input,"KeyBindings","isDown","setVirtual","isTouchMode")
    blindness = module(get(shared,"core"),"Enums").StatusEffect.BLINDNESS
    assert(blindness ~= nil, "Enums.StatusEffect.BLINDNESS unavailable")
    camera = module(input,"CameraController")
    inputs = module(input,"InputController","pick")
    prediction = module(input,"HitPrediction","plan")
    movement = module(input,"MovementController","serverFall","serverSprinting","critState","onClimbable","isSprinting")
    damage = module(get(shared,"combat"),"DamageCalculation")
    assert(type(damage.FULL_STRENGTH) == "number" and damage.FULL_STRENGTH >= 0
        and damage.FULL_STRENGTH < 1, "Invalid DamageCalculation.FULL_STRENGTH")
    assert(inputs._swapTest and type(inputs._swapTest.attack) == "function",
        "InputController._swapTest.attack unavailable")
    inventory = module(get(root,"player"),"ClientInventory","attackStrength","held","claimBatchOpen","swapWindow")
    melee = module(input,"AimAssist","meleeInHand")
    spear = module(input,"SpearClient","attackRange","piercingWeapon","canAttack")
    menu = module(input,"NativeMenuGate","open")
    remote = module(get(root,"entities"),"RemotePlayers","forCharacter","position","isDead")
    world = module(get(root,"world"),"ClientWorld")
    teams = module(get(shared,"duel"),"DuelTeam","allied")
    boxes = module(get(shared,"core"),"HitboxRegistry","getPlayerDefFor","playerFeetFromRoot")
    attributes = module(get(shared,"combat"),"AttributeRegistry","entityRangeLocal")
    blocks = module(get(shared,"world"),"BlockClip","clip")
    local ok,reason=pcall(function()
        local ids=module(get(shared,"items"),"SpearWeapons").IDS
        assert(type(ids)=="table" and #ids>0 and type(inventory.get)=="function"
            and type(inventory.select)=="function","Spear Swap API missing")
        swap.ids={}
        for _,idValue in ipairs(ids) do swap.ids[idValue]=true end
    end)
    wind.available=false
    local windOK,windErr=pcall(function()
        assert(type(inventory.get)=="function" and type(inventory.select)=="function"
            and type(movement.isGrounded)=="function" and type(movement.velocity)=="function"
            and type(movement.isInWater)=="function" and type(camera.lookFrom)=="function"
            and type(inputs._swapTest.use)=="function" and type(keys.takeJumpPress)=="function",
            "Wind Jump API missing")
        wind.gui=module(get(root,"ui"),"Gui","cooldownPercent")
    end)
    wind.available=windOK
    if not windOK then warn("[Monday] Wind Jump: "..tostring(windErr)) end
    -- require() can yield inside pcall. Keep optional modules out of aura startup.
    local function optional(parent,name,...)
        if not parent or not parent:FindFirstChild(name) then return end
        local loaded,api=pcall(module,parent,name,...)
        if loaded then return api end
        warn("[Monday] "..name.." "..tostring(api))
    end
    -- InputController already requires DummyClient in this dump. Other versions
    -- can still use the player path when the optional bot API is missing.
    if type(movement.velocity)=="function" and type(movement.isGrounded)=="function" and type(movement.isInWater)=="function" then
        ext.api=optional(input,"ElytraController","isGliding","hasUsableGlider","tryStart","stop")
    end
    ext.icons=optional(root:FindFirstChild("ui"),"ItemIcons","draw","drop","has")
    ext.skins=optional(root:FindFirstChild("render"),"ModelTextureCache","get")
    ext.textures=optional(shared:FindFirstChild("generated"),"TextureIds")
    ext.walkAPI=optional(shared:FindFirstChild("core"),"Suffocation","pushOut")
    local render=optional(root:FindFirstChild("entities"),"CharacterRenderer","shieldTicks")
    local ledger=optional(input,"HitLedger","shieldStops")
    local items=optional(shared:FindFirstChild("items"),"ItemRegistry","get")
    ext.runItems=items
    if render and ledger and items and type(damage.blockingAngle)=="function"
        and type(damage.shieldBlockDelayTicks)=="function" and type(inventory.get)=="function"
        and type(inventory.select)=="function" and type(remote.motion)=="function" then
        ext.shieldAPI={render=render,ledger=ledger,items=items}
    end
    dummy=optional(root:FindFirstChild("entities"),"DummyClient","pickables","folderOf","isDead")
    if not dummy then warn("[Monday] DummyClient недоступен. Цели только из Players.") end
    auto.gui=wind.gui
    auto.load=function(kind)
        if type(inventory.click)~="function" or type(inventory.get)~="function" then return false end
        auto.container=auto.container or optional(shared:FindFirstChild("items"),"ContainerLogic","resolve")
        if not auto.container then return false end
        if kind=="totem" then
            local constants=optional(shared:FindFirstChild("core"),"Constants")
            auto.offhand=constants and constants.OFFHAND_SLOT
            return auto.offhand==40 and type(inventory.offhand)=="function"
        end
        if not windOK then return false end
        auto.potions=auto.potions or optional(shared:FindFirstChild("combat"),"PotionRegistry","get","isBeneficial","isInstant")
        return auto.potions~=nil
    end
    visual.load=function()
        return optional(root:FindFirstChild("firstperson"),"SwingState","of","getAnimation")
    end
    swap.available=ok
    combo.available=ok and type(spear.jabTargets)=="function"
        and type(inventory.tickStartHeld)=="function" and type(movement.velocity)=="function"
    if not ok then warn("[Monday] Spear Swap: "..tostring(reason)) end
end

local function finite(n)
    return type(n) == "number" and n > -math.huge and n < math.huge
end
local function validPoint(v)
    return v and finite(v.X) and finite(v.Y) and finite(v.Z)
end
local function pauseReason(allowUsing)
    if menuOpen then return "Меню Monday" end
    if not focused then return "Нет фокуса" end
    if UIS:GetFocusedTextBox() then return "Ввод текста" end
    if not me.Character or not me.Character.Parent or state.dead or not finite(state.health)
        or state.health <= 0 then return "Ожидание персонажа" end
    if state.using and not allowUsing then return "Предмет в использовании" end
    if state.frozen then return "Движение заблокировано" end
    if state.uiOpen or state.frontEnd or state.pauseMenuOpen or menu.open() then return "Игровое меню" end
    if state.cursorFree then return "Свободный курсор" end
    if state.gameMode == "Spectator" then return "Наблюдатель" end
end
local function paused()
    return pauseReason() ~= nil
end
-- SpearWeapons 115,160-162: registered spear IDs. ClientInventory 331-338,811-821,
-- 1445-1475: hotbar 0..8. InputController 656-689 and SpearClient 86-111:
-- request a normal jab. HitPrediction 490-511 determines any movement separately.
local function slotValid(index)
    return finite(index) and index>=0 and index<=8 and index%1==0
end
-- Wind Jump, Dump_112832411017399. KeyBindings 299-320 latches jump for
-- MovementController 1667-1714. A rising jump has positive vy (1470-1489).
-- InputController 104-117,1108-1157,1194-1232,1817-1819 uses degrees.
-- CameraController 70-74: positive pitch looks down. Gui 780-793 checks
-- ItemRegistry 269-273 cooldown. No velocity changes or projectile messages.
local function windNote(text)
    if ui and not closed then ui.windNote(text) end
end
local function ordinaryStack(item)
    return type(item)=="table" and type(item.id)=="string"
        and (item.count==nil or (finite(item.count) and item.count>0))
end
local function windStack(stack)
    return ordinaryStack(stack) and stack.id=="wind_charge"
end
local function cancelWind()
    local job=wind.job
    wind.job=nil
    if not job then return end
    if job.bound then Run:UnbindFromRenderStep(id.."_Wind") end
    if job.pending and state.tick==job.tick and not keys.isDown("jump") then
        -- A pulse stays queued until the next movement tick even after release.
        pcall(keys.takeJumpPress)
    end
    if job.origin~=job.slot and inventory.selected==job.slot and me.Character==job.character
        and not state.dead and state.gameMode~="Spectator" then
        local ok,err=pcall(inventory.select,job.origin)
        if not ok then warn("[Monday] Wind slot: "..tostring(err)) end
    end
end
wind.stop=cancelWind

local function chargeReady()
    local remaining=wind.gui.cooldownPercent("wind_charge",0)
    return finite(remaining) and remaining==0
end
local function useDownward()
    local pitch,look=camera.pitch,camera.look
    local down=camera.lookFrom(camera.yaw,90)
    camera.pitch,camera.look=90,down
    local ok,used=pcall(inputs._swapTest.use)
    if camera.look==down and camera.pitch==90 then
        camera.pitch,camera.look=pitch,look
    end
    if not ok then error(used,0) end
    return used
end
local function windFrame()
    local job=wind.job
    if not job or job.fired then return end
    if closed or not ready or paused() or me.Character~=job.character
        or inventory.selected~=job.slot or not windStack(inventory.held()) then
        cancelWind()
        return
    end
    if os.clock()>job.deadline or not finite(state.tick) or state.tick<job.tick then
        cancelWind()
        windNote("Прыжок не начался")
        return
    end
    if state.tick==job.tick then return end
    job.pending=false
    local _,vy=movement.velocity()
    if movement.isGrounded() or not finite(vy) or vy<=0 then
        cancelWind()
        windNote("Нет подъёма · отмена")
        return
    end
    if inventory.claimBatchOpen() then return end
    if not chargeReady() or not finite(camera.pitch) or not finite(camera.yaw)
        or not validPoint(camera.look) then
        cancelWind()
        windNote("Бросок недоступен")
        return
    end
    job.fired=true
    local ok,used=pcall(useDownward)
    if wind.job~=job then return end
    cancelWind()
    if not ok then error(used,0) end
    if used and wind.gui.cooldownPercent("wind_charge",0)>0 then
        windNote("Заряд · бросок вниз")
    else
        windNote("Бросок не подтверждён")
    end
end
local function windError(err)
    cancelWind()
    windNote("Ошибка Wind Jump")
    warn("[Monday] Wind Jump: "..tostring(err))
end
local function startWind()
    if closed or wind.job or auto.busy or not ready or paused() then return end
    if not wind.available then windNote("Wind Jump недоступен") return end
    if swap.job or inventory.claimBatchOpen() then windNote("Слот занят") return end
    if not movement.isGrounded() or state.gliding or movement.isInWater() then
        windNote("Нужна опора под ногами")
        return
    end
    if not chargeReady() then windNote("Заряд · перезарядка") return end
    local origin=inventory.selected
    if not slotValid(origin) or not finite(state.tick) then return end
    local slot
    if windStack(inventory.held()) then
        slot=origin
    else
        for i=0,8 do
            if windStack(inventory.get(i)) then slot=i break end
        end
    end
    if slot==nil then windNote("Нет заряда в хотбаре") return end
    cancelRunChange()
    local job={origin=origin,slot=slot,character=me.Character,tick=state.tick,
        deadline=os.clock()+0.45}
    wind.job=job
    if slot~=origin then inventory.select(slot) end
    if wind.job~=job or closed or paused() or inventory.selected~=slot
        or not windStack(inventory.held()) then
        cancelWind()
        return
    end
    Run:BindToRenderStep(id.."_Wind",Enum.RenderPriority.Camera.Value+4,function()
        local ok,err=pcall(windFrame)
        if not ok then windError(err) end
    end)
    job.bound=true
    if not keys.isDown("jump") then
        job.pending=true
        keys.setVirtual("jump",true)
        keys.setVirtual("jump",false)
    end
end
local function triggerWind()
    local ok,err=pcall(startWind)
    if not ok then windError(err) end
end

local function swapNote(msg)
    if ui and not closed then ui.swapNote(msg) end
end
local function clearSwap(restore)
    if swap.bound then
        Run:UnbindFromRenderStep(id.."_Spear")
        swap.bound=false
    end
    local job=swap.job
    swap.job=nil
    if restore and job and job.chosen and job.origin~=job.slot and me.Character==job.character
        and inventory.selected==job.slot and not state.dead and state.gameMode~="Spectator" then
        local ok,err=pcall(inventory.select,job.origin)
        if not ok then warn("[Monday] Slot: "..tostring(err)) end
        if not job.combo then
            if inventory.selected~=job.origin then
                swapNote("Слот не восстановлен")
            else
                local flushed,why=pcall(inventory.flushSelection)
                if not flushed then warn("[Monday] Slot: "..tostring(why)) end
            end
        end
    end
end
local function stopSwap()
    swap.enabled=false
    swap.down=false
    clearSwap(true)
    swapNote(nil)
end
swap.stop=stopSwap
local function isSpear(stack)
    return type(stack)=="table" and swap.ids[stack.id]==true and spear.piercingWeapon(stack)
end
-- ClientInventory p43 changes selected locally. Commit the wind slot with
-- p36 before switching to the spear. InputController.attack flushes the spear.
local function selectSwapSlot(job,slot)
    if inventory.selected~=job.slot then clearSwap(false) return false end
    if job.slot~=slot then
        local prior=job.slot
        job.slot=slot
        local ok,err=pcall(inventory.select,slot)
        if swap.job~=job then return false end
        if inventory.selected==prior then job.slot=prior end
        if not ok then error(err) end
    end
    if inventory.selected~=slot or me.Character~=job.character or paused() then
        clearSwap(true)
        swapNote("Выбор слота прерван")
        return false
    end
    return true
end
local function swapFrame()
    local job=swap.job
    if not job or job.combo or closed or not swap.enabled then return end
    if not ready or paused() or not finite(state.tick) then clearSwap(true) return end
    local tick=state.tick
    if me.Character~=job.character or inventory.selected~=job.slot then
        clearSwap(false)
        swapNote("Смена слота · отмена")
        return
    end
    if job.sent==job.count then
        if tick~=job.lastTick or os.clock()>=job.deadline then clearSwap(true) end
        return
    end
    if os.clock()>=job.deadline then clearSwap(true) swapNote("Копьё не готово") return end
    if job.lastTick==tick or inventory.claimBatchOpen() then return end
    local stack=inventory.get(job.spearSlot)
    if not ordinaryStack(stack) or not isSpear(stack) or stack.id~=job.weapon then
        clearSwap(true)
        swapNote("Копьё сменилось")
        return
    end
    if job.windSlot~=nil then
        if not windStack(inventory.get(job.windSlot)) then
            clearSwap(true) swapNote("Заряд ветра исчез") return
        end
        if not selectSwapSlot(job,job.windSlot) then return end
        if not windStack(inventory.held()) then clearSwap(true) swapNote("Нет заряда ветра") return end
        if not job.windSelected then
            inventory.flushSelection()
            if swap.job~=job then return end
            job.windSelected=true
        end
        if paused() or me.Character~=job.character or inventory.selected~=job.windSlot
            or not windStack(inventory.held()) then clearSwap(true) return end
        if inventory.claimBatchOpen() then return end
        local current=inventory.get(job.spearSlot)
        if not ordinaryStack(current) or current.id~=job.weapon or not isSpear(current) then
            clearSwap(true) swapNote("Копьё сменилось") return
        end
        if not selectSwapSlot(job,job.spearSlot) then return end
        job.windSlot=nil
    end
    local weapon=inventory.held()
    if not ordinaryStack(weapon) or not isSpear(weapon) or weapon.id~=job.weapon then
        clearSwap(true) swapNote("Копьё сменилось") return
    end
    if not finite(state.attackTicker) or state.attackTicker<=0
        or not spear.canAttack(weapon) or inventory.claimBatchOpen() then
        if not job.waiting then swapNote("Копьё · перезарядка") job.waiting=true end
        return
    end
    if closed or not swap.enabled or swap.job~=job or paused() or state.tick~=tick
        or inventory.selected~=job.slot or me.Character~=job.character then return end
    job.lastTick=tick
    inputs._swapTest.attack()
    if swap.job~=job then return end
    if state.tick~=tick or state.attackTicker~=0 then
        clearSwap(true) swapNote("Клиент не начал укол") return
    end
    job.sent=job.sent+1
    job.waiting=false
    job.deadline=os.clock()+2
    swapNote("ЛКМ · "..job.sent.." / "..job.count)
end
local safeSwap
local function beginSwap()
    if wind.job or auto.busy then return end
    if closed or not swap.enabled or not ready or swap.job or paused() or not finite(state.tick) then return end
    local origin=inventory.selected
    if not slotValid(origin) then swapNote("Нет активного слота") return end
    if type(inventory.flushSelection)~="function" then swapNote("Выбор слота недоступен") return end
    local windSlot,spearSlot,weapon
    for i=0,8 do
        local item=inventory.get(i)
        if windStack(item) and (windSlot==nil or i==origin) then
            windSlot=i
        elseif ordinaryStack(item) and isSpear(item) and (spearSlot==nil or i==origin) then
            spearSlot,weapon=i,item.id
        end
    end
    if windSlot==nil then swapNote("Нет заряда ветра в хотбаре") return end
    if spearSlot==nil then swapNote("Нет копья в хотбаре") return end
    cancelRunChange()
    swap.job={origin=origin,slot=origin,chosen=true,windSlot=windSlot,spearSlot=spearSlot,
        weapon=weapon,character=me.Character,count=swap.count,sent=0,deadline=os.clock()+2}
    Run:BindToRenderStep(id.."_Spear",Enum.RenderPriority.Camera.Value+3,function()
        if swap.job then safeSwap(swapFrame) end
    end)
    swap.bound=true
    swapFrame()
end
safeSwap=function(fn)
    local ok,err=pcall(fn)
    if not ok then
        stopSwap()
        swapNote("Ошибка Spear Swap")
        if not closed then ui.sync() end
        warn("[Monday] Spear Swap: "..tostring(err))
    end
end
local function toggleSwap()
    if swap.enabled then stopSwap() return end
    if not ready or not swap.available then swapNote("Модули копья недоступны") return end
    swap.enabled=true
end

-- Dump_112832411017399 (hash above), DummyClient p31-p33, p40, p44.
-- A dummy has a negative Id. pick() returns its Folder, not a Player.
-- Keep both the folder and Id across ticks so a reused Id cannot inherit a jab.
local function pickedObject(p)
    if type(p)=="table" then return p.Character end
    return p
end
local function targetId(p)
    if type(p)=="table" then return p.dummyId end
    return p.UserId
end

local function liveDummy(p)
    local f,idValue=p.Character,p.dummyId
    return dummy~=nil and f and f.Parent and f:GetAttribute("Id")==idValue
        and dummy.folderOf(idValue)==f and not dummy.isDead(idValue)
        and not f:GetAttribute("Dead") and not f:GetAttribute("Ally")
        and f:GetAttribute("Arena")==me:GetAttribute("MCArena")
        and not teams.allied(me,f)
end

-- Read the same world-space bounds as InputController 422-451. The cap
-- is a local guard for a broken iterator, not an assumed server limit.
local function collectDummies()
    local snapshot={}
    local count=0
    for folder,key,x0,y0,z0,x1,y1,z1 in dummy.pickables() do
        count+=1
        if count>512 then error("DummyClient.pickables limit") end
        if finite(key) and key<0 and key%1==0 and typeof(folder)=="Instance" and folder:IsA("Folder")
            and finite(x0) and finite(y0) and finite(z0) and finite(x1) and finite(y1) and finite(z1)
            and x1>x0 and y1>y0 and z1>z0 then
            local target={dummyId=key,Character=folder}
            if liveDummy(target) then
                local x,z=(x0+x1)*0.5,(z0+z1)*0.5
                local w,h=math.min(x1-x0,z1-z0)*0.5,y1-y0
                if finite(x) and finite(z) and finite(w) and finite(h) and w>0 then
                    snapshot[key]={target=target,x=x,z=z,feet=y0,w=w,h=h}
                end
            end
        end
    end
    return snapshot
end
local function dummySnapshot()
    if not dummy then return end
    local ok,result=pcall(collectDummies)
    if ok then return result end
    dummy=nil
    warn("[Monday] DummyClient отключён до перезапуска: "..tostring(result))
end

local function enemy(p)
    if type(p)=="table" then return liveDummy(p) end
    return p ~= me and p.Parent == Players and p.Character and p.Character.Parent
        and p.Character:GetAttribute("Pose") ~= "dead"
        and p:GetAttribute("MCTabGameMode") ~= "Spectator" and not remote.isDead(p)
        and not teams.allied(me,p)
end

local function playerBounds(p)
    local char = p.Character
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local body, stale = remote.forCharacter(p.UserId,char)
    if not body and stale then return end
    local pos = root.Position
    if body then pos = remote.position(body) end
    if not validPoint(pos) then return end
    local def = boxes.getPlayerDefFor(char:GetAttribute("Pose") or "standing",p)
    if not def or not finite(def.width) or not finite(def.height) or def.width <= 0 or def.height <= 0 then return end
    local feet = boxes.playerFeetFromRoot(pos.Y)
    if not finite(feet) then return end
    local w, h = def.width*0.5, def.height
    return pos.X,pos.Z,feet,w,h,body
end

-- Nearest surface distance, in the same world units as entityRangeLocal.
local function candidate(p, eye, limit, bounds)
    if not enemy(p) then return end
    local px,pz,feet,w,h,body
    if type(p)=="table" then
        if not bounds then
            local current=dummySnapshot()
            bounds=current and current[p.dummyId]
        end
        if not bounds or bounds.target.Character~=p.Character or bounds.target.dummyId~=p.dummyId then return end
        px,pz,feet,w,h=bounds.x,bounds.z,bounds.feet,bounds.w,bounds.h
    else
        px,pz,feet,w,h,body=playerBounds(p)
        if not px then return end
    end
    local dx, dz = px-eye.X, pz-eye.Z
    local dy = feet+h*0.5-eye.Y
    local ax, ay, az = math.max(0,math.abs(dx)-w),math.max(0,math.abs(dy)-h*0.5),math.max(0,math.abs(dz)-w)
    local dist = ax*ax+ay*ay+az*az
    if dist > limit then return end
    -- HitboxRegistry 215-225,261-263. Points stay inside the current hitbox.
    -- RemotePlayers 430-436 returns world units per second.
    local fraction=0.5
    if aim.point==1 then
        -- Keep the sampled height stable during a short burst.
        local seed=math.floor(state.tick/6)+targetId(p)%65536*131
        fraction=0.35+0.45*(math.sin(seed*12.9898)*43758.5453%1)
    elseif aim.point==3 then
        fraction=0.88
    end
    local x,y,z=dx,dy+(fraction-0.5)*h,dz
    if body and aim.lead>0 and type(remote.velocity)=="function" then
        local v=remote.velocity(body)
        if validPoint(v) then
            local t=aim.lead/1000
            x+=math.clamp(v.X*t,-w*0.9,w*0.9)
            z+=math.clamp(v.Z*t,-w*0.9,w*0.9)
            y=dy+math.clamp(y-dy+v.Y*t,-h*0.45,h*0.45)
        end
    end
    -- First intersection along this ray, even when its endpoint is off-centre.
    local entry=0
    if ax>0 then entry=math.max(entry,ax/math.abs(x)) end
    if ay>0 then entry=math.max(entry,ay/math.abs(y)) end
    if az>0 then entry=math.max(entry,az/math.abs(z)) end
    if (x*x+y*y+z*z)*entry*entry > limit then
        x=dx-math.clamp(dx,-w,w)
        y=dy-math.clamp(dy,-h*0.5,h*0.5)
        z=dz-math.clamp(dz,-w,w)
        entry=1
    end
    if x*x+y*y+z*z<1e-10 then x,y,z=dx,dy,dz end
    if x*x+y*y+z*z<1e-10 then
        -- The eye coincides with the box centre. A forward ray starts inside.
        local look=camera.look
        if not validPoint(look) then return end
        x,y,z=look.X,look.Y,look.Z
    end
    if blocks.clip(world.world,eye.X,eye.Y,eye.Z,eye.X+x*entry,eye.Y+y*entry,eye.Z+z*entry,blocks.NONE)~=nil then
        -- Partial cover: try two interior points, each with its own
        -- intersection, range and block check. The final pick is mandatory.
        for i=1,2 do
            local altY=dy+(i==1 and 0.38 or -0.3)*h
            local t=0
            if ax>0 then t=math.max(t,ax/math.abs(dx)) end
            if ay>0 then t=math.max(t,ay/math.abs(altY)) end
            if az>0 then t=math.max(t,az/math.abs(dz)) end
            local length2=dx*dx+altY*altY+dz*dz
            if length2>1e-10 and length2*t*t<=limit
                and blocks.clip(world.world,eye.X,eye.Y,eye.Z,eye.X+dx*t,eye.Y+altY*t,eye.Z+dz*t,blocks.NONE)==nil then
                return dist,dx,altY,dz
            end
        end
        return
    end
    return dist,x,y,z
end

local lastTick, lastHealth, lastFire, lastHurt
local lastScanTick,lastScanTime
-- Dump_112832411017399, same client as above. ContainerLogic.resolve 87-111,
-- swap 968-1019, ClientInventory.click 1566-1615, Constants.OFFHAND_SLOT 37.
-- ClientInventory.get uses inventory indices, click uses menu indices.
local function bagReady()
    local bag=inventory.state
    return type(bag)=="table" and bag.menu=="inventory" and bag.carried==nil
        and not inventory.claimBatchOpen()
end
local function menuSlot(index)
    -- Only main inventory and hotbar. Never select armour or crafting slots.
    if index<0 or index>35 then return end
    local source=index<9 and index+36 or index
    local section,resolved=auto.container.resolve("inventory",source)
    if section=="inv" and resolved==index then return source end
end
local function equipTotem(now)
    if inventory.offhand()~=nil or now<auto.retryTotem then return false end
    -- Prefer the backpack to keep the hotbar intact.
    for offset=0,35 do
        local index=(9+offset)%36
        local item=inventory.get(index)
        if ordinaryStack(item) and item.id=="totem_of_undying" then
            local source=menuSlot(index)
            if not source or not bagReady() or inventory.offhand()~=nil then return false end
            auto.retryTotem=now+0.25
            inventory.click(source,auto.offhand,"swap")
            if inventory.offhand()~=nil then auto.retryTotem=0 end
            return true
        end
    end
    auto.retryTotem=now+0.2
    return false
end

-- ItemRegistry 642-645, PotionRegistry 109-121,181-200,346-348.
-- Cache only static registry facts. Effect presence is always queried live.
local function potionEffects(item)
    if not ordinaryStack(item) then return end
    local key=item.id
    local cached=auto.potionCache[key]
    if cached~=nil then return cached end
    local name=key:match("^splash_potion_(.+)$")
    if not name then
        auto.potionCache[key]=false
        return
    end
    local def=auto.potions.get(name)
    auto.potionCache[key]=false
    if not def or type(def.effects)~="table" or #def.effects==0 or def.instant then return end
    for _,effect in ipairs(def.effects) do
        local kind=effect.effect
        if type(kind)~="string" or not auto.potions.isBeneficial(kind)
            or auto.potions.isInstant(kind) then return end
    end
    auto.potionCache[key]=def.effects
    return def.effects
end
local function missing(effects)
    if not effects then return false end
    for _,entry in ipairs(effects) do
        if state.hasEffect(entry.effect) or auto.pending[entry.effect] then return false end
    end
    return true
end
local function usePotion(job)
    if job.bag then
        inventory.click(job.bag,job.slot,"swap")
    end
    local item=inventory.get(job.slot)
    if not ordinaryStack(item) or item.id~=job.name or not missing(job.effects)
        or inventory.selected~=job.origin or not bagReady() or paused() then return false end
    if job.slot~=job.origin then inventory.select(job.slot) end
    local held=inventory.held()
    if not ordinaryStack(held) or held.id~=job.name or inventory.selected~=job.slot
        or closed or paused() or not movement.isGrounded() or swap.job or wind.job
        or not missing(job.effects) or not bagReady() then return false end
    return useDownward()
end
local function restorePotion(job)
    if job.character~=me.Character or state.dead or closed then return end
    if inventory.selected==job.slot and job.slot~=job.origin then inventory.select(job.origin) end
    -- Only undo our own temporary swap; never replace a newly moved item.
    if job.bag and bagReady() and inventory.get(job.index)==job.before then
        local item=inventory.get(job.slot)
        if (job.before and item==nil) or (item and item.id==job.name) then
            inventory.click(job.bag,job.slot,"swap")
        end
    end
end
local function checkPotions(now)
    if now<auto.nextPotion or not movement.isGrounded() or state.gliding
        or movement.isInWater() or not finite(camera.pitch) or not finite(camera.yaw)
        or not validPoint(camera.look) then return end
    auto.nextPotion=now+0.1
    local origin=inventory.selected
    if not slotValid(origin) then return end
    local free
    for index=0,35 do
        local item=inventory.get(index)
        if index<9 and not item and free==nil then free=index end
        local effects=potionEffects(item)
        if missing(effects) and auto.gui.cooldownPercent(item.id,0)==0 then
            local slot=index
            local source
            if index>8 then
                source=menuSlot(index)
                if not source then return end
                slot=free or ((origin+1)%9)
            end
            local job={origin=origin,slot=slot,bag=source,index=index,character=me.Character,
                before=inventory.get(slot),name=item.id,effects=effects}
            auto.nextPotion=now+0.55
            auto.busy=true
            local ok,used=pcall(usePotion,job)
            local restored,err=pcall(restorePotion,job)
            auto.busy=false
            if not restored then error(err,0) end
            if not ok then error(used,0) end
            if used then
                for _,entry in ipairs(effects) do auto.pending[entry.effect]=true end
            end
            return
        end
    end
end
local function autoStep()
    if not ready or closed or auto.busy or auto.tick==state.tick then return end
    auto.tick=state.tick
    if not finite(state.tick) or state.tick<=0 then return end
    if auto.character~=me.Character then
        auto.character=me.Character
        auto.pending={}
        auto.nextPotion,auto.retryTotem=0,0
    end
    -- Once a throw was accepted, don't consume another of the same kind
    -- before seeing the effect. A toggle or a new character resets this.
    for kind in pairs(auto.pending) do
        if state.hasEffect(kind) then auto.pending[kind]=nil end
    end
    if paused() or swap.job or not bagReady() then return end
    local now=os.clock()
    if auto.totem and equipTotem(now) then return end
    if auto.pot and not wind.job and lastTick~=state.tick
        and not inventory.swapWindow() then checkPotions(now) end
end
local function stopAuto()
    if auto.bound then Run:UnbindFromRenderStep(id.."_Items") end
    auto.bound,auto.pot,auto.totem,auto.busy=false,false,false,false
    auto.tick,auto.character=nil,nil
    auto.pending={}
end
auto.stop=stopAuto
local function toggleItem(kind)
    if not ready or closed or auto[kind.."Loading"] then return end
    if not auto[kind] and not auto[kind.."Ready"] then
        local loader=auto.load
        auto[kind.."Loading"]=true
        if ui then ui.sync() end
        local ok,result=pcall(loader,kind)
        auto[kind.."Loading"]=false
        if closed or not ready or loader~=auto.load then return end
        auto[kind.."Ready"]=ok and result==true
        if not ok then warn("[Monday] "..kind.." "..tostring(result)) end
        if not auto[kind.."Ready"] or not menuOpen then return end
    end
    auto[kind]=not auto[kind]
    if kind=="pot" then
        auto.pending={}
        auto.nextPotion=0
    else
        auto.retryTotem=0
    end
    if not auto.pot and not auto.totem then stopAuto() return end
    if auto.bound then return end
    auto.bound=true
    Run:BindToRenderStep(id.."_Items",Enum.RenderPriority.Camera.Value+6,function()
        if auto.tick==state.tick or closed then return end
        local ok,err=pcall(autoStep)
        if not ok then
            stopAuto()
            if ui and not closed then ui.sync() end
            warn("[Monday] Items: "..tostring(err))
        end
    end)
end

-- ViewModel 3092-3097,3313-3315,3344-3353,3740-3794. Only the private
-- first-person viewport is adjusted. The workspace camera is never moved.
-- SwingState 95-112,197-213 supplies the existing visual animation phase.
local function restoreView()
    local cam=visual.cam
    if cam and cam.Parent and visual.applied and cam.CFrame==visual.applied then
        cam.CFrame=visual.base
    end
    visual.cam,visual.base,visual.applied,visual.phase=nil,nil,nil,nil
end
local function stopView()
    if visual.bound then Run:UnbindFromRenderStep(id.."_View") end
    visual.bound=false
    restoreView()
    visual.viewport=nil
end
visual.stop=stopView
local function drawView()
    if closed or not ready or not focused or state.dead then
        if visual.cam then restoreView() end
        return
    end
    local view=visual.viewport
    if not view or not view.Parent or view.Parent.Parent~=gui then
        if visual.cam then restoreView() end
        if os.clock()<visual.retry then return end
        visual.retry=os.clock()+0.5
        local layer=gui:FindFirstChild("ViewModelGui")
        view=layer and layer:FindFirstChild("ViewModelViewport")
        if not view or not view:IsA("ViewportFrame") then return end
        visual.viewport=view
    end
    local cam=view.CurrentCamera
    if not view.Visible or not view.Parent.Enabled or not cam or cam.Parent~=view then
        if visual.cam then restoreView() end
        return
    end
    if cam~=visual.cam then
        restoreView()
        visual.cam=cam
    end
    local frame=cam.CFrame
    local unchanged=visual.applied==frame
    if not unchanged then visual.base=frame end
    local phase=0
    if visual.style>1 then
        local swing=visual.api.of(me)
        if swing and swing.hand=="main" then
            local value=visual.api.getAnimation(swing,state.partialTick or 0)
            if finite(value) then phase=math.clamp(value,0,1) end
        end
    end
    if unchanged and visual.phase==phase then return end
    visual.phase=phase
    local pose=visual.offset
    if phase>0 and phase<1 then
        local a=math.sin(math.pi*phase)*visual.strength
        local b=math.sin(math.pi*phase*2)*visual.strength
        if visual.style==2 then
            pose=pose*CFrame.new(-0.15*a,0.06*b,0)*CFrame.Angles(0.06*b,0.09*a,-0.30*a)
        elseif visual.style==3 then
            pose=pose*CFrame.new(0,0.13*b,0.03*a)*CFrame.Angles(0.20*b,0,0.07*a)
        else
            pose=pose*CFrame.new(0,0.025*b,-0.18*a)*CFrame.Angles(-0.07*b,0,0.04*b)
        end
    end
    cam.CFrame=visual.base*pose:Inverse()
    visual.applied=cam.CFrame
end
local function syncView()
    visual.phase=nil
    if visual.style==1 and visual.x==3 and visual.y==3 and visual.z==3 and visual.tilt==3 then
        stopView()
        return
    end
    visual.offset=CFrame.new((visual.x-3)*0.07,(visual.y-3)*0.07,(visual.z-3)*0.07)
        *CFrame.Angles(0,0,math.rad((visual.tilt-3)*10))
    if visual.bound then return end
    visual.bound=true
    Run:BindToRenderStep(id.."_View",Enum.RenderPriority.Camera.Value+5,function()
        local ok,err=pcall(drawView)
        if not ok then
            stopView()
            warn("[Monday] Swing: "..tostring(err))
        end
    end)
end
local function resetView()
    visual.style,visual.power,visual.strength=1,2,1
    visual.x,visual.y,visual.z,visual.tilt=3,3,3,3
    stopView()
end

local function reset()
    ext.clear()
    resetCycle()
    clearAim()
    cancelRunChange()
    lastScanTick,lastScanTime=nil,nil
    riskLabel=nil
    lastHealth, lastFire, lastHurt = nil, nil, nil
end

local function refreshVitals(tick)
    local hp, maxHP, hurt = state.health, state.maxHealth, state.hurtTick
    local fire = me.Character:GetAttribute("OnFire") == true
    local low = finite(maxHP) and maxHP > 0 and hp <= maxHP * LOW_HEALTH_FRACTION
    local changed = lastHealth ~= hp or lastFire ~= fire or lastHurt ~= hurt
    lastHealth, lastFire, lastHurt = hp, fire, hurt
    riskLabel = nil
    if fire or low then
        riskLabel = (fire and "Горение · " or "") .. (low and "Мало HP · " or "") .. math.ceil(hp) .. " HP"
    elseif hurt == tick then
        riskLabel = "Получен урон"
    end
    return changed
end

-- Cheap movement checks before scanning the players. Only plan() can approve a swing.
local function waitReason()
    local _, grounded, water = movement.critState()
    if water then return "Жду крит · вода" end
    if movement.onClimbable() then return "Жду крит · лестница" end
    if state.hasEffect(blindness) then return "Жду крит · слепота" end
    local fall = movement.serverFall()
    if grounded or not finite(fall) or fall <= 0 then return "Жду крит · нужно падение" end
end

-- Dump_112832411017399, ItemRegistry 207-215, MovementController 3766-3772,
-- 3807-3817. A predicted smash can clear serverFall before landing.
-- Re-arm only on ascent, landing or a new character, never on a slot change.
local maceSpent
local function descending()
    if type(movement.velocity) ~= "function" then return false end
    local _, vy = movement.velocity()
    local _, grounded, water = movement.critState()
    if grounded or (finite(vy) and vy > 0) or maceSpent ~= me.Character then
        maceSpent = nil
    end
    return grounded == false and not water and not state.gliding and finite(vy)
        and vy < 0 and not movement.onClimbable()
end

local function readiness()
    local held = inventory.held()
    if not melee.meleeInHand() or spear.piercingWeapon(held) or spear.attackRange(held) then
        return "Выбери оружие ближнего боя"
    end
    local strength = inventory.attackStrength(0.5)
    if not finite(strength) or strength < 0 or strength > 1 then return "Нет данных о заряде" end
    if inventory.claimBatchOpen() then return "Инвентарь занят" end
    if inventory.swapWindow() then return "Смена слота" end
    if not spear.canAttack(held) then return "Оружие не готово" end
    if ext.axeJob then
        if strength<1 then return "Перезарядка",nil,strength end
        return nil,"classic"
    end
    if ordinaryStack(held) and held.id == "mace" and descending() then
        if maceSpent then return "Мейс · взмах уже был" end
        return nil, "mace"
    end
    -- HitPrediction.plan and AttackOutcome.of use serverFall and actual contact.
    -- Do not spend the charged attack during a descent before fall is registered.
    if ext.cfg.criticals and not ext.lock and not state.gliding then
        if strength<=damage.FULL_STRENGTH then return "Перезарядка",nil,strength end
        local _,ground,water=movement.critState()
        if water or movement.onClimbable() or state.hasEffect(blindness) then
            if critOnly then return waitReason(),"crit" end
        elseif ground==false then
            local fall=movement.serverFall()
            if finite(fall) and fall>0 then return nil,"crit" end
            return "Criticals · жду снижение","crit"
        elseif critOnly then
            return "Criticals · жду сход с края","crit"
        end
        if strength<1 then return "Перезарядка",nil,strength end
        return nil,"classic"
    end
    if not critOnly and not (ext.lock and ext.cfg.hold) then
        if strength < 1 then return "Перезарядка",nil,strength end
        return nil, "classic"
    end
    if strength <= damage.FULL_STRENGTH then return "Перезарядка",nil,strength end
    return waitReason(), "crit"
end

local function movingForward()
    return not keys.isTouchMode() and keys.isDown("forward") and not keys.isDown("back")
        and not keys.isDown("sneak")
end

-- The game latches sprint after a double tap. Releasing Ctrl alone does not
-- clear it. Opposite input cancels forward acceleration during MCTick only.
local function beforeMove()
    restoreAngles()
    ext.before()
    releasePulse()
    if not brakeTarget and not resumeTick then return end
    if not active or closed or not (critOnly or ext.cfg.criticals or (ext.lock and ext.cfg.hold)) or paused() or not movingForward() then
        cancelRunChange()
        return
    end
    local tick = state.tick
    if resumeTick then
        if resumeTick ~= tick or keys.isDown("sprint") or movement.isSprinting() then
            resumeTick = nil
            return
        end
        pulse = "sprint"
    else
        local reason, mode = readiness()
        if tick ~= brakeTick or lastTick == tick or not movement.isSprinting()
            or not movement.serverSprinting() or reason or mode ~= "crit" or not enemy(brakeTarget)
            or brakeTarget.Character ~= brakeChar or not validPoint(camera.entityEye) or not world.world then
            return
        end
        local reach = attributes.entityRangeLocal(state.gameMode == "Creative")
        if not finite(reach) or reach <= 0 or not candidate(brakeTarget,camera.entityEye,math.min(3,reach,aim.range)^2) then return end
        restoreRun = not keys.isDown("sprint")
        pulse = "back"
    end
    pulseTick = tick
    keys.setVirtual(pulse,true)
end

local function afterMove()
    ext.restore()
    local used = pulse
    releasePulse()
    if not used or state.tick == pulseTick then return end
    if used == "back" and restoreRun and not movement.isSprinting() then
        resumeTick = state.tick
    else
        resumeTick = nil
    end
    brakeTarget, brakeChar, brakeTick = nil, nil, nil
end

-- ClientInventory p19 reads state.inv[selected]. Compare a snapshot of the
-- melee stack fields from p4 (id, count, durability), even for a fresh table.
-- Bundles are not melee weapons. Abort on a slot change or invalid stack.
local function handSnapshot()
    local slot,item=inventory.selected,inventory.held()
    if not slotValid(slot) or (item~=nil and not ordinaryStack(item)) then return end
    return {slot=slot,id=item and item.id,count=item and item.count,
        durability=item and item.durability}
end
local function matchesHand(hand,item)
    if inventory.selected~=hand.slot then return false end
    if item==nil then return hand.id==nil end
    return ordinaryStack(item) and item.id==hand.id and item.count==hand.count
        and item.durability==hand.durability
end

local function comboValid(job,tick)
    return swap.job==job and ready and not closed and not paused() and me.Character==job.character
        and state.tick==tick and lastTick~=tick and not auto.busy and not wind.job
        and inventory.selected==job.slot and not inventory.claimBatchOpen()
        and descending() and not maceSpent and os.clock()<job.deadline
end
local function attackAllowed(job,tick)
    if job then
        return comboValid(job,tick) and tick>job.jabTick and not spear.attackRange(inventory.tickStartHeld())
    end
    return active and not closed and not paused() and state.tick==tick and lastTick~=tick
        and me.Character==cycleOwner and not wind.job and not swap.job and not auto.busy
end

local function attackSelected(player, char, tick, mode, hand, job)
    if not attackAllowed(job,tick) or not enemy(player)
        or player.Character ~= char or inventory.claimBatchOpen() or inventory.swapWindow() then
        return "Пауза"
    end
    if mode == "crit" and (movement.serverSprinting() or movement.isSprinting()) then
        if sprintAssist and not resumeTick and movingForward() and movement.isSprinting() and movement.serverSprinting() then
            brakeTarget, brakeChar, brakeTick = player, char, tick
            return "Жду крит · сброс спринта"
        end
        return "Жду крит · спринт"
    end
    local smash = false
    if mode ~= "classic" then
        local plan = prediction.plan()
        local outcome = type(plan) == "table" and plan.outcome
        if type(outcome) ~= "table" then return "Нет прогноза удара" end
        if mode == "mace" then
            if not matchesHand(hand,plan.weapon) or type(outcome.smash) ~= "boolean"
                or not finite(outcome.damage) or outcome.damage <= 0 then return "Нет прогноза мейса" end
            smash = outcome.smash
        elseif outcome.crit ~= true or movement.serverSprinting() or movement.isSprinting() then
            return "Жду крит"
        end
    end
    local reason, currentMode = readiness()
    if reason then return reason end
    if currentMode~=mode or not matchesHand(hand,inventory.held()) then
        lastScanTick=nil
        return currentMode~=mode and "Смена типа удара" or "Смена оружия"
    end
    if not attackAllowed(job,tick) or player.Character ~= char or not enemy(player) then
        return "Пауза"
    end
    if state.health ~= lastHealth or state.hurtTick ~= lastHurt
        or (me.Character:GetAttribute("OnFire") == true) ~= lastFire then
        lastScanTick=nil
        clearAim()
        return "Обновление состояния"
    end
    if inputs.pick() ~= pickedObject(player) then return "Цель сменилась" end
    if not attackAllowed(job,tick) or player.Character~=char or not enemy(player)
        or inventory.claimBatchOpen() or inventory.swapWindow() then return "Пауза" end
    if not matchesHand(hand,inventory.held()) then
        lastScanTick=nil
        return "Смена оружия"
    end
    -- InputController 634-651,764-770: an early return need not swing.
    -- Only a fresh ticker reset can advance Cycle and start a visual turn.
    local before=state.attackTicker
    if not finite(before) or before<0 then return "Нет данных о взмахе" end
    if before==0 then return "Ожидание нового тика" end
    lastTick=tick
    inputs._swapTest.attack()
    if state.attackTicker~=0 then return "Клиент не начал взмах" end
    if closed or state.tick~=tick or player.Character~=char
        or (job and (swap.job~=job or me.Character~=job.character))
        or (not job and (not active or me.Character~=cycleOwner)) then return "Состояние изменилось" end
    if aim.priority==3 then swungAt[char]=tick end
    if mode=="mace" then
        maceSpent=me.Character
        return smash and "Мейс · замах Smash" or "Мейс · взмах в падении",true
    end
    if mode=="crit" and ext.cfg.criticals then return "Прогноз · крит",true end
    return "Взмах",true
end

local function directed(direction,fn,...)
    local previous=camera.look
    camera.look=direction
    local ok,result,swung=pcall(fn,...)
    if camera.look==direction then camera.look=previous end
    if not ok then error(result,0) end
    return result,swung
end

-- CameraController 70-74. +Y up, yaw zero toward +Z, pitch positive down.
local function angles(d,fallback)
    local flat=math.sqrt(d.X*d.X+d.Z*d.Z)
    local yaw=flat>1e-7 and math.deg(math.atan2(-d.X,d.Z)) or fallback
    return yaw,math.deg(math.atan2(-d.Y,flat))
end
local function turn(item,dt)
    local y,p=angles(camera.look,0)
    local prevY,prevP=pose.yaw or y,pose.pitch or p
    local goalY,goalP=angles(item.direction,prevY)
    local step=math.clamp(finite(dt) and dt or 1/60,0,0.1)*20
    local dy=(goalY-prevY+180)%360-180
    pose.yaw=(prevY+math.clamp(dy,-aim.yawSpeed*step,aim.yawSpeed*step)+180)%360-180
    pose.pitch=prevP+math.clamp(goalP-prevP,-aim.pitchSpeed*step,aim.pitchSpeed*step)
    pose.player,pose.char,pose.owner=item.player,item.char,me.Character
    pose.tick=state.tick
end

-- CharacterRenderer (bytecode p105, pc 474-509; p123 PreRender) samples
-- local yaw/pitch. MCCamera has already built the view at Camera+1.
-- Limit the override to third-person drawing and restore before simulation.
local function drawPose()
    restoreAngles()
    if not active or closed or not aim.rotate or not pose.player then return end
    if camera.mode~="front" and camera.mode~="back" then return end
    if not finite(camera.yaw) or not finite(camera.pitch) or pose.tick~=state.tick then return end
    if paused() or auto.busy or wind.job or swap.job or me.Character~=pose.owner
        or pose.player.Character~=pose.char or not enemy(pose.player) then return end
    pose.oldYaw,pose.oldPitch=camera.yaw,camera.pitch
    pose.writtenYaw,pose.writtenPitch=pose.yaw,aim.vertical and pose.pitch or camera.pitch
    pose.camera=camera
    camera.yaw,camera.pitch=pose.writtenYaw,pose.writtenPitch
end

local function nearer(a,b)
    if aim.priority==3 then
        local ta,tb=swungAt[a.char] or 0,swungAt[b.char] or 0
        if ta~=tb then return ta<tb end
    end
    if aim.priority==1 and a.dot~=b.dot then return a.dot>b.dot end
    if a.distance~=b.distance then return a.distance<b.distance end
    return targetId(a.player)<targetId(b.player)
end

local function sample(p,eye,limit,view,bounds)
    local d,x,y,z=candidate(p,eye,limit,bounds)
    if not d then return end
    local dir=Vector3.new(x,y,z).Unit
    if not validPoint(dir) then return end
    local dot=math.clamp(view.X*dir.X+view.Y*dir.Y+view.Z*dir.Z,-1,1)
    return {player=p,char=p.Character,direction=dir,distance=d,dot=dot}
end

-- Dump_112832411017399, SpearClient 152-187, 415-436, 476-492:
-- PlayerScripts.input.ElytraController (tryStart, stop, isGliding).
-- MovementController 3043-3048 reads CameraController during MCTick.
-- Ground pursuit uses the same sample, line of sight and priority as the aura.
-- Attack checks still use the independent three-block reach cap.
function ext.walkTarget(eye,view,limit,tick)
    local c=ext.cfg
    if c.flight or not c.pursuit or state.gliding or ext.lock or ext.lift or ext.release or not ext.walkAPI
        or ext.walkError or keys.isDown("sneak") then
        ext.walk,ext.walkTick=nil,nil
        return
    end
    local prev=ext.walk
    if prev and (prev.owner~=me.Character or prev.char~=prev.player.Character or not enemy(prev.player)) then
        prev=nil
        ext.walk=nil
        ext.walkTick=nil
    end
    if ext.walkTick==tick then return prev end
    ext.walkTick=tick
    local range=({4,6,8,12,16})[c.chaseRange]^2
    local item=prev and sample(prev.player,eye,range,view)
    local bots
    if not item then
        for _,p in ipairs(Players:GetPlayers()) do
            local it=sample(p,eye,range,view)
            if it and (not item or nearer(it,item)) then item=it end
        end
        bots=dummySnapshot()
        if bots then
            for _,b in pairs(bots) do
                local it=sample(b.target,eye,range,view,b)
                if it and (not item or nearer(it,item)) then item=it end
            end
        end
    end
    ext.walk=nil
    if not item then return end
    local x,z,w
    if type(item.player)=="table" then
        bots=bots or dummySnapshot()
        local b=bots and bots[item.player.dummyId]
        if not b or b.target.Character~=item.char then return end
        x,z,w=b.x,b.z,b.w
    else
        local feet
        x,z,feet,w=playerBounds(item.player)
    end
    if not finite(x) or not finite(z) or not finite(w) then return end
    item.cx,item.cz=x,z
    item.radius=w+math.min(math.max(.25,math.sqrt(limit)-.25),({.6,1,1.5,2,2.4})[c.orbitGap])
    item.owner,item.at=me.Character,os.clock()
    ext.walk=item
    return item
end
function ext.orbit(item,x,z,speed,side)
    local dx,dz=item.cx-x,item.cz-z
    local r=math.sqrt(dx*dx+dz*dz)
    if r<.0001 then return 0,0 end
    local ux,uz=dx/r,dz/r
    local gap=r-item.radius
    if side==1 or math.abs(gap)>=speed then
        local step=math.clamp(gap,-speed,speed)
        return ux*step,uz*step
    end
    -- Chord of the desired orbit: account for radial drift at high speed.
    local step=math.min(speed,item.radius*1.5)
    if math.abs(gap)>step then
        local pull=math.clamp(gap,-speed,speed)
        return ux*pull,uz*pull
    end
    local radial=math.clamp((r*r+step*step-item.radius*item.radius)/(2*r),-step,step)
    local tangent=math.sqrt(math.max(0,step*step-radial*radial))*(side==2 and 1 or -1)
    return ux*radial-uz*tangent,uz*radial+ux*tangent
end
-- Dump 112832411017399, MovementController.modifyInput, EntityPhysics.
function ext.useScale()
    if not state.using then return 1 end
    if ext.runItems and type(state.using)=="table" and state.using.itemId~=nil then
        local ok,item=pcall(ext.runItems.get,state.using.itemId)
        local m=ok and item and item.useEffects and item.useEffects.speedMultiplier
        if finite(m) then return math.clamp(m,0,1) end
    end
    return .2
end
function ext.walkStep(p)
    local c=ext.cfg
    if type(p)~="table" or not p.isLocal or closed or not ready or not me.Character
        or state.dead or menuOpen or not focused or p.noPhysics then ext.carry=nil return end
    if c.noWeb and ((p.stuckX==.25 and p.stuckY==.05 and p.stuckZ==.25)
        or (p.stuckX==.5 and p.stuckY==.25 and p.stuckZ==.5)) then
        p.stuckX,p.stuckY,p.stuckZ=0,0,0
    end
    if state.using and not c.noSlow and not c.flight then ext.carry=nil return end
    if p.fallFlying or p.flying or p.swimming or p.inWater
        or (p.lavaHeight or 0)>0 or (p.shift and not c.flight) or state.dead or state.gliding or state.spinning
        or ext.release or ext.lift or ext.lock or wind.job or swap.job or auto.busy
        or menuOpen or not focused or not finite(p.yRot) or not finite(p.x) or not finite(p.z)
        or not finite(p.vx) or not finite(p.vz) then ext.carry=nil return end
    local speed=c.runSpeed and ({.3,.4,.5,.65,.8,1,1.25,1.5,2})[c.runRate] or .25
    local yaw=math.rad(p.yRot)
    local f=(keys.isDown("forward") and 1 or 0)-(keys.isDown("back") and 1 or 0)
    local l=(keys.isDown("left") and 1 or 0)-(keys.isDown("right") and 1 or 0)
    local n=math.sqrt(f*f+l*l)
    local ix,iz=0,0
    if n>0 then
        ix=(l*math.cos(yaw)-f*math.sin(yaw))/n
        iz=(f*math.cos(yaw)+l*math.sin(yaw))/n
    end
    local x,z
    local scale=ext.useScale()
    local accel=p.onGround and (p.sprinting and .13 or .1) or (p.sprinting and .026 or .02)
    local normal=math.min(1,.98*n)
    local actual=math.min(1,.98*n*scale)
    local item=active and not state.using and c.pursuit and ext.walk
    if c.flight then
        if not finite(p.vy) then return end
        ext.carry=nil
        local rate=({.2,.3,.4,.6,.8,1,1.5,2,3,4})[c.flightRate] or .6
        local lift=({.1,.2,.3,.4,.6,.8,1,1.5,2})[c.liftRate] or .3
        local up=keys.isDown("jump") or (ext.touchOwner==me.Character and ext.upTouch)
        local down=p.shift or keys.isDown("sneak") or (ext.touchOwner==me.Character and ext.downTouch)
        p.vy=((up and 1 or 0)-(down and 1 or 0))*lift
        if not c.noSlow then rate=rate*scale end
        x,z=ix*rate,iz*rate
    elseif item and item.owner==me.Character and item.char==item.player.Character
        and os.clock()-item.at<.2 and enemy(item.player) then
        local orbitSpeed=({.15,.20,.25,.30,.40,.50,.65,.80,1,1.25,1.5,2})[c.strafeRate]
        x,z=ext.orbit(item,p.x,p.z,orbitSpeed,c.side)
        ext.carry=nil
    elseif c.runSpeed and n>0 then
        x,z=ix*speed,iz*speed
        ext.carry={owner=me.Character,x=ix,z=iz,at=os.clock()}
    elseif c.runSpeed and not p.onGround and ext.carry and ext.carry.owner==me.Character
        and not p.horizontalCollision and os.clock()-ext.carry.at<1.5 then
        x,z=ext.carry.x*speed,ext.carry.z*speed
    elseif c.noSlow and state.using and n>0 then
        ext.carry=nil
        x,z=p.vx+ix*accel*normal,p.vz+iz*accel*normal
    else
        ext.carry=nil
        return
    end
    -- The game adds the scaled input in travel after closestSpace.
    accel=accel*actual
    x,z=x-ix*accel,z-iz*accel
    if finite(x) and finite(z) then p.vx,p.vz=x,z end
end
function ext.endWalk()
    local job=ext.walkJob
    if not job then return end
    ext.walkJob=nil
    job.live=false
    if job.api.pushOut==job.fn then
        local ok=pcall(function() job.api.pushOut=job.base end)
        if not ok then ext.walkError="Не удалось вернуть управление" end
    end
end
function ext.startWalk()
    ext.endWalk()
    local api=ext.walkAPI
    if not api or not ready or closed or ext.walkError or not (ext.cfg.runSpeed or (active and ext.walk)
        or ext.cfg.flight or ext.cfg.noWeb or (ext.cfg.noSlow and state.using))
        or pauseReason(true) or state.gliding or wind.job or swap.job or auto.busy or ext.lock or ext.lift
        or ext.release or movement.onClimbable() then ext.carry=nil return end
    local job={api=api,base=api.pushOut,live=true}
    job.fn=function(w,p,...)
        if job.live and not ext.walkError then
            local ok,err=pcall(ext.walkStep,p)
            if not ok then ext.walkError="Ошибка движения" warn("[Monday] Speed",err) end
        end
        return job.base(w,p,...)
    end
    local ok=pcall(function() api.pushOut=job.fn end)
    if ok and api.pushOut==job.fn then ext.walkJob=job
    else job.live=false ext.walkError="Контроллер недоступен" end
end
function ext.bindWalk()
    Run:BindToRenderStep(id.."_Walk",Enum.RenderPriority.Input.Value-1,function()
        local ok,err=pcall(ext.startWalk)
        if not ok then ext.endWalk() ext.walkError="Ошибка движения" warn("[Monday] Speed",err) end
    end)
    Run:BindToRenderStep(id.."_EndWalk",Enum.RenderPriority.Input.Value+3,ext.endWalk)
    ext.walkBound=true
end

function ext.restore()
    ext.unmountDrive()
    local old=ext.saved
    if not old then return end
    ext.saved=nil
    if camera.yaw==old.y then camera.yaw=old.yaw end
    if camera.pitch==old.p then camera.pitch=old.pitch end
end
-- KeyBindings 506-525 queues one jump. MovementController 1463,1501
-- consumes it on the next input tick. Only open the wings once airborne.
function ext.cancelLaunch()
    local j=ext.lift
    if j and j.pending and state.tick==j.pending and not keys.isDown("jump")
        and not wind.job and type(keys.takeJumpPress)=="function" then
        pcall(keys.takeJumpPress)
    end
    ext.lift=nil
end
function ext.takeoff(tick,ground)
    local j=ext.lift
    if not j or j.owner~=me.Character or tick<j.tick then
        ext.cancelLaunch()
        j={owner=me.Character,tick=tick}
        ext.lift=j
    end
    j.tick=tick
    if j.pending~=tick then j.pending=nil end
    ext.goal,ext.y,ext.p,ext.turnTick=nil,nil,nil,nil
    if movement.onClimbable() or keys.isDown("sneak") then return "Элитры · взлёт на паузе" end
    if ground then
        if j.nextJump and tick<j.nextJump then return "Элитры · взлёт" end
        if keys.isDown("jump") then return "Элитры · прыжок" end
        if type(movement.feetPosition)=="function" then
            local x,y,z=movement.feetPosition()
            if not finite(x) or not finite(y) or not finite(z) then return "Ожидание позиции" end
            if blocks.clip(world.world,x,y+1.55,z,x,y+2.15,z,blocks.NONE)~=nil then
                return "Элитры · низкий потолок"
            end
        end
        j.pending,j.nextJump=tick,tick+6
        keys.setVirtual("jump",true)
        keys.setVirtual("jump",false)
        return "Элитры · прыжок"
    end
    if j.nextOpen and tick<j.nextOpen then return "Элитры · раскрытие" end
    j.nextOpen=tick+3
    if not ext.api.isGliding() then ext.api.tryStart() end
    if not ext.api.isGliding() then return "Элитры · жду раскрытия" end
    ext.cancelLaunch()
    ext.nextDrop=tick+6
end

function ext.drop()
    ext.cancelLaunch()
    if not ext.cfg.flight and ext.release and ext.api then
        pcall(function()
            if not state.dead and not movement.isGrounded() and not ext.api.isGliding() then ext.api.tryStart() end
        end)
    end
    ext.restore()
    ext.lock,ext.release,ext.scanned,ext.hit=nil,nil,nil,nil
    ext.y,ext.p,ext.nextDrop,ext.goal=nil,nil,nil,nil
end
-- InputController 984-1063,1753-1764 uses the selected stack.
-- MovementController 3079 applies the rocket during glide. Do not stack launches.
function ext.launch(lock,tick,limit)
    local c=ext.cfg
    if c.engine~=1 or not c.fly or not state.gliding or ext.release or not ext.api.isGliding()
        or not wind.available or not wind.gui or auto.busy or swap.job or wind.job
        or lock.distance<=math.max(16,limit) or ext.checked==tick then return end
    ext.checked=tick
    if ext.owner~=me.Character or (ext.fired and tick<ext.fired) then
        ext.owner,ext.fired=me.Character,nil
    end
    if ext.fired and tick-ext.fired<({10,16,24,32})[c.interval] then return end
    if inventory.claimBatchOpen() or inventory.swapWindow() or state.using or not slotValid(inventory.selected) then return end
    local vx,vy,vz=movement.velocity()
    if not finite(vx) or not finite(vy) or not finite(vz) then return end
    local speed=math.sqrt(vx*vx+vz*vz)
    if c.policy==1 and speed>=({.35,.65,1,1.4})[c.threshold] then return end
    if wind.gui.cooldownPercent("firework_rocket",0)~=0 then return end
    local yaw=angles(lock.direction,camera.yaw)
    if not ext.y or math.abs((yaw-ext.y+180)%360-180)>35 then return end
    local function rocket(item)
        return ordinaryStack(item) and item.id=="firework_rocket"
    end
    local old,owner=inventory.selected,me.Character
    local slot=rocket(inventory.held()) and old or nil
    if not slot then
        for i=0,8 do if rocket(inventory.get(i)) then slot=i break end end
    end
    if not slot then return "Нет ракет в хотбаре" end
    local ok,result=pcall(function()
        if slot~=old then inventory.select(slot) end
        if not active or closed or paused() or owner~=me.Character or not state.gliding
            or not ext.api.isGliding() or not enemy(lock.player) or lock.char~=lock.player.Character
            or c.engine~=1 or inventory.selected~=slot or not rocket(inventory.held()) then return false end
        return inputs._swapTest.use()
    end)
    if owner==me.Character and not state.dead and slot~=old and inventory.selected==slot then
        inventory.select(old)
    end
    if not ok then error(result,0) end
    if result then ext.fired=tick return "Ракета · погоня" end
    return "Запуск не выполнен"
end
-- V10.0: local glide controller. MovementController 1275-1297 applies collision
-- after the velocity calculation. No inventory action or rocket object here.
-- ElytraController.rocketBoost is pure math, 0.5*v + 0.85*unit(look).
function ext.drive(d,r,w,near,body)
    local c=ext.cfg
    local limit=({.85,1.35,1.7,2,2.5,3,3.5,4})[c.power]
    local gap=math.max(.25,near-.15)+w
    local horizontal=math.clamp((r-gap)*.43,-.48,limit)
    local x,z=0,0
    if r>.001 then x,z=d.X/r*horizontal,d.Z/r*horizontal end
    local y=math.clamp((d.Y+(c.hold and .48 or .05))*.48,-limit,limit)
    if body and type(remote.velocity)=="function" then
        local v=remote.velocity(body)
        if validPoint(v) and v.Magnitude<80 then
            local k=math.clamp(1-math.abs(r-gap)/5,0,1)/20
            x,y,z=x+v.X*k,y+v.Y*k,z+v.Z*k
        end
    end
    local len=math.sqrt(x*x+y*y+z*z)
    if not finite(len) then return end
    local yaw,pitch=angles({X=x,Y=y,Z=z},camera.yaw)
    return {yaw=yaw,pitch=pitch,scale=math.min(limit,len)/1.7,at=os.clock(),owner=me.Character}
end
function ext.unmountDrive()
    local job=ext.motor
    if not job then return end
    job.live=false
    ext.motor=nil
    if job.api.updateMovement==job.fn then
        local ok=pcall(function() job.api.updateMovement=job.base end)
        if not ok then ext.driveError="Не удалось восстановить физику" end
    end
end
function ext.mountDrive()
    local goal,api=ext.goal,ext.api
    if not goal or goal.owner~=me.Character or os.clock()-goal.at>.2 or ext.driveError then return end
    if type(api.updateMovement)~="function" or type(api.rocketBoost)~="function" then
        ext.driveError="Нет API полёта"
        return
    end
    local job={api=api,base=api.updateMovement,live=true}
    job.fn=function(x,y,z,pitch,yaw,g)
        if job.live and active and not closed and ext.cfg.engine==2 and ext.goal==goal
            and not ext.release and state.gliding and not state.dead and goal.owner==me.Character
            and finite(x) and finite(y) and finite(z) then
            local ok,a,b,c=pcall(api.rocketBoost,x,y,z,goal.pitch,goal.yaw)
            if ok and finite(a) and finite(b) and finite(c) then
                local k=goal.scale
                return x*.5+(a-x*.5)*k,y*.5+(b-y*.5)*k,z*.5+(c-z*.5)*k
            end
            ext.driveError="Ошибка расчёта полёта"
            job.live=false
        end
        return job.base(x,y,z,pitch,yaw,g)
    end
    local ok=pcall(function() api.updateMovement=job.fn end)
    if ok and api.updateMovement==job.fn then ext.motor=job
    else job.live=false ext.driveError="Контроллер только для чтения" end
end
function ext.follow(eye,view,limit,tick)
    local api=ext.api
    local c=ext.cfg
    if c.flight or not c.fly or not api or not api.hasUsableGlider()
        or movement.isInWater() or not finite(camera.yaw) or not finite(camera.pitch) then
        ext.drop()
        return
    end
    local ground=movement.isGrounded()
    if ground then
        ext.release,ext.hit=nil,nil
        if not c.autoFly then ext.drop() return end
    end
    if ext.release and (ext.hit or tick>=ext.release) then
        ext.release,ext.hit=nil,nil
        ext.nextDrop=tick+6
        if not c.autoFly and not api.isGliding() then api.tryStart() end
    end
    if not c.autoFly and not api.isGliding() and not ext.release then ext.drop() return end
    local radius=({8,16,32,48})[c.seek]^2
    local lock=ext.lock
    if lock and (lock.char~=lock.player.Character or not enemy(lock.player)) then lock=nil end
    if ext.scanned~=tick or not lock then
        if ext.scanned==tick and not lock then ext.lock=nil return end
        ext.scanned=tick
        lock=lock and sample(lock.player,eye,radius,view)
        if not lock then
            for _,player in ipairs(Players:GetPlayers()) do
                local item=sample(player,eye,radius,view)
                if item and (not lock or nearer(item,lock)) then lock=item end
            end
        end
    end
    ext.lock=lock
    if not lock then
        ext.drop()
        ext.scanned=tick
        return
    end
    if c.autoFly and not ext.release and (ground or not api.isGliding()) then
        local waiting=ext.takeoff(tick,ground)
        if waiting then return lock,waiting end
    elseif ext.lift then
        ext.cancelLaunch()
        ext.nextDrop=tick+6
    end
    local x,z,feet,w,h,body=playerBounds(lock.player)
    if not x then ext.drop() return end
    local d=Vector3.new(x,feet+h*.5,z)-eye
    if body and type(remote.velocity)=="function" then
        local v=remote.velocity(body)
        if validPoint(v) and v.Magnitude<100 then d=d+v*(aim.lead/1000) end
    end
    local r=math.sqrt(d.X*d.X+d.Z*d.Z)
    local near=math.min(math.sqrt(limit),({1,1.6,2.2,2.7})[c.gap])
    local yaw,pitch=angles(d,camera.yaw)
    ext.goal=c.engine==2 and ext.drive(d,r,w,near,body) or nil
    if c.hold and r<near+w+1.3 and math.abs(d.Y)<3 then
        -- Bank around the target and trade horizontal speed for lift.
        local vx,vy,vz=movement.velocity()
        if not finite(vx) or not finite(vy) or not finite(vz) then ext.drop() return end
        local speed=math.sqrt(vx*vx+vz*vz)
        if not ext.goal or ext.driveError then
            yaw=yaw+math.clamp(90+(near+w-r)*60,0,165)
            pitch=math.clamp(-15+70*vy-28*d.Y-18*speed,-65,30)
        end
        local charge=inventory.attackStrength(.5)
        if not ext.release and tick>=(ext.nextDrop or 0) and api.isGliding()
            and finite(charge) and charge>damage.FULL_STRENGTH and melee.meleeInHand()
            and not inventory.claimBatchOpen() and not inventory.swapWindow()
            and vy<=.05 and d.Y<.35 and d.Y>-1.6
            and candidate(lock.player,eye,limit) and directed(lock.direction,inputs.pick)==pickedObject(lock.player) then
            api.stop()
            if not api.isGliding() then ext.release=tick+({3,5,7})[c.fall] end
        end
    end
    local turnRate=({9,18,36,72})[c.steer]
    if ext.turnTick~=tick or not ext.y then
        local y=ext.y or camera.yaw
        ext.y=(y+math.clamp((yaw-y+180)%360-180,-turnRate,turnRate)+180)%360-180
        ext.p=math.clamp(pitch,-75,75)
        ext.turnTick=tick
    end
    return lock
end
function ext.before()
    ext.restore()
    local t=ext.lock
    if not active or closed or ext.lift or not t or not ext.y or not ext.cfg.fly or ext.release
        or paused() or wind.job or swap.job or auto.busy or not state.gliding
        or t.char~=t.player.Character or not enemy(t.player) then return end
    if ext.cfg.engine==2 then ext.mountDrive() end
    ext.saved={yaw=camera.yaw,pitch=camera.pitch,y=ext.y,p=ext.p}
    camera.yaw,camera.pitch=ext.y,ext.p
end
-- Embedded PNGs are decoded once, outside RenderStepped.
function ext.assets()
    local register=getcustomasset or getsynasset
    if type(writefile)~="function" or type(register)~="function" then
        ext.error="Нет writefile / getcustomasset"
        return
    end
    local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local map={}
    for i=1,#alphabet do map[alphabet:byte(i)]=i-1 end
    local function decode(s)
        local bytes={}
        for i=1,#s,4 do
            local a,b,c,d=s:byte(i,i+3)
            local n=map[a]*262144+map[b]*4096+(map[c] or 0)*64+(map[d] or 0)
            local v=string.char(math.floor(n/65536),math.floor(n/256)%256,n%256)
            bytes[#bytes+1]=v:sub(1,c==61 and 1 or d==61 and 2 or 3)
        end
        return table.concat(bytes)
    end
    for i,s in ipairs(ext.png()) do
        if closed then return end
        local name="Monday_ESP_"..i..".png"
        local ok,uri=pcall(function()
            writefile(name,decode(s))
            return register(name)
        end)
        if ok and type(uri)=="string" and uri~="" then ext.images[i]=uri
        else ext.error="Не загружена текстура "..i warn("[Monday] PNG",i,uri) end
        task.wait()
    end
end
function ext.hide()
    ext.target=nil
    if ext.sprite then ext.sprite.Visible=false end
    if ext.nodes then
        for _,b in ipairs(ext.beams) do b.Enabled=false end
    end
end
function ext.clear()
    ext.hudItem=nil
    ext.endWalk()
    ext.walk,ext.walkTick,ext.carry=nil,nil,nil
    if ext.cancelAxe then ext.cancelAxe() end
    ext.drop()
    ext.hide()
end
function ext.destroy()
    ext.clear()
    if ext.walkBound then
        Run:UnbindFromRenderStep(id.."_Walk")
        Run:UnbindFromRenderStep(id.."_EndWalk")
        ext.walkBound=false
    end
    if ext.nodes then
        for _,n in ipairs(ext.nodes) do n:Destroy() end
        ext.nodes=nil
    end
end
function ext.set(item)
    ext.target=item
    ext.untilTime=os.clock()+.25
    ext.hudItem,ext.hudUntil=item,ext.untilTime
end
function ext.draw(dt)
    local c,t=ext.cfg,ext.target
    local cam=workspace.CurrentCamera
    if not active or closed or not c.esp or not t or not cam or paused() or auto.busy
        or os.clock()>ext.untilTime or t.char~=t.player.Character or not enemy(t.player) then
        if ext.shown then ext.hide() ext.shown=false end
        return
    end
    local x,z,y,w,h
    if type(t.player)=="table" then
        local all=dummySnapshot()
        local box=all and all[t.player.dummyId]
        if not box or box.target.Character~=t.char then ext.hide() return end
        x,z,y,w,h=box.x,box.z,box.feet,box.w,box.h
    else x,z,y,w,h=playerBounds(t.player) end
    if not x then ext.hide() return end
    local mid=Vector3.new(x,y+h*.5,z)
    local pos,on=cam:WorldToScreenPoint(mid)
    if not on or pos.Z<.05 then ext.hide() return end
    if ext.mode~=c.style then
        ext.hide()
        ext.target=t
        ext.mode=c.style
    end
    ext.shown=true
    ext.time=ext.time+math.min(dt,.1)*({.6,1.4,2.6,4})[c.speed]
    local a=ext.time
    local color=ext.colors[c.color]
    local scale=({.65,1,1.35,1.7})[c.size]
    local alpha=({0,.2,.4,.6})[c.fade]
    local uri=ext.images[c.style]
    if c.style==5 then
        if not ext.nodes then
            ext.nodes,ext.beams={},{}
            for i=1,16 do
                local n=Instance.new("Attachment")
                n.Name=id.."_Link"
                n.Parent=workspace.Terrain
                ext.nodes[i]=n
            end
            for i,n in ipairs(ext.nodes) do
                local b=Instance.new("Beam")
                b.Enabled=false
                b.Attachment0,b.Attachment1=n,ext.nodes[i%16+1]
                b.FaceCamera=true
                b.TextureMode=Enum.TextureMode.Stretch
                b.TextureSpeed=0
                b.LightEmission=.35
                b.LightInfluence=0
                b.Segments=1
                b.Parent=n
                ext.beams[i]=b
            end
        end
        local radius=w+.32*scale
        local width=radius*({.2,.3,.42})[c.thick]
        for i,n in ipairs(ext.nodes) do
            local u=i*math.pi/8+a
            n.WorldPosition=mid+Vector3.new(radius*math.cos(u),h*.18*math.sin(2*u-a*3),radius*math.sin(u))
            local b=ext.beams[i]
            if ext.paintKey~=uri or ext.tint~=color or alpha~=ext.alpha or width~=ext.width then
                b.Texture=uri or ""
                b.TextureLength=1
                b.Width0,b.Width1=uri and width or .04,uri and width or .04
                b.Color=ColorSequence.new(color)
                b.Transparency=NumberSequence.new(alpha)
            end
            b.Enabled=true
        end
        ext.paintKey,ext.tint,ext.alpha,ext.width=uri,color,alpha,width
        return
    end
    local image=ext.sprite
    local span=math.clamp(cam.ViewportSize.Y*math.max(h,1.4)*scale/(2*pos.Z*math.tan(math.rad(cam.FieldOfView/2))),26,320)
    image.Position=UDim2.fromOffset(pos.X,pos.Y)
    image.Size=UDim2.fromOffset(span,span)
    image.Image=uri or ""
    image.ImageColor3=color
    image.ImageTransparency=alpha
    image.Rotation=math.sin(a)*({45,100,180,360})[c.arc]
    ext.symbol.Text=uri and "" or ({"◇","◎","★","❄"})[c.style]
    ext.symbol.TextColor3=color
    ext.symbol.TextTransparency=alpha
    image.Visible=true
end
function ext.init()
    local img=Instance.new("ImageLabel")
    img.BackgroundTransparency=1
    img.AnchorPoint=Vector2.new(.5,.5)
    img.Visible=false
    img.Name="TargetESP"
    img.Parent=screen
    ext.sprite=img
    local s=Instance.new("TextLabel")
    s.Size=UDim2.fromScale(1,1)
    s.BackgroundTransparency=1
    s.TextScaled=true
    s.Parent=img
    ext.symbol=s
    task.spawn(ext.assets)
    listen(Run.RenderStepped,function(dt)
        if closed or ext.failed then return end
        local ok,err=pcall(ext.draw,dt)
        if not ok then
            ext.failed=true
            ext.hide()
            ext.error="Ошибка отрисовки"
            warn("[Monday] ESP",err)
        end
    end)
end

-- jabTargets uses sentLook and the player's movement. Do not reuse the
-- melee ray for the jab. Follow the same character for the mace swing.
local function jabTarget(range)
    local list=spear.jabTargets(range)
    local eye=camera.entityEye
    if type(list)~="table" or not validPoint(eye) then return end
    -- SpearClient 173-178,269-271: dummy hits use id, not player.
    local best,distance
    local bots=dummySnapshot()
    for _,hit in ipairs(list) do
        if type(hit)=="table" then
            local p,pos=hit.player,nil
            if p and enemy(p) then
                local root=p.Character:FindFirstChild("HumanoidRootPart")
                pos=root and root.Position
            elseif not p and bots and finite(hit.id) and bots[hit.id] then
                local box=bots[hit.id]
                p=box.target
                pos=Vector3.new(box.x,box.feet+box.h*0.5,box.z)
            end
            if validPoint(pos) then
                local d=(pos.X-eye.X)^2+(pos.Y-eye.Y)^2+(pos.Z-eye.Z)^2
                if not best or d<distance then best,distance=p,d end
            end
        end
    end
    return best
end

local function finishCombo(note,restore)
    clearSwap(restore)
    if not closed then windNote(note) end
end

local function comboFrame(dt)
    local job=swap.job
    if not job or not job.combo then return end
    local tick=state.tick
    if closed or not ready or paused() or not finite(tick) or tick<job.start
        or me.Character~=job.character or not descending() or maceSpent
        or wind.job or auto.busy or os.clock()>=job.deadline then
        finishCombo("Серия прервана",true)
        return
    end
    if inventory.selected~=job.slot then
        finishCombo("Слот изменён вручную",false)
        return
    end
    local hand=handSnapshot()
    if not hand or hand.id~=job.weapon then
        finishCombo("Оружие сменилось",true)
        return
    end
    if job.target and (job.target.Character~=job.char or not enemy(job.target)) then
        finishCombo("Цель потеряна",true)
        return
    end
    if lastTick==tick or inventory.claimBatchOpen() or not finite(state.attackTicker)
        or state.attackTicker<=0 or not world.world then return end
    if not job.target then
        local mace=inventory.get(job.mace)
        if not ordinaryStack(mace) or mace.id~="mace" then
            finishCombo("Булава недоступна",true)
            return
        end
        local held=inventory.held()
        local range=spear.attackRange(held)
        if not isSpear(held) or not range then finishCombo("Нет копья",true) return end
        if not spear.canAttack(held) or job.scanned==tick then return end
        job.scanned=tick
        local target=jabTarget(math.min(range,3))
        if not target then return end
        local char=target.Character
        if not comboValid(job,tick) or not enemy(target) or target.Character~=char
            or not matchesHand(hand,inventory.held()) or not spear.canAttack(inventory.held())
            or not finite(state.attackTicker) or state.attackTicker<=0 then return end
        lastTick=tick
        inputs._swapTest.attack()
        if swap.job~=job then return end
        if state.attackTicker~=0 or state.tick~=tick then
            finishCombo("Клиент не начал укол",true)
            return
        end
        if paused() or me.Character~=job.character or inventory.selected~=job.slot
            or not descending() or not enemy(target) or target.Character~=char then
            finishCombo("Серия прервана",true)
            return
        end
        local current=inventory.get(job.mace)
        if not ordinaryStack(current) or current.id~="mace" then
            finishCombo("Булава недоступна",true)
            return
        end
        job.target,job.char,job.jabTick=target,char,tick
        local prior=job.slot
        job.slot,job.weapon=job.mace,"mace"
        local ok,err=pcall(inventory.select,job.slot)
        if swap.job~=job then return end
        if inventory.selected==prior then job.slot=prior end
        if not ok then error(err,0) end
        if inventory.selected~=job.mace then finishCombo("Булава не выбрана",true) return end
        windNote("Укол · жду дальность булавы")
        return
    end
    -- InputController 619-632 can use the previous weapon's range.
    -- Wait for the first new tick with a settled, non-spear attack pick.
    if tick<=job.jabTick or inventory.swapWindow() or spear.attackRange(inventory.tickStartHeld()) then return end
    local reason,mode=readiness()
    if reason or mode~="mace" then return end
    local eye,view=camera.entityEye,camera.look
    local reach=attributes.entityRangeLocal(state.gameMode=="Creative")
    if not validPoint(eye) or not validPoint(view) or not finite(reach) or reach<=0 then return end
    local item=sample(job.target,eye,math.min(3,aim.range,reach)^2,view)
    if not item or item.char~=job.char or not comboValid(job,tick) then return end
    if directed(item.direction,inputs.pick)~=pickedObject(job.target) or camera.look~=view then return end
    refreshVitals(tick)
    local note,swung=directed(item.direction,attackSelected,job.target,job.char,tick,"mace",hand,job)
    if swap.job~=job then return end
    if swung then
        finishCombo("Копьё и булава · два взмаха",false)
        if active and aim.rotate and not paused() then turn(item,dt or 1/60) end
    elseif lastTick==tick then
        finishCombo(note,true)
    end
end

local function guardCombo(fn,...)
    local ok,err=pcall(fn,...)
    if not ok then
        if swap.job and swap.job.combo then clearSwap(true) end
        windNote("Ошибка серии")
        warn("[Monday] Spear + Mace: "..tostring(err))
    end
end

local function beginCombo()
    if closed or not ready or paused() then return end
    if swap.job and swap.job.combo then finishCombo("Серия отменена",true) return end
    if not combo.available then windNote("Серия недоступна") return end
    if swap.job or wind.job or auto.busy or inventory.claimBatchOpen() then windNote("Слот занят") return end
    if not finite(state.tick) or state.tick<=0 or not descending() then windNote("Нужно падение") return end
    if maceSpent then windNote("Взмах булавой уже был") return end
    local origin=inventory.selected
    if not slotValid(origin) then windNote("Нет активного слота") return end
    local slot,mace
    for i=0,8 do
        local item=inventory.get(i)
        if ordinaryStack(item) then
            if isSpear(item) and (slot==nil or i==origin) then slot=i end
            if item.id=="mace" and (mace==nil or i==origin) then mace=i end
        end
    end
    if slot==nil then windNote("Нет копья в хотбаре") return end
    if mace==nil then windNote("Нет булавы в хотбаре") return end
    local stack=inventory.get(slot)
    if not ordinaryStack(stack) or not isSpear(stack) then return end
    reset()
    -- Two seconds is the local cancellation timeout, not a game cooldown.
    local job={combo=true,character=me.Character,origin=origin,slot=slot,weapon=stack.id,
        mace=mace,start=state.tick,deadline=os.clock()+2,chosen=true}
    swap.job=job
    Run:BindToRenderStep(id.."_Spear",Enum.RenderPriority.Camera.Value+3,function(dt)
        if swap.job==job then guardCombo(comboFrame,dt) end
    end)
    swap.bound=true
    if origin~=slot then inventory.select(slot) end
    if swap.job~=job then return end
    if inventory.selected~=slot then finishCombo("Копьё не выбрано",false) return end
    windNote("Копьё · наведи на цель")
    comboFrame()
end

-- Dump 112832411017399: HitPrediction.victimOf / shieldStops, CharacterRenderer
-- shieldTicks, RemotePlayers.motion, HitLedger.shieldStops and ItemRegistry.
function ext.blocking(p,eye)
    local api=ext.shieldAPI
    if not api then return false end
    local src,key=api.render,p
    if type(p)=="table" then src,key=dummy,p.dummyId end
    if not src or type(src.shieldTicks)~="function" then return false end
    local ticks=src.shieldTicks(key)
    if not finite(ticks) or ticks<damage.shieldBlockDelayTicks() then return false end
    local motion=type(p)=="table" and src.motion or remote.motion
    if type(motion)~="function" then return false end
    local x,_,z,_,_,_,_,yaw=motion(key)
    if not finite(x) or not finite(z) or not finite(yaw) then return false end
    return api.ledger.shieldStops(true,damage.blockingAngle(eye.X,eye.Z,x,z,yaw))==true
end
function ext.axe(stack)
    if not ordinaryStack(stack) or not ext.shieldAPI then return end
    local def=ext.shieldAPI.items.get(stack.id)
    if def and def.toolType=="axe" and def.weapon and finite(def.weapon.disableBlockingForSeconds)
        and def.weapon.disableBlockingForSeconds>0 then return def end
end
function ext.cancelAxe()
    local j=ext.axeJob
    ext.axeJob=nil
    if not j or j.owner~=me.Character or state.dead or inventory.selected~=j.slot or j.slot==j.origin then return end
    local held=inventory.held()
    if held and held.id~=j.id then return end
    local ok,err=pcall(inventory.select,j.origin)
    if not ok then warn("[Monday] AutoShieldBreaker",err) end
end
function ext.beginAxe(item,eye,tick)
    if not ext.cfg.breaker or not ext.shieldAPI or ext.axeJob or inventory.claimBatchOpen()
        or inventory.swapWindow() or not slotValid(inventory.selected) or not ext.blocking(item.player,eye) then return end
    if ext.axeLast==item.char and tick>=ext.axeTick and tick-ext.axeTick<10 then return end
    local old=inventory.selected
    local slot=ext.axe(inventory.held()) and old or nil
    if not slot then
        for i=0,8 do
            if ext.axe(inventory.get(i)) then slot=i break end
        end
    end
    if not slot then return end
    ext.axeJob={owner=me.Character,origin=old,slot=slot,id=inventory.get(slot).id,
        player=item.player,char=item.char,tick=tick,deadline=os.clock()+2.5}
    if old~=slot then inventory.select(slot) end
    return true
end
function ext.stepAxe(eye,view,limit,tick,lock)
    local j=ext.axeJob
    if not j then return end
    if not ext.cfg.breaker or not active or closed or paused() or j.owner~=me.Character
        or j.player.Character~=j.char or not enemy(j.player) or (lock and lock.char~=j.char)
        or os.clock()>j.deadline or tick<j.tick or swap.job or wind.job or auto.busy
        or inventory.selected~=j.slot or not ext.axe(inventory.held()) or inventory.held().id~=j.id
        or not ext.blocking(j.player,eye) then ext.cancelAxe() return "Сброс смены топора" end
    local hit=sample(j.player,eye,limit,view)
    if not hit or directed(hit.direction,inputs.pick)~=pickedObject(j.player) then
        ext.cancelAxe()
        return "Щит вне досягаемости"
    end
    ext.set(hit)
    if tick==j.tick or lastTick==tick or inventory.swapWindow() or inventory.claimBatchOpen() then
        return "Щит · смена оружия"
    end
    local reason,mode=readiness()
    if reason or mode~="classic" then return "Щит · "..(reason or "ожидание") end
    local hand=handSnapshot()
    if not hand or hand.id~=j.id then ext.cancelAxe() return "Смена слота" end
    local note,swung=directed(hit.direction,attackSelected,j.player,j.char,tick,mode,hand)
    if swung then
        ext.axeLast,ext.axeTick=j.char,tick
        if ext.release then ext.hit=true end
        ext.cancelAxe()
        return "Щит · взмах топором"
    end
    return note or "Щит · ожидание"
end

local function trackPrevious(eye,view,limit,dt)
    local p=pose.player
    if not p then return end
    if not aim.rotate or pose.owner~=me.Character or p.Character~=pose.char then
        clearAim()
        return
    end
    local item=sample(p,eye,limit,view)
    if item then turn(item,dt) else clearAim() end
end

local function update(dt)
    if not active or closed then return end
    if maceSpent then descending() end
    local pause = pauseReason()
    if pause then reset() display(pause) return end
    if wind.job then reset() display("Wind Jump") return end
    if swap.job then
        reset()
        display(swap.job.combo and "Копьё + булава" or "Spear Swap")
        return
    end
    local tick, eye = state.tick, camera.entityEye
    if not world.world or not finite(tick) or tick <= 0 or not validPoint(eye) or not validPoint(camera.look) then
        reset() display("Ожидание мира") return
    end
    if brakeTick and brakeTick ~= tick then brakeTarget, brakeChar, brakeTick = nil, nil, nil end
    local urgent=refreshVitals(tick)
    if cycleOwner~=me.Character then
        resetCycle()
        cycleOwner=me.Character
        lastScanTick=nil
    end
    if pose.owner and pose.owner~=me.Character then clearAim() lastScanTick=nil end
    local view=camera.look
    local reach=attributes.entityRangeLocal(state.gameMode=="Creative")
    if not finite(reach) or reach<=0 then ext.clear() clearAim() display("Нет дальности") return end
    local limit=math.min(3,aim.range,reach)^2
    local locked,flightNote=ext.follow(eye,view,limit,tick)
    local flyingTarget=locked~=nil
    if flyingTarget then
        ext.walk,ext.walkTick=nil,nil
    else
        locked=ext.walkTarget(eye,view,limit,tick)
    end
    if flightNote then
        if ext.axeJob then ext.cancelAxe() end
        ext.set(locked)
        clearAim()
        display(flightNote)
        return
    end
    if ext.axeJob then
        local note=ext.stepAxe(eye,view,limit,tick,locked)
        if note then display(note) return end
    end
    if locked and not flyingTarget then
        ext.set(locked)
        if locked.distance>limit then display("KillAura · сближение") return end
    elseif locked then
        ext.set(locked)
        if ext.cfg.engine==2 and ext.driveError and locked.distance>limit then
            display(ext.driveError)
            return
        end
        local boostNote=ext.launch(locked,tick,limit)
        if boostNote then ext.note,ext.noteUntil=boostNote,tick+5 end
        if locked.distance>limit or (ext.cfg.hold and not ext.release) then
            clearAim()
            display(locked.distance>limit and ((ext.noteUntil and tick<ext.noteUntil and ext.cfg.engine==1 and ext.note)
                or (ext.cfg.engine==2 and "На Флае · погоня" or "Элитры · погоня")) or "Элитры · торможение")
            return
        end
    elseif ext.target and (not enemy(ext.target.player) or ext.target.char~=ext.target.player.Character
        or not candidate(ext.target.player,eye,limit)) then ext.hide()
    elseif ext.target then ext.set(ext.target) end
    if lastTick==tick then
        trackPrevious(eye,view,limit,dt)
        return
    end
    local reason,mode,strength=readiness()
    local shieldOnly=reason and mode=="crit" and ext.cfg.breaker and ext.shieldAPI
    if reason and not shieldOnly then
        brakeTarget,brakeChar,brakeTick=nil,nil,nil
        if reason=="Перезарядка" then
            trackPrevious(eye,view,limit,dt)
        else
            clearAim()
        end
        if strength then
            display("Перезарядка · "..math.floor(strength*100).."%")
        else
            display(reason)
        end
        return
    end
    -- Throttle ordinary repeats within a tick, even with no target.
    local now=os.clock()
    if not urgent and lastScanTick==tick and now-lastScanTime<1/30 then
        trackPrevious(eye,view,limit,dt)
        return
    end
    lastScanTick,lastScanTime=tick,now
    brakeTarget,brakeChar,brakeTick=nil,nil,nil
    local hand=handSnapshot()
    if not hand then clearAim() display("Нет данных о слоте") return end
    local candidates,bots={}
    if locked then
        local hit=sample(locked.player,eye,limit,view)
        if hit then candidates[1]=hit end
    else
        for _,p in ipairs(Players:GetPlayers()) do
            local item=sample(p,eye,limit,view)
            if item then candidates[#candidates+1]=item end
        end
        bots=dummySnapshot()
        if bots then
            for _,box in pairs(bots) do
                local item=sample(box.target,eye,limit,view,box)
                if item then candidates[#candidates+1]=item end
            end
        end
    end
    if #candidates==0 then
        if not locked then ext.hide() end
        clearAim()
        display(locked and (flyingTarget and "Элитры · сближение" or "KillAura · сближение") or not bots and "Боты недоступны" or (next(bots) and "Бот вне досягаемости" or "Нет доступной цели"))
        return
    end
    if #candidates>1 then table.sort(candidates,nearer) end
    for _,item in ipairs(candidates) do
        if not active or closed or state.tick~=tick or lastTick==tick then return end
        if item.player.Character==item.char and directed(item.direction,inputs.pick)==pickedObject(item.player) then
            if not active or closed or paused() or state.tick~=tick or camera.look~=view
                or item.player.Character~=item.char or not enemy(item.player) then clearAim() return end
            ext.set(item)
            if ext.beginAxe(item,eye,tick) then
                display("Щит · выбран топор")
                return
            end
            if shieldOnly then clearAim() display(reason) return end
            local note,swung=directed(item.direction,attackSelected,item.player,item.char,tick,mode,hand)
            if swung and ext.release then ext.hit=true end
            if not active or closed then return end
            if swung and aim.rotate and not paused() and enemy(item.player)
                and item.player.Character==item.char and camera.look==view then
                turn(item,dt)
            else
                clearAim()
            end
            display(type(item.player)=="table" and ("Бот · "..note) or note)
            return
        end
    end
    clearAim()
    if not locked then ext.hide() end
    if active and not closed then display("Цель перекрыта") end
end

local function fail(reason)
    stopAuto()
    stopView()
    cancelWind()
    stopSwap()
    active, ready, loading = false, false, false
    unbind()
    local detail = tostring(reason):match("([^\n]+)") or "Ошибка"
    display("R · " .. detail)
    if ui and not closed then ui.sync() end
    warn("[Monday] " .. tostring(reason))
end
local function guarded(fn)
    return function()
        local ok, err = pcall(fn)
        if not ok then fail(err) end
    end
end
local busy = false
local function frame(dt)
    if busy then return end
    if auto.busy then ext.clear() clearAim() display("Использование зелья") return end
    busy = true
    local ok, err = pcall(function()
        update(dt)
        if active and aim.rotate and ext.walk and not paused() and pose.tick~=state.tick then
            turn(ext.walk,dt)
        end
    end)
    busy = false
    if not ok then fail(err) end
end
local function connect()
    if loading or closed then return end
    loading = true
    display("Загрузка модулей")
    loadTimer=task.delay(15,function()
        loadTimer=nil
        if loading and not closed then display("Модули ещё не готовы") end
    end)
    local ok, err = pcall(loadModules)
    cancelTimer()
    if closed then return end
    if not ok then fail(err) return end
    loading, ready = false, true
    reset()
    display()
end
local function toggle()
    if closed or loading then return end
    if not ready then
        connect()
        if closed or not ready then return end
    end
    active = not active
    reset()
    if active then
        bound = true
        local ok, err = pcall(function()
            Run:BindToRenderStep(id .. "_BeforeMove", Enum.RenderPriority.Input.Value, guarded(beforeMove))
            Run:BindToRenderStep(id .. "_AfterMove", Enum.RenderPriority.Input.Value+2, guarded(afterMove))
            Run:BindToRenderStep(id .. "_Pose",Enum.RenderPriority.Last.Value,guarded(drawPose))
            Run:BindToRenderStep(id, Enum.RenderPriority.Camera.Value+2,frame)
        end)
        if not ok then fail(err) return end
    else
        unbind()
    end
    display()
end
-- Monday / Violet. UI only, no external dependencies or asset downloads.
local function mountMenu()
    local ui={}
    local rgb,px=Color3.fromRGB,UDim2.fromOffset
    local base,deep,tile,edge=rgb(16,16,21),rgb(12,12,16),rgb(24,24,31),rgb(42,42,52)
    local white,muted,dim=rgb(245,244,250),rgb(169,169,185),rgb(122,122,143)
    local themes={
        {rgb(157,36,237),rgb(209,151,255),rgb(42,25,57)},
        {rgb(18,131,114),rgb(100,239,200),rgb(20,44,42)},
        {rgb(183,78,32),rgb(255,177,123),rgb(53,33,25)}
    }
    local accentIndex,zoom,tone,light,saturation=1,2,1,2,2
    local accent,ink,tint=table.unpack(themes[1])
    local showHud,compact,onLeft,editing=true,false,false,false
    local tab,expanded,capturing,cursorOwned=1,false,false,false
    local effect,noticeTimer,noticeText,lastNote,gesture
    local save,refresh,openMenu,editLayout,layout,showFloating,place
    local paint,rows,tabs,widgets={},{},{},{}
    local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
    local inputType=Enum.UserInputType
    local tween=game:GetService("TweenService")
    local ease=TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
    local function animate(o,props)
        tween:Create(o,ease,props):Play()
    end
    local function make(kind,parent,name,props)
        local instance = Instance.new(kind)
        instance.Name = name
        for k,v in pairs(props) do instance[k] = v end
        instance.Parent = parent
        return instance
    end
    local function corners(obj,radius)
        make("UICorner",obj,"Radius",{CornerRadius=UDim.new(0,radius)})
    end
    local function panel(parent,name,x,y,w,h,color,radius,clickable)
        local p = make(clickable and "TextButton" or "Frame",parent,name,{
            Position=px(x,y), Size=px(w,h), BorderSizePixel=0,
            BackgroundColor3=color or base, BackgroundTransparency=color and 0 or 1
        })
        if clickable then
            p.Text = ""
            p.AutoButtonColor = false
        end
        if radius then corners(p,radius) end
        return p
    end
    local function label(parent,name,value,x,y,width,h,size,color,bold,align)
        return make("TextLabel",parent,name,{
            Text=value,TextColor3=color,TextSize=size,BackgroundTransparency=1,
            Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
            TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,
            Position=px(x,y),Size=UDim2.new(1,width,0,h)
        })
    end
    local function stroke(o,color)
        return make("UIStroke",o,"Edge",{Thickness=1,Color=color or edge,
            ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
    end
    local function click(o,f)
        listen(o.Activated,function() if not closed then f() end end)
    end
    local function mark(o,x,y,w,h,col,angle)
        local p=panel(o,"Mark",x,y,w,h,col,math.min(w,h)/2)
        p.Rotation=angle or 0
        return p
    end
    local function cross(o,x,y,c)
        for _,a in ipairs({45,-45}) do mark(o,x-7,y-1,14,2,c,a) end
    end
    local function glyph(o,n)
        local parts={}
        local function line(x,y,w,h,a)
            table.insert(parts,mark(o,x,y,w,h,white,a))
        end
        if n==1 then
            line(0,7,16,2,45) line(0,7,16,2,-45)
            line(0,10,6,2,45) line(10,10,6,2,-45)
        elseif n==2 then
            line(1,5,3,7) line(6,1,3,15) line(11,3,3,11)
        elseif n==3 then
            line(5,5,6,6)
            for i=0,7 do
                local a=math.rad(i*45)
                line(7+7*math.cos(a),7+7*math.sin(a),2,2)
            end
        else
            line(0,3,16,2) line(0,11,16,2)
            line(3,1,4,6) line(9,9,4,6)
        end
        return parts
    end
    screen.DisplayOrder=60
    screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    local root=make("Frame",screen,"Viewport",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
    local shade=panel(root,"Backdrop",0,0,0,0,rgb(5,5,10),nil,true)
    shade.Size=UDim2.fromScale(1,1)
    shade.BackgroundTransparency=.52
    shade.Modal=true
    shade.Visible=false
    shade.ZIndex=2
    local tray=panel(root,"Floating",0,0,0,0)
    tray.Size=UDim2.fromScale(1,1)
    tray.ZIndex=3
    -- No pointer handlers on the window. Its anchor stays at the viewport centre.
    local window=panel(root,"ClickGUI",0,0,408,288,base,12)
    window.AnchorPoint=Vector2.new(.5,.5)
    window.Position=UDim2.fromScale(.5,.5)
    window.Visible=false
    window.Active=true
    window.ZIndex=4
    stroke(window,rgb(52,51,64))
    local scale=make("UIScale",window,"Zoom",{Scale=1})
    local nav=panel(window,"Sidebar",0,0,108,288,deep,12)
    nav.Size=UDim2.new(0,108,1,0)
    panel(nav,"Seam",96,0,12,0,deep).Size=UDim2.new(0,12,1,0)
    panel(nav,"Rule",107,0,1,0,edge).Size=UDim2.new(0,1,1,0)
    -- Monday: folded two-tone monogram with a separate light point.
    local function monogram(parent,x,y,size)
        local logo=panel(parent,"MondayMark",x,y,size,size)
        local k=size/28
        local bars={}
        local function segment(ax,ay,bx,by)
            local dx,dy=bx-ax,by-ay
            local line=panel(logo,"Ribbon",0,0,(math.sqrt(dx*dx+dy*dy)+4)*k,4.5*k,ink,4)
            line.AnchorPoint=Vector2.new(.5,.5)
            line.Position=px((ax+bx)*k*.5,(ay+by)*k*.5)
            line.Rotation=math.deg(math.atan2(dy,dx))
            table.insert(bars,line)
        end
        segment(3,22,7,7)
        segment(7,7,13,17)
        segment(13,17,20,7)
        segment(20,7,24,22)
        local dot=mark(logo,11*k,1*k,4*k,4*k,white)
        table.insert(paint,function()
            bars[1].BackgroundColor3=ink
            bars[2].BackgroundColor3=accent
            bars[3].BackgroundColor3=ink
            bars[4].BackgroundColor3=ink
            dot.BackgroundColor3=white
        end)
    end
    monogram(nav,10,11,22)
    label(nav,"Brand","Monday",37,6,-38,32,15,white,true)
    local version=label(nav,"Version","V10.0",13,0,-24,23,10,dim,true)
    version.Position=UDim2.new(0,13,1,-65)
    local unload=panel(nav,"Unload",0,0,92,32,rgb(32,24,32),7,true)
    unload.Position=UDim2.new(0,8,1,-40)
    label(unload,"Title","Выйти",0,0,0,32,12,rgb(250,150,167),true,center)
    click(unload,function() cleanup() screen:Destroy() end)
    local top=panel(window,"SearchBar",118,9,243,32,tile,7)
    local searchEdge=stroke(top)
    stroke(panel(top,"Lens",11,9,11,11,nil,6),muted)
    mark(top,19,20,6,2,muted,45)
    local search=make("TextBox",top,"Search",{
        Size=UDim2.new(1,-62,1,0),Position=px(32,0),BackgroundTransparency=1,
        ClearTextOnFocus=false,Text="",TextSize=12,Font=Enum.Font.GothamMedium,
        TextColor3=white,PlaceholderText="Поиск по всем вкладкам",PlaceholderColor3=dim,
        TextXAlignment=Enum.TextXAlignment.Left
    })
    local clear=panel(top,"Clear",211,0,32,32,nil,nil,true)
    cross(clear,16,16,muted)
    local close=panel(window,"Close",366,9,32,32,tile,7,true)
    cross(close,16,16,white)
    local body=make("ScrollingFrame",window,"Content",{
        Position=px(116,49),Size=UDim2.new(1,-122,1,-56),
        CanvasSize=px(0,0),ScrollingDirection=Enum.ScrollingDirection.Y,
        BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,
        ScrollBarImageColor3=accent,ClipsDescendants=true
    })
    local empty=label(body,"Empty","Совпадений нет",0,24,-4,34,13,muted,true,center)
    local function lower(text)
        local out={}
        for _,cp in utf8.codes(string.lower(text)) do
            if cp>=1040 and cp<=1071 then cp=cp+32 end
            if cp==1025 or cp==1105 then cp=1077 end
            table.insert(out,utf8.char(cp))
        end
        return table.concat(out)
    end
    -- Every row belongs to exactly one module, including shortcuts and binds.
    local menu={groups={},opened={},pick=nil,sliding=false}
    function menu.arrange()
        local by={}
        for _,r in ipairs(rows) do by[r.box.Name]=r end
        local function group(page,id,title,desc,list)
            local head=by[id]
            if not head then
                local b=panel(body,id,0,0,0,44,tile,8,true)
                label(b,"Title",title,12,0,-62,44,14,white,true)
                head={box=b,words=lower(title.." "..desc.." "..id)}
            else
                by[id]=nil
                head.title.Size=UDim2.new(1,-104,0,44)
                head.title.Position=px(12,0)
                head.title.TextSize=14
                head.title.Font=Enum.Font.GothamMedium
                head.hint.Visible=false
                head.isHeader=true
            end
            local b=head.box
            b.Size=UDim2.new(1,-7,0,44)
            local gear=panel(body,"Gear_"..id,0,0,38,38,nil,nil,true)
            gear.ZIndex=4
            local cog=panel(gear,"Cog",19,19,0,0)
            local glyph={}
            for k=0,3 do
                local tooth=panel(cog,"Tooth",0,0,3,16,muted,1)
                tooth.AnchorPoint=Vector2.new(.5,.5)
                tooth.Rotation=k*45
                glyph[#glyph+1]=tooth
            end
            glyph[5]=panel(cog,"Hub",-7,-7,14,14,muted,7)
            glyph[6]=panel(cog,"Core",-3,-3,6,6,deep,3)
            glyph[6].ZIndex=2
            local fold=panel(body,"Fold_"..id,0,0,0,0,rgb(20,20,27),8)
            fold.ClipsDescendants=true
            local g={page=page,id=id,head=head,gear=gear,fold=fold,items={},glyph=glyph,height=0}
            table.insert(menu.groups,g)
            local function toggleGroup()
                menu.pick=nil
                capturing=false
                local want=not menu.opened[id]
                menu.opened[id]=want
                if search.Text~="" then tab=page search.Text="" menu.opened[id]=true end
                menu.sliding=true
                menu.focus=menu.opened[id] and g or nil
                refresh()
                save()
            end
            click(gear,toggleGroup)
            if not head.title then click(b,toggleGroup) end
            for name in list:gmatch("%S+") do
                local r=assert(by[name],"Missing setting "..name)
                by[name]=nil
                r.box.Parent=fold
                if r.list then r.list.Parent=fold end
                r.box.Size=UDim2.new(1,-8,0,r.height)
                r.box.BackgroundTransparency=1
                if r.list then r.list.Size=UDim2.new(1,-12,0,r.listHeight) end
                r.group=g
                table.insert(g.items,r)
            end
        end
        group(1,"KillAura",nil,nil,"range Priority AimPosition lead Rotate VerticalAim yawSpeed pitchSpeed CritOnly Sprint PinKillAura PinCritOnly PinSprint")
        group(1,"runSpeed",nil,nil,"ET_runRate PinrunSpeed")
        group(1,"noSlow",nil,nil,"PinnoSlow")
        group(1,"noWeb",nil,nil,"PinnoWeb")
        group(1,"flight",nil,nil,"ET_flightRate ET_liftRate Pinflight")
        group(1,"pursuit",nil,nil,"ET_side ET_strafeRate ET_orbitGap ET_chaseRange Pinpursuit")
        group(1,"fly",nil,nil,"autoFly ET_engine ET_power ET_policy ET_threshold ET_interval ET_seek ET_steer hold ET_gap ET_fall Pinfly PinautoFly Pinhold")
        group(1,"criticals",nil,nil,"CriticalGround Pincriticals")
        group(1,"breaker",nil,nil,"Pinbreaker")
        group(1,"AutoPot",nil,nil,"PinAutoPot")
        group(1,"AutoTotem",nil,nil,"PinAutoTotem")
        group(1,"SpearSwap",nil,nil,"SpearBind SpearCount PinSpearSwap PinSpear")
        group(1,"ComboModule","Копьё + булава","Клавиша и кнопка на экране","ComboBind PinCombo")
        group(1,"WindModule","Wind Jump","Клавиша и кнопка на экране","WindBind PinWind")
        group(2,"targetHud",nil,nil,"ET_hudSize ET_hudColor ET_hudDigits EditTarget PintargetHud")
        group(2,"esp",nil,nil,"ET_style ET_speed ET_arc ET_size ET_thick ET_color ET_fade Pinesp")
        group(2,"ShowHUD",nil,nil,"Compact PinShowHUD PinCompact")
        group(2,"SwingModule","Swing Animation","Взмах и положение руки","Swing Power View_x View_y View_z View_tilt ResetView")
        group(3,"LightModule","Освещение","Цвет, яркость и насыщенность","Tone Brightness Saturation")
        group(4,"Interface","Оформление","Тема и масштаб меню","Accent Size Reset")
        group(4,"LayoutModule","Редактор HUD","Позиции, кнопки и размер","EditLayout Side ResetLayout")
        group(4,"Storage","Профиль","Сохранение настроек","Profile")
        assert(next(by)==nil,"Unassigned setting "..tostring(next(by)))
    end
    menu.percent=75
    menu.presets={50,60,75,85,100,120,140,160}
    function menu.baseScale()
        local size=root.AbsoluteSize
        return math.clamp(math.min((size.X-16)/266,(size.Y-16)/148),.05,1)
    end
    function menu.maxScale()
        local size=root.AbsoluteSize
        return math.max(.01,math.min((size.X-16)/260,(size.Y-16)/78))
    end
    local function reflow(dt)
        local query=lower(search.Text):match("^%s*(.-)%s*$")
        local searching=query~=""
        clear.Visible=searching
        local y,again=2,false
        for _,g in ipairs(menu.groups) do
            local show=tab==g.page
            local function matches(words)
                for term in query:gmatch("%S+") do
                    if not words:find(term,1,true) then return false end
                end
                return true
            end
            local all=searching and matches(g.head.words)
            if searching then show=all end
            local h=3
            for _,r in ipairs(g.items) do
                local match=not searching or all or matches(g.head.words.." "..r.words)
                if searching and match then show=true end
                if not searching then
                    local key=r.box.Name
                    if key=="ET_power" then match=ext.cfg.engine==2
                    elseif key=="ET_interval" or key=="ET_policy" then match=ext.cfg.engine==1
                    elseif key=="ET_threshold" then match=ext.cfg.engine==1 and ext.cfg.policy==1
                    elseif key=="ET_thick" then match=ext.cfg.style==5
                    elseif key=="ET_arc" then match=ext.cfg.style~=5
                    elseif key=="ET_fall" then match=ext.cfg.hold end
                end
                r.box.Visible=match
                if match then
                    r.box.Position=px(4,h)
                    h=h+r.height
                end
                if r.list then
                    r.list.Visible=match and menu.pick==r
                    if r.list.Visible then
                        r.list.Position=px(6,h)
                        if menu.reveal==r then menu.scrollTo=y+46+h-r.height-6 end
                        h=h+r.listHeight+3
                    end
                end
            end
            local open=show and (searching or menu.opened[g.id])
            if show and g.head.hint then
                local hint=g.head.hint
                local note=hint.Text
                local bad=note:find("Нет ",1,true)==1 or note:find("Не ",1,true)==1
                    or note:find("Ошибка",1,true)==1 or note:find("недоступ",1,true)~=nil
                    or (g.id=="esp" and ext.error~=nil) or (g.id=="fly" and ext.cfg.engine==2 and ext.driveError~=nil)
                hint.Visible=bad
                hint.TextColor3=rgb(255,170,127)
                hint.Position=px(12,23)
                hint.Size=UDim2.new(1,-104,0,16)
                g.head.title.Size=UDim2.new(1,-104,0,bad and 21 or 44)
                g.head.title.Position=px(12,bad and 3 or 0)
            end
            g.head.box.Visible=show
            g.gear.Visible=show
            for i=1,5 do g.glyph[i].BackgroundColor3=open and ink or muted end
            g.glyph[6].BackgroundColor3=tile
            local goal=open and h or 0
            if menu.sliding and not searching and show and math.abs(goal-g.height)>.6 then
                g.height=g.height+(goal-g.height)*(1-math.exp(-24*(dt or .012)))
                again=true
            else g.height=goal end
            g.fold.Visible=show and g.height>0
            if show then
                g.head.box.Position=px(2,y)
                g.gear.Position=UDim2.new(1,g.head.title and -88 or -48,0,y+3)
                if menu.focus==g and menu.opened[g.id] then
                    body.CanvasPosition=Vector2.new(0,math.max(0,y-2))
                end
                y=y+46
                g.fold.Position=px(2,y)
                g.fold.Size=UDim2.new(1,-7,0,math.round(g.height))
                y=y+math.round(g.height)+4
            end
        end
        menu.sliding=again
        if not again then menu.focus=nil end
        empty.Visible=y==2
        body.CanvasSize=px(0,math.max(0,y))
        if menu.scrollTo and menu.reveal==menu.pick and menu.pick then
            body.CanvasPosition=Vector2.new(0,math.max(0,menu.scrollTo))
        end
        if not again then menu.scrollTo,menu.reveal=nil,nil end
        for i,v in ipairs(tabs) do
            local selected=i==tab and not searching
            v.box.BackgroundColor3=tint
            v.box.BackgroundTransparency=selected and 0 or 1
            v.text.TextColor3=selected and ink or muted
            for _,part in ipairs(v.icon) do part.BackgroundColor3=selected and ink or dim end
        end
    end
    listen(Run.RenderStepped,function(dt)
        if menu.sliding and not closed and window.Visible then reflow(dt) end
    end)
    local function stopGesture()
        local old=gesture
        if old and old.widget then old.widget.box.ZIndex=old.widget.layer end
        if menu.editStatus then menu.editStatus() end
        gesture=nil
        if old and (old.slide or (editing and old.moved)) then save() end
        body.ScrollingEnabled=true
    end
    for i,name in ipairs({"Combat","Visuals","Worlds","Settings"}) do
        local b=panel(nav,name,7,45+(i-1)*36,94,34,accent,7,true)
        tabs[i]={box=b,text=label(b,"Title",name,31,0,-32,34,12,white,true),
            icon=glyph(panel(b,"Icon",9,9,16,16),i)}
        click(b,function()
            capturing=false
            stopGesture()
            search:ReleaseFocus()
            menu.pick,menu.focus,menu.sliding=nil,nil,false
            tab=i
            save()
            search.Text=""
            body.CanvasPosition=Vector2.zero
            refresh()
        end)
    end
    listen(search:GetPropertyChangedSignal("Text"),function()
        stopGesture()
        body.CanvasPosition=Vector2.zero
        reflow()
    end)
    listen(search.Focused,function() capturing=false refresh() searchEdge.Color=ink end)
    listen(search.FocusLost,function() searchEdge.Color=edge end)
    click(clear,function() search.Text="" end)
    local function card(page,name,title,hint,reserve,action,extra,terms)
        local slider=name=="range" or name=="lead" or name=="yawSpeed" or name=="pitchSpeed"
        local note=name=="Profile" or name=="WindBind" or name=="SpearBind" or name=="ComboBind"
        local h=slider and 47 or note and 48 or 38
        local b=panel(body,name,0,0,0,h,tile,8,action~=nil)
        b.Size=UDim2.new(1,-7,0,h)
        local t=label(b,"Title",title,10,(slider or note) and 3 or 0,-reserve-12,(slider or note) and 21 or h,13,white,false)
        local s=label(b,"Hint",hint,10,23,-reserve-12,20,10,muted)
        s.Visible=note
        table.insert(rows,{page=page,box=b,title=t,hint=s,height=h,extra=extra,words=lower(table.concat({
            name,title,hint,tabs[page].text.Text,extra and "KillAura аура" or "",terms or ""}," "))})
        local current=rows[#rows]
        if action then click(b,function()
            capturing=false
            if not current.list then menu.pick=nil end
            action()
            refresh()
            if name~="EditLayout" and not current.list then save(name) end
        end) end
        return b,s,t,current
    end
    local function switch(page,name,title,hint,get,set,extra,terms)
        local b,s,t,r=card(page,name,title,hint,50,set,extra,terms)
        local bar=panel(b,"Switch",0,0,34,19,edge,10)
        bar.Position=UDim2.new(1,-45,.5,-9)
        local knob=panel(bar,"Handle",3,3,13,13,white,7)
        local was
        table.insert(paint,function()
            local yes=get()==true
            local pos=px(yes and 18 or 3,3)
            if was~=nil and was~=yes and window.Visible then animate(knob,{Position=pos})
            else knob.Position=pos end
            was=yes
            bar.BackgroundColor3=yes and accent or rgb(60,60,75)
            t.TextColor3=r.isHeader and (yes and ink or white) or rgb(204,204,217)
        end)
        return s
    end
    local function chip(b,w)
        local p=panel(b,"Chip",0,0,w,28)
        p.Position=UDim2.new(1,-w-10,.5,-14)
        local t=label(p,"Value","",0,0,0,28,12,ink,false,right)
        table.insert(paint,function() t.TextColor3=ink end)
        return t
    end
    local function choice(page,idx,name,title,hint,options,get,set,extra)
        local r
        local b=card(page,name,title,hint,99,function()
            if menu.pick==r then menu.pick=nil else menu.pick=r end
            menu.focus=nil
            menu.reveal=menu.pick
            menu.sliding=true
        end,extra,table.concat(options," "))
        r=rows[#rows]
        local text=chip(b,87)
        local units=({ET_flightRate=" бл/тик",ET_liftRate=" бл/тик",ET_runRate=" бл/тик",ET_strafeRate=" бл/тик",ET_power=" бл/тик",ET_threshold=" бл/тик",ET_gap=" бл",ET_seek=" бл",ET_orbitGap=" бл",ET_chaseRange=" бл"})[name] or ""

        local cols=#options>=5 and 3 or 2
        for _,opt in ipairs(options) do if utf8.len(opt)>9 then cols=2 end end
        r.listHeight=math.ceil(#options/cols)*39+3
        r.list=panel(body,"Options_"..name,0,0,0,r.listHeight,deep,7)
        r.list.Size=UDim2.new(1,-12,0,r.listHeight)
        r.list.Visible=false
        local buttons={}
        for i,opt in ipairs(options) do
            local cell=panel(r.list,name.."_"..i,0,0,0,35,tile,6,true)
            cell.Position=UDim2.new(((i-1)%cols)/cols,3,0,3+math.floor((i-1)/cols)*39)
            cell.Size=UDim2.new(1/cols,-6,0,34)
            local txt=label(cell,"Option",opt,0,0,0,34,12,white,true,center)
            buttons[i]={cell,txt}
            click(cell,function()
                if menu.pick~=r then return end
                menu.pick=nil
                menu.sliding=true
                set(i)
                refresh()
                save(name)
            end)
        end
        table.insert(paint,function()
            local selected=get()
            text.Text=(options[selected] or (tostring(menu.percent).."%"))..units..(menu.pick==r and "  ▴" or "  ▾")
            for i,pair in ipairs(buttons) do
                pair[1].BackgroundColor3=tint
                pair[1].BackgroundTransparency=i==selected and 0 or 1
                pair[2].TextColor3=i==selected and ink or muted
            end
        end)
    end
    local function row(page,idx,name,title,hint,reserve,action)
        local b=card(page,name,title,hint,39,action)
        local a=label(b,"Arrow","›",0,0,-13,38,18,ink,false,right)
        table.insert(paint,function() a.TextColor3=ink end)
        return b
    end
    local function slider(key,title,min,max,step,suffix)
        local b=card(1,key,title,"",key=="range" and 145 or 85,nil,true)
        local value=label(b,"Value","",0,5,-12,18,12,ink,true,right)
        local area=panel(b,"Adjust",15,18,0,29,nil,nil,true)
        area.Size=UDim2.new(1,-30,0,29)
        local line=panel(area,"Track",0,14,0,3,edge,2)
        line.Size=UDim2.new(1,0,0,3)
        local fill=panel(line,"Fill",0,0,0,5,accent,3)
        local knob=panel(line,"Knob",0,0,11,11,ink,6)
        local function update()
            local k=(aim[key]-min)/(max-min)
            fill.Size=UDim2.new(k,0,1,0)
            knob.Position=UDim2.new(k,-5,0,-4)
            fill.BackgroundColor3=accent
            knob.BackgroundColor3=ink
            value.TextColor3=ink
            value.Text=string.format(step<1 and "%.1f" or "%.0f",aim[key])..suffix
            if key=="range" and ready and attributes and state then
                local ok,r=pcall(attributes.entityRangeLocal,state.gameMode=="Creative")
                if ok and finite(r) then
                    local effective=math.min(aim.range,math.max(0,r))
                    value.Text=string.format("%.1f  ·  доступно %g",aim.range,effective)
                    if effective<aim.range then value.TextColor3=rgb(255,179,111) end
                end
            end
        end
        local function move(x)
            local w=area.AbsoluteSize.X
            if w<=0 then return end
            local k=math.clamp((x-area.AbsolutePosition.X)/w,0,1)
            local n=math.clamp(min+math.floor(k*(max-min)/step+.5)*step,min,max)
            if aim[key]~=n then aim[key]=n reset() update() end
        end
        listen(area.InputBegan,function(input)
            local mouse=input.UserInputType==inputType.MouseButton1
            if closed or gesture or not menuOpen or not focused or not b.Visible then return end
            if not mouse and input.UserInputType~=inputType.Touch then return end
            gesture={input=input,mouse=mouse,slide=move}
            body.ScrollingEnabled=false
            move(input.Position.X)
        end)
        table.insert(paint,update)
    end
    local function applyWorld()
        if tone==1 and light==2 and saturation==2 then
            if effect then effect:Destroy() effect=nil end
            return
        end
        if not effect then
            effect=make("ColorCorrectionEffect",game:GetService("Lighting"),"Monday_LocalColor",{})
        end
        effect.TintColor=({rgb(255,255,255),rgb(255,235,214),rgb(218,237,255)})[tone]
        effect.Brightness=({-0.09,0,0.09})[light]
        effect.Saturation=({-0.4,0,0.28})[saturation]
    end
    local pins={}
    local function pin(page,key,title,icon,get,act,default)
        local p={key=key,title=title,icon=icon,get=get,act=act,visible=default or false,size=2}
        table.insert(pins,p)
        local pinTitle=({CritOnly="Кнопка критов",Sprint="Кнопка спринта",Compact="Кнопка мини-HUD",Spear="Кнопка запуска",autoFly="Кнопка взлёта",hold="Кнопка зависания"})[key] or "Кнопка на экране"
        local b=card(page,"Pin"..key,pinTitle,"Показать на экране",90,function()
            p.visible=not p.visible
            layout()
        end,false,"бинд кнопка "..key.." "..title)
        local text=chip(b,80)
        table.insert(paint,function()
            text.Text=p.visible and "Убрать" or "Добавить"
            text.TextColor3=p.visible and ink or muted
        end)
    end
    local function setting(page,k,title,hint,opts)
        ext.max[k]=#opts
        choice(page,0,"ET_"..k,title,hint,opts,function() return ext.cfg[k] end,
            function(i) ext.cfg[k]=i end)
    end
    local function feature(page,k,title,hint,icon)
        local function get() return ext.cfg[k] end
        local function flip()
            ext.cfg[k]=not ext.cfg[k]
            if k=="targetHud" then layout() elseif k=="esp" then ext.hide()
            elseif k=="runSpeed" or k=="pursuit" or k=="noSlow" or k=="noWeb" or k=="flight" then
                if k=="flight" then
                    ext.upTouch,ext.downTouch,ext.touchOwner=nil,nil,nil
                    ext.drop()
                end
                ext.endWalk()
                ext.carry,ext.walk,ext.walkTick=nil,nil,nil
            else ext.clear() end
        end
        local sub=switch(page,k,title,hint,get,flip)
        pin(page,k,title,icon,get,flip)
        return sub
    end

    local auraSub=switch(1,"KillAura","KillAura 360°","Загрузка…",function() return active end,toggle,false,"аура")
    pin(1,"KillAura","KillAura","KA",function() return active end,toggle)
    do
        local runSub=feature(1,"runSpeed","Speed","Ускорение на земле и в прыжке","SPD")
        setting(1,"runRate","Скорость бега","Блоков за тик",{"0.30","0.40","0.50","0.65","0.80","1.00","1.25","1.50","2.00"})
        local slowSub=feature(1,"noSlow","NoSlow","Еда и использование предметов","NS")
        local webSub=feature(1,"noWeb","NoWeb","Свободное движение в паутине","NW")
        local flightSub=feature(1,"flight","Flight","Полёт без элитр","FLY")
        setting(1,"flightRate","Скорость полёта","По горизонтали",{"0.20","0.30","0.40","0.60","0.80","1.00","1.50","2.00","3.00","4.00"})
        setting(1,"liftRate","Подъём и снижение","По вертикали",{"0.10","0.20","0.30","0.40","0.60","0.80","1.00","1.50","2.00"})
        local chaseSub=feature(1,"pursuit","Target Strafe","Удержание цели KillAura","TS")
        setting(1,"side","Движение","Сближение или обход цели",{"Прямо","Вправо","Влево"})
        setting(1,"strafeRate","Скорость","Блоков за тик · отдельно от Speed",{"0.15","0.20","0.25","0.30","0.40","0.50","0.65","0.80","1.00","1.25","1.50","2.00"})
        setting(1,"orbitGap","Дистанция","От края цели · в пределах удара",{"0.6","1.0","1.5","2.0","2.4"})
        setting(1,"chaseRange","Поиск на земле","Блоков до видимой цели",{"4","6","8","12","16"})
        table.insert(paint,function()
            local err=ext.walkError or (ready and not ext.walkAPI and "Нет контроллера движения")
            slowSub.Text=err or "Еда и предметы · совместим со Speed"
            webSub.Text=err or "Паутина · совместим со Speed"
            flightSub.Text=err or (UIS.TouchEnabled and "Удерживай ↑ или ↓ для смены высоты" or "Прыжок ↑ · приседание ↓")
            runSub.Text=err or "Ускорение на земле и в прыжке"
            chaseSub.Text=err or "Удержание цели KillAura"
        end)
        local flySub=feature(1,"fly","Elytra Target","В полёте с KillAura","ET")
        table.insert(paint,function()
            flySub.Text=(ext.cfg.engine==2 and ext.driveError) or (ready and not ext.api and "Нет ElytraController" or (ext.cfg.autoFly and "Автовзлёт с KillAura" or "Ручной взлёт с KillAura"))
        end)
        feature(1,"autoFly","Автовзлёт","Прыжок и повторное раскрытие","UP")
        setting(1,"engine","Режим разгона","Ракеты или полёт без расхода",{"Ракеты","На Флае","Выкл"})
        setting(1,"policy","Запуск ракет","Только за пределами 4 блоков",{"Медленно","По КД"})
        setting(1,"threshold","Порог скорости","Горизонтально · блоков за тик",{"0.35","0.65","1.0","1.4"})
        setting(1,"interval","Мин. интервал","С учётом перезарядки игры",{"10 тиков","16 тиков","24 тика","32 тика"})
        setting(1,"power","На Флае","Скорость · блоков за тик",{"0.85","1.35","1.70","2.00","2.50","3.00","3.50","4.00"})
        local axeSub=feature(1,"breaker","AutoShieldBreaker","Топор из хотбара · KillAura","ASB")
        table.insert(paint,function()
            axeSub.Text=ready and not ext.shieldAPI and "Нет данных о щите" or "Топор из хотбара · KillAura"
        end)
        feature(1,"criticals","Criticals","Крит при естественном падении","CRIT")
        -- Keep KillAura's existing crit-only preference and its mobile button in sync.
        choice(1,0,"CriticalGround","На земле","Общая настройка с «Только криты»",
            {"Обычный удар","Ждать крит"},function() return critOnly and 2 or 1 end,
            function(i) critOnly=i==2 reset() end)
        feature(1,"hold","Зависание для крита","Торможение и короткое падение","CR")
        setting(1,"seek","Поиск цели","Удары только до 3 блоков",{"8","16","32","48"})
        setting(1,"gap","Удержание","До поверхности цели",{"1","1.6","2.2","2.7"})
        setting(1,"steer","Манёвр","Поворот за тик",{"9°","18°","36°","72°"})
        setting(1,"fall","Окно крита","До раскрытия элитр",{"3 тика","5 тиков","7 тиков"})
    end
    local function selectAim(key,i) aim[key]=i reset() end
    slider("range","Радиус",0.5,3,0.1,"")
    choice(1,2,"Priority","Приоритет","Cycle · по очереди",{"Mouse","Distance","Cycle"},
        function() return aim.priority end,function(i) selectAim("priority",i) end,true)
    choice(1,3,"AimPosition","Точка удара","Внутри хитбокса",{"Random","Body","Head"},
        function() return aim.point end,function(i) selectAim("point",i) end,true)
    slider("lead","Упреждение",0,200,5," мс")
    switch(1,"Rotate","Поворот модели","При взмахе от третьего лица",
        function() return aim.rotate end,function() selectAim("rotate",not aim.rotate) end,true)
    switch(1,"VerticalAim","Наклон головы","При повороте модели",
        function() return aim.vertical end,function() selectAim("vertical",not aim.vertical) end,true)
    slider("yawSpeed","Поворот",.5,180,.5,"° / тик")
    slider("pitchSpeed","Наклон",.5,90,.5,"° / тик")
    switch(1,"CritOnly","Только криты","Выкл. · удар при полном заряде",
        function() return critOnly end,function() critOnly=not critOnly reset() end)
    pin(1,"CritOnly","Только криты","CO",function() return critOnly end,function() critOnly=not critOnly reset() end)
    switch(1,"Sprint","Сброс спринта","W + Ctrl или W дважды",function() return sprintAssist end,
        function() sprintAssist=not sprintAssist cancelRunChange() end)
    pin(1,"Sprint","Сброс спринта","SR",function() return sprintAssist end,function() sprintAssist=not sprintAssist cancelRunChange() end)
    local spearHint="Заряд ветра · копьё · ЛКМ · назад"
    local spearSub=switch(1,"SpearSwap","Spear Swap",spearHint,function() return swap.enabled end,toggleSwap)
    pin(1,"SpearSwap","Spear Swap","SS",function() return swap.enabled end,toggleSwap)
    pin(1,"Spear","Запуск Spear","SP",function() return swap.job~=nil end,nil,UIS.TouchEnabled)
    local function bind(job,name,title,hint)
        local b,s=card(1,name,title,hint,87,nil,false,"бинд клавиша")
        local hit=panel(b,"Bind",0,0,0,0,nil,nil,true)
        hit.Size=UDim2.fromScale(1,1)
        hit.ZIndex=2
        local text=chip(b,72)
        click(hit,function()
            capturing=capturing~=job and job or false
            refresh()
        end)
        table.insert(paint,function()
            local key=job.key==inputType.MouseButton3 and "M3" or (job.key and job.key.Name or "—")
            text.Text=capturing==job and "Клавиша?" or key
            s.Text=capturing==job and "Esc · отмена, Backspace · снять" or
                (ready and not job.available and "Недоступно" or hint)
        end)
        return text
    end
    local bindText=bind(swap,"SpearBind","Бинд Spear Swap","Нажми для смены клавиши")
    choice(1,0,"SpearCount","Нажатия ЛКМ","Spear Swap",{"×1","×2","×3"},
        function() return swap.count end,function(i) swap.count=i end)
    local comboText=bind(combo,"ComboBind","Копьё + булава","В падении · повтор отменяет")
    pin(1,"Combo","Копьё + булава","CB",function() return swap.job and swap.job.combo end,function() guardCombo(beginCombo) end)
    local windText=bind(wind,"WindBind","Wind Jump","Прыжок и бросок вниз")
    pin(1,"Wind","Wind Jump","WJ",function() return wind.job~=nil end,nil,UIS.TouchEnabled)
    local potSub=switch(1,"AutoPot","AutoPot","Только недостающие эффекты",
        function() return auto.pot end,function() toggleItem("pot") end,false,"зелья")
    local totemSub=switch(1,"AutoTotem","AutoTotem","В свободную вторую руку",
        function() return auto.totem end,function() toggleItem("totem") end,false,"тотем")
    table.insert(paint,function()
        potSub.Text=auto.potLoading and "Загрузка зелий…" or
            (auto.potReady==false and "Модуль недоступен" or "Только недостающие эффекты")
        totemSub.Text=auto.totemLoading and "Загрузка тотемов…" or
            (auto.totemReady==false and "Модуль недоступен" or "В свободную вторую руку")
    end)
    pin(1,"AutoPot","AutoPot","AP",function() return auto.pot end,function() toggleItem("pot") end)
    pin(1,"AutoTotem","AutoTotem","AT",function() return auto.totem end,function() toggleItem("totem") end)
    do
        feature(2,"targetHud","Target HUD","Здоровье и предметы цели","TH")
        choice(2,0,"ET_hudSize","Размер","Масштаб двумя пальцами",
            {"50%","60%","75%","85%","100%","120%","140%","160%"},
            function()
                for i,v in ipairs(menu.presets) do if menu.percent==v then return i end end
                return 0
            end,function(i) menu.percent=menu.presets[i] layout() end)
        row(2,0,"EditTarget","Открыть редактор HUD","Масштаб двумя пальцами",0,function() editLayout(true) end)
        setting(2,"hudColor","Цвет кольца","Окраска по запасу здоровья",{"Тема","По HP"})
        setting(2,"hudDigits","Значение HP","Точность отображения",{"Целое","Десятые"})
        local espSub=feature(2,"esp","Target ESP","Цель KillAura","ESP")
        table.insert(paint,function() espSub.Text=ext.error or "Цель KillAura" end)
        setting(2,"style","Текстура","Цепь движется вокруг цели",{"Углы","Вихрь","Звезда","Снежинка","Цепь"})
        setting(2,"speed","Скорость","Анимация ESP",{"0.6","1.4","2.6","4"})
        setting(2,"arc","Размах","Вращение в обе стороны",{"45°","100°","180°","360°"})
        setting(2,"size","Размер","Масштаб ESP",{"65%","100%","135%","170%"})
        setting(2,"thick","Толщина","Только для цепи",{"Тонкая","Средняя","Толстая"})
        setting(2,"color","Цвет ESP","Тонировка текстуры",{"Мята","Сирень","Коралл","Белый"})
        setting(2,"fade","Прозрачность","Метка и цепь",{"0%","20%","40%","60%"})
    end
    switch(2,"ShowHUD","Панель HUD","Статус и кнопка ауры",function() return showHud end,
        function() showHud=not showHud end)
    pin(2,"ShowHUD","HUD","HUD",function() return showHud end,function() showHud=not showHud end)
    switch(2,"Compact","Компактный HUD","Одна строка без деталей",function() return compact end,
        function() compact=not compact end)
    pin(2,"Compact","Компактный HUD","MIN",function() return compact end,function() compact=not compact end)
    choice(2,3,"Accent","Цвет меню","Вкладки и кнопки",{"Фиолет","Мята","Персик"},
        function() return accentIndex end,function(i) accentIndex=i end)
    choice(2,4,"Swing","Swing Animation","Стиль взмаха",{"Обычный","Дуга","Сверху","Выпад"},
        function() return visual.style end,function(i)
            if i>1 and not visual.api then
                if not ready or visual.loading then return end
                visual.loading=true
                local api=visual.load()
                visual.loading=false
                if closed or not ready or not menuOpen then return end
                if not api then warn("[Monday] SwingState unavailable") return end
                visual.api=api
            end
            visual.style=i
            syncView()
        end)
    choice(2,5,"Power","Размах","Амплитуда анимации",{"Малый","Средний","Сильный"},
        function() return visual.power end,function(i)
            visual.power=i
            visual.strength=({0.55,1,1.35})[i]
            syncView()
        end)
    local function offsetRow(index,key,title,desc,options)
        choice(2,index,"View_"..key,title,desc,options or {"−2","−1","0","+1","+2"},
            function() return visual[key] end,function(i) visual[key]=i syncView() end)
    end
    offsetRow(6,"x","Сдвиг X","Влево / вправо")
    offsetRow(7,"y","Высота Y","Вниз / вверх")
    offsetRow(8,"z","Глубина Z","Дальше / ближе")
    offsetRow(9,"tilt","Наклон","Поворот предмета",{"−20°","−10°","0°","+10°","+20°"})
    row(2,10,"ResetView","Сброс взмаха","Вернуть исходное положение рук",0,function()
        resetView()
    end)
    choice(3,1,"Tone","Оттенок","Только на твоём экране",{"Обычный","Тёплый","Холодный"},
        function() return tone end,function(i) tone=i applyWorld() end)
    choice(3,2,"Brightness","Яркость","Светлее или темнее",{"Темнее","Обычная","Светлее"},
        function() return light end,function(i) light=i applyWorld() end)
    choice(3,3,"Saturation","Насыщенность","Интенсивность цветов",{"Мягкая","Обычная","Яркая"},
        function() return saturation end,function(i) saturation=i applyWorld() end)
    choice(4,1,"Size","Размер меню","С учётом экрана",{"90%","100%","115%"},
        function() return zoom end,function(i) zoom=i layout() end)
    local function resetPositions()
        for _,v in ipairs(widgets) do v.x,v.y=nil,nil end
        layout()
    end
    row(4,2,"EditLayout","Расстановка HUD","Перетащи бинд · тап меняет размер",0,
        function() editLayout(true) end)
    choice(4,3,"Side","Привязать к углу","Сдвинуть все элементы",{"Справа","Слева"},
        function() return onLeft and 2 or 1 end,function(i) onLeft=i==2 resetPositions() end)
    local _,storageHint=card(4,"Profile","Автосохранение","Профиль игрока",0,nil,false,"настройки профиль сохранение")
    row(4,4,"ResetLayout","Сброс позиций","Вернуть кнопки и HUD в угол",0,resetPositions)
    row(4,5,"Reset","Сброс оформления","Меню, HUD, взмах и цвет мира",0,function()
        zoom,accentIndex=2,1
        menu.percent=75
        showHud,compact,onLeft=true,false,false
        tone,light,saturation=1,2,2
        resetView()
        applyWorld()
        resetPositions()
    end)

    menu.arrange()
    -- Each floating object has independent, normalised coordinates. The pointer
    -- is captured on press. Only a short displacement counts as a button tap.
    local function floating(name,w,h,dx,dy,action)
        local b=panel(tray,name,0,0,w,h,base,11,true)
        b.Selectable=false
        local layer=name=="MenuButton" and 3 or 1
        b.ZIndex=layer
        local v={box=b,layer=layer,w=w,h=h,dx=dx,dy=dy,action=action,scale=make("UIScale",b,"Zoom",{Scale=1})}
        v.border=stroke(b)
        table.insert(widgets,v)
        listen(b.InputBegan,function(input)
            local mouse=input.UserInputType==inputType.MouseButton1
            if not mouse and input.UserInputType~=inputType.Touch then return end
            if closed or not focused or not tray.Visible or not b.Visible then return end
            if gesture then
                if gesture.widget==v and menu.beginPinch then menu.beginPinch(input) end
                return
            end
            gesture={input=input,mouse=mouse,widget=v,origin=input.Position,
                x=b.Position.X.Offset,y=b.Position.Y.Offset,moved=false}
            if editing then b.ZIndex=5 end
        end)
        return v
    end
    local launcher=floating("MenuButton",44,44,0,0,function() openMenu(true) end)
    monogram(launcher.box,8,8,28)
    local hud=floating("AuraHUD",214,55,52,0,function() toggle() ui.sync() save("KillAura") end)
    local dot=mark(hud.box,12,15,7,7,muted)
    local headline=label(hud.box,"State","KillAura 360°",26,7,-75,22,13,white,true)
    local stateTag=label(hud.box,"Status","OFF",0,7,-12,22,11,muted,true,right)
    local detail=label(hud.box,"Detail","",12,27,-22,21,11,muted)
    local warning=label(hud.box,"Vitals","",12,46,-22,19,11,rgb(255,183,123),true)
    local mobile=floating("SpearButton",44,44,0,52,function() safeSwap(beginSwap) end)
    local jump=floating("WindButton",44,44,0,104,triggerWind)
    local mobileText=label(mobile.box,"Icon","SP",0,0,0,44,14,ink,true,center)
    local jumpText=label(jump.box,"Icon","WJ",0,0,0,44,14,ink,true,center)
        for i,p in ipairs(pins) do
        local v
        if p.key=="Wind" then v=jump
        elseif p.key=="Spear" then v=mobile
        else
            local slot=i-1
            v=floating("Touch_"..p.key,48,48,54+slot%5*56,128+math.floor(slot/5)*56,function()
                p.act()
                refresh()
                save(p.key)
            end)
        end
        p.widget=v
        v.pin=p
        p.text=v==jump and jumpText or v==mobile and mobileText or
            label(v.box,"Icon",p.icon,0,0,0,48,13,white,true,center)
    end
    local function drawPins()
        for _,p in ipairs(pins) do
            local v=p.widget
            v.box.Visible=p.visible
            local on=p.get()
            v.box.BackgroundColor3=on and tint or base
            v.border.Color=(editing or on) and accent or edge
            p.text.TextColor3=on and ink or white
            p.text.Text=p.icon..(on and " •" or "")
        end
    end

    -- CharacterRenderer.refreshScore/heldState, TabList.faceRect, MainArm.of.
    local targetPanel=floating("TargetHUD",260,78,0,0)
    targetPanel.box.Visible=false
    do
        local box=targetPanel.box
        local face=panel(box,"Portrait",10,12,54,54,deep,9)
        local initial=label(face,"Initial","?",0,0,0,54,20,muted,true,center)
        local function picture(parent,key,x,y,s)
            return make("ImageLabel",parent,key,{BackgroundTransparency=1,BorderSizePixel=0,
                Position=px(x,y),Size=px(s,s),Image="",ResampleMode=Enum.ResamplerMode.Pixelated})
        end
        local front=picture(face,"Face",3,3,48)
        local hat=picture(face,"Hat",1,1,52)
        hat.ZIndex=2
        local name=label(box,"Nickname","",75,10,-144,21,15,white,true)
        local bonus=label(box,"Absorption","",75,31,-144,13,10,rgb(255,206,110),true)
        local hands={}
        for i,side in ipairs({"Л","П"}) do
            local slot=panel(box,"Hand"..i,75+(i-1)*57,43,53,28,deep,6)
            label(slot,"Side",side,5,0,-31,28,11,muted,true)
            local icon=picture(slot,"Item",24,2,24)
            local txt=label(slot,"ItemName","—",17,0,-19,28,10,white,true,center)
            hands[i]={icon=icon,txt=txt}
        end
        local dial=panel(box,"Health",193,10,58,58,deep,29)
        local arcs={}
        for i=1,60 do
            local t=(i-.5)*math.pi/30
            local part=panel(dial,"Arc"..i,0,0,3.3,4,edge,1)
            part.AnchorPoint=Vector2.new(.5,.5)
            part.Position=px(29+26*math.sin(t),29-26*math.cos(t))
            part.Rotation=math.deg(t)
            arcs[i]=part
        end
        local hp=label(dial,"Number","—",0,11,0,23,15,white,true,center)
        local units=label(dial,"Unit","HP",0,32,0,14,9,muted,true,center)
        local lastSkin,lastOwner,elapsed,ratio,goal,haveHp=nil,nil,1,0,0,false
        local function setPortrait(p,char,bot)
            local skin=(not bot and p:GetAttribute("MCTabSkin")) or char:GetAttribute("Skin")
            local key="skin/"..(type(skin)=="string" and skin~="" and skin or "steve")
            if lastSkin==key then return end
            front.Image,hat.Image="",""
            local cache=ext.skins
            local content=cache and cache.get(key)
            local asset=ext.textures and ext.textures[key]
            local inset=cache and cache.UV_INSET or 0
            local k=not content and asset and asset.k or 1
            if content or (asset and asset.id) then
                for i,im in ipairs({front,hat}) do
                    if content then im.ImageContent=content else im.Image=asset.id end
                    im.ImageRectOffset=Vector2.new(((i==1 and 8 or 40)+inset)*k,(8+inset)*k)
                    im.ImageRectSize=Vector2.new((8-2*inset)*k,(8-2*inset)*k)
                end
                lastSkin=key
                initial.Visible=false
            else
                initial.Visible=true
                if not bot and finite(p.UserId) and p.UserId>0 then
                    front.ImageRectOffset=Vector2.zero
                    front.ImageRectSize=Vector2.zero
                    front.Image="rbxthumb://type=AvatarHeadShot&id="..p.UserId.."&w=150&h=150"
                end
            end
        end
        local short={sword="Меч",axe="Топор",shield="Щит",totem="Тотем",totem_of_undying="Тотем",
            mace="Булава",bow="Лук",trident="Трез.",spear="Копьё",pickaxe="Кирка",firework_rocket="Ракета"}
        local function setHand(slot,id)
            id=type(id)=="string" and id or ""
            if slot.id==id then return end
            slot.id=id
            local api=ext.icons
            if api then pcall(api.drop,slot.icon) end
            slot.icon.Image=""
            slot.txt.Visible=true
            local kind=id:match("([^_]+)$") or id
            slot.txt.Text=id=="" and "—" or short[id] or short[kind] or string.upper(kind:sub(1,4))
            if id~="" and api and api.has("item/"..id) then
                local ok=pcall(api.draw,slot.icon,"item/"..id,2)
                slot.txt.Visible=not ok
            end
        end
        local function paintPanel(dt)
            local t=ext.hudItem
            local preview=editing
            if not preview and (not active or not ext.cfg.targetHud or menuOpen or not t or
                os.clock()>ext.hudUntil or t.char~=t.player.Character or not enemy(t.player)) then
                box.Visible=false
                lastOwner=nil
                return
            end
            local p=preview and me or t.player
            local char=p.Character
            if not char then box.Visible=false return end
            local bot=type(p)=="table"
            local changed=lastOwner~=char
            box.Visible=true
            elapsed=elapsed+dt
            if changed or elapsed>=.1 then
                elapsed=0
                if changed then
                    lastOwner,lastSkin=char,nil
                    name.Text=bot and tostring(char:GetAttribute("Label") or "Dummy") or p.Name
                    initial.Text=name.Text~="" and utf8.char(utf8.codepoint(name.Text,1)):upper() or "?"
                end
                setPortrait(p,char,bot)
                local cur,cap=char:GetAttribute("Health"),char:GetAttribute("MaxHealth")
                if preview and state then cur,cap=state.health,state.maxHealth end
                if not finite(cur) then
                    local human=char:FindFirstChildOfClass("Humanoid")
                    if human then cur,cap=human.Health,human.MaxHealth end
                end
                if not finite(cap) or cap<=0 then cap=20 end -- Shared.core.Constants.MAX_HEALTH
                haveHp=finite(cur)
                cur=haveHp and math.max(0,cur) or 0
                goal=math.clamp(cur/cap,0,1)
                if changed then ratio=goal end
                hp.Text=not haveHp and "—" or (ext.cfg.hudDigits==2 and string.format("%.1f",cur) or tostring(math.ceil(cur)))
                hp.TextSize=#hp.Text>4 and 12 or 15
                local absorb=char:GetAttribute("Absorption")
                bonus.Text=finite(absorb) and absorb>0 and ("+"..math.ceil(absorb).." HP") or ""
                local main,off=char:GetAttribute("MainHand"),char:GetAttribute("OffHand")
                if preview and ready then
                    local a=inventory.held()
                    local b=type(inventory.offhand)=="function" and inventory.offhand()
                    main,off=a and a.id or main,b and b.id or off
                end
                local left=not bot and p:GetAttribute("MCMainArm")=="left"
                if left then setHand(hands[1],main) setHand(hands[2],off)
                else setHand(hands[1],off) setHand(hands[2],main) end
            end
            ratio=ratio+(goal-ratio)*(1-math.exp(-15*dt))
            local color=ext.cfg.hudColor==1 and ink or (ratio<.25 and rgb(255,99,121) or
                ratio<.5 and rgb(255,190,92) or rgb(93,229,174))
            local filled=math.round(ratio*60)
            if haveHp and goal>0 then filled=math.max(1,filled) end
            if targetPanel.count~=filled or targetPanel.color~=color then
                targetPanel.count,targetPanel.color=filled,color
                for i,a in ipairs(arcs) do a.BackgroundColor3=i<=filled and color or edge end
                units.TextColor3=color
            end
        end
        local warned=false
        listen(Run.RenderStepped,function(dt)
            if closed then return end
            local ok,err=pcall(paintPanel,dt)
            if not ok then
                box.Visible=false
                if not warned then warned=true warn("[Monday] Target HUD",err) end
            end
        end)
        ui.dropHands=function()
            if ext.icons then for _,h in ipairs(hands) do pcall(ext.icons.drop,h.icon) end end
        end
    end

    local toast=floating("SpearMessage",214,38,52,80)
    local toastText=label(toast.box,"Notice","",9,0,-18,38,11,white,true,center)
    toastText.TextWrapped=true
    local done=panel(root,"Done",0,0,280,38,base,9,true)
    done.AnchorPoint=Vector2.new(.5,1)
    done.Position=UDim2.new(.5,0,1,-8)
    done.ZIndex=2
    done.Visible=false
    local doneText=label(done,"Title","",0,0,0,38,13,ink,true,center)
    function menu.editStatus()
        doneText.Text="Два пальца — масштаб   ·   Готово"
    end
    menu.editStatus()
    stroke(done)
    click(done,function() if not gesture then editLayout(false) end end)
    place=function(v,x,y)
        local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
        if w<=0 or h<=0 then return end
        local k=menu.baseScale()
        if v.pin then k=k*({.8,1,1.25,1.5})[v.pin.size] end
        if v==targetPanel then k=math.min(k*menu.percent/100,menu.maxScale()) end
        v.scale.Scale=k
        local dx,dy=math.max(0,w-16-v.w*k),math.max(0,h-16-(v==hud and 71 or v.h)*k)
        if x and editing then
            v.x=math.clamp((x-8)/math.max(1,dx),0,1)
            v.y=math.clamp((y-8)/math.max(1,dy),0,1)
        end
        local left=v.x and v.x*dx or (onLeft and v.dx*k or dx-v.dx*k)
        local topY=v.y and v.y*dy or v.dy*k
        if v==targetPanel and not v.x then left,topY=dx*.5,dy*.79 end
        v.box.Position=px(math.round(8+math.clamp(left,0,dx)),math.round(8+math.clamp(topY,0,dy)))
    end
    layout=function()
        if closed then return end
        local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
        if w<20 or h<20 then return end
        local k=math.min(({.9,1,1.15})[zoom],(w-16)/408,(h-16)/254)
        scale.Scale=k
        window.Size=px(408,math.clamp(math.floor((h-16)/k),254,288))
        for _,v in ipairs(widgets) do place(v) end
    end
    do
        local function vertical(name,caption,offset,key)
            local b=panel(tray,name,0,0,48,48,tile,15,true)
            b.Position=UDim2.new(1,-68,.43,offset)
            b.Text=caption
            b.TextSize=25
            b.Font=Enum.Font.GothamBold
            stroke(b,edge)
            listen(b.InputBegan,function(i)
                if not b.Visible or not focused or menuOpen or editing or not ext.cfg.flight then return end
                if i.UserInputType~=inputType.Touch and i.UserInputType~=inputType.MouseButton1 then return end
                if ext.touchOwner~=me.Character then ext.upTouch,ext.downTouch=nil,nil end
                ext.touchOwner=me.Character
                ext[key]=i
                b.BackgroundColor3=accent
            end)
            listen(UIS.InputEnded,function(i)
                if ext[key]==i then ext[key]=nil b.BackgroundColor3=tile end
            end)
            return b
        end
        local up=vertical("FlightUp","↑",-52,"upTouch")
        local down=vertical("FlightDown","↓",4,"downTouch")
        function ext.paintFlight()
            local visible=UIS.TouchEnabled and ext.cfg.flight and not editing and not menuOpen
            up.Visible,down.Visible=visible,visible
            if not visible or ext.touchOwner~=me.Character or not focused then
                ext.upTouch,ext.downTouch,ext.touchOwner=nil,nil,nil
            end
            up.BackgroundColor3=ext.upTouch and accent or tile
            down.BackgroundColor3=ext.downTouch and accent or tile
            up.TextColor3,down.TextColor3=white,white
        end
    end
    showFloating=function()
        ext.paintFlight()
        tray.Visible=editing or not menuOpen
        done.Visible=editing
        window.Visible=menuOpen and not editing
        hud.box.Visible=editing or showHud
        toast.box.Visible=editing or (noticeText~=nil and showHud and not menuOpen)
        toastText.Text=editing and "Уведомление" or noticeText or ""
        for _,v in ipairs(widgets) do
            v.border.Color=(editing or v==launcher) and accent or edge
        end
        drawPins()
    end
    local function notice(msg,isWind)
        if closed then return end
        if noticeTimer then pcall(task.cancel,noticeTimer) noticeTimer=nil end
        noticeText=msg
        spearSub.Text=not isWind and msg or spearHint
        showFloating()
        if not msg then return end
        local function hide()
            noticeTimer=nil
            if closed then return end
            if gesture and gesture.widget==toast then noticeTimer=task.delay(.4,hide) return end
            noticeText=nil
            spearSub.Text=spearHint
            showFloating()
        end
        noticeTimer=task.delay(1.6,hide)
    end
    ui.swapNote=function(msg) notice(msg,false) end
    ui.windNote=function(msg) notice(msg,true) end
    -- Local account profiles. Read the newest valid slot; replace only the older one.
    local json=game:GetService("HttpService")
    local owner=tostring(me.UserId)
    local baseName="Monday_"..owner.."_v1"
    local disk=type(readfile)=="function" and type(writefile)=="function"
    local revision,slot=0,0
    local profile={}
    local function decode(raw)
        if type(raw)~="string" or #raw>65536 then return end
        local ok,p=pcall(function() return json:JSONDecode(raw) end)
        if ok and type(p)=="table" and p.owner==owner and p.version==1 and
            finite(p.rev) and p.rev%1==0 and p.rev>0 and p.rev<1e14 and
            type(p.values)=="table" then return p end
    end
    local function consider(raw,index)
        local p=decode(raw)
        if p and p.rev>revision then
            revision,profile=p.rev,p.values
            if index then slot=index end
        end
    end
    if disk then
        for n=1,2 do
            local ok,raw=pcall(readfile,baseName.."_"..n..".json")
            if ok then consider(raw,n) end
        end
    end
    local diskRev=revision
    local sessionOK,sessionData=pcall(function() return gui:GetAttribute(baseName) end)
    if sessionOK then consider(sessionData) end
    -- Import only when Monday has no saved profile. Never overwrite old settings.
    if revision==0 then
        local legacy="MixHack_"..owner.."_v1"
        if disk then
            for n=1,2 do
                local ok,raw=pcall(readfile,legacy.."_"..n..".json")
                if ok then consider(raw,n) end
            end
        end
        local ok,raw=pcall(function() return gui:GetAttribute(legacy) end)
        if ok then consider(raw) end
    end
    local function num(n,default,lo,hi,step)
        if not finite(n) then return default end
        if n<lo or n>hi then return default end
        if step then n=lo+math.round((n-lo)/step)*step end
        return math.clamp(n,lo,hi)
    end
    local function opt(key,fallback)
        if type(profile[key])=="boolean" then return profile[key] end
        return fallback
    end
    local function index(key,default,max)
        return num(profile[key],default,1,max,1)
    end
    local function keyName(key)
        if not key then return "" end
        return key==inputType.MouseButton3 and "M3" or key.Name
    end
    local function restoreKeys()
        local taken={}
        for _,pair in ipairs({{swap,"spKey"},{combo,"comboKey"},{wind,"windKey"}}) do
            local job,name=pair[1],profile[pair[2]]
            local key=job.key
            if name=="" then key=nil
            elseif name=="M3" then key=inputType.MouseButton3
            elseif type(name)=="string" and #name<=40 then
                local ok,result=pcall(function() return Enum.KeyCode[name] end)
                if ok and result and typeof(result)=="EnumItem" then key=result end
            end
            if key and (taken[key] or key==Enum.KeyCode.R or key==Enum.KeyCode.RightShift
                or key==Enum.KeyCode.Unknown or key==Enum.KeyCode.Backspace or key==Enum.KeyCode.Escape) then key=nil end
            job.key=key
            if key then taken[key]=true end
        end
    end
    local aimRanges={range={.5,3,.1},lead={0,200,5},pitchSpeed={.5,90,.5},yawSpeed={.5,180,.5},
        point={1,3,1},priority={1,3,1}}
    local desired={KillAura=opt("KillAura",false),AutoPot=opt("AutoPot",false),
        AutoTotem=opt("AutoTotem",false),SpearSwap=opt("SpearSwap",false)}
    local style=index("style",1,4)
    local function applyProfile()
        menu.percent=num(profile.targetPercent,75,50,160,1)
        for k,v in pairs(ext.cfg) do
            if type(v)=="boolean" then ext.cfg[k]=opt("ET_"..k,v)
            else ext.cfg[k]=index("ET_"..k,v,ext.max[k]) end
        end
        for _,p in ipairs(pins) do
            p.visible=opt("pin_"..p.key,p.visible)
            p.size=index("sz_"..p.key,2,4)
        end
        accentIndex,zoom=index("accent",1,3),index("zoom",2,3)
        tone,light,saturation=index("tone",1,3),index("light",2,3),index("saturation",2,3)
        tab,expanded=index("tab",1,4),opt("expanded",false)
        for _,g in ipairs(menu.groups) do
            menu.opened[g.id]=opt("fold_"..g.id,g.id=="KillAura" and expanded or false)
        end
        compact,onLeft,showHud=opt("compact",false),opt("onLeft",false),opt("showHud",true)
        critOnly,sprintAssist=opt("critOnly",false),opt("sprintAssist",true)
        swap.count=index("count",1,3)
        restoreKeys()
        for k,v in pairs(aimRanges) do aim[k]=num(profile[k],aim[k],v[1],v[2],v[3]) end
        aim.rotate,aim.vertical=opt("rotate",true),opt("vertical",false)
        visual.power=index("power",2,3)
        visual.strength=({.55,1,1.35})[visual.power]
        for _,k in ipairs({"x","y","z","tilt"}) do visual[k]=index(k,3,5) end
        if type(profile.positions)=="table" then
            for _,v in ipairs(widgets) do
                local pos=profile.positions[v.box.Name]
                if type(pos)=="table" then
                    local x,y=num(pos.x,nil,0,1),num(pos.y,nil,0,1)
                    if x and y then v.x,v.y=x,y end
                end
            end
        end
        applyWorld()
    end
    local function snapshot()
        local p={targetPercent=menu.percent,accent=accentIndex,zoom=zoom,tone=tone,light=light,saturation=saturation,
            tab=tab,expanded=expanded,compact=compact,onLeft=onLeft,showHud=showHud,
            critOnly=critOnly,sprintAssist=sprintAssist,count=swap.count,spKey=keyName(swap.key),
            comboKey=keyName(combo.key),windKey=keyName(wind.key),rotate=aim.rotate,vertical=aim.vertical,
            style=style,power=visual.power,x=visual.x,y=visual.y,z=visual.z,tilt=visual.tilt,positions={}}
        for _,g in ipairs(menu.groups) do p["fold_"..g.id]=menu.opened[g.id]==true end
        for k,v in pairs(ext.cfg) do p["ET_"..k]=v end
        for _,v in ipairs(pins) do p["pin_"..v.key],p["sz_"..v.key]=v.visible,v.size end
        for k in pairs(aimRanges) do p[k]=aim[k] end
        for k,v in pairs(desired) do p[k]=v end
        for _,v in ipairs(widgets) do
            if v.x and v.y then p.positions[v.box.Name]={x=v.x,y=v.y} end
        end
        return p
    end
    local function status(text)
        if not closed then storageHint.Text=text end
    end
    local function writeProfile()
        local nextRev=revision+1
        local encoded=json:JSONEncode({owner=owner,version=1,rev=nextRev,values=snapshot()})
        revision=nextRev
        local cached=pcall(function() gui:SetAttribute(baseName,encoded) end)
        if disk then
            local nextSlot=slot==1 and 2 or 1
            local path=baseName.."_"..nextSlot..".json"
            local ok=pcall(function()
                writefile(path,encoded)
                local check=decode(readfile(path))
                assert(check and check.rev==nextRev)
            end)
            if ok then
                slot=nextSlot
                status("Сохранено на устройстве")
                return
            end
        end
        status(cached and "Только на время сессии" or "Не удалось сохранить")
    end
    local writing,pending=false,false
    save=function(changed)
        if closed then return end
        if changed=="KillAura" and ready then desired.KillAura=active
        elseif changed=="AutoPot" and auto.potReady then desired.AutoPot=auto.pot
        elseif changed=="AutoTotem" and auto.totemReady then desired.AutoTotem=auto.totem
        elseif changed=="SpearSwap" and swap.available then desired.SpearSwap=swap.enabled
        elseif changed=="Swing" or changed=="ResetView" or changed=="Reset" then style=visual.style end
        if writing then pending=true return end
        writing=true
        repeat
            pending=false
            if not pcall(writeProfile) then status("Не удалось сохранить") end
        until not pending
        writing=false
    end
    applyProfile()
    if disk and diskRev==revision and revision>0 then status("Профиль загружен")
    elseif revision>diskRev then status("Только на время сессии")
    elseif disk then status("Сохранение при изменении")
    else status("Только на время сессии") end
    local restored=false
    ui.restore=function()
        if not ready or closed or restored then return end
        restored=true
        if style>1 and not visual.api and visual.load then
            local ok,api=pcall(visual.load)
            if closed or not ready then return end
            if ok and api then visual.api=api end
        end
        if style==1 or visual.api then visual.style=style end
        syncView()
        if desired.SpearSwap and swap.available and not swap.enabled then toggleSwap() end
        for _,pair in ipairs({{"pot","AutoPot"},{"totem","AutoTotem"}}) do
            local kind,name=pair[1],pair[2]
            if desired[name] and not auto[kind] and not auto[kind.."Loading"] then
                local ok,available=pcall(auto.load,kind)
                if closed or not ready then return end
                auto[kind.."Ready"]=ok and available==true
                if auto[kind.."Ready"] and desired[name] and not auto[kind] then toggleItem(kind) end
            end
        end
        if desired.KillAura and not active and ready and not closed then toggle() end
    end

    local prevActive,prevRisk,prevReady,prevCompact
    local function render(note,force)
        if closed then return end
        local risk=active and riskLabel or ""
        if not force and note==lastNote and active==prevActive and ready==prevReady
            and risk==prevRisk and compact==prevCompact then return end
        lastNote,prevActive,prevReady,prevRisk,prevCompact=note,active,ready,risk,compact
        local msg=note or (active and "Включено" or "Выключено")
        local mode=ext.cfg.criticals and "Criticals" or critOnly and "Криты + мейс" or "Классика + мейс"
        auraSub.Text=not ready and msg or (mode.." · R")
        stateTag.Text=active and "ON" or "OFF"
        stateTag.TextColor3=active and ink or muted
        headline.Text=UIS.TouchEnabled and "KillAura 360°" or "KillAura 360°   [R]"
        dot.BackgroundColor3=active and ink or dim
        detail.Text=msg
        detail.Visible=not compact
        warning.Text=risk
        warning.Visible=not compact and risk~=""
        local h=compact and 40 or (risk~="" and 71 or 55)
        if h~=hud.h then
            hud.h=h
            hud.box.Size=px(hud.w,h)
            -- Reserve maximum height so health warnings never shift the HUD.
        end
    end
    ui.render=render
    refresh=function()
        if closed then return end
        accent,ink,tint=table.unpack(themes[accentIndex])
        body.ScrollBarImageColor3=accent
        version.TextColor3=ink
        mobileText.TextColor3=ink
        jumpText.TextColor3=ink
        doneText.TextColor3=ink
        for _,fn in ipairs(paint) do fn() end
        reflow()
        showFloating()
        render(lastNote,true)
    end
    local function setCursor(want)
        if not camera or not state or type(camera.toggleFreeCursor)~="function" then return end
        if want and not state.cursorFree and not state.uiOpen and not state.dead then
            camera.toggleFreeCursor()
            cursorOwned=state.cursorFree==true
        elseif not want and cursorOwned then
            if state.cursorFree then camera.toggleFreeCursor() end
            cursorOwned=false
        end
    end
    editLayout=function(value)
        if closed or not menuOpen then return end
        stopGesture()
        capturing=false
        search:ReleaseFocus()
        editing=value
        refresh()
    end
    openMenu=function(value)
        if closed then return end
        stopGesture()
        capturing=false
        editing=false
        search:ReleaseFocus()
        menu.pick,menu.focus,menu.sliding=nil,nil,false
        menuOpen=value
        cancelWind()
        clearSwap(true)
        if value then ui.swapNote(nil) end
        reset()
        shade.Visible=value
        setCursor(value)
        layout()
        refresh()
        if ready then render(value and active and "Пауза" or nil) end
        if value then
            shade.BackgroundTransparency=1
            animate(shade,{BackgroundTransparency=.52})
        end
    end
    ui.dispose=function()
        if ui.dropHands then ui.dropHands() end
        gesture=nil
        if noticeTimer then pcall(task.cancel,noticeTimer) noticeTimer=nil end
        setCursor(false)
        if effect then effect:Destroy() effect=nil end
    end
    ui.sync=function()
        if closed then return end
        refresh()
        if menuOpen then setCursor(true) end
    end
    click(close,function() openMenu(false) end)
    click(shade,function()
        if gesture or editing then return end
        openMenu(false)
    end)
    -- The first finger owns the panel. A second touch changes the span and
    -- midpoint in screen coordinates, avoiding any dependency on GUI insets.
    function menu.beginPinch(input)
        local g=gesture
        if not editing or not g or g.mouse or g.widget~=targetPanel or g.other
            or input==g.input or input.UserInputType~=inputType.Touch then return end
        local a,b=g.input.Position,input.Position
        local dx,dy=a.X-b.X,a.Y-b.Y
        local span=math.sqrt(dx*dx+dy*dy)
        local k=targetPanel.scale.Scale
        if span>math.max(220,targetPanel.w*k+72) then return end
        g.other=input
        g.moved=true
        g.span=math.max(8,span)
        g.mx,g.my=(a.X+b.X)*.5,(a.Y+b.Y)*.5
        g.cx=targetPanel.box.Position.X.Offset+targetPanel.w*k*.5
        g.cy=targetPanel.box.Position.Y.Offset+targetPanel.h*k*.5
        local baseK=menu.baseScale()
        g.startPct=k/baseK*100
        doneText.Text="Target HUD   "..math.round(g.startPct).."%   ·   Готово"
    end
    function menu.pinch(g)
        local a,b=g.input.Position,g.other.Position
        local dx,dy=a.X-b.X,a.Y-b.Y
        local span=math.sqrt(dx*dx+dy*dy)
        local maxPct=math.min(160,math.floor(menu.maxScale()/menu.baseScale()*100))
        local percent=math.clamp(math.round(g.startPct*span/g.span),50,math.max(50,maxPct))
        local k=menu.baseScale()*percent/100
        local x=g.cx+(a.X+b.X)*.5-g.mx-targetPanel.w*k*.5
        local y=g.cy+(a.Y+b.Y)*.5-g.my-targetPanel.h*k*.5
        menu.percent=percent
        place(targetPanel,x,y)
        doneText.Text="Target HUD   "..percent.."%   ·   Готово"
    end
    function menu.endPinch(g,input,cancelled)
        if cancelled then stopGesture() return end
        local keep=input==g.input and g.other or g.input
        g.input,g.other=keep,nil
        g.origin=keep.Position
        g.x,g.y=targetPanel.box.Position.X.Offset,targetPanel.box.Position.Y.Offset
        g.moved=true
    end
    local function track(input,g)
        if g.slide then
            g.slide(input.Position.X)
            return
        end
        local x=input.Position.X-g.origin.X
        local y=input.Position.Y-g.origin.Y
        local threshold=g.mouse and 5 or 9
        if not g.moved and x*x+y*y<threshold*threshold then return end
        g.moved=true
        if editing then place(g.widget,g.x+x,g.y+y) end
    end
    listen(UIS.InputChanged,function(input)
        local g=gesture
        if g and g.other then
            if input==g.input or input==g.other then menu.pinch(g) end
            return
        end
        if g and ((not g.mouse and input==g.input) or (g.mouse and input.UserInputType==inputType.MouseMovement)) then
            track(input,g)
        end
    end)
    local function bindingOf(input)
        if input.UserInputType==inputType.MouseButton3 then return inputType.MouseButton3 end
        if input.UserInputType==inputType.Keyboard and input.KeyCode~=Enum.KeyCode.Unknown then return input.KeyCode end
    end
    listen(UIS.InputEnded,function(input)
        local key=bindingOf(input)
        if key and key==swap.down then swap.down=false end
        if key and key==wind.down then wind.down=false end
        if key and key==combo.down then combo.down=false end
        local g=gesture
        if g and g.other then
            if input==g.input or input==g.other then
                menu.endPinch(g,input,input.UserInputState==Enum.UserInputState.Cancel)
            end
            return
        end
        if not g or (input~=g.input and not (g.mouse and input.UserInputType==inputType.MouseButton1)) then return end
        local cancelled=input.UserInputState==Enum.UserInputState.Cancel
        -- A mouse button can keep the original press coordinates on release.
        if not cancelled and not (g.mouse and (g.moved or g.slide)) then track(input,g) end
        stopGesture()
        if cancelled or not focused or closed or g.moved or not g.widget then return end
        local v=g.widget
        if editing then
            if v==launcher then editLayout(false)
            elseif v.pin then
                v.pin.size=v.pin.size%4+1
                place(v)
                save()
            end
        elseif not menuOpen and v.action and v.box.Visible then
            v.action()
        end
    end)
    listen(root:GetPropertyChangedSignal("AbsoluteSize"),function()
        stopGesture()
        layout()
    end)
    listen(UIS.InputBegan,function(input,processed)
        if not focused or UIS:GetFocusedTextBox() then return end
        if editing then
            menu.beginPinch(input)
            if input.KeyCode==Enum.KeyCode.RightShift or input.KeyCode==Enum.KeyCode.Escape then editLayout(false) end
            return
        end
        local key=bindingOf(input)
        if capturing and menuOpen and key then
            if key==Enum.KeyCode.Escape then
                capturing=false
            elseif key==Enum.KeyCode.Backspace then
                capturing.key=nil
                capturing=false
            elseif key==Enum.KeyCode.R or key==Enum.KeyCode.RightShift
                or (capturing~=wind and key==wind.key) or (capturing~=swap and key==swap.key)
                or (capturing~=combo and key==combo.key) then
                local busyLabel=capturing==wind and windText or (capturing==combo and comboText or bindText)
                busyLabel.Text="Занято"
                return
            else
                capturing.key=key
                capturing=false
            end
            refresh()
            save()
            return
        end
        if input.KeyCode==Enum.KeyCode.RightShift then
            openMenu(not menuOpen)
        elseif not processed and input.KeyCode==Enum.KeyCode.R then
            toggle()
            ui.sync()
            save("KillAura")
        elseif not processed and not menuOpen and key and key==combo.key and not combo.down then
            combo.down=key
            guardCombo(beginCombo)
        elseif not processed and not menuOpen and key and key==wind.key and not wind.down then
            wind.down=key
            triggerWind()
        elseif not processed and not menuOpen and key and key==swap.key and swap.enabled and not swap.down then
            swap.down=key
            safeSwap(beginSwap)
        end
    end)
    listen(UIS.WindowFocusReleased,function()
        stopGesture()
        focused=false
        ext.paintFlight()
        capturing=false
        swap.down=false
        wind.down=false
        combo.down=false
        cancelWind()
        clearSwap(true)
        reset()
        refresh()
    end)
    listen(UIS.WindowFocused,function() focused=true end)
    layout()
    refresh()
    return ui
end

listen(Run.PreSimulation,function()
    restoreAngles()
    -- A standalone combo must also notice a landing while the aura is off.
    if ready and not active and maceSpent then
        if not me.Character or me.Character~=maceSpent or state.dead then
            maceSpent=nil
        else
            local ok,err=pcall(descending)
            if not ok then maceSpent=nil warn("[Monday] Movement: "..tostring(err)) end
        end
    end
end)
function ext.png()
    return {
        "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"
    }
end
ext.init()
ui=mountMenu()
ext.bindWalk()
connect()
if not closed then ui.restore() ui.sync() end
