-- Monday HvH 4.7 | client Luau
-- Gun.fireShot passes CameraCFrame, Direction and ShotId to Bullet.Fire.
-- FpsController updates workspace.ViewModel at Camera + 1.
if not game:IsLoaded() then game.Loaded:Wait() end
local cfg = {place=136801880565837, 
    state="UI.State", view="ViewModel",align="AlignRot",signals="SignalManager", bots="Bots", step="Monday136801880565837"}
if game.PlaceId ~= cfg.place then warn("Monday: different PlaceId") return end
local players=game:GetService("Players")
local me=players.LocalPlayer
local pg=me:WaitForChild("PlayerGui")
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
cfg.pc=input.KeyboardEnabled and input.MouseEnabled and not input.TouchEnabled
if input.TouchEnabled and input.KeyboardEnabled and input.MouseEnabled then
    local ok,desktop=pcall(function() return input.PreferredInput==Enum.PreferredInput.KeyboardAndMouse end)
    cfg.pc=ok and desktop
end
-- Only a touch-only client keeps the legacy integration. A touchscreen
-- PC may report touch as its preferred input even with a mouse connected.
cfg.noGameImports=cfg.pc or not input.TouchEnabled or (input.KeyboardEnabled and input.MouseEnabled)
local old=pg:FindFirstChild(cfg.step)
if old then old:Destroy() end
local function module(path)
    -- Never start a second copy of a place ModuleScript on desktop.
    if cfg.noGameImports then return nil end
    local obj=game:GetService("ReplicatedStorage")
    for key in path:gmatch("[^.]+") do
        obj=obj:FindFirstChild(key)
        if not obj then return end
    end
    if obj:IsA("ModuleScript") then return require(obj) end
end
local opt={trigger=false,triggerDelay=80,triggerInterval=160,triggerRange=450,triggerBots=false,
    aim=false,ring=true,radius=70,part="Head",chance=100,bots=true,
    teams=false,box=false,expand=2,third=false,zoom=7,side=2,width=1,visual=true,
    hop=false,gain=3,cap=36,window=.3,sound=false,tone="Marker",volume=60,pitch=1,
    sky=false,theme="Sunset",glow=30,contrast=10,fog=false,mist="Gold",density=30,haze=2,
    esp=false,names=true,hpText=true,distance=true,range=450,visibleOnly=false,
    openColor="Gold",wallColor="Orange",strafe=false,boost=14,
    world=false,toneWorld="Amber",lightMix=15,saturation=15,exposure=0,rays=12,
    atmosphere=false,snowfall="Soft",snowRate=100,wind=3,ice=true,frost=32,crystals=18,
    hats=false,hatShape="Santa",hatColor="Red",hatSize=100,hatLift=0,hatWho="Self",
    weather="Off",rate=100,shadow=true,clock=18,customTime=false,
    killFX=false,killStyle="Hologram",killColor="Orange",fxPower=75,fxTime=1.1,
    lines=false,lineStyle="Hybrid",lineColor="Gold",rainbow=false,lineCount=12,
    lineSpeed=1,lineRadius=32,lineAlpha=60,
    jumpFX=false,jumpColor="Orange",jumpRadius=6,jumpTime=.85,
    trails=false,trailStyle="Neon",trailColor="Orange",trailRainbow=false,
    trailWidth=1,trailLife=.8,trailFlow=1,trailOpacity=90,
    cross=false,reticle="Classic",crossColor="Gold",length=7,gap=3,weight=2,border=true,
    anti=false,yawMode="HvH",yawOffset=0,pitchMode="Down",swing=48,tempo=3,pauseShot=true,sharePitch=true,fpPose=true,bodyLean=16,
    customFov=false,screenFov=90,keepScope=true,
    fakeLag=false,lagMode="Pulse",lagMs=120,lagRun=320,lagAfter=180,lagBox=true,
    lagSize=1,lagLine=3,lagFill=10,lagColor="Orange",
    tracers=false,traceStyle="Neon",traceColor="Orange",traceRainbow=false,
    traceWidth=7,traceLife=.55,traceAlpha=90,traceSpark=true,
    dynamic=false,camMode="Cinema",camSmooth=65,camOrbit=40,camLift=65,camPull=1.25,
    skin=false,skinName="Котокрол",skinAccent="Off",skinTail=true,skinSpin=true,
    customHand=false,skinGun="Solar Saber",skinKnife="Karambit",skinColor="Orange",
    finish="Neon",skinScale=1,skinTilt=0,stockScope=true,
    guiTheme="Mono",interface=true,watermark=true,hotkeys=true,hudSpeed=true,hudScale=100,hudAccent="Orange",hudFollow=true,
    barScale=100,keysScale=100,speedScale=100,barWidth=236,keysWidth=112,speedWidth=136,
    unifiedTheme=false,chams=false,chamsColor="Orange",chamsMode="Glass",chamsOpacity=75,
    noRender=false,hideScope=true,
    systemSounds=false,sysVolume=30,sysPitch=1,sysOn="Drop",sysOff="Velvet",
    sysTab="Click",sysOpen="Glass",sysClose="Wood",sysControl="Click",sysEditor="Pulse",
    hands=false,depth=.35,horiz=0,vert=0,roll=0,keepHands=true}
-- This render-only accent is never serialized over the user's individual colors.
local unified
local connections={}
local function on(event,fn)
    table.insert(connections,event:Connect(fn))
end
local function make(kind,parent,props,round)
    local obj=Instance.new(kind)
    if cfg.pc and parent==cfg.hud and kind=="Frame" then
        obj.Active=false
        obj.Interactable=false
        obj.Selectable=false
    end
    for k,v in pairs(props) do obj[k]=v end
    if round then
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(round,0)
        corner.Parent=obj
    end
    obj.Parent=parent
    return obj
end
local rgb,px=Color3.fromRGB,UDim2.fromOffset
local gold,orange=rgb(255,211,58),rgb(255,126,24)
local ink,slate,white=rgb(25,18,11),rgb(49,38,28),rgb(255,244,218)
local gui=make("ScreenGui",pg,{Name=cfg.step,ResetOnSpawn=false,IgnoreGuiInset=true,
    DisplayOrder=cfg.pc and -1 or 500,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
gui.ScreenInsets=Enum.ScreenInsets.None
cfg.hud=gui
cfg.controls=gui
if cfg.pc then
    local controlName=cfg.step.."_Controls"
    local leftover=pg:FindFirstChild(controlName)
    if leftover then leftover:Destroy() end
    cfg.controls=make("ScreenGui",nil,{Name=controlName,Enabled=false,ResetOnSpawn=false,
        IgnoreGuiInset=true,DisplayOrder=501,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    cfg.controls.ScreenInsets=Enum.ScreenInsets.None
end
local tween=game:GetService("TweenService")
local mid=Vector2.new(.5,.5)
local function animate(obj,props,duration)
    tween:Create(obj,TweenInfo.new(duration or .16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function gradient(obj,a,b)
    make("UIGradient",obj,{Color=ColorSequence.new(a,b),Rotation=35})
end
-- GunHud uses full-screen ScreenInsets.None. Keep the ring in that same UI space.
local origin=make("Frame",gui,{Size=px(0,0),Position=px(0,0),BackgroundTransparency=1,BorderSizePixel=0})
local function ringPosition()
    local overlay=pg:FindFirstChild("GunOverlay")
    local screen=overlay and overlay:FindFirstChild("ScreenSize")
    local cross=screen and screen:FindFirstChild("CodeCrosshair")
    if cross and cross:IsA("GuiObject") and cross.Visible and overlay.Enabled then
        local pos=cross.AbsolutePosition+cross.AbsoluteSize*.5-origin.AbsolutePosition
        local size=gui.AbsoluteSize
        if pos.X>0 and pos.Y>0 and pos.X<size.X and pos.Y<size.Y then
            return px(pos.X,pos.Y)
        end
    end
    return UDim2.fromScale(.5,.5)
end
local circle=make("Frame",gui,{AnchorPoint=mid,Position=UDim2.fromScale(.5,.5),
    BorderSizePixel=0,BackgroundTransparency=1,Visible=false})
make("UICorner",circle,{CornerRadius=UDim.new(.5,0)})
make("UIAspectRatioConstraint",circle,{AspectRatio=1})
local outline=make("UIStroke",circle,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
    Thickness=1,Color=gold,Transparency=.12})
local layer=make("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
local function draw(visible)
    circle.Visible=visible
    if visible then
        circle.Position=ringPosition()
        circle.Size=px(2*opt.radius,2*opt.radius)
        outline.Color=unified or gold
        outline.Thickness=opt.width
    end
end
-- PixelStyle limits fixed pixel radii to 2. Use proportional corners on every surface.
local function tile(parent,x,y,w,h,color,r)
    return make("Frame",parent,{Position=px(x,y),Size=px(w,h),BackgroundColor3=color,
        BorderSizePixel=0},r or .5)
end
local function text(parent,title,x,y,w,h,size,button)
    local obj=make(button and "TextButton" or "TextLabel",parent,{
        Text=title,Position=px(x,y),Size=px(w,h),TextSize=size,TextColor3=white,
        BackgroundTransparency=1,BorderSizePixel=0,Font=Enum.Font.GothamMedium,
        TextXAlignment=button and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left})
    if button then
        obj.AutoButtonColor=false
        make("UICorner",obj,{CornerRadius=UDim.new(.5,0)})
    end
    if button then
        -- Press feedback fades on the button only. No global input surface.
        on(obj.Activated,function()
            if not obj.Parent then return end
            local flash=make("Frame",obj,{BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,
                Size=UDim2.fromScale(1,1),BackgroundTransparency=.82,Active=false,Interactable=false,ZIndex=20},.25)
            animate(flash,{BackgroundTransparency=1})
            task.delay(.2,function() flash:Destroy() end)
        end)
    end
    return obj
end
local panel=tile(cfg.controls,0,0,728,746,rgb(8,8,11),.022)
local cs={step=cfg.pc and 39 or 43,paint={},names={"Mono","Amber","Frost","Jade","Iris","Rose","Carbon","Ruby","Aqua","Lime","Peach","Orchid","Denim","Honey","Lagoon","Lilac"}}
cs.cue=function() end
cs.colors={
    Mono={rgb(8,8,11),rgb(15,15,19),rgb(33,33,40),rgb(245,245,249)},
    Ruby={rgb(18,9,14),rgb(32,15,21),rgb(74,26,42),rgb(255,87,112)},
    Aqua={rgb(6,16,20),rgb(13,29,34),rgb(20,56,62),rgb(83,235,243)},
    Lime={rgb(13,17,10),rgb(24,31,18),rgb(48,66,31),rgb(185,245,97)},
    Peach={rgb(23,16,15),rgb(37,25,21),rgb(72,44,35),rgb(255,168,127)},
    Orchid={rgb(19,11,23),rgb(32,19,37),rgb(65,30,72),rgb(239,127,255)},
    Denim={rgb(9,13,23),rgb(16,25,42),rgb(30,47,85),rgb(111,153,255)},
    Honey={rgb(20,16,7),rgb(33,27,14),rgb(66,51,15),rgb(255,220,94)},
    Lagoon={rgb(7,20,20),rgb(13,34,33),rgb(15,61,59),rgb(81,222,204)},
    Lilac={rgb(16,14,22),rgb(31,26,39),rgb(60,52,79),rgb(219,199,255)},
    Amber={rgb(21,22,26),rgb(32,34,40),rgb(59,47,34),rgb(255,180,72)},
    Frost={rgb(14,22,33),rgb(25,38,55),rgb(29,61,85),rgb(107,203,255)},
    Jade={rgb(12,24,24),rgb(23,39,39),rgb(21,65,55),rgb(85,232,177)},
    Iris={rgb(22,19,33),rgb(36,32,51),rgb(60,48,88),rgb(188,156,255)},
    Rose={rgb(29,18,25),rgb(46,29,39),rgb(75,36,56),rgb(255,134,173)},
    Carbon={rgb(15,16,18),rgb(31,33,36),rgb(54,58,64),rgb(222,231,241)}
}
cs.p=cs.colors.Mono
cs.fg,cs.dim,cs.black=rgb(235,238,243),rgb(161,169,182),rgb(15,17,21)
function cs.watch(f)
    table.insert(cs.paint,f)
    f(cs.p)
end
function cs.tint(obj,key,index)
    cs.watch(function(p) obj[key]=p[index] end)
    return obj
end
function cs.apply()
    cs.p=cs.colors[opt.guiTheme] or cs.colors.Mono
    unified=opt.unifiedTheme and cs.p[4] or nil
    for _,f in ipairs(cs.paint) do f(cs.p) end
end
function cs.surface(parent,y,height)
    return cs.tint(tile(parent,0,y,234,height,cs.p[2],.15),"BackgroundColor3",2)
end
panel.Name="CSGui"
panel.Visible=not cfg.pc
panel.Active=true
panel.ZIndex=5
panel.AnchorPoint=mid
panel.Position=UDim2.fromScale(.5,.5)
local scale=make("UIScale",panel,{Scale=1})
panel.AutoLocalize=false
cs.pitch,cs.width,cs.height=53,728,746
panel.Size=px(cs.width,cs.height)
local title=text(panel,"",236,4,355,46,16)
title.Visible=false
local close=text(panel,"",30,14,154,156,14,true)
close.Name="MondayMark"
do
    local sidebar=tile(panel,0,0,212,746,cs.black,.055)
    sidebar.ZIndex=1
    close.ZIndex=3
    local divider=tile(panel,211,8,1,730,cs.dim,0)
    divider.BackgroundTransparency=.86
    local upper=tile(panel,214,55,510,1,cs.dim,0)
    upper.BackgroundTransparency=.86
    local rim=make("UIStroke",panel,{Thickness=1,Transparency=.82})
    local leftEdge=tile(panel,47,189,118,1,cs.dim,0)
    leftEdge.BackgroundTransparency=.9
    local footer=tile(panel,26,663,160,1,cs.dim,0)
    footer.BackgroundTransparency=.88
    cs.watch(function(p)
        panel.BackgroundColor3=p[1]:Lerp(rgb(4,4,6),.46)
        sidebar.BackgroundColor3=p[2]:Lerp(rgb(8,8,11),.51)
        rim.Color=p[4]
    end)
end
-- Same four strokes and diamond for the launcher and its compact HUD mark.
function cs.monogram(parent,cx,cy,k,color)
    local parts={}
    local function add(x,y,w,h,a,r)
        local p=tile(parent,cx+(x-23)*k,cy+(y-25)*k,w*k,h*k,color,r)
        p.AnchorPoint=mid
        p.Rotation=a
        p.ZIndex=2
        p.Active=false
        p.Interactable=false
        p.Selectable=false
        parts[#parts+1]=p
    end
    local function stroke(ax,ay,bx,by)
        local dx,dy=bx-ax,by-ay
        add((ax+bx)*.5,(ay+by)*.5,math.sqrt(dx*dx+dy*dy)+4,4.2,math.deg(math.atan2(dy,dx)),.5)
    end
    stroke(12,33,16,19)
    stroke(16,19,23,28)
    stroke(23,28,30,19)
    stroke(30,19,34,33)
    add(23,17.5,3,3,45,.14)
    return parts
end
-- The same vector strokes are used at all three logo sizes.
do
    for _,k in ipairs({3.18,2.97,2.76}) do
        for _,v in ipairs(cs.monogram(close,77,84,k,cs.fg)) do
            v.BackgroundTransparency=k==2.76 and 0 or k==2.97 and .88 or .95
            cs.tint(v,"BackgroundColor3",4)
        end
    end
    local face=cs.tint(tile(panel,17,686,41,41,cs.black),"BackgroundColor3",3)
    make("ImageLabel",face,{Name="Headshot",BackgroundTransparency=1,
        Size=px(41,41),Image="rbxthumb://type=AvatarHeadShot&id="..me.UserId.."&w=150&h=150"},.5)
    local nickname=text(panel,me.DisplayName,68,681,137,24,16)
    nickname.Font=Enum.Font.GothamBold
    nickname.TextColor3=cs.fg
    local handle=text(panel,"@"..me.Name,68,705,137,21,14)
    handle.TextColor3=cs.dim
    nickname.TextTruncate=Enum.TextTruncate.AtEnd
    handle.TextTruncate=Enum.TextTruncate.AtEnd
    nickname.Name,handle.Name="DisplayName","Username"
end

-- Fixed pool of passive lines behind the lists. Move the light along each
-- segment independently and choose fresh endpoints only when a line is dark.
do
    local field=make("Frame",panel,{Name="Constellation",Position=px(218,60),Size=px(500,679),
        BackgroundTransparency=1,Active=false,Interactable=false,ZIndex=1})
    local rng=Random.new()
    local nodes,edges={},{}
    local function rand(a,b) return rng:NextNumber(a,b) end
    local function target(p)
        p.x0,p.y0=p.x,p.y
        p.tx,p.ty=rand(10,486),rand(369,666)
        p.t,p.duration=0,rand(5,10)
    end
    for i=1,7 do
        local p={x=rand(14,480),y=rand(391,663)}
        target(p)
        p.dot=cs.tint(tile(field,0,0,3,3,cs.fg),"BackgroundColor3",4)
        p.dot.AnchorPoint=mid
        p.dot.BackgroundTransparency=.72
        nodes[i]=p
    end
    local function link(e,i,first)
        -- Pick one of the next three nodes on the seven-node ring.
        -- A pair cannot be drawn twice, even while other links fade.
        local a,b=i,(i-1+rng:NextInteger(1,3))%7+1
        e.a,e.b=nodes[a],nodes[b]
        e.phase,e.speed=first and rand(.18,.67) or -rand(0,.22),rand(.13,.25)
    end
    for i=1,7 do
        local bar=cs.tint(tile(field,0,0,1,1,cs.fg,0),"BackgroundColor3",4)
        bar.AnchorPoint=mid
        bar.BackgroundTransparency=1
        local grad=make("UIGradient",bar,{Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,.57),NumberSequenceKeypoint.new(.34,.52),
            NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(.66,.52),
            NumberSequenceKeypoint.new(1,.57)})})
        local e={bar=bar,grad=grad}
        link(e,i,true)
        edges[i]=e
    end
    local acc=0
    on(run.RenderStepped,function(dt)
        if not panel.Visible then return end
        acc=acc+dt
        if acc<1/30 then return end
        dt,acc=math.min(.09,acc),0
        for _,p in ipairs(nodes) do
            p.t=math.min(1,p.t+dt/p.duration)
            local k=p.t*p.t*(3-2*p.t)
            p.x,p.y=p.x0+(p.tx-p.x0)*k,p.y0+(p.ty-p.y0)*k
            p.dot.Position=px(p.x,p.y)
            p.dot.BackgroundTransparency=.78-.36*math.sin(k*math.pi)^4
            if p.t>=1 then target(p) end
        end
        for i,e in ipairs(edges) do
            e.phase=e.phase+dt*e.speed
            if e.phase>=1 then link(e,i,false) end
            local a,b=e.a,e.b
            local dx,dy=b.x-a.x,b.y-a.y
            local len=math.sqrt(dx*dx+dy*dy)
            local t=math.max(0,e.phase)
            e.bar.Position=px((a.x+b.x)*.5,(a.y+b.y)*.5)
            e.bar.Size=px(len,1.55)
            e.bar.Rotation=math.deg(math.atan2(dy,dx))
            e.bar.BackgroundTransparency=1-.52*math.sin(t*math.pi)*math.clamp((490-len)/160,0,1)
            e.grad.Offset=Vector2.new(t*1.6-.8,0)
        end
    end)
end
local fab=text(cfg.controls,"",20,86,46,46,20,true)
fab.Visible=not cfg.pc
fab.ZIndex=6
fab.Name="MondayLauncher"
fab.BackgroundTransparency=0
cs.tint(fab,"BackgroundColor3",1)
cs.tint(make("UIStroke",fab,{Thickness=1.4,Transparency=.12}),"Color",4)
-- Layered local vector art. Nothing is downloaded or rebuilt on theme changes.
do
    local snow=rgb(248,250,255)
    local function shape(parent,x,y,w,h,c,angle,z,alpha,r)
        local part=tile(parent,x,y,w,h,c,r or .5)
        part.Rotation=angle or 0
        part.ZIndex=z or 1
        part.BackgroundTransparency=alpha or 0
        part.Active=false
        return part
    end
    local function knit(parent,x,y,w,h,a,z,r)
        return cs.tint(shape(parent,x,y,w,h,cs.p[4],a,z,0,r),"BackgroundColor3",4)
    end
    local function shade(part,lo,hi)
        make("UIGradient",part,{Color=ColorSequence.new(lo,hi),Rotation=72})
    end
    local rim=shape(fab,3,3,40,40,snow,0,1,1)
    cs.tint(make("UIStroke",rim,{Thickness=1,Transparency=.76}),"Color",4)
    local strokes=cs.monogram(fab,23,25,1,cs.p[4])
    for _,part in ipairs(strokes) do cs.tint(part,"BackgroundColor3",4) end
    shade(strokes[2],snow,rgb(188,180,185))
    -- Tilted wool beanie with a folded ribbed cuff, chevron stitches and woven label.
    local cap=shape(fab,-3,-13,40,26,snow,-19,4,1)
    cap.Name="MondayKnit"
    local crown=knit(cap,4,1,32,24,0,2)
    shade(crown,snow,rgb(125,128,145))
    shape(cap,9,4,8,2,snow,-27,3,.65)
    for i=0,5 do
        local x=7+i*4.6
        shape(cap,x,10,1.35,3.4,snow,-35,3,.22)
        shape(cap,x+1.7,10,1.35,3.4,snow,35,3,.22)
    end
    shape(cap,1,17,38,10,cs.black,0,4,.55,.38)
    local cuff=knit(cap,1,15,38,10,0,5,.38)
    shade(cuff,rgb(207,210,222),rgb(126,127,141))
    for j=0,10 do shape(cap,3+j*3.2,16.5,1.2,7,snow,0,6,.64) end
    shape(cap,1,14.5,38,2,snow,0,7,.17)
    shape(cap,22,15,10,10,cs.black,0,8,.05,.2)
    for j=0,1 do knit(cap,25+j*3,17,1.6,6,16,9) end
    local pom=shape(cap,14,-6,11,11,snow,0,5)
    for i=0,8 do
        local a=i*2*math.pi/9
        shape(pom,3.6+4.45*math.cos(a),3.6+4.45*math.sin(a),3.8,3.8,snow)
    end
    cs.watch(function(p) pom.BackgroundColor3=snow:Lerp(p[4],.18) end)
end
local saveProfile=function() end
local buttonX,buttonY
local function layout()
    local s=gui.AbsoluteSize
    scale.Scale=math.clamp(math.min((s.X-18)/cs.width,(s.Y-20)/cs.height,math.max(.68,s.Y*.7/cs.height)),.1,.93)
    if s.X<60 or s.Y<75 then return end
    local x=buttonX and buttonX*(s.X-46) or fab.Position.X.Offset
    local y=buttonY and buttonY*(s.Y-46) or fab.Position.Y.Offset
    fab.Position=px(math.floor(math.clamp(x,8,s.X-49)+.5),math.floor(math.clamp(y,24,s.Y-49)+.5))
end
layout()
on(gui:GetPropertyChangedSignal("AbsoluteSize"),layout)
local sliding,editing
local function endSlide()
    if sliding then sliding.page.ScrollingEnabled=true sliding=nil end
end
local function openMenu(yes)
    endSlide()
    if not yes then
        if cs.dismiss then cs.dismiss() end
        local field=input:GetFocusedTextBox()
        if field and field:IsDescendantOf(panel) then field:ReleaseFocus(false) end
    end
    if yes~=panel.Visible then cs.cue(yes and "sysOpen" or "sysClose") end
    panel.Visible=yes
    saveProfile()
    if yes then
        panel.Position=UDim2.new(.5,0,.5,10)
        animate(panel,{Position=UDim2.fromScale(.5,.5)})
    end
end
local drag,start,base,moved
on(fab.InputBegan,function(i)
    if not drag and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1) then
        drag,start,base,moved=i,i.Position,fab.AbsolutePosition,false
    end
end)
on(input.InputChanged,function(i)
    if drag and (drag==i or (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
        local delta=i.Position-start
        if delta.Magnitude>6 then moved=true end
        if moved then
            local size=gui.AbsoluteSize
            buttonX=math.clamp((base.X+delta.X)/math.max(1,size.X-46),0,1)
            buttonY=math.clamp((base.Y+delta.Y)/math.max(1,size.Y-46),0,1)
            layout()
            saveProfile(true)
        end
    end
end)
on(input.InputEnded,function(i)
    if i==drag then
        drag=nil
        if not moved then openMenu(not panel.Visible) else saveProfile() end
    end
end)
local playSound
local muted=rgb(231,182,116)
local nav={}
local function group(content,narrow)
    local list=make("ScrollingFrame",panel,{BackgroundTransparency=1,BorderSizePixel=0,
        Position=px(narrow and 354 or 232,68),Size=px(narrow and 242 or 489,665),
        CanvasSize=px(0,content or 0),ZIndex=2,ScrollingDirection=Enum.ScrollingDirection.Y,
        ScrollBarThickness=3,ScrollBarImageTransparency=.56,
        ElasticBehavior=Enum.ElasticBehavior.Never,ClipsDescendants=true,
        Active=true,Visible=false})
    return cs.tint(list,"ScrollBarImageColor3",4)
end
-- Names used for configs and binds stay independent of the visual grouping.
cs.tabs={
    {"Combat","gameplay",{{"aim",1,"aim","trigger","box"},{"angles",2,"anti"},{"network",1,"fakeLag"}}},
    {"Movement","mobility",{{"speed",1,"strafe"},{"jump",2,"hop"}}},
    {"Render","visuals",{{"players",1,"esp","chams"},{"screen",2,"cross","noRender"},
        {"effects",1,"tracers","lines"},{"world",2,"world","sky","fog","atmosphere"}}},
    {"Other","utilities",{{"interface",1,"interface","systemSounds","sound"},
        {"camera",2,"third","dynamic","customFov","hands"}}},
    {"Cosmetics","appearance",{{"models",1,"skin","hats","customHand"},{"effects",2,"trails","jumpFX","killFX"}}},
    {"Themes","colors",{}},{"Configs","profiles",{}},{"Editors","layout",{}}
}
cs.byName,cs.tabNames,cs.slots,cs.decks,cs.rows={},{},{},{},{}
for _,section in ipairs(cs.tabs) do
    local name,deck=section[1],section[3]
    local list=group(0,name=="Configs" or name=="Editors")
    list.Name=name
    section.page=list
    cs.byName[name],cs.tabNames[list]=list,name
    if #deck>0 then cs.decks[list]=deck end
    for _,card in ipairs(deck) do
        card.rows={}
        for i=3,#card do cs.slots[card[i]]={list,card,i-2} end
    end
end
local home=cs.byName.Combat
local style=cs.byName.Cosmetics
local more=cs.byName.Editors
more.CanvasSize=px(0,138)
local refreshers,widgets={},{}
local function toggle(key)
    opt[key]=not opt[key]
    if (key=="dynamic" or key=="skin") and opt[key] and not opt.third then
        opt.third=true
        refreshers.third()
    elseif key=="third" and not opt.third then
        if opt.dynamic then opt.dynamic=false refreshers.dynamic() end
        if opt.skin then opt.skin=false refreshers.skin() end
    end
    refreshers[key]()
    if key=="trigger" and cs.stopTrigger then cs.stopTrigger() end
    if key=="unifiedTheme" then cs.apply() end
    if key=="hudFollow" then refreshers.hudAccent() end
    if cs.slots[key] then
        cs.cue(opt[key] and "sysOn" or "sysOff",key=="systemSounds" and not opt[key])
    else cs.cue("sysControl") end
    saveProfile()
end
local fx={defaults={}}
-- Screen-relative positions in ten-thousandths. -1 keeps the original anchor.
fx.hudCoords={"hud_barX","hud_barY","hud_keysX","hud_keysY","hud_speedX","hud_speedY"}
for _,k in ipairs(fx.hudCoords) do opt[k]=-1 end
for k,v in pairs(opt) do fx.defaults[k]=v end
local menu=home
local current=home
home.Visible=true
cs.activeTab=home
-- Expansion is per module. "current" only tracks the last focused page
-- for search, scrolling and compatibility with older profiles.
cs.expanded={}
-- Height drives both the reveal mask and sibling placement. Only the open
-- tab has a running transition. Sliders lock its one outer scroll container.
function cs.flow(tab,dt,snap)
    if tab==menu then fx.activePicker=nil end
    local deck=cs.decks[tab]
    if not deck then return end
    local left,right=0,0
    local running=false
    local focusY,focusBottom,handPage
    for _,card in ipairs(deck) do
        local y=card[2]==1 and left or right
        local h=47
        card.box.Position=px(card[2]==1 and 0 or 246,y)
        for _,r in ipairs(card.rows) do
            local selected=cs.expanded[r.key] and not card.fold
            local goal=selected and r.height or 0
            if r.goal~=goal then
                r.goal,r.initial,r.age=goal,r.extent,0
                r.recolor(cs.p)
            end
            if snap then r.extent=goal
            elseif r.extent~=goal then
                r.age=math.min(1,r.age+dt/.23)
                local u=1-(1-r.age)^3
                r.extent=math.floor(r.initial+(goal-r.initial)*u+.5)
                if r.extent~=goal then running=true end
            end
            r.row.Visible=not card.fold
            r.row.Position=px(0,h)
            if selected and cs.scrollTo==r then focusY,focusBottom=y+h,y+h+cs.step+goal end
            if selected and r.key=="customHand" then handPage=r.page end
            if not card.fold then h=h+cs.step end
            r.page.Position=px(0,h)
            r.page.Size=px(234,r.extent)
            r.page.Visible=r.extent>0 and not card.fold
            if not card.fold then h=h+r.extent end
        end
        h=card.fold and 44 or h+8
        card.box.Size=px(234,h)
        if card[2]==1 then left=y+h+16 else right=y+h+16 end
    end
    local bottom=math.max(left,right)
    if tab==style and cs.hand then
        -- Share one preview rig between the compact and expanded pickers.
        cs.hand.Visible=not handPage
        if not handPage then
            cs.hand.Position=px(0,left)
            bottom=math.max(bottom,left+130)
        end
        if menu==tab then fx.activePicker=fx.pickers[handPage or style] end
    end
    tab.CanvasSize=px(0,bottom)
    if focusY then
        -- Move only as far as necessary to reveal the newly opened controls.
        local top=math.max(0,focusY-6)
        local low=math.min(top,math.max(0,focusBottom-651))
        local offset=math.clamp(tab.CanvasPosition.Y,low,top)
        tab.CanvasPosition=Vector2.new(0,math.min(offset,math.max(0,bottom-665)))
    end
    if not running then cs.scrollTo=nil end
    cs.moving=running and tab or nil
end
on(run.RenderStepped,function(dt)
    if cs.moving and panel.Visible then cs.flow(cs.moving,dt,false) end
end)
local function view(page,name)
    endSlide()
    if cs.dismiss then cs.dismiss() end
    local tab=cs.tabNames[page] and page or cs.owner[page]
    if not tab then return end
    local last=cs.activeTab
    if last and last~=tab then
        last.Visible=false
        cs.scrollTo=nil
        cs.flow(last,0,true)
    end
    menu,current,cs.activeTab=tab,page,tab
    local item=cs.rows[page]
    if item then cs.expanded[item.key]=true end
    if item and item.card.fold then
        item.card.fold=false
        item.card.arrow.Rotation=0
    end
    title.Text=item and item.name or cs.tabNames[tab]
    cs.cue("sysTab")
    for _,paint in pairs(nav) do paint(cs.p) end
    layout()
    tab.Visible=true
    if tab~=last then
        local x=(tab==more or tab==cs.byName.Configs) and 354 or 232
        tab.Position=px(x+7,68)
        animate(tab,{Position=px(x,68)})
    end
    cs.scrollTo=item
    cs.flow(tab,0,not panel.Visible)
    saveProfile()
end
on(close.Activated,function() openMenu(false) end)
cs.owner={}
local function switch(parent,y,name,key)
    local h=40
    local row=tile(parent,0,y,234,h,cs.p[2],.16)
    local caption=text(row,name,11,0,143,h,13)
    local x=190
    local track=tile(row,x,(h-16)/2,31,16,cs.black)
    local dot=tile(track,3,3,10,10,cs.fg)
    local click=text(row,"",0,0,234,h,12,true)
    local function update()
        local yes=opt[key]
        local p=cs.p
        animate(row,{BackgroundColor3=yes and p[3] or p[2]})
        animate(track,{BackgroundColor3=yes and p[4] or rgb(71,77,88)})
        animate(dot,{Position=px(yes and 18 or 3,3),BackgroundColor3=yes and cs.black or cs.fg})
        animate(caption,{TextColor3=yes and p[4] or cs.fg})
    end
    refreshers[key]=function()
        update()
        if widgets[key] then widgets[key]() end
    end
    on(click.Activated,function() toggle(key) end)
    cs.watch(update)
    return row
end
local function slider(parent,y,r)
    local name,key,lo,hi,step,unit=table.unpack(r)
    local row=cs.surface(parent,y,56)
    text(row,name,14,3,130,24,13).TextColor3=cs.fg
    local val=text(row,"",143,3,77,24,13)
    cs.tint(val,"TextColor3",4)
    val.TextXAlignment=Enum.TextXAlignment.Right
    local rail=tile(row,16,37,202,4,rgb(69,74,83))
    local fill=tile(rail,0,0,0,4,Color3.new(1,1,1))
    cs.tint(fill,"BackgroundColor3",4)
    local knob=cs.tint(tile(rail,0,0,14,14,gold),"BackgroundColor3",4)
    knob.AnchorPoint=mid
    local function refresh()
        local f=(opt[key]-lo)/(hi-lo)
        fill.Size=UDim2.fromScale(f,1)
        knob.Position=UDim2.fromScale(f,.5)
        val.Text=string.format("%g",opt[key])..(unit or "")
    end
    local function change(x)
        local f=math.clamp((x-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X),0,1)
        opt[key]=math.clamp(lo+math.floor((hi-lo)*f/step+.5)*step,lo,hi)
        refresh()
        saveProfile(true)
    end
    refresh()
    refreshers[key]=refresh
    local touch=text(row,"",0,20,234,36,12,true)
    on(touch.InputBegan,function(i)
        local mouse=i.UserInputType==Enum.UserInputType.MouseButton1
        if not sliding and (mouse or i.UserInputType==Enum.UserInputType.Touch) then
            sliding={input=i,change=change,page=cs.owner[parent] or parent,origin=i.Position,locked=mouse}
            if mouse then sliding.page.ScrollingEnabled=false change(i.Position.X) end
        end
    end)
end
on(input.InputChanged,function(i)
    local s=sliding
    if not s or (i~=s.input and not (s.input.UserInputType==Enum.UserInputType.MouseButton1
        and i.UserInputType==Enum.UserInputType.MouseMovement)) then return end
    if not s.locked then
        local dx=math.abs(i.Position.X-s.origin.X)
        local dy=math.abs(i.Position.Y-s.origin.Y)
        if math.max(dx,dy)<6 then return end
        if dy>=dx then endSlide() return end
        s.locked=true
        s.page.ScrollingEnabled=false
    end
    s.change(i.Position.X)
end)
on(input.InputEnded,function(i)
    if sliding and i==sliding.input then
        if not sliding.locked and i.UserInputState~=Enum.UserInputState.Cancel then sliding.change(i.Position.X) end
        endSlide()
        cs.cue("sysControl")
        saveProfile()
    end
end)
on(input.WindowFocusReleased,function() endSlide() drag=nil end)
local function options(parent,y,key,names)
    local row=cs.surface(parent,y,40)
    local buttons={}
    local function refresh()
        for i,b in ipairs(buttons) do
            local selected=names[i]==opt[key]
            b.TextColor3=selected and cs.black or cs.dim
            b.BackgroundTransparency=selected and 0 or 1
        end
    end
    refreshers[key]=refresh
    local w=226/#names
    for i,name in ipairs(names) do
        local b=text(row,name,4+(i-1)*w,4,w,32,13,true)
        cs.tint(b,"BackgroundColor3",4)
        buttons[i]=b
        on(b.Activated,function() opt[key]=name refresh() cs.cue("sysControl") saveProfile() end)
    end
    refresh()
end
-- A single persistent rail remains accessible inside module settings.
do
    local function glyph(parent,i)
        local parts={}
        local function bar(x,y,w,h,a)
            local b=tile(parent,x,y,w,h,cs.dim,.38)
            b.Rotation=a or 0
            parts[#parts+1]=b
        end
        if i==1 then
            bar(7,0,2,5) bar(7,11,2,5) bar(0,7,5,2) bar(11,7,5,2) bar(7,7,2,2)
        elseif i==2 then
            for x=1,8,7 do bar(x,4,8,2,46) bar(x,9,8,2,-46) end
        elseif i==3 then
            bar(1,2,14,2) bar(1,10,14,2) bar(1,3,2,8) bar(13,3,2,8) bar(5,13,6,2)
        elseif i==4 then
            for x=2,10,8 do for y=2,10,8 do bar(x,y,5,5) end end
        elseif i==5 then
            bar(7,0,2,16) bar(0,7,16,2) bar(3,7,10,2,45) bar(3,7,10,2,-45)
        elseif i==6 then
            bar(7,0,2,16,45) bar(2,3,4,4) bar(10,9,4,4)
        elseif i==7 then
            bar(1,3,6,2) bar(1,5,14,2) bar(1,6,2,7) bar(13,6,2,7) bar(1,12,14,2)
        else
            for n=0,2 do bar(1,2+n*5,14,1.5) bar(n==1 and 10 or 4,1+n*5,3,4) end
        end
        return parts
    end
    for i,section in ipairs(cs.tabs) do
        local page=section.page
        local y=210+(i-1)*cs.pitch
        local b=text(panel,"",7,y,196,cs.pitch-1,12,true)
        b.ZIndex=3
        b.Name=section[1].."Tab"
        local tick=tile(b,3,10,4,32,cs.p[4])
        local label=text(b,string.lower(section[1]),45,3,141,24,17)
        local sub=text(b,section[2],45,26,141,20,13)
        local symbol=tile(b,15,18,16,16,cs.fg)
        symbol.BackgroundTransparency=1
        local parts=glyph(symbol,i)
        local mark=text(b,"›",170,0,20,cs.pitch,18)
        mark.TextColor3=cs.dim
        mark.TextTransparency=.42
        local rule=tile(b,42,51,137,1,cs.dim,0)
        rule.BackgroundTransparency=.94
        nav[page]=function(p)
            local active=menu==page
            local color=active and p[4] or cs.dim:Lerp(p[1],.21)
            if active and not tick.Visible then
                tick.Size=px(4,4)
                tick.Position=px(3,24)
                animate(tick,{Size=px(4,32),Position=px(3,10)})
            end
            tick.Visible=active
            tick.BackgroundColor3=color
            animate(label,{TextColor3=color})
            sub.TextColor3=cs.dim:Lerp(p[1],active and .2 or .41)
            label.Font=active and Enum.Font.GothamBold or Enum.Font.GothamMedium
            mark.Visible=not active and (i==3 or i==5 or i==6)
            for _,part in ipairs(parts) do part.BackgroundColor3=color end
        end
        cs.watch(nav[page])
        on(b.Activated,function() view(page) end)
    end
end
-- Draw the controls as strokes so they keep their shape without an icon font.
function cs.line(parent,x,y,w,h,angle,color)
    local p=tile(parent,x,y,w,h,color or cs.fg,.35)
    p.AnchorPoint=mid
    p.Rotation=angle
    p.Active=false
    return p
end
function cs.card(tab,card)
    local box=tile(tab,0,0,234,44,cs.black,.05)
    card.box=box
    box.Name=card[1]
    box.BackgroundTransparency=.08
    local top=tile(box,0,0,234,44,cs.black,.14)
    local name=text(top,card[1],14,0,177,44,17)
    name.Font=Enum.Font.GothamBold
    name.TextColor3=cs.fg
    local arrow=tile(top,201,12,20,20,cs.dim)
    arrow.BackgroundTransparency=1
    card.arrow=arrow
    cs.line(arrow,7,10,8,1.8,-38,cs.dim)
    cs.line(arrow,13,10,8,1.8,38,cs.dim)
    local rule=cs.tint(tile(top,0,43,234,1,cs.fg,0),"BackgroundColor3",4)
    make("UIGradient",rule,{Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.18,.47),
        NumberSequenceKeypoint.new(.82,.47),NumberSequenceKeypoint.new(1,1)})})
    cs.watch(function(p)
        box.BackgroundColor3=p[1]:Lerp(p[2],.32)
        top.BackgroundColor3=p[2]
    end)
    local header=text(top,"",0,0,234,44,12,true)
    on(header.Activated,function()
        endSlide()
        cs.scrollTo=nil
        card.fold=not card.fold
        animate(arrow,{Rotation=card.fold and 180 or 0})
        if card.fold and cs.rows[current] and cs.rows[current].card==card then view(tab)
        else cs.cue("sysControl") cs.flow(tab,0,false) end
    end)
end
function cs.module(def)
    local name,key=def[1],def[2]
    local tab,card,index=table.unpack(cs.slots[key])
    if not card.box then cs.card(tab,card) end
    local row=tile(card.box,0,0,234,cs.step,cs.black)
    row.BackgroundTransparency=1
    row.Name=key
    local page=make("Frame",card.box,{BackgroundTransparency=1,Size=px(234,0),
        Name="Settings_"..key,Position=px(0,0),ClipsDescendants=true,Visible=false})
    local r={name=name,key=key,tab=tab,card=card,row=row,page=page,extent=0,goal=0}
    cs.owner[page],cs.rows[page],card.rows[index]=tab,r,r
    local check=tile(row,12,(cs.step-23)/2,23,23,cs.fg,.24)
    local stroke=make("UIStroke",check,{Thickness=1.35})
    local a=cs.line(check,8,13,7,2.5,43,cs.black)
    local b=cs.line(check,14,11,12,2.5,-46,cs.black)
    local label=text(row,string.lower(name),46,0,145,cs.step,16)
    label.TextTruncate=Enum.TextTruncate.AtEnd
    local click=text(row,"",0,0,190,cs.step,12,true)
    local moreButton=text(row,"",190,0,44,cs.step,12,true)
    click.Name,moreButton.Name="Toggle","Settings"
    local dots={}
    for i=1,3 do
        local dot=tile(moreButton,22+(i-2)*8,cs.step*.5,5,5,cs.dim,.5)
        dot.AnchorPoint=mid
        dot.Interactable=false
        dot.Active=false
        dots[i]=dot
    end
    function r.recolor(p)
        local onNow=opt[key]
        local accent=cs.expanded[key] and p[4] or cs.dim:Lerp(p[1],.27)
        local activeColor=onNow and p[4] or cs.dim:Lerp(p[1],.18)
        animate(check,{BackgroundTransparency=onNow and 0 or 1,BackgroundColor3=p[4]})
        stroke.Color=onNow and p[4] or cs.dim
        stroke.Transparency=onNow and .12 or .7
        a.Visible,b.Visible=onNow,onNow
        label.Font=onNow and Enum.Font.GothamBold or Enum.Font.GothamMedium
        animate(label,{TextColor3=activeColor})
        for _,dot in ipairs(dots) do animate(dot,{BackgroundColor3=accent}) end
    end
    refreshers[key]=function()
        r.recolor(cs.p)
        if widgets[key] then widgets[key]() end
    end
    cs.watch(r.recolor)
    local function expand()
        if not cs.expanded[key] then view(page,name) return end
        cs.expanded[key]=nil
        if current==page then view(tab) return end
        endSlide()
        cs.scrollTo=nil
        cs.cue("sysTab")
        cs.flow(tab,0,false)
        saveProfile()
    end
    on(click.Activated,function() toggle(key) end)
    on(click.MouseButton2Click,expand)
    on(moreButton.MouseButton2Click,expand)
    on(moreButton.Activated,expand)
    return r
end
local palette={Orange=orange,Mint=rgb(110,239,201),Red=rgb(255,76,85),Blue=rgb(87,174,255),Gold=gold,
    Pink=rgb(255,107,215),White=Color3.new(1,1,1)}
local function swatches(parent,y,caption,key)
    local row=cs.surface(parent,y,42)
    text(row,caption,10,0,76,42,12).TextColor3=cs.fg
    local rings={}
    local function refresh()
        for name,ring in pairs(rings) do ring.Enabled=opt[key]==name and not (key=="hudAccent" and opt.hudFollow) end
    end
    refreshers[key]=refresh
    for i,name in ipairs({"Gold","Orange","Mint","Red","Blue","Pink","White"}) do
        local b=text(row,"",78+(i-1)*22,4,22,34,12,true)
        local dot=tile(b,3,9,16,16,palette[name])
        rings[name]=make("UIStroke",dot,{Color=white,Thickness=2})
        local mark=text(dot,"",0,0,16,16,12)
        mark.TextColor3=ink
        mark.TextXAlignment=Enum.TextXAlignment.Center
        local function check() mark.Text=opt[key]==name and "✓" or "" end
        on(rings[name]:GetPropertyChangedSignal("Enabled"),check)
        on(b.Activated,function()
            opt[key]=name
            if key=="hudAccent" then
                opt.hudFollow=false
                refreshers.hudFollow()
            end
            refresh()
            cs.cue("sysControl")
            saveProfile()
        end)
        check()
    end
    refresh()
end
local pages={
    {"Silent Aim","aim",{{"FOV","radius",5,400,1," px"},{"Line width","width",1,4,1," px"},
        {"Show FOV","ring"},{"Target","part",{"Head","Torso"}},{"Chance","chance",0,100,1,"%"},
        {"Include bots","bots"},{"Team check","teams"}}},
    {"Third Person","third",{{"Distance","zoom",3,14,.5},{"Shoulder","side",-3,3,.25}}},
    {"Hitbox","box",{{"Head size","expand",1,6,.1,"×"},{"Show heads","visual"}}},
    {"BunnyHop","hop",{{"Per jump","gain",1,12,.5},{"Speed limit","cap",16,65,1},
        {"Chain window","window",.1,.6,.05," s"}}},
    {"Strafe","strafe",{{"Extra speed","boost",1,45,1," st/s"}}},
    {"Sky Shaders","sky",{{"Style","theme",{"Sunset","Aurora","Frost Moon","Winter Dawn","Dusk","Polar","Rose"}},{"Bloom","glow",0,100,1,"%"},{"Contrast","contrast",0,35,1,"%"},
        {"Custom time","customTime"},{"Time of day","clock",0,23.75,.25," h"}}},
    {"Fog","fog",{{"Color","mist",{"Ice","Lilac","Gold"}},{"Density","density",0,65,1,"%"},{"Haze","haze",0,6,.1}}},
    {"BoxESP","esp",{{"Visible","openColor","palette"},{"Behind wall","wallColor","palette"},
        {"Names","names"},{"HP number","hpText"},{"Distance","distance"},{"Visible only","visibleOnly"},
        {"Range","range",30,800,10}}},
    {"World","world",{{"Tone","toneWorld",{"Neutral","Cold","Amber","Violet"}},
        {"Weather","weather",{"Off","Snow","Rain","Ash"}},{"Particles","rate",10,220,5,"/s"},
        {"Ambient","lightMix",0,65,1,"%"},{"Saturation","saturation",-100,80,5,"%"},
        {"Exposure","exposure",-1,1,.05},{"Sun rays","rays",0,35,1,"%"},{"Shadows","shadow"}}},
    {"Hit Sound","sound",{{"Tone","tone",{"Marker","Bell","Ping","Spark","Один свинья"}},
        {"Volume","volume",0,100,1,"%"},{"Pitch","pitch",.5,2,.05,"×"}}},
    {"Kill Effects","killFX",{
        {"Style","killStyle",{"Hologram","Pulse","White Flash","Shockwave","Shards","Lightning","Glitch","Aurora","Tunnel","Vortex","Hexagon","Heartbeat","Random"}},
        {"Color","killColor","palette"},{"Intensity","fxPower",10,100,5,"%"},
        {"Duration","fxTime",.4,2,.05," s"}}},
    {"Lines","lines",{
        {"Style","lineStyle",{"Hybrid","Aurora","Orbit","Helix","Meteors","Constellation"}},
        {"Color","lineColor","palette"},{"Rainbow","rainbow"},
        {"Count","lineCount",4,24,1},{"Speed","lineSpeed",.1,3,.1,"×"},
        {"Radius","lineRadius",8,70,1},{"Opacity","lineAlpha",10,100,5,"%"}}},
    {"Jump Circle","jumpFX",{{"Color","jumpColor","palette"},{"Radius","jumpRadius",2,12,.5},
        {"Duration","jumpTime",.4,1.6,.05," s"}}},
    {"Trails","trails",{
        {"Style","trailStyle",{"Neon","Ribbon","Twin","Wings","Helix","Wave","Comet","Rails","Prism","Vortex","Pulse","Sparks"}},
        {"Color","trailColor","palette"},{"Rainbow","trailRainbow"},
        {"Width","trailWidth",.3,2.5,.1,"×"},{"Lifetime","trailLife",.15,2,.05," s"},
        {"Animation","trailFlow",.25,3,.25,"×"},{"Opacity","trailOpacity",10,100,5,"%"}}},
    {"Crosshair","cross",{
        {"Style","reticle",{"Classic","Dot","Cross Dot","Plus","X","T","Inverted T","Ring","Bullseye","Scope","Chevron","Double V","Diamond","Box","Corners","Brackets","Star","Triad","Hexagon","Wings"}},
        {"Color","crossColor","palette"},{"Length","length",2,18,1," px"},{"Gap","gap",0,12,1," px"},
        {"Thickness","weight",1,5,1," px"},{"Outline","border"}}},
    {"AntiAim","anti",{
        {"Yaw","yawMode",{"HvH","Reverse","Static","Jitter","3-Way","Spin","Sway","Switch","Random"}},
        {"Pitch","pitchMode",{"Down","Level","Up","Jitter","Natural"}},
        {"Yaw offset","yawOffset",-180,180,5,"°"},{"Amplitude","swing",0,180,2,"°"},
        {"Speed","tempo",.5,10,.5," Hz"},{"Body lean","bodyLean",0,28,1,"°"},{"Pause on shot","pauseShot"},
        {"First person","fpPose"},{"Share pitch","sharePitch"}}},
    {"Custom FOV","customFov",{{"Camera FOV","screenFov",40,120,1,"°"},{"Keep scope zoom","keepScope"}}},
    {"Hands","hands",{{"Distance","depth",-1,2,.05},{"Horizontal","horiz",-1,1,.05},
        {"Vertical","vert",-1,1,.05},{"Roll","roll",-45,45,1,"°"},{"Reset in scope","keepHands"}}},
    {"DynamicCam","dynamic",{{"Style","camMode",{"Action","Cinema","Float"}},
        {"Follow lag","camSmooth",0,100,5,"%"},{"Orbit lag","camOrbit",0,100,5,"%"},
        {"Vertical lag","camLift",0,100,5,"%"},{"Speed zoom","camPull",0,3,.25}}},
    {"CustomHand","customHand",{{"Gun","skinGun",{"Stock", "Solar Saber", "Karambit", "Tanto", "Stiletto", "Butterfly", "Kunai", "Katana", "Push Dagger", "Kukri", "Cleaver", "Trident", "Twin Axe", "War Hammer", "Scythe", "Star Wand", "Crystal", "Black Hole", "Saturn", "Lantern", "Lollipop", "Bloom", "Arcade", "Volt", "Ice Pop"}},
        {"Knife","skinKnife",{}},{"Finish","finish",{"Neon","Steel","Matte"}},
        {"Accent","skinColor","palette"},{"Size","skinScale",.55,1.6,.05,"×"},
        {"Angle","skinTilt",-60,60,5,"°"},{"Stock in scope","stockScope"}}},
    {"FakeLag","fakeLag",{{"Movement","lagMode",{"Pulse","Delay"}},
        {"Delay","lagMs",0,1000,10," ms"},{"Pulse run","lagRun",100,1000,10," ms"},
        {"After shot","lagAfter",0,600,10," ms"},{"Old position box","lagBox"},
        {"Color","lagColor","palette"},{"Box size","lagSize",.65,1.5,.05,"×"},
        {"Outline","lagLine",1,8,1},{"Fill","lagFill",0,65,5,"%"}}},
    {"Tracers","tracers",{
        {"Style","traceStyle",{"Neon","Comet","Rail","Lightning","Helix","Dashes","Pulse","Classic"}},
        {"Color","traceColor","palette"},{"Rainbow","traceRainbow"},
        {"Width","traceWidth",2,22,1},{"Lifetime","traceLife",.15,1.8,.05," s"},
        {"Opacity","traceAlpha",10,100,5,"%"},{"Impact flash","traceSpark"}}},
    {"Skin","skin",{{"Character","skinName",{"Котокрол","Big Floppa","Maxwell","Doge","Cheems","Bingus",
        "OIIA Cat","Pop Cat","Keyboard Cat","Grumpy Cat","Jinx","Smudge","Walter","Gabe",
        "Pedro","Moo Deng","Pesto","Niko","Capybara","Punch"}},
        {"Collar","skinAccent",{"Off","Gold","Ice","Rose"}},{"Tail","skinTail"},{"Turn preview","skinSpin"}}},
    {"Atmosphere","atmosphere",{{"Snow","snowfall",{"Off","Soft","Flurry","Storm"}},
        {"Density","snowRate",10,180,5,"%"},{"Wind","wind",-12,12,.5},
        {"Ice crystals","ice"},{"Crystal patches","crystals",4,32,1},{"Frost edges","frost",0,100,1,"%"}}},
    {"Hats","hats",{{"Design","hatShape",{"Santa","Beanie","Elf"}},
        {"Trim","hatColor","palette"},{"Size","hatSize",60,155,5,"%"},
        {"Height","hatLift",-.6,1,.05},{"Show on","hatWho",{"Self","All","Others"}}}},
    {"Interface","interface",{{"Watermark","watermark"},{"Hotkeys","hotkeys"},
        {"Speed","hudSpeed"},{"Follow theme","hudFollow"},{"Accent","hudAccent","palette"},
        {"HUD scale","hudScale",60,145,5,"%"},{"Watermark","barScale",55,175,5,"%"},
        {"Hotkeys","keysScale",55,175,5,"%"},{"Speed","speedScale",55,175,5,"%"},
        {"Watermark width","barWidth",208,420,4," px"},{"Hotkeys width","keysWidth",96,216,4," px"},
        {"Speed width","speedWidth",112,208,4," px"}}},
    {"SystemSounds","systemSounds",{
        {"Volume","sysVolume",0,100,5,"%"},{"Pitch","sysPitch",.65,1.6,.05,"×"},
        {"Module on","sysOn",{"Click","Glass","Drop","Velvet","Pulse","Wood","Off"}},
        {"Module off","sysOff",{}},{"Tabs","sysTab",{}},{"Menu open","sysOpen",{}},
        {"Menu close","sysClose",{}},{"Controls","sysControl",{}},{"Editors","sysEditor",{}}}},
    {"NoRender","noRender",{{"Оверлей прицела","hideScope"}}},
    {"Chams","chams",{{"Style","chamsMode",{"Solid","Glass","Pulse","Rim"}},
        {"Color","chamsColor","palette"},{"Opacity","chamsOpacity",5,100,5,"%"}}},
    {"TriggerBot","trigger",{{"Delay","triggerDelay",0,500,5," ms"},
        {"Interval","triggerInterval",50,1000,5," ms"},{"Range","triggerRange",10,800,10," st"},
        {"Include bots","triggerBots"}}}
}
for i=4,9 do pages[27][3][i][3]=pages[27][3][3][3] end
pages[20][3][2][3]=pages[20][3][1][3]
local binds={}
-- Two alternating local JSON snapshots. A partial write leaves the other version usable.
local function installProfile()
    local json=game:GetService("HttpService")
    local prefix="MondayHvH_"..tostring(cfg.place).."_"..tostring(me.UserId).."_"
    local rev,slot=0,0
    local available=type(readfile)=="function" and type(writefile)=="function"
    local status=text(panel,"",591,14,68,24,12)
    status.ZIndex=4
    cs.status=status
    status.TextXAlignment=Enum.TextXAlignment.Right
    local function report(ok)
        status.Text=ok and "" or "No save"
        status.TextColor3=rgb(255,154,119)
        if not ok then warn("Monday: local profile storage unavailable") end
    end
    local function finite(x)
        return type(x)=="number" and x==x and math.abs(x)<math.huge
    end
    local function readSlot(i)
        local raw=readfile(prefix..i..".json")
        if type(raw)~="string" or #raw>65536 then return end
        local data=json:JSONDecode(raw)
        if type(data)=="table" and data.schema==1 and type(data.options)=="table"
            and finite(data.rev) and data.rev>0 and data.rev<1e12 and data.rev%1==0 then return data end
    end
    local function restore(data)
        local saved=data.options
        -- Earlier autosaves included the old default even when the user never chose it.
        if data.soundRevision~=1 then saved.systemSounds=false end
        if type(saved.guiTheme)=="string" and cs.colors[saved.guiTheme] then opt.guiTheme=saved.guiTheme end
        -- 1.6–1.8 stored every default as a value. Migrate matching colors just once.
        if not data.colorRevision then
            local legacy={theme="Dusk",mist="Ice",openColor="Mint",wallColor="Red",toneWorld="Cold",killColor="Mint",lineColor="Blue",jumpColor="Pink"}
            for key,oldValue in pairs(legacy) do
                if saved[key]==oldValue then saved[key]=nil end
            end
        end
        for key,default in pairs(opt) do
            if type(default)=="boolean" and type(saved[key])=="boolean" then opt[key]=saved[key] end
        end
        for _,def in ipairs(pages) do
            for _,row in ipairs(def[3]) do
                local key,rule=row[2],row[3]
                local v=saved[key]
                if type(rule)=="number" and finite(v) then
                    local hi,step=row[4],row[5]
                    v=math.clamp(v,rule,hi)
                    opt[key]=math.clamp(rule+math.floor((v-rule)/step+.5)*step,rule,hi)
                elseif rule=="palette" and type(v)=="string" and palette[v] then
                    opt[key]=v
                elseif type(rule)=="table" then
                    for _,name in ipairs(rule) do if name==v then opt[key]=v end end
                end
            end
        end
        for _,k in ipairs(fx.hudCoords) do
            local v=saved[k]
            if finite(v) and v>=-1 and v<=10000 and v%1==0 then opt[k]=v end
        end
        if finite(data.x) and finite(data.y) then
            buttonX,buttonY=math.clamp(data.x,0,1),math.clamp(data.y,0,1)
        end
        local taken={}
        for _,def in ipairs(pages) do
            local k=def[2]
            if type(data.expanded)=="table" and data.expanded[k]==true then cs.expanded[k]=true end
            local b=type(data.binds)=="table" and data.binds[k]
            if type(b)=="table" and finite(b.x) and finite(b.y) and finite(b.size) then
                local code=b.code
                if type(code)~="string" or #code>24 or code=="RightShift" or code=="Unknown" or taken[code] then code=nil end
                if code then taken[code]=true end
                binds[k]={x=math.clamp(b.x,0,1),y=math.clamp(b.y,0,1),size=math.clamp(math.floor(b.size+.5),64,176),code=code}
            end
        end
        if opt.dynamic or opt.skin then opt.third=true end
        local legacy={Play="Combat",Visuals="Render",Style="Cosmetics",FX="Render",More="Other"}
        menu=cs.byName[data.tab] or cs.byName[legacy[data.tab]] or home
        if not cfg.pc and type(data.open)=="boolean" then panel.Visible=data.open end
    end
    local best
    if available then
        for i=1,2 do
            local ok,data=pcall(readSlot,i)
            if ok and data and data.rev>rev then best,slot,rev=data,i,data.rev end
        end
    else report(false) end
    if best then restore(best) end
    local ready,dirty,writing=false,false,false
    local function flush()
        if not ready or not available or writing or not dirty then return end
        writing=true
        dirty=false
        local nextSlot=slot==1 and 2 or 1
        local ok=pcall(function()
            local payload={schema=1,colorRevision=1,soundRevision=1,rev=rev+1,options=opt,binds=binds,tab=cs.tabNames[menu],
                expanded=cs.expanded,page=current~=menu and title.Text or "",open=editing or fx.hudEditing or panel.Visible,x=buttonX,y=buttonY}
            writefile(prefix..nextSlot..".json",json:JSONEncode(payload))
            local check=readSlot(nextSlot)
            assert(check and check.rev==payload.rev)
            slot,rev=nextSlot,check.rev
        end)
        writing=false
        report(ok)
        if not ok then dirty=true elseif dirty then task.defer(flush) end
    end
    local timer=false
    saveProfile=function(slow)
        if not ready or not available then return end
        dirty=true
        if not slow then flush() return end
        if not timer then
            timer=true
            task.delay(.35,function() timer=false if ready then flush() end end)
        end
    end
    on(input.WindowFocusReleased,flush)
    on(players.PlayerRemoving,function(pl) if pl==me then flush() end end)
    on(me.OnTeleport,flush)
    cfg.finishStorage=function() flush() ready=false end
    return function(views)
        if best and best.page=="Shot Aim" then best.page="Silent Aim" end
        local page=best and views[best.page]
        if page then
            menu=page.tab
            view(page.frame,best.page)
        else
            view(menu,cs.tabNames[menu])
        end
        ready=true
        if not best or not best.colorRevision or best.soundRevision~=1 then saveProfile() end
    end
end
local finishProfile=installProfile()
local views={}
function cs.audioRow(page,y,r)
    local row=cs.surface(page,y,40)
    local key,choices=r[2],r[3]
    text(row,r[1],10,0,103,40,12).TextColor3=cs.fg
    local prev=text(row,"‹",107,0,29,40,21,true)
    local choice=text(row,"",136,0,65,40,12,true)
    local nextChoice=text(row,"›",201,0,32,40,21,true)
    cs.tint(choice,"TextColor3",4)
    refreshers[key]=function() choice.Text=opt[key] end
    local function move(step)
        local index=1
        for i,t in ipairs(choices) do if t==opt[key] then index=i break end end
        opt[key]=choices[(index-1+step)%#choices+1]
        refreshers[key]()
        saveProfile()
        cs.cue(key,true)
    end
    on(prev.Activated,function() move(-1) end)
    on(nextChoice.Activated,function() move(1) end)
    on(choice.Activated,function() cs.cue(key,true) end)
    refreshers[key]()
end
do
    local page=cs.byName.Themes
    cs.page=page
    page.CanvasSize=px(0,52+math.ceil(#cs.names/2)*72)
    switch(page,0,"Единая тема","unifiedTheme",false)
    local chosen=text(page,"",246,0,230,40,16)
    chosen.TextXAlignment=Enum.TextXAlignment.Right
    cs.watch(function(p) chosen.Text=opt.guiTheme chosen.TextColor3=p[4] end)
    for i,name in ipairs(cs.names) do
        local p=cs.colors[name]
        local x,y=(i-1)%2*246,52+math.floor((i-1)/2)*72
        local card=tile(page,x,y,234,62,p[2],.12)
        local line=make("UIStroke",card,{Color=p[4],Thickness=1.35})
        local label=text(card,name,13,1,165,32,16)
        label.Font=Enum.Font.GothamBold
        local mark=tile(card,205,12,10,10,p[4])
        for j=1,4 do tile(card,13+(j-1)*53,37,49,13,p[j],.26) end
        local hit=text(card,"",0,0,234,62,12,true)
        cs.watch(function()
            local selected=opt.guiTheme==name
            line.Transparency=selected and .06 or .86
            mark.Visible=selected
            label.TextColor3=selected and p[4] or cs.fg
        end)
        on(hit.Activated,function() opt.guiTheme=name cs.apply() cs.cue("sysControl") saveProfile() end)
    end
end
local function cycle(parent,y,key,names)
    local row=cs.surface(parent,y,40)
    local index=1
    for i,n in ipairs(names) do if opt[key]==n then index=i end end
    local value=text(row,"",40,0,154,40,14,true)
    cs.tint(value,"TextColor3",4)
    local function change(step)
        index=(index-1+step)%#names+1
        opt[key]=names[index]
        value.Text=names[index]
        if step~=0 then
            if key=="tone" and cs.prepareTone then cs.prepareTone() end
            cs.cue("sysControl") saveProfile()
        end
    end
    local left=text(row,"‹",0,0,40,40,24,true)
    local right=text(row,"›",194,0,40,40,24,true)
    on(left.Activated,function() change(-1) end)
    on(right.Activated,function() change(1) end)
    on(value.Activated,function() change(1) end)
    refreshers[key]=function()
        for j,n in ipairs(names) do if n==opt[key] then index=j break end end
        change(0)
    end
    change(0)
end
fx.pickers={}
-- A single selected slot drives both the preview and the settings carousel.
local function handPicker(parent,y,compact)
    local height=compact and 126 or 146
    local card=cs.tint(tile(parent,0,y,234,height,ink,.06),"BackgroundColor3",2)
    if compact then cs.hand=card end
    local slot="skinGun"
    local viewport=make("ViewportFrame",card,{Size=px(226,height-62),Position=px(4,31),
        BackgroundTransparency=1,Ambient=rgb(163,158,157),LightColor=rgb(255,241,217),
        LightDirection=Vector3.new(-.35,-.8,-.6)})
    local camera=make("Camera",viewport,{FieldOfView=32})
    viewport.CurrentCamera=camera
    local stock=text(card,"Original model",4,32,226,height-64,13)
    stock.TextColor3=cs.dim
    stock.TextXAlignment=Enum.TextXAlignment.Center
    local gun=text(card,"Gun",6,4,109,26,12,true)
    local knife=text(card,"Knife",119,4,109,26,12,true)
    local label=text(card,"",38,height-32,158,30,13,true)
    local back=text(card,"‹",1,height-36,38,36,24,true)
    local nextItem=text(card,"›",195,height-36,38,36,24,true)
    local names=pages[20][3][1][3]
    local function update(step)
        local i=1
        for j,n in ipairs(names) do if n==opt[slot] then i=j break end end
        i=(i-1+step)%#names+1
        opt[slot]=names[i]
        if step~=0 then cs.cue("sysControl") saveProfile() end
        stock.Visible=names[i]=="Stock"
        label.Text=names[i]
        label.TextColor3=cs.p[4]
        back.TextColor3=cs.p[4]
        nextItem.TextColor3=cs.p[4]
        for key,b in pairs({skinGun=gun,skinKnife=knife}) do
            b.BackgroundTransparency=0
            b.BackgroundColor3=slot==key and cs.p[4] or cs.p[1]
            b.TextColor3=slot==key and cs.black or cs.dim
        end
    end
    on(gun.Activated,function()slot="skinGun" update(0) cs.cue("sysControl") end)
    on(knife.Activated,function()slot="skinKnife" update(0) cs.cue("sysControl") end)
    on(back.Activated,function()update(-1)end)
    on(nextItem.Activated,function()update(1)end)
    on(label.Activated,function()update(1)end)
    local picker={viewport=viewport,camera=camera,refresh=function() update(0) end}
    function picker.read()
        if label.Text~=opt[slot] then update(0) end
        return opt[slot]
    end
    fx.pickers[parent]=picker
    cs.watch(picker.refresh)
    return y+height+5
end
handPicker(style,0,true)
local preview,info,sample
local fxStatus
for i,def in ipairs(pages) do
    local isTrace=def[2]=="tracers"
    local item=cs.module(def)
    local tab,page=item.tab,item.page
    local y=0
    if def[2]=="skin" then
        local card=cs.surface(page,0,132)
        local viewport=make("ViewportFrame",card,{Size=px(228,128),Position=px(3,2),
            BackgroundTransparency=1,Ambient=rgb(165,160,164),LightColor=rgb(255,239,218),
            LightDirection=Vector3.new(-.7,-.8,.42)})
        local camera=make("Camera",viewport,{FieldOfView=34})
        viewport.CurrentCamera=camera
        fx.skinPreview={page=page,viewport=viewport,camera=camera}
        y=137
    end
    for _,r in ipairs(def[3]) do
        if def[2]=="systemSounds" and type(r[3])=="table" then cs.audioRow(page,y,r)
        elseif r[2]=="skinGun" then y=handPicker(page,y,false)-45
        elseif r[2]=="skinKnife" then y=y-45
        elseif r[3]=="palette" then swatches(page,y,r[1],r[2])
        elseif type(r[3])=="table" and #r[3]>4 then cycle(page,y,r[2],r[3])
        elseif type(r[3])=="table" then options(page,y,r[2],r[3])
        elseif r[3] then slider(page,y,r) y=y+16
        else switch(page,y,r[1],r[2],false) end
        y=y+45
    end
    if def[2]=="systemSounds" then
        cs.audioNote=text(page,"Tap a sound to preview",0,y,234,24,12)
        cs.audioNote.TextColor3=cs.dim
        cs.audioNote.TextXAlignment=Enum.TextXAlignment.Center
        y=y+26
    end
    if def[2]=="cross" then
        local card=cs.surface(page,y,64)
        sample=make("Frame",card,{Size=px(0,0),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1})
        y=y+69
    end
    if def[2]=="sound" then
        preview=text(page,"▶   Preview",0,y,234,38,14,true)
        cs.tint(preview,"BackgroundColor3",4)
        preview.BackgroundTransparency=0
        preview.TextColor3=cs.black
        info=text(page,"",2,y+41,230,20,11)
        info.TextColor3=cs.dim
        on(preview.Activated,function() playSound(true) end)
        y=y+67
    end
    if def[2]=="trigger" then
        local note=text(page,"FOV  ·  Silent Aim",0,y,234,22,12)
        note.TextXAlignment=Enum.TextXAlignment.Center
        note.TextColor3=cs.dim
        fx.triggerNote=text(page,"Ожидание",0,y+23,234,20,12)
        fx.triggerCounts=text(page,"Запросы 0   ·   Выстрелы 0",0,y+44,234,20,12)
        fx.triggerNote.TextXAlignment=Enum.TextXAlignment.Center
        fx.triggerCounts.TextXAlignment=Enum.TextXAlignment.Center
        cs.tint(fx.triggerNote,"TextColor3",4)
        fx.triggerCounts.TextColor3=cs.dim
        y=y+67
    end
    if def[2]=="hats" then
        local note=text(page,"Self view requires Third Person",0,y,234,22,12)
        note.TextXAlignment=Enum.TextXAlignment.Center
        note.TextColor3=cs.dim
        y=y+25
    end
    if def[2]=="killFX" then
        fxStatus=text(page,"",4,y,226,20,11)
        fxStatus.TextColor3=cs.dim
        fxStatus.TextXAlignment=Enum.TextXAlignment.Center
        y=y+24
    end
    if isTrace or def[2]=="lines" or def[2]=="trails" or def[2]=="killFX" or def[2]=="jumpFX" then
        local test=text(page,(isTrace or def[2]=="lines" or def[2]=="trails") and "Preview  •  4 s" or "Preview",0,y,234,38,14,true)
        test.BackgroundTransparency=0
        cs.tint(test,"BackgroundColor3",4)
        test.TextColor3=cs.black
        on(test.Activated,function() fx.preview(def[2]) end)
        y=y+44
    end
    item.height=y+2
    views[def[1]]={frame=page,height=y+2,tab=tab}
end
for tab in pairs(cs.decks) do cs.flow(tab,0,true) end
-- Search the existing module list. Choosing a result opens the very same
-- accordion and scrolls to it, without toggling the underlying module.
do
    local query=make("TextBox",panel,{Name="Search",Position=px(235,7),Size=px(353,42),
        BackgroundTransparency=1,Text="",PlaceholderText="",ClearTextOnFocus=false,
        Font=Enum.Font.GothamMedium,TextSize=17,TextColor3=cs.fg,PlaceholderColor3=cs.dim,
        TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=3})
    local icon=text(panel,"",663,1,57,52,12,true)
    icon.ZIndex=3
    local lens=tile(icon,14,12,20,20,cs.dim)
    lens.BackgroundTransparency=1
    make("UIStroke",lens,{Thickness=3,Color=cs.dim,Transparency=.24})
    local handle=cs.line(icon,35,33,12,3,45,cs.dim)
    local clearA=cs.line(icon,25,25,24,2.5,45,cs.dim)
    local clearB=cs.line(icon,25,25,24,2.5,-45,cs.dim)
    clearA.Visible,clearB.Visible=false,false
    local results=group(0)
    results.Name="Matches"
    results.ZIndex=6
    results.BackgroundTransparency=0
    cs.tint(results,"BackgroundColor3",1)
    local empty=text(results,"No results",10,0,460,50,16)
    empty.TextColor3=cs.dim
    local rows={}
    function cs.dismiss()
        query.Text=""
        query.PlaceholderText=""
        results.Visible=false
        if query:IsFocused() then query:ReleaseFocus(false) end
    end
    for _,def in ipairs(pages) do
        local v=views[def[1]]
        local b=text(results,"",0,0,478,45,15,true)
        local name=text(b,def[1],13,0,249,45,16)
        local tab=text(b,cs.tabNames[v.tab],267,0,190,45,15)
        tab.TextXAlignment=Enum.TextXAlignment.Right
        name.TextColor3=cs.fg
        cs.tint(tab,"TextColor3",4)
        local rule=tile(b,13,44,446,1,cs.dim,0)
        rule.BackgroundTransparency=.86
        rows[#rows+1]={b,string.lower(def[1].." "..def[2].." "..tab.Text),v,def[1]}
        on(b.Activated,function() view(v.frame,def[1]) end)
    end
    local first
    local function filter()
        local word=string.lower(query.Text):match("^%s*(.-)%s*$")
        local y=0
        first=nil
        for _,v in ipairs(rows) do
            local yes=word~="" and string.find(v[2],word,1,true)~=nil
            v[1].Visible=yes
            if yes then
                first=first or v
                v[1].Position=px(0,y)
                y=y+45
            end
        end
        results.CanvasSize=px(0,y)
        results.CanvasPosition=Vector2.new(0,0)
        results.Visible=word~=""
        empty.Visible=y==0
        lens.Visible,handle.Visible=not results.Visible,not results.Visible
        clearA.Visible,clearB.Visible=results.Visible,results.Visible
    end
    on(query:GetPropertyChangedSignal("Text"),filter)
    on(query.Focused,function() query.PlaceholderText="Search…" end)
    on(query.FocusLost,function(enter)
        query.PlaceholderText=""
        if enter and first then view(first[3].frame,first[4]) end
    end)
    on(icon.Activated,function()
        if results.Visible then cs.dismiss() else query:CaptureFocus() end
    end)
end
-- MON3 is data only. Names, local paths, UI location and IDs stay on the device.
do
    local json=game:GetService("HttpService")
    local rules,modules={guiTheme={"","guiTheme",cs.names}},{}
    for _,k in ipairs(fx.hudCoords) do rules[k]={"",k,-1,10000,1} end
    for _,def in ipairs(pages) do
        modules[def[2]]=true
        for _,r in ipairs(def[3]) do rules[r[2]]=r end
    end
    local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
    local function checked(k,v)
        local base,r=fx.defaults[k],rules[k]
        assert(base~=nil and type(v)==type(base))
        if type(base)=="boolean" then return v end
        assert(r)
        if type(base)=="number" then
            assert(finite(v) and v>=r[3]-.00001 and v<=r[4]+.00001)
            local q=r[3]+math.floor((v-r[3])/r[5]+.5)*r[5]
            return math.clamp(q,r[3],r[4])
        end
        if r[3]=="palette" and palette[v] then return v end
        if type(r[3])=="table" then
            for _,choice in ipairs(r[3]) do if choice==v then return v end end
        end
        error("unknown choice")
    end
    local function exportCode()
        local options={}
        for k,base in pairs(fx.defaults) do
            if opt[k]~=base then options[k]=opt[k] end
        end
        options.guiTheme=opt.guiTheme
        return "MON3:"..json:JSONEncode({o=options,b=binds})
    end
    local function decode(code)
        assert(type(code)=="string" and #code<=12288 and code:sub(1,5)=="MON3:")
        local data=json:JSONDecode(code:sub(6))
        assert(type(data)=="table" and type(data.o)=="table" and type(data.b)=="table")
        for k in pairs(data) do assert(k=="o" or k=="b") end
        local options,buttons,used,count={},{},{},0
        for k,v in pairs(fx.defaults) do options[k]=v end
        if data.o.guiTheme==nil then options.guiTheme="Amber" end
        -- Older MON3 exports may contain the retired orientation display preference.
        if type(data.o.poseMeter)=="boolean" then data.o.poseMeter=nil end
        for k,v in pairs(data.o) do options[k]=checked(k,v) end
        if options.dynamic or options.skin then options.third=true end
        for k,b in pairs(data.b) do
            assert(modules[k] and type(b)=="table" and finite(b.x) and finite(b.y) and finite(b.size))
            assert(b.x>=0 and b.x<=1 and b.y>=0 and b.y<=1 and b.size>=64 and b.size<=176)
            local key=b.code
            if key~=nil then
                assert(type(key)=="string" and #key<=24 and key:match("^[%w_]+$") and not used[key])
                assert(key~="RightShift" and key~="Unknown" and Enum.KeyCode[key])
                used[key]=true
            end
            buttons[k]={x=b.x,y=b.y,size=math.floor(b.size+.5),code=key}
        end
        for k in pairs(modules) do if options[k] then count=count+1 end end
        return options,buttons,count
    end
    local function apply(options,buttons)
        endSlide()
        for k,v in pairs(options) do opt[k]=v end
        for k in pairs(binds) do binds[k]=nil end
        for k,b in pairs(buttons) do binds[k]=b end
        cs.apply()
        for _,f in pairs(refreshers) do f() end
        for _,picker in pairs(fx.pickers) do picker.refresh() end
        if cs.prepareTone then cs.prepareTone() end
        if cs.stopTrigger then cs.stopTrigger() end
        if fx.bindRefresh then fx.bindRefresh() end
        saveProfile()
    end
    local disk=type(readfile)=="function" and type(writefile)=="function"
    local prefix="MondaySet_"..tostring(cfg.place).."_"..tostring(me.UserId).."_"
    local slots,index,loaded={},1,{}
    local function cleanName(name)
        assert(type(name)=="string")
        name=name:gsub("%c"," "):match("^%s*(.-)%s*$")
        local n=utf8.len(name)
        assert(n and n<=22)
        return name
    end
    local function path(i,side) return prefix..i.."_"..side..".json" end
    local function fetch(i,side)
        local raw=readfile(path(i,side))
        assert(type(raw)=="string" and #raw<32768)
        local t=json:JSONDecode(raw)
        assert(type(t)=="table" and finite(t.rev) and t.rev>0 and t.rev<1e12 and t.rev%1==0)
        local name=cleanName(t.name)
        if t.code~="" then decode(t.code) end
        return {name=name,code=t.code,rev=t.rev,side=side}
    end
    local function read(i)
        if disk and not loaded[i] then
            for side=1,2 do
                local ok,t=pcall(fetch,i,side)
                if ok and (not slots[i] or t.rev>slots[i].rev) then slots[i]=t end
            end
        end
        loaded[i]=true
        local t=slots[i]
        if t and t.code~="" then return t end
    end
    local function write(i,name,code)
        if code~="" then decode(code) end
        local last=slots[i]
        local side=last and last.side==1 and 2 or 1
        local t={name=name,code=code,rev=last and last.rev+1 or 1,side=side}
        if disk then
            writefile(path(i,side),json:JSONEncode(t))
            local check=fetch(i,side)
            assert(check.rev==t.rev and check.code==code and check.name==name)
        end
        slots[i]=t
    end
    local page=cs.byName.Configs
    page.CanvasSize=px(0,264)
    views.Configs={frame=page,tab=page}
    local function btn(p,label,x,y,w,accent)
        local b=text(p,label,x,y,w,34,13,true)
        b.BackgroundTransparency=0
        cs.tint(b,"BackgroundColor3",accent and 4 or 2)
        b.TextColor3=accent and cs.black or cs.fg
        return b
    end
    local function field(y,h,hint)
        local b=make("TextBox",page,{Position=px(0,y),Size=px(234,h),BackgroundColor3=slate,
            BorderSizePixel=0,TextColor3=white,Font=Enum.Font.GothamMedium,TextSize=13,
            Text="",PlaceholderText=hint,PlaceholderColor3=muted,ClearTextOnFocus=false,
            TextTruncate=Enum.TextTruncate.AtEnd,MultiLine=false},.45)
        cs.tint(b,"BackgroundColor3",2)
        b.PlaceholderColor3=cs.dim
        make("UIPadding",b,{PaddingLeft=UDim.new(.04,0),PaddingRight=UDim.new(.04,0)})
        return b
    end
    local prev=btn(page,"‹",0,0,36)
    local titleSlot=text(page,"",40,0,154,34,13)
    titleSlot.TextXAlignment=Enum.TextXAlignment.Center
    cs.tint(titleSlot,"TextColor3",4)
    local nextBtn=btn(page,"›",198,0,36)
    local name=field(39,35,"Config name")
    local save=btn(page,"Save",0,79,76,true)
    local load=btn(page,"Load",80,79,73)
    local delete=btn(page,"Delete",157,79,77)
    delete.TextColor3=rgb(255,148,130)
    local status=text(page,"",0,116,234,28,12)
    status.TextXAlignment=Enum.TextXAlignment.Center
    local code=field(147,38,"Paste MON3 code here")
    local copy=btn(page,"Export",0,190,114)
    local paste=btn(page,"Import",120,190,114,true)
    local hint=text(page,"Includes settings and binds",0,228,234,28,12)
    hint.TextXAlignment=Enum.TextXAlignment.Center
    hint.TextColor3=cs.dim
    local pending,untilTime,busy
    local function say(s,bad)
        status.Text=s
        status.TextColor3=bad and rgb(255,151,125) or cs.fg
    end
    local function confirm(key,msg)
        local t=os.clock()
        if pending==key and untilTime>t then pending=nil return true end
        pending,untilTime=key,t+6
        say(msg)
        return false
    end
    local function selectSlot(step)
        pending=nil
        index=(index-1+step)%12+1
        local t=read(index)
        titleSlot.Text=string.format("Slot %02d / 12   ·   %s",index,t and "Saved" or "Empty")
        name.Text=t and t.name or ""
        say(disk and "Local presets" or "Session only • export to keep")
    end
    local function click(b,f)
        on(b.Activated,function()
            if busy then return end
            busy=true
            cs.cue("sysControl")
            local ok=pcall(f)
            busy=false
            if not ok then pending=nil say("Check code or storage",true) end
        end)
    end
    click(prev,function() selectSlot(-1) end)
    click(nextBtn,function() selectSlot(1) end)
    click(save,function()
        local ok,label=pcall(cleanName,name.Text)
        if not ok then pending=nil say("Use up to 22 characters",true) return end
        if label=="" then label="Preset "..index end
        if read(index) and not confirm("save"..index..label,"Tap Save again to replace") then return end
        write(index,label,exportCode())
        selectSlot(0)
        say(disk and "Saved locally" or "Saved for this session")
    end)
    click(delete,function()
        if not read(index) then pending=nil say("Slot is empty",true) return end
        if not confirm("delete"..index,"Tap Delete again to clear") then return end
        write(index,"","")
        selectSlot(0)
        say("Slot cleared")
    end)
    click(load,function()
        pending=nil
        local t=read(index)
        if not t then say("Slot is empty",true) return end
        apply(decode(t.code))
        say("Loaded")
    end)
    click(copy,function()
        pending=nil
        local value=exportCode()
        code.Text=value
        local ok=type(setclipboard)=="function" and pcall(setclipboard,value)
        if ok then say("Current config copied")
        else
            say("Select all and copy the code")
            code:CaptureFocus()
            code.CursorPosition=utf8.len(value)+1
            code.SelectionStart=1
        end
    end)
    click(paste,function()
        assert(#code.Text<=12300)
        local value=code.Text:match("^%s*(.-)%s*$")
        local options,buttons,count=decode(value)
        if not confirm(value,count.." enabled • tap Import again") then return end
        apply(options,buttons)
        say("Imported • Save to keep a slot")
    end)
    on(page:GetPropertyChangedSignal("Visible"),function() if not page.Visible then pending=nil end end)
    selectSlot(0)
end
cs.apply()
finishProfile(views)
-- Bind positions are fractions of the usable area after subtracting the button size.
do
    local buttons,selected,holding,waiting={},1,nil,false
    local function editorButton(y,label,description)
        local card=cs.surface(more,y,62)
        local heading=text(card,label,13,5,182,26,14)
        heading.Font=Enum.Font.GothamBold
        cs.tint(heading,"TextColor3",4)
        text(card,description,13,30,198,23,11).TextColor3=cs.dim
        cs.tint(text(card,"›",208,0,22,62,23),"TextColor3",4)
        local hit=text(card,"",0,0,234,62,12,true)
        hit.Name=label
        return hit
    end
    local open=editorButton(0,"Edit binds","Keys, size and button positions")
    fx.editHud=editorButton(70,"Edit HUD","Watermark, Hotkeys and speed")
    local dock=tile(cfg.controls,0,0,316,98,ink,.26)
    cs.tint(dock,"BackgroundColor3",1)
    dock.AnchorPoint=Vector2.new(.5,0)
    dock.Position=UDim2.new(.5,0,0,12)
    dock.Active=true
    dock.ZIndex=10
    dock.Visible=false
    local ds=make("UIScale",dock,{Scale=1})
    cs.tint(make("UIStroke",dock,{Color=orange,Transparency=.3}),"Color",4)
    local function chip(label,x,y,w,accent)
        local b=text(dock,label,x,y,w,36,13,true)
        b.BackgroundTransparency=0
        cs.tint(b,"BackgroundColor3",accent and 4 or 2)
        b.TextColor3=accent and ink or white
        return b
    end
    local prev=chip("‹",10,10,34)
    local name=chip("",47,10,119)
    local nextBtn=chip("›",169,10,34)
    local add=chip("",207,10,58)
    local done=chip("✓",269,10,37,true)
    prev.TextSize=22 nextBtn.TextSize=22 done.TextSize=19
    local flip=chip("↕",10,52,34)
    local keyBtn=chip("Key",47,52,76)
    local resize=text(dock,"",127,51,179,38,12,true)
    local rail=tile(resize,7,17,120,4,slate)
    local fill=cs.tint(tile(rail,0,0,0,4,orange),"BackgroundColor3",4)
    local knob=cs.tint(tile(rail,0,0,15,15,gold),"BackgroundColor3",4)
    knob.AnchorPoint=mid
    local amount=text(resize,"",132,0,47,38,12)
    amount.TextXAlignment=Enum.TextXAlignment.Center
    local function key() return pages[selected][2] end
    local function layoutBind(k)
        local b,btn=binds[k],buttons[k]
        btn.Visible=b~=nil and not fx.hudEditing and (not cfg.pc or editing==true)
        if not b then return end
        local s=gui.AbsoluteSize
        local w,h=b.size,math.floor(b.size*.44+.5)
        btn.Size=px(w,h)
        btn.TextSize=math.floor(w*.137)
        btn.Position=px(math.floor(b.x*math.max(0,s.X-w)+.5),math.floor(b.y*math.max(0,s.Y-h)+.5))
        btn.BackgroundColor3=opt[k] and cs.p[4] or cs.p[1]
        btn.TextColor3=opt[k] and ink or white
        btn.ZIndex=editing and (key()==k and 9 or 8) or 3
        btn.Edge.Color=editing and key()==k and white or cs.p[4]
        btn.Edge.Thickness=editing and key()==k and 2 or 1
        btn.Edge.Transparency=(editing or opt[k]) and 0 or .46
    end
    local function refresh()
        ds.Scale=math.clamp((gui.AbsoluteSize.X-16)/316,.25,1)
        local b=binds[key()]
        name.Text=pages[selected][1]
        add.Text=b and "Delete" or "Add"
        add.TextColor3=b and rgb(255,149,96) or cs.p[4]
        keyBtn.Visible=true
        keyBtn.Text=waiting and "Press…" or (b and b.code) or "Key"
        keyBtn.TextSize=#keyBtn.Text>8 and 10 or 13
        keyBtn.BackgroundColor3=waiting and cs.p[4] or cs.p[2]
        keyBtn.TextColor3=waiting and ink or white
        resize.Visible=b~=nil
        if b then
            local v=(b.size-64)/112
            knob.Position=UDim2.fromScale(v,.5)
            fill.Size=UDim2.fromScale(v,1)
            amount.Text=b.size.." px"
        end
        for k in pairs(buttons) do layoutBind(k) end
    end
    local function focus(i)
        selected,holding,waiting=(i-1)%#pages+1,nil,false
        refresh()
    end
    local function pointer(i)
        return i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1
    end
    local function move(i)
        local b=binds[key()]
        if not b or not holding then return end
        if holding.size then
            local ratio=(i.Position.X-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X)
            b.size=64+math.floor(math.clamp(ratio,0,1)*112+.5)
            refresh()
        else
            local d=i.Position-holding.start
            local s=gui.AbsoluteSize-buttons[key()].AbsoluteSize
            b.x=math.clamp((holding.base.X+d.X)/math.max(1,s.X),0,1)
            b.y=math.clamp((holding.base.Y+d.Y)/math.max(1,s.Y),0,1)
            layoutBind(key())
        end
        saveProfile(true)
    end
    for index,def in ipairs(pages) do
        local k=def[2]
        local btn=text(cfg.controls,def[1],0,0,96,42,13,true)
        btn.Visible=false
        btn.BackgroundTransparency=.07
        make("UIStroke",btn,{Name="Edge",ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
        buttons[k]=btn
        widgets[k]=function() layoutBind(k) end
        on(btn.Activated,function()
            if not editing and binds[k] then toggle(k) end
        end)
        on(btn.InputBegan,function(i)
            if editing and not holding and pointer(i) then
                focus(index)
                holding={input=i,start=i.Position,base=btn.AbsolutePosition-origin.AbsolutePosition}
            end
        end)
    end
    on(resize.InputBegan,function(i)
        if editing and not holding and pointer(i) then
            holding={input=i,size=true}
            move(i)
        end
    end)
    on(input.InputChanged,function(i)
        if not holding then return end
        if holding.input==i or (holding.input.UserInputType==Enum.UserInputType.MouseButton1
            and i.UserInputType==Enum.UserInputType.MouseMovement) then move(i) end
    end)
    on(input.InputEnded,function(i)
        if holding and holding.input==i then holding=nil saveProfile() end
    end)
    on(input.WindowFocusReleased,function() holding=nil waiting=false refresh() end)
    on(gui:GetPropertyChangedSignal("AbsoluteSize"),refresh)
    on(prev.Activated,function() focus(selected-1) cs.cue("sysControl") end)
    local function advance() focus(selected+1) cs.cue("sysControl") end
    on(nextBtn.Activated,advance)
    on(name.Activated,advance)
    on(flip.Activated,function()
        local y=1-dock.AnchorPoint.Y
        dock.AnchorPoint=Vector2.new(.5,y)
        dock.Position=UDim2.new(.5,0,y,y==1 and -12 or 12)
    end)
    -- Desktop controls live in their own ScreenGui. In a match only the
    -- noninteractive artwork remains in the render tree between menu visits.
    local system=game:GetService("GuiService")
    if cfg.pc then
        local controls=cfg.controls
        local focused,stopped=true,false
        local previousIcon,previousState
        -- Do not set MouseBehavior, even for one frame. Roblox owns mouse lock.
        -- Only a visible menu button is modal. The controls are detached otherwise.
        local function releaseControls()
            close.Modal=false
            done.Modal=false
            local field=input:GetFocusedTextBox()
            if field and field:IsDescendantOf(controls) then field:ReleaseFocus(false) end
            local selection=system.SelectedObject
            if selection and selection:IsDescendantOf(controls) then system.SelectedObject=nil end
            controls.Enabled=false
            controls.Parent=nil
            if previousIcon~=nil then
                local state=me:GetAttribute("UIState")
                if state==previousState and input.MouseIconEnabled then
                    input.MouseIconEnabled=previousIcon
                elseif state=="Match" and previousState~="Match" and not system.MenuIsOpen
                    and not input:GetFocusedTextBox() and me.CameraMode==Enum.CameraMode.LockFirstPerson then
                    input.MouseIconEnabled=false
                end
                previousIcon,previousState=nil,nil
            end
        end
        local function syncPointer()
            if stopped then return end
            if not panel.Visible and not dock.Visible and not fx.hudEditing then
                if controls.Parent or controls.Enabled then releaseControls() end
                return
            end
            if previousIcon==nil then
                previousState=me:GetAttribute("UIState")
                previousIcon=input.MouseIconEnabled
            end
            if controls.Parent~=pg then controls.Parent=pg end
            controls.Enabled=true
            close.Modal=panel.Visible
            done.Modal=dock.Visible
            input.MouseIconEnabled=true
        end
        fx.syncPointer=syncPointer
        on(panel:GetPropertyChangedSignal("Visible"),syncPointer)
        on(dock:GetPropertyChangedSignal("Visible"),syncPointer)
        on(input.WindowFocusReleased,function() focused=false end)
        on(input.WindowFocused,function() focused=true end)
        fx.detachControls=function()
            if stopped then return end
            stopped=true
            releaseControls()
            controls:Destroy()
        end
        syncPointer()

        -- A local readout of the last physical click. Do not consume input,
        -- call weapon handlers, or synthesize extra presses.
        more.CanvasSize=px(0,207)
        local report=cs.surface(more,140,62)
        local click=text(report,"LMB  /  No click yet",12,2,214,19,12)
        local equip=text(report,"",12,21,214,18,11)
        local response=text(report,"",12,39,214,18,11)
        cs.tint(click,"TextColor3",4)
        local last,shot
        local function resetClick()
            last,shot=nil,nil
            click.Text="LMB  /  No click yet"
            equip.Text="Close menu and click in match"
            response.Text=""
        end
        resetClick()
        fx.noteClick=function(used)
            if not focused or controls.Enabled or system.MenuIsOpen or input:GetFocusedTextBox() then return end
            local char=me.Character
            local tool=char and char:FindFirstChildOfClass("Tool")
            local hud=pg:FindFirstChild("GunOverlay")
            last=os.clock()
            click.Text=(used and "LMB  /  Processed" or "LMB  /  Received")..
                (input.MouseBehavior==Enum.MouseBehavior.LockCenter and "  /  Locked" or "  /  Free")
            equip.Text=(tool and "Tool equipped" or "No tool").."    "..(hud and hud.Enabled and "HUD on" or "HUD off")
            local fired=(shot and last-shot<.06) or (char and char:GetAttribute("IsFiring"))
            response.Text=fired and "Firing signal received" or "No firing signal"
        end
        fx.noteFire=function()
            shot=os.clock()
            if last and shot-last<=1 then response.Text="Firing signal received" end
        end
        on(me.CharacterAdded,resetClick)
    end
    local function leaveEditor(reopen)
        editing,dock.Visible,fab.Visible=false,false,not cfg.pc
        focus(selected)
        if not reopen then cs.cue("sysClose") end
        openMenu(reopen)
    end
    local function newBind()
        local n=0
        for _ in pairs(binds) do n=n+1 end
        return {x=.14+(n%4)*.24,y=.36+(math.floor(n/4)%5)*.13,size=100}
    end
    on(add.Activated,function()
        local k=key()
        cs.cue("sysControl")
        if binds[k] then binds[k]=nil else binds[k]=newBind() end
        focus(selected)
        saveProfile()
    end)
    on(keyBtn.Activated,function()
        if editing then waiting=not waiting refresh() end
    end)
    on(input.InputBegan,function(i,used)
        if fx.noteClick and i.UserInputType==Enum.UserInputType.MouseButton1 then
            fx.noteClick(used)
            return
        end
        if i.UserInputType~=Enum.UserInputType.Keyboard then return end
        local code=i.KeyCode.Name
        if cfg.pc and code=="End" and (input:IsKeyDown(Enum.KeyCode.LeftControl)
            or input:IsKeyDown(Enum.KeyCode.RightControl)) then
            if fx.shutdown then fx.shutdown() gui:Destroy() end
            return
        end
        if system.MenuIsOpen then return end
        local field=input:GetFocusedTextBox()
        if field then
            if code~="RightShift" or not field:IsDescendantOf(cfg.controls) then return end
            field:ReleaseFocus(false)
        end
        -- Roblox may already have marked Shift as processed for mouse lock.
        if fx.hudEditing then
            if code=="RightShift" then fx.endHud(false) end
            return
        end
        if code=="RightShift" then
            if editing then leaveEditor(false) else openMenu(not panel.Visible) end
            return
        end
        if code=="Unknown" then return end
        if editing and waiting then
            waiting=false
            local k=key()
            if code=="Backspace" then
                if binds[k] then binds[k].code=nil saveProfile() end
            elseif code~="Escape" then
                for _,b in pairs(binds) do if b.code==code then b.code=nil end end
                binds[k]=binds[k] or newBind()
                binds[k].code=code
                cs.cue("sysControl")
                saveProfile()
            end
            refresh()
        elseif not editing and not used then
            for k,b in pairs(binds) do if b.code==code then toggle(k) break end end
        end
    end)
    on(open.Activated,function()
        cs.cue("sysEditor")
        endSlide()
        editing,dock.Visible,panel.Visible,fab.Visible=true,true,false,false
        focus(selected)
        dock.BackgroundTransparency=.7
        animate(dock,{BackgroundTransparency=0})
    end)
    on(done.Activated,function() leaveEditor(true) end)
    fx.bindRefresh=refresh
    cs.watch(refresh)
end

local function filter(char)
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances={char,workspace.CurrentCamera,workspace:FindFirstChild(cfg.view)}
    return ray
end
-- Ray against a virtual oriented head box. Never resizes replicated parts.
local function intersects(head,origin,forward,factor)
    local cf=head.CFrame
    local start=cf:PointToObjectSpace(origin)
    local dir=cf:VectorToObjectSpace(forward)
    local extent=head.Size*(factor*.5)
    local first,last=0,800
    for _,axis in ipairs({"X","Y","Z"}) do
        local a,b,h=start[axis],dir[axis],extent[axis]
        if math.abs(b)<1e-7 then
            if math.abs(a)>h then return false end
        else
            local x,z=(-h-a)/b,(h-a)/b
            first=math.max(first,math.min(x,z))
            last=math.min(last,math.max(x,z))
            if first>last then return false end
        end
    end
    return true
end
local function choose(cam,char,allowAim,trigger)
    local ray=filter(char)
    -- CodeCrosshair can be offset on mobile. Project into the same screen
    -- coordinates as the rendered circle, including the full-screen inset.
    local pos=ringPosition()
    local size,base=gui.AbsoluteSize,origin.AbsolutePosition
    local cx=base.X+pos.X.Scale*size.X+pos.X.Offset
    local cy=base.Y+pos.Y.Scale*size.Y+pos.Y.Offset
    local eye=cam.CFrame.Position
    local best,chosen=math.huge,nil
    local head=trigger and char:FindFirstChild("Head")
    if trigger and (not head or not head:IsA("BasePart")) then return nil,"Нет персонажа" end
    local blocked,far=false,false
    local function check(model,isPlayer)
        if not model or model==char or not model:IsDescendantOf(workspace) then return end
        local hum=model:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 then return end
        local function candidate(name,box)
            local part=model:FindFirstChild(name)
            if not part or not part:IsA("BasePart") then return end
            local delta=part.Position-eye
            if delta.Magnitude<.01 then return end
            if trigger and (part.Transparency>=1 or part.LocalTransparencyModifier>=1) then return end
            local p=cam:WorldToScreenPoint(part.Position)
            if p.Z<=0 or p.X<base.X or p.Y<base.Y or p.X>base.X+size.X or p.Y>base.Y+size.Y then return end
            local dx,dy=p.X-cx,p.Y-cy
            local d=dx*dx+dy*dy
            if box then
                if not intersects(part,eye,cam.CFrame.LookVector,opt.expand) then return end
            elseif d>opt.radius*opt.radius then return end
            if trigger then
                if (part.Position-head.Position).Magnitude>opt.triggerRange then far=true return end
            elseif delta.Magnitude>800 then return end
            if d>=best then return true end
            local hit=workspace:Raycast(eye,delta,ray)
            if hit and not hit.Instance:IsDescendantOf(model) then blocked=true return end
            if trigger then
                local obstacle=workspace:Raycast(head.Position,part.Position-head.Position,ray)
                if obstacle and not obstacle.Instance:IsDescendantOf(model) then blocked=true return end
            end
            best,chosen=d,part
            return true
        end
        if isPlayer and opt.box and not trigger then candidate("Head",true) end
        if allowAim then
            local torso=model:FindFirstChild("Torso") and "Torso" or "UpperTorso"
            local primary=opt.part=="Torso" and torso or opt.part
            if not candidate(primary,false) and trigger then
                candidate(primary=="Head" and torso or "Head",false)
            end
        end
    end
    for _,pl in ipairs(players:GetPlayers()) do
        local team=pl.Team
        -- This place uses Play and Lobby as match states, including in FFA.
        local shared=opt.teams and team and team==me.Team and not me.Neutral and not pl.Neutral
        if pl~=me and not (trigger and team and team.Name=="Lobby")
            and (not shared or (trigger and team.Name=="Play")) then
            check(pl.Character,true)
        end
    end
    local includeBots=trigger and opt.triggerBots or not trigger and opt.bots
    local bots=allowAim and includeBots and workspace:FindFirstChild(cfg.bots)
    if bots then for _,bot in ipairs(bots:GetChildren()) do check(bot,false) end end
    return chosen,blocked and "Цель за стеной" or far and "Вне дальности" or "Нет цели в FOV"
end
local state,dead
local function active(cam,char)
    if not cam or not char or cam.CameraType==Enum.CameraType.Scriptable then return false end
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health<=0 or (cam.CameraSubject~=hum and cam.CameraSubject~=char and not (cam.CameraSubject and cam.CameraSubject:IsDescendantOf(char))) then return false end
    local mode=me:GetAttribute("UIState")
    if mode~=nil then return mode=="Match" end
    if state then return state.Is("Match") end
    return me.CameraMode==Enum.CameraMode.LockFirstPerson
end
-- Local cosmetic heads. Only appearance objects are copied into the scene.
local heads,clearHeads
do
    local copies,chams,used={},{},{}
    -- Never attach objects to or change materials on the real rig.
    local function coat(model,fill,edge,alpha,line)
        used[model]=true
        local h=chams[model]
        if not h or not h.Parent then
            chams[model]=make("Highlight",workspace,{Name="MondayChams",Adornee=model,
                DepthMode=Enum.HighlightDepthMode.Occluded,FillColor=fill,OutlineColor=edge,
                FillTransparency=alpha,OutlineTransparency=line})
        else
            if h.FillColor~=fill then h.FillColor=fill end
            if h.OutlineColor~=edge then h.OutlineColor=edge end
            if h.FillTransparency~=alpha then h.FillTransparency=alpha end
            if h.OutlineTransparency~=line then h.OutlineTransparency=line end
        end
    end
    clearHeads=function()
        table.clear(used)
        for model,h in pairs(chams) do h:Destroy() chams[model]=nil end
        for head,entry in pairs(copies) do
            entry.model:Destroy()
            copies[head]=nil
        end
    end
    local function createHead(head)
        local copy=head:Clone()
        if not copy then return end
        for _,obj in ipairs(copy:GetDescendants()) do
            if not (obj:IsA("DataModelMesh") or obj:IsA("Decal") or obj:IsA("SurfaceAppearance")) then
                obj:Destroy()
            end
        end
        copy.Anchored=true
        copy.CanCollide=false
        copy.CanTouch=false
        copy.CanQuery=false
        copy.CastShadow=false
        copy.LocalTransparencyModifier=0
        local model=Instance.new("Model")
        model.Name="MondayPreview"
        copy.Parent=model
        model.PrimaryPart=copy
        model.Parent=workspace
        return {model=model,copy=copy}
    end
    -- Use one roster pass for both effects so respawns and team changes match.
    heads=function(live)
        local expand=opt.box and opt.visual and opt.expand>1
        if not live or not (expand or opt.chams) then
            if next(copies) or next(chams) then clearHeads() end
            return
        end
        local fill,edge,alpha,line
        if opt.chams then
            fill=unified or palette[opt.chamsColor]
            local style=opt.chamsMode
            edge=fill:Lerp(white,style=="Solid" and .15 or .53)
            local strength=opt.chamsOpacity*.01
            local coverage=1
            if style=="Glass" then coverage=.43
            elseif style=="Rim" then coverage=0 edge=fill
            elseif style=="Pulse" then coverage=.62+.34*math.sin(os.clock()*4) end
            alpha=1-strength*coverage
            line=1-math.min(1,strength*1.25)
        end
        table.clear(used)
        for _,pl in ipairs(players:GetPlayers()) do
            local char=pl.Character
            if pl~=me and char and char:IsDescendantOf(workspace)
                and not (opt.teams and me.Team and not me.Neutral and not pl.Neutral and me.Team==pl.Team) then
                local hum=char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health>0 then
                    if fill then coat(char,fill,edge,alpha,line) end
                    local head=expand and char:FindFirstChild("Head")
                    if head and head:IsA("BasePart") and head.Transparency<1 and head.LocalTransparencyModifier<1 then
                        local entry=copies[head]
                        if not entry or not entry.model.Parent then
                            entry=createHead(head)
                            copies[head]=entry
                        end
                        if entry then
                            used[head]=true
                            if entry.factor~=opt.expand then
                                entry.model:ScaleTo(opt.expand)
                                entry.factor=opt.expand
                            end
                            entry.copy.CFrame=head.CFrame
                            entry.copy.Transparency=head.Transparency
                            entry.copy.Color=head.Color
                            if fill then coat(entry.model,fill,edge,alpha,line) end
                        end
                    end
                end
            end
        end
        for model,h in pairs(chams) do
            if not used[model] then h:Destroy() chams[model]=nil end
        end
        for head,entry in pairs(copies) do
            if not used[head] then entry.model:Destroy() copies[head]=nil end
        end
    end
end
-- Jump chains only add horizontal speed. Never alter WalkSpeed or jump height.
local lighting=game:GetService("Lighting")
local skies={
    Aurora={23.1,rgb(197,234,255),rgb(116,151,202)},
    ["Frost Moon"]={.7,rgb(213,225,255),rgb(116,127,187)},
    ["Winter Dawn"]={6.63,rgb(255,233,231),rgb(176,177,220)},
    Sunset={17.45,rgb(255,222,158),rgb(191,127,64)},
    Dusk={18.15,rgb(255,212,196),rgb(135,113,167)},
    Polar={14,rgb(203,238,255),rgb(120,157,193)},
    Rose={6.1,rgb(255,203,231),rgb(165,113,155)}
}
local fogColors={Ice=rgb(176,220,255),Lilac=rgb(201,163,255),Gold=rgb(255,208,144)}
local skyState,fogState
local function resetSky()
    if skyState then
        lighting.ClockTime=skyState.time
        lighting.OutdoorAmbient=skyState.ambient
        skyState.cc:Destroy()
        skyState.bloom:Destroy()
        skyState=nil
    end
end
local function resetFog()
    if not fogState then return end
    local f=fogState
    if f.owned then f.atmo:Destroy()
    elseif f.atmo.Parent then
        f.atmo.Color=f.color
        f.atmo.Density=f.density
        f.atmo.Haze=f.haze
    end
    fogState=nil
end
local function resetLight() resetSky() resetFog() end
local function updateLight()
    if not opt.sky then resetSky() else
        if not skyState then
            skyState={time=lighting.ClockTime,ambient=lighting.OutdoorAmbient,
                cc=make("ColorCorrectionEffect",lighting,{Name="MondayColor"}),
                bloom=make("BloomEffect",lighting,{Name="MondayGlow",Threshold=1.1,Size=18})}
        end
        local preset=skies[opt.theme]
        lighting.ClockTime=opt.customTime and opt.clock or preset[1]
        lighting.OutdoorAmbient=unified and unified:Lerp(rgb(31,34,43),.35) or preset[3]
        skyState.cc.TintColor=unified and unified:Lerp(rgb(255,255,255),.62) or preset[2]
        skyState.cc.Contrast=opt.contrast/100
        skyState.cc.Saturation=.12
        skyState.bloom.Intensity=opt.glow/100
    end
    if not opt.fog then resetFog() else
        if fogState and fogState.atmo.Parent~=lighting then resetFog() end
        if not fogState then
            local found=lighting:FindFirstChildOfClass("Atmosphere")
            local a=found or make("Atmosphere",lighting,{Name="MondayFog"})
            fogState={owned=not found,atmo=a,color=a.Color,density=a.Density,haze=a.Haze}
        end
        local a=fogState.atmo
        a.Color=unified and unified:Lerp(white,.27) or fogColors[opt.mist]
        a.Density=opt.density/100
        a.Haze=opt.haze
    end
end
local worldState,weather
local tones={Neutral=rgb(255,255,255),Cold=rgb(190,216,255),Amber=rgb(255,211,155),Violet=rgb(217,174,255)}
local function resetWorld()
    if weather then weather.part:Destroy() weather=nil end
    if worldState then
        lighting.GlobalShadows=worldState.shadows
        lighting.Ambient=worldState.ambient
        lighting.ExposureCompensation=worldState.exposure
        worldState.grade:Destroy()
        worldState.sun:Destroy()
        worldState=nil
    end
end
local function updateWorld()
    if not opt.world then resetWorld() return end
    if not worldState then
        worldState={shadows=lighting.GlobalShadows,ambient=lighting.Ambient,exposure=lighting.ExposureCompensation,
            grade=make("ColorCorrectionEffect",lighting,{Name="MondayWorld"}),
            sun=make("SunRaysEffect",lighting,{Name="MondaySun",Spread=.74})}
    end
    local tint=unified and unified:Lerp(tones.Neutral,.64) or tones[opt.toneWorld]
    lighting.GlobalShadows=opt.shadow
    lighting.Ambient=worldState.ambient:Lerp(tint,opt.lightMix/100)
    lighting.ExposureCompensation=opt.exposure
    worldState.grade.Saturation=opt.saturation/100
    worldState.grade.TintColor=tint
    worldState.sun.Intensity=opt.rays/100
    worldState.sun.Enabled=opt.rays>0
    local cam=workspace.CurrentCamera
    local takeover=opt.atmosphere and opt.snowfall~="Off"
    if weather and (takeover or weather.mode~=opt.weather or weather.part.Parent~=cam) then
        weather.part:Destroy()
        weather=nil
    end
    if takeover or opt.weather=="Off" or not cam then return end
    local ember=opt.weather=="Ash"
    local snow=opt.weather=="Snow"
    if not weather then
        local part=make("Part",cam,{Name="MondayWeather",Transparency=1,CanCollide=false,
            Anchored=true,CanQuery=false,CanTouch=false,CastShadow=false,Size=Vector3.new(52,.1,52),
            CFrame=CFrame.new(cam.CFrame.Position+Vector3.new(0,ember and -6 or 15,0))})
        local emitter=make("ParticleEmitter",part,{
            Texture="rbxasset://textures/particles/sparkles_main.dds",
            EmissionDirection=ember and Enum.NormalId.Top or Enum.NormalId.Bottom,
            Lifetime=NumberRange.new(snow and 4 or 2,snow and 6 or 3),
            Speed=snow and NumberRange.new(4,7) or ember and NumberRange.new(3,6) or NumberRange.new(32,40),
            LightEmission=ember and 1 or .35,SpreadAngle=Vector2.new(snow and 16 or 5,snow and 16 or 5),
            Size=NumberSequence.new(snow and .22 or .15),Rate=opt.rate,
            Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
                NumberSequenceKeypoint.new(.12,.18),NumberSequenceKeypoint.new(.8,.28),NumberSequenceKeypoint.new(1,1)})})
        if opt.weather=="Rain" then
            emitter.Orientation=Enum.ParticleOrientation.VelocityParallel
            emitter.Squash=NumberSequence.new(-1.6)
        end
        weather={part=part,emitter=emitter,mode=opt.weather}
    end
    weather.part.CFrame=CFrame.new(cam.CFrame.Position+Vector3.new(0,ember and -6 or 15,0))
    local tintWeather=unified or (ember and rgb(255,135,53) or snow and white or rgb(255,190,86))
    if weather.tint~=tintWeather then
        weather.emitter.Color=ColorSequence.new(tintWeather)
        weather.tint=tintWeather
    end
    weather.emitter.Rate=opt.rate
end

local lightAt=0
on(run.Heartbeat,function()
    if os.clock()>=lightAt and not dead then lightAt=os.clock()+.1 updateLight() updateWorld() end
end)
local function opponent(pl)
    if pl==me or (opt.teams and me.Team and not me.Neutral and not pl.Neutral and me.Team==pl.Team) then return end
    local c=pl.Character
    if not c or not c:IsDescendantOf(workspace) then return end
    local h=c:FindFirstChildOfClass("Humanoid")
    local r=c:FindFirstChild("HumanoidRootPart")
    local head=c:FindFirstChild("Head")
    if h and h.Health>0 and r and head then return r,h,head end
end
local function sight(origin,head,params)
    local hit=workspace:Raycast(origin,head.Position-origin,params)
    return not hit or hit.Instance:IsDescendantOf(head.Parent)
end
-- Each card belongs to one character generation. Retry while a rig is streaming in.
local cards,watchers={},{}
local function removeCard(pl)
    local entry=cards[pl]
    if entry then entry.box:Destroy() cards[pl]=nil end
end
local function watch(pl)
    if pl==me or watchers[pl] then return end
    watchers[pl]={
        pl.CharacterRemoving:Connect(function(c)
            if cards[pl] and cards[pl].char==c then removeCard(pl) end
        end),
        pl.CharacterAdded:Connect(function() removeCard(pl) end)
    }
end
local function unwatch(pl)
    removeCard(pl)
    for _,conn in ipairs(watchers[pl] or {}) do conn:Disconnect() end
    watchers[pl]=nil
end
on(players.PlayerAdded,watch)
on(players.PlayerRemoving,unwatch)
for _,pl in ipairs(players:GetPlayers()) do watch(pl) end
local function clearESP()
    for pl in pairs(watchers) do unwatch(pl) end
end
local function newCard(char)
    local box=make("Frame",layer,{BackgroundTransparency=1,BorderSizePixel=0,Visible=false})
    local function edge(pad,color,thick)
        local f=make("Frame",box,{Position=px(-pad,-pad),Size=UDim2.new(1,2*pad,1,2*pad),
            BackgroundTransparency=1,BorderSizePixel=0})
        return make("UIStroke",f,{Color=color,Thickness=thick,LineJoinMode=Enum.LineJoinMode.Miter})
    end
    edge(0,rgb(9,12,17),3).Transparency=.29
    local outline=edge(0,gold,1)
    local name=text(box,"",0,0,200,15,12)
    name.AnchorPoint=Vector2.new(.5,1)
    name.Position=UDim2.new(.5,0,0,-3)
    name.TextXAlignment=Enum.TextXAlignment.Center
    name.TextStrokeTransparency=.18
    local rail=tile(box,-7,0,4,1,ink)
    rail.Size=UDim2.new(0,4,1,0)
    local bar=tile(rail,1,0,2,1,gold)
    bar.AnchorPoint=Vector2.new(0,1)
    bar.Position=UDim2.new(0,1,1,0)
    local hp=text(box,"",0,0,38,14,11)
    hp.AnchorPoint=Vector2.new(1,.5)
    hp.TextXAlignment=Enum.TextXAlignment.Right
    hp.TextStrokeTransparency=.12
    local distance=text(box,"",0,0,110,14,11)
    distance.AnchorPoint=Vector2.new(.5,0)
    distance.Position=UDim2.new(.5,0,1,2)
    distance.TextXAlignment=Enum.TextXAlignment.Center
    distance.TextStrokeTransparency=.2
    return {char=char,box=box,outline=outline,name=name,hp=hp,bar=bar,distance=distance,
        checkAt=0,partsAt=0,parts={}}
end
local bodyBounds
do
    local corners={}
    for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
        table.insert(corners,Vector3.new(x*.5,y*.5,z*.5))
    end end end
    -- Only rig parts define the silhouette. A Handle or a helper such as
    -- ArmTarget must not move the bounds when it swings away from the torso.
    local bodyNames={Head=true,Torso=true,UpperTorso=true,LowerTorso=true}
    for _,side in ipairs({"Left","Right"}) do
        for _,name in ipairs({" Arm"," Leg","UpperArm","LowerArm","Hand","UpperLeg","LowerLeg","Foot"}) do
            bodyNames[side..name]=true
        end
    end
    function bodyBounds(cam,item,now)
        if now>=item.partsAt then
            item.partsAt=now+.25
            item.parts={}
            for _,part in ipairs(item.char:GetChildren()) do
                if bodyNames[part.Name] and part:IsA("BasePart") then
                    table.insert(item.parts,part)
                end
            end
        end
        local l,t,r,b=math.huge,math.huge,-math.huge,-math.huge
        for _,part in ipairs(item.parts) do
            if part.Parent==item.char then
                local cf,size=part.CFrame,part.Size
                for _,corner in ipairs(corners) do
                    local p=cam:WorldToScreenPoint(cf*(size*corner))
                    if p.Z>.15 then
                        l,t=math.min(l,p.X),math.min(t,p.Y)
                        r,b=math.max(r,p.X),math.max(b,p.Y)
                    end
                end
            end
        end
        -- Screen coordinates share the origin used by AbsolutePosition.
        -- The fullscreen layer can extend left of the device safe area.
        local origin,size=layer.AbsolutePosition,layer.AbsoluteSize
        if size.X<=0 or size.Y<=0 or r<=l or b<=t then return end
        l,r=l-origin.X,r-origin.X
        t,b=t-origin.Y,b-origin.Y
        if l>size.X or t>size.Y or r<0 or b<0 then return end
        return math.floor(l)-1,math.floor(t)-1,math.ceil(r)+1,math.ceil(b)+1,size
    end
end
local function updateCard(pl,cam,ray,now)
    local root,h,head=opponent(pl)
    if not root then removeCard(pl) return end
    local item=cards[pl]
    if item and (item.char~=pl.Character or not item.box.Parent) then removeCard(pl) item=nil end
    local eye=cam.CFrame.Position
    local dist=(root.Position-eye).Magnitude
    if dist>opt.range or dist<.4 then
        if item then item.box.Visible=false end
        return
    end
    if not item then item=newCard(pl.Character) cards[pl]=item end
    local x,y,r,b,size=bodyBounds(cam,item,now)
    if not x then item.box.Visible=false return end
    if now>=item.checkAt then
        item.checkAt=now+.065
        local torso=item.char:FindFirstChild("UpperTorso") or item.char:FindFirstChild("Torso") or root
        item.seen=sight(eye,head,ray) or sight(eye,torso,ray) or sight(eye,root,ray)
    end
    if opt.visibleOnly and not item.seen then item.box.Visible=false return end
    local tint=palette[item.seen and opt.openColor or opt.wallColor]
    if unified then tint=item.seen and unified or unified:Lerp(cs.p[1],.4) end
    item.box.Position=UDim2.fromScale(x/size.X,y/size.Y)
    item.box.Size=UDim2.fromScale((r-x)/size.X,(b-y)/size.Y)
    item.outline.Color=tint
    item.name.Text=pl.DisplayName
    item.name.Visible=opt.names
    item.name.TextColor3=tint
    item.distance.Text=tostring(math.floor(dist+.5)).." st"
    item.distance.Visible=opt.distance
    local frac=math.clamp(h.Health/math.max(1,h.MaxHealth),0,1)
    item.bar.Size=UDim2.new(0,2,frac,0)
    item.bar.BackgroundColor3=unified and unified:Lerp(cs.p[1],.6*(1-frac))
        or rgb(255,78,12):Lerp(rgb(255,226,66),frac)
    item.hp.Visible=opt.hpText
    item.hp.Text=tostring(math.ceil(h.Health))
    item.hp.Position=UDim2.new(0,-9,1-frac,0)
    item.box.Visible=true
end
local function overlay(cam,live)
    if not live or not opt.esp then
        for pl in pairs(cards) do removeCard(pl) end
        return
    end
    local ray=filter(me.Character)
    local now=os.clock()
    for _,pl in ipairs(players:GetPlayers()) do
        if pl~=me then updateCard(pl,cam,ray,now) end
    end
end
-- One physics writer for Strafe and BunnyHop. Recompute heading even at top speed.
local HS=Enum.HumanoidStateType
local boosted,baseline,applied
local lastHum,lastState,landed,speed=nil,nil,-math.huge,0
local airborneBase,heldRoot
local function stopStrafe()
    if boosted and boosted.Parent and boosted.WalkSpeed==applied then boosted.WalkSpeed=baseline end
    boosted,baseline,applied,airborneBase,heldRoot=nil,nil,nil,nil,nil
end
local function strafe(h,enabled)
    if boosted~=h then stopStrafe() end
    if not enabled or not h or h.Sit or h.PlatformStand or h.MoveDirection.Magnitude<.02 or h.WalkSpeed<=0 then
        if boosted then stopStrafe() end
        return
    end
    if not boosted or h.WalkSpeed~=applied then baseline=h.WalkSpeed end
    boosted=h
    local target=baseline+opt.boost
    if h.WalkSpeed~=target then h.WalkSpeed=target end
    applied=h.WalkSpeed
    return target
end
on(me.CharacterRemoving,stopStrafe)
local function nextSpeed(base,previous,elapsed)
    local start=elapsed<=opt.window and math.max(base,previous) or base
    return math.min(opt.cap,start+opt.gain)
end
local function resetChain()
    lastHum,lastState,landed,speed=nil,nil,-math.huge,0
end
-- FakeLag is a ground movement effect. Do not queue firing or camera updates.
local lag={untilTime=0,queue={}}
local function clearInput()
    lag.start,lag.last,lag.first,lag.count=nil,nil,1,0
    lag.owner=nil
end
local function resetLag()
    clearInput()
    lag.untilTime=0
end
local function shotBreak()
    clearInput()
    lag.untilTime=os.clock()+opt.lagAfter*.001
end
local function lagDirection(char,hum,dir,air)
    local now=os.clock()
    if char:GetAttribute("IsFiring") then shotBreak() return dir end
    if air or hum.Jump or now<lag.untilTime or opt.lagMs<=0 then
        clearInput()
        return dir
    end
    if lag.owner~=hum or not lag.start or lag.mode~=opt.lagMode or lag.delay~=opt.lagMs
        or lag.run~=opt.lagRun or now-lag.last>.22 or now<lag.last then
        clearInput()
        lag.start,lag.owner,lag.mode,lag.delay,lag.run=now,hum,opt.lagMode,opt.lagMs,opt.lagRun
    end
    lag.last=now
    if opt.lagMode=="Pulse" then
        local phase=((now-lag.start)*1000)%(lag.run+lag.delay)
        if phase<lag.run then return dir end
        return Vector3.zero
    end
    -- Delay only held ground input. Letting go drops every pending sample.
    local cap=72
    local endIndex=(lag.first+lag.count-2)%cap+1
    local tail=lag.count>0 and lag.queue[endIndex]
    if not tail or now-tail.at>=1/60-.0001 then
        if lag.count==cap then
            lag.first=lag.first%cap+1
            lag.count=lag.count-1
        end
        local index=(lag.first-1+lag.count)%cap+1
        local sample=lag.queue[index] or {}
        sample.at,sample.dir=now,dir
        lag.queue[index]=sample
        lag.count=lag.count+1
    end
    local at=now-lag.delay*.001
    while lag.count>1 and lag.queue[lag.first%cap+1].at<=at do
        lag.first=lag.first%cap+1
        lag.count=lag.count-1
    end
    local first=lag.queue[lag.first]
    if first.at<=at then return first.dir end
    return Vector3.zero
end
on(me.CharacterRemoving,resetLag)
local function moveStep()
    if not opt.fakeLag and (lag.start or lag.untilTime>0) then resetLag() end
    if not opt.fakeLag and not opt.strafe and not opt.hop and not boosted and not lastHum then return end
    local char=me.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or root.Anchored or hum.WalkSpeed<=0 or hum.Sit or hum.PlatformStand
        or not active(workspace.CurrentCamera,char) then
        clearInput()
        stopStrafe()
        resetChain()
        return
    end
    local mode=hum:GetState()
    local air=mode==HS.Jumping or mode==HS.Freefall
    if not air and mode~=HS.Running and mode~=HS.Landed and mode~=HS.RunningNoPhysics then
        clearInput()
        stopStrafe()
        resetChain()
        return
    end
    local inputDir=hum.MoveDirection
    local dir=Vector3.new(inputDir.X,0,inputDir.Z)
    local v=root.AssemblyLinearVelocity
    if dir.Magnitude<.02 then
        -- Cancel only the previous Strafe push on release, never the jump.
        if opt.strafe and heldRoot==root then root.AssemblyLinearVelocity=Vector3.new(0,v.Y,0) end
        clearInput()
        stopStrafe()
        resetChain()
        return
    end
    local base=strafe(hum,opt.strafe)
    if base then
        if air then
            airborneBase=math.max(airborneBase or 0,baseline)
            base=airborneBase+opt.boost
        else
            airborneBase=baseline
        end
    end
    if opt.hop then
        if hum~=lastHum then lastHum,lastState,landed,speed=hum,nil,-math.huge,0 end
        local now=os.clock()
        if mode==HS.Jumping and lastState~=HS.Jumping then
            speed=nextSpeed(base or hum.WalkSpeed,speed,now-landed)
            landed=-math.huge
        elseif not air then
            if lastState==HS.Freefall or lastState==HS.Jumping then landed=now end
            if now-landed>opt.window then speed=0 end
        end
        lastState=mode
    else
        resetChain()
    end
    if opt.fakeLag then
        local command=lagDirection(char,hum,dir,air)
        if command~=dir then
            hum:Move(command,false)
            dir=command
        end
        if dir.Magnitude<.02 then
            if base and heldRoot==root then root.AssemblyLinearVelocity=Vector3.new(0,v.Y,0) end
            return
        end
    end
    local hopSpeed=math.min(speed,opt.cap)
    if base then
        local target=math.max(base,hopSpeed)
        root.AssemblyLinearVelocity=dir.Unit*target+Vector3.new(0,v.Y,0)
        heldRoot=root
    elseif air and hopSpeed>0 and Vector3.new(v.X,0,v.Z).Magnitude<hopSpeed then
        root.AssemblyLinearVelocity=dir.Unit*hopSpeed+Vector3.new(0,v.Y,0)
    end
end
on(run.PreSimulation,moveStep)
-- Creator Store sound effects. Keep game feedback when audio can't load.
local ids={Marker="705502934",Bell="7128958209",Ping="836911190",Spark="9126071508"}
local cache={}
local hud,oldFeedback,customFeedback
do
-- User-supplied MP3. No download or dependency on the system cue switch.
    local function voiceAsset()
        local asset=getcustomasset or getsynasset
        if type(asset)~="function" or type(writefile)~="function" then return nil end
        local path="MondayHit_250391c9114e.mp3"
        local encoded=[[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DCgYDhRNU18KTMBE2vw6KY1h/qAl1VJiDNsar7NszMBKqrxjvAwEeXAUFhZed4VVTEFNRTMuMTAwVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV//uSZOOA9TVhzMtpHeIAAA5QAAABE9GFJm0kc0gAADlAAAAEVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVUxBTUUzLjEwMFVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVf/7kmRAj/AAAHKAAAAIAAAOUAAAAQAAAcoAAAAgAAA5QAAABFVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVBUEVUQUdFWNAHAACuAAAABAAAAAAAAKAAAAAAAAAAAAcAAAAAAAAATVAzR0FJTl9NSU5NQVgAMTM0LDIyOQsAAAAAAAAATVAzR0FJTl9VTkRPAC0wMTksLTAxOSxODAAAAAAAAABSRVBMQVlHQUlOX1RSQUNLX0dBSU4ALTE1LjgwNTAwIGRCCAAAAAAAAABSRVBMQVlHQUlOX1RSQUNLX1BFQUsAMS44MTAxNzRBUEVUQUdFWNAHAACuAAAABAAAAAAAAIAAAAAAAAAAAA==]]
        local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local index,bytes={},{}
        for i=1,#alphabet do index[alphabet:byte(i)]=i-1 end
        for i=1,#encoded,4 do
            local a,b,c,d=encoded:byte(i,i+3)
            local n=index[a]*262144+index[b]*4096+(index[c] or 0)*64+(index[d] or 0)
            bytes[#bytes+1]=string.char(math.floor(n/65536),math.floor(n/256)%256,n%256)
        end
        local data=table.concat(bytes):sub(1,22819)
        if type(readfile)=="function" then
            local ok,old=pcall(readfile,path)
            if ok and old==data then return asset(path) end
        end
        writefile(path,data)
        return asset(path)
    end
    ids["Один свинья"]=voiceAsset
end
local function soundFor(name)
    if not cache[name] and type(ids[name])=="function" then
        local s=make("Sound",gui,{Name="MondayVoice"})
        cache[name]=s
        task.spawn(function()
            local ok,path=pcall(ids[name])
            if not dead and ok and type(path)=="string" and path~="" then s.SoundId=path end
        end)
    elseif not cache[name] then
        cache[name]=make("Sound",gui,{Name="Monday"..name,SoundId="rbxassetid://"..ids[name]})
    end
    return cache[name]
end
local function emit(sound)
    sound.Volume=opt.volume/100
    sound.PlaybackSpeed=opt.pitch
    sound:Stop()
    sound.TimePosition=0
    sound:Play()
end
local previewID=0
playSound=function(test)
    local sound=soundFor(opt.tone)
    if test then
        previewID=previewID+1
        local id=previewID
        for _,snd in pairs(cache) do snd:Stop() end
        info.Text="Loading…"
        task.spawn(function()
            local start=os.clock()
            while not dead and id==previewID and not sound.IsLoaded and os.clock()-start<5 do task.wait(.05) end
            if dead or id~=previewID then return end
            if not sound.IsLoaded then
                info.Text=opt.tone=="Один свинья" and "MP3 unavailable · stock sound" or "Audio unavailable • try another"
                return
            end
            emit(sound)
            info.Text=customFeedback and "Preview" or "Enable in-game Hit Sound"
        end)
    elseif sound.IsLoaded then emit(sound) return true end
    return false
end
local lastHit=-math.huge
task.spawn(function()
    for _,name in ipairs({"Marker","Bell","Ping","Spark"}) do soundFor(name) end
    -- On desktop use the HitSound listener below. GunHud imports UI.State.
    if cfg.noGameImports then info.Text="Enable in-game Hit Sound" return end
    for attempt=1,6 do
        if dead then return end
        local ok,h=pcall(module,"Shared.Weapons.Client.GunHud")
        if dead then return end
        if ok and type(h)=="table" and type(h.HitFeedback)=="function" then
            hud,oldFeedback=h,h.HitFeedback
            local function feedback(self,...)
                if not dead and opt.sound and self.Gui and type(self.Marker)=="function" and soundFor(opt.tone).IsLoaded then
                    if os.clock()-lastHit>.045 then
                        lastHit=os.clock()
                        playSound(false)
                    end
                    return self:Marker(false)
                end
                return oldFeedback(self,...)
            end
            if pcall(function() h.HitFeedback=feedback end) and h.HitFeedback==feedback then
                customFeedback=feedback
                info.Text="Local hit marker"
                return
            end
        end
        task.wait(1)
    end
    if not dead then info.Text="Enable in-game Hit Sound" end
end)
-- If the game has a separate module cache, listen for its stock marker sound.
on(pg.DescendantAdded,function(obj)
    if dead or not opt.sound or obj.Name~="HitSound" or not obj:IsA("Sound") then return end
    local parent=obj.Parent
    if not parent or parent.Name~="ScreenSize" or not parent.Parent or parent.Parent.Name~="GunOverlay" then return end
    if soundFor(opt.tone).IsLoaded then
        obj.Volume=0
        if os.clock()-lastHit>.045 then
            lastHit=os.clock()
            playSound(false)
        end
    end
end)
cs.prepareTone=function()
    previewID=previewID+1
    soundFor(opt.tone)
end
if opt.tone=="Один свинья" then cs.prepareTone() end
-- TriggerBot uses the equipped gun's local press/release actions.
do
    local system=game:GetService("GuiService")
    local storage=game:GetService("ReplicatedStorage")
    local focused,prior,owner,weapon=true,nil,nil,nil
    local since,nextShot=0,0
    local held,attempts,confirmed=nil,0,0
    local function status(s)
        if s and fx.triggerNote.Text~=s then fx.triggerNote.Text=s end
    end
    local function counts()
        fx.triggerCounts.Text=string.format("Запросы %d   ·   Выстрелы %d",attempts,confirmed)
    end
    local function release()
        local fire=held
        held=nil
        if fire and fire.Parent then fire:Fire(Enum.UserInputState.End) end
    end
    local function reset(reason)
        release()
        prior,owner,weapon=nil,nil,nil
        fx.triggerShot=nil
        status(reason)
    end
    cs.stopTrigger=function() reset() nextShot=0 end
    fx.releaseTrigger=release
    fx.confirmTrigger=function(char)
        local stamp=fx.triggerShot
        if not stamp or stamp.tool.Parent~=char or os.clock()-stamp.at>.18 then return end
        if not stamp.confirmed then
            stamp.confirmed=true
            confirmed=confirmed+1
            counts()
            status("Оружие сработало")
        end
    end
    local function action(events,name)
        local e=events and events:FindFirstChild(name)
        if e and e:IsA("BindableEvent") then return e end
    end
    on(input.WindowFocusReleased,function() focused=false reset() end)
    on(input.WindowFocused,function() focused=true end)
    on(run.RenderStepped,function()
        -- A complete input frame separates Begin and End. Never leave a press
        -- latched when a menu opens, the tool changes or the client unloads.
        release()
        if dead or not opt.trigger or not focused or panel.Visible or editing or fx.hudEditing
            or system.MenuIsOpen or input:GetFocusedTextBox()
            or (cfg.pc and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
            if prior or fx.triggerShot then reset() end
            return
        end
        local now=os.clock()
        local char,cam=me.Character,workspace.CurrentCamera
        if not active(cam,char) then reset("Вне матча") return end
        if char:GetAttribute("IsReloading") then reset("Перезарядка") return end
        if char:GetAttribute("IsInspecting") then reset("Осмотр оружия") return end
        local tool=char:FindFirstChildOfClass("Tool")
        if not tool or tool:HasTag("Knife") or not (tool:HasTag("Gun") or tool:FindFirstChild("Muz")) then
            reset("Нет оружия") return
        end
        local manager=storage:FindFirstChild(cfg.signals)
        local events=manager and manager:FindFirstChild("SignalEvents")
        -- The spelling Moblie matches the place's SignalManager.
        local fire=not cfg.pc and action(events,"FireWeaponMoblie") or action(events,"FireWeapon")
        if not fire then reset("Нет команды стрельбы") return end
        local part,reason=choose(cam,char,true,true)
        if not part then reset(reason) return end
        if part.Parent~=prior or owner~=char or weapon~=tool then
            prior,owner,weapon,since=part.Parent,char,tool,now
        end
        if now<nextShot then return end
        if now-since<opt.triggerDelay*.001 then status("Цель в FOV") return end
        if tool.Parent~=char or cam~=workspace.CurrentCamera then reset() return end
        nextShot=now+opt.triggerInterval*.001
        attempts=attempts+1
        counts()
        status("Ожидание выстрела")
        fx.triggerShot={part=part,tool=tool,at=now}
        held=fire
        fire:Fire(Enum.UserInputState.Begin)
    end)
end
local pending,fireConn
local function face(cam,part)
    local eye=cam.CFrame.Position
    if (part.Position-eye).Magnitude>.01 then
        cam.CFrame=CFrame.lookAt(eye,part.Position)
    end
end
local function bindCharacter(char)
    if fireConn then fireConn:Disconnect() end
    pending=nil
    if not char then return end
    fireConn=char:GetAttributeChangedSignal("IsFiring"):Connect(function()
        if dead or char~=me.Character then return end
        if opt.fakeLag then shotBreak() end
        if not char:GetAttribute("IsFiring") then pending=nil return end
        fx.confirmTrigger(char)
        if fx.noteFire then fx.noteFire() end
        if not (opt.aim or opt.box or opt.tracers) then return end
        local cam=workspace.CurrentCamera
        if not active(cam,char) then return end
        local tool=char:FindFirstChildOfClass("Tool")
        if not tool or not (tool:HasTag("Gun") or tool:FindFirstChild("Muz")) then return end
        if opt.tracers and fx.traceShot then fx.traceShot(tool) end
        if not (opt.aim or opt.box) then return end
        local allow=opt.aim and math.random(100)<=opt.chance
        local stamp=fx.triggerShot
        local auto=stamp and stamp.confirmed and stamp.tool==tool
        fx.triggerShot=nil
        local part=choose(cam,char,allow,auto)
        if auto and part~=stamp.part then return end
        if part then
            face(cam,part)
            pending={part=part,cam=cam,time=os.clock(),tool=tool}
        end
    end)
end
on(me.CharacterAdded,bindCharacter)
on(me.CharacterRemoving,function() bindCharacter(nil) end)
bindCharacter(me.Character)
-- Keep the game's native first-person touch rotation and shift-locked yaw.
local savedCam,eyeFrame,renderFrame
local transparency={}
local eyeFocus,renderFocus
local shoulder={fade=0}
local function resetShoulder()
    shoulder.motion=nil
    shoulder.camera,shoulder.char,shoulder.offset,shoulder.fade=nil,nil,nil,0
end
local function undo()
    if savedCam and savedCam.Parent then
        if savedCam.CFrame==renderFrame then savedCam.CFrame=eyeFrame end
        if savedCam.Focus==renderFocus then savedCam.Focus=eyeFocus end
    end
    savedCam=nil
    if fx.restoreWalk then fx.restoreWalk() end
    for part,oldValue in pairs(transparency) do
        if part.Parent then part.LocalTransparencyModifier=oldValue end
        transparency[part]=nil
    end
end
local function show(model,value)
    if not model then return end
    for _,part in ipairs(model:GetDescendants()) do
        if (part:IsA("BasePart") or part:IsA("Decal")) and part.LocalTransparencyModifier~=value then
            if transparency[part]==nil then transparency[part]=part.LocalTransparencyModifier end
            part.LocalTransparencyModifier=value
        end
    end
end
-- Always sweep from the eye. Slide along a side wall, then sweep the
-- resulting diagonal again so the camera cannot cut across a corner.
local function safeOffset(cf,offset,params)
    local reach=offset.Magnitude
    if reach<.001 then return Vector3.zero end
    local hit=workspace:Spherecast(cf.Position,.24,offset,params)
    if not hit then return offset end
    local stop=offset.Unit*math.max(0,hit.Distance-.08)
    local remain=offset-stop
    local slide=stop+remain-hit.Normal*remain:Dot(hit.Normal)
    -- Never trade a rear wall for a sideways-only view.
    if slide:Dot(cf.LookVector)>=stop:Dot(cf.LookVector)-.05 then return stop end
    local block=workspace:Spherecast(cf.Position,.24,slide,params)
    if block then slide=slide.Unit*math.max(0,block.Distance-.08) end
    if slide:Dot(cf.LookVector)<stop:Dot(cf.LookVector) then return slide end
    return stop
end
-- Filter world travel separately from orbit. Never feed a displaced camera
-- back into the next sample, or change the player's look direction.
local function followOffset(cf,wanted,dt)
    if not opt.dynamic then shoulder.motion=nil return wanted end
    local m=shoulder.motion
    local p=cf.Position
    local target=cf:VectorToWorldSpace(wanted)
    if not m or (p-m.eye).Magnitude>12 or dt>.18 or dt<=0 or fx.scoped then
        shoulder.motion={eye=p,follow=p,orbit=target,pull=0}
        return wanted
    end
    local speed=(p-m.eye).Magnitude/dt
    m.eye=p
    local k=opt.camSmooth*.01
    local gain=opt.camMode=="Action" and .6 or opt.camMode=="Float" and 1.35 or 1
    local t=.016+.14*k*gain
    m.follow=m.follow:Lerp(p,1-math.exp(-dt/t))
    m.orbit=m.orbit:Lerp(target,1-math.exp(-dt/(.02+.06*k*gain)))
    m.pull=m.pull+(math.clamp((speed-5)/24,0,1)*opt.camPull-m.pull)*(1-math.exp(-dt*6))
    local drag=cf:VectorToObjectSpace(m.follow-p)*(.56*k)
    local orbit=cf:VectorToObjectSpace(m.orbit-target)*(opt.camOrbit*.01)
    local side=math.clamp(drag.X+orbit.X,-2.2,2.2)
    local lift=math.clamp((drag.Y+orbit.Y)*opt.camLift*.01,-1.5,1.5)
    local back=math.clamp(drag.Z,-.65,.85)+m.pull
    return wanted+Vector3.new(side,lift,back)
end
local function renderCamera(dt)
    local cam,char=workspace.CurrentCamera,me.Character
    local live=active(cam,char)
    draw(live and (opt.aim or opt.trigger) and opt.ring)
    heads(live)
    local shot=pending
    pending=nil
    if live and shot and shot.cam==cam and os.clock()-shot.time<.12 and
        shot.tool.Parent==char and shot.part:IsDescendantOf(workspace) and (opt.aim or opt.box) then
        face(cam,shot.part)
    else
        shot=nil
    end
    if not live or not opt.third then resetShoulder() return end
    local cf=cam.CFrame
    local wanted=Vector3.new(opt.side,.65,opt.zoom)
    if shoulder.camera~=cam or shoulder.char~=char then
        shoulder.motion=nil
        shoulder.camera,shoulder.char,shoulder.offset=cam,char,wanted
    end
    wanted=followOffset(cf,wanted,dt or 1/60)
    -- Fast obstruction response, damped extension in camera-local space.
    local step=math.clamp(dt or 1/60,0,.05)
    local proposed=shoulder.offset:Lerp(wanted,1-math.exp(-11*step))
    local params=filter(char)
    params.RespectCanCollide=true
    local offset=safeOffset(cf,cf:VectorToWorldSpace(proposed),params)
    shoulder.offset=cf:VectorToObjectSpace(offset)
    local fade=math.clamp((2.15-shoulder.offset.Z)/1.4,0,1)
    shoulder.fade=fade*fade*(3-2*fade)
    savedCam,eyeFrame,eyeFocus=cam,cf,cam.Focus
    cam.CFrame=cf+offset
    -- JitterFix keys shift lock off the eye-to-focus distance.
    cam.Focus=eyeFocus+offset
    if shot then face(cam,shot.part) end
    renderFrame,renderFocus=cam.CFrame,cam.Focus
    show(char,shoulder.fade)
    show(workspace:FindFirstChild(cfg.view),1)
end
local function render()
    local cam=workspace.CurrentCamera
    local char=me.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local live=cam and hum and hum.Health>0 and ((state and state.Is("Match")) or active(cam,char))
    overlay(cam,live)
    fx.oldBox(cam,char,live)
end
do
    -- 72 samples at up to 60 Hz cover a one-second window plus frame jitter.
    local capacity=72
    local function record(h,root,now)
        local cf=root.CFrame
        local p=cf.Position
        if p.X~=p.X or p.Y~=p.Y or p.Z~=p.Z or p.Magnitude>1e7 then
            h.count,h.last=0,nil
            return false
        end
        local prev=h.last
        if prev and (root~=h.root or now<prev.at or now-prev.at>.22
            or (p-prev.cf.Position).Magnitude>math.max(9,120*(now-prev.at))) then
            h.last,h.count=nil,0
            prev=nil
        end
        if not prev or now-prev.at>=1/60-.0001 then
            local i=(h.index or 0)%capacity+1
            local s=h[i] or {}
            s.at,s.cf=now,cf
            h[i],h.index,h.root,h.last=s,i,root,s
            h.count=math.min(capacity,(h.count or 0)+1)
        end
        return true
    end
    local function readAt(h,at)
        local count=h.count or 0
        if count==0 or not h.last or at~=at then return end
        if at>=h.last.at then return h.last.cf,h.last.at end
        local function sample(n)
            return h[(h.index-count+n-1)%capacity+1]
        end
        local lo,hi=1,count
        if at<sample(lo).at then return end
        while hi-lo>1 do
            local mid=math.floor((lo+hi)/2)
            if sample(mid).at<=at then lo=mid else hi=mid end
        end
        local a,b=sample(lo),sample(hi)
        return a.cf:Lerp(b.cf,math.clamp((at-a.at)/(b.at-a.at),0,1)),at
    end
    -- Render-only box. No character attachments or changes to existing parts.
    local function removeMarker(cache,key)
        local marker=cache[key]
        if marker then
            marker.part:Destroy()
            cache[key]=nil
        end
    end
    local function drawMarker(cache,key,cam,cf,size,color,thickness,fill)
        local mark=cache[key]
        if mark and mark.part.Parent~=cam then
            removeMarker(cache,key)
            mark=nil
        end
        if not mark then
            local p=make("Part",cam,{Name="MondayHistory",Transparency=1,Anchored=true,
                CastShadow=false,CanCollide=false,CanQuery=false,CanTouch=false,Size=size,CFrame=cf})
            local border=make("SelectionBox",p,{Adornee=p,Transparency=0})
            mark={part=p,border=border}
            cache[key]=mark
        end
        if mark.part.Size~=size then mark.part.Size=size end
        mark.part.CFrame=cf
        mark.border.Color3=color
        mark.border.SurfaceColor3=color
        mark.border.LineThickness=thickness
        mark.border.SurfaceTransparency=1-fill/100
    end
    local history,markers={},{}
    function fx.stopOldBox()
        history.last,history.root,history.count=nil,nil,0
        removeMarker(markers,"past")
    end
    function fx.oldBox(cam,char,live)
        if not live or not opt.fakeLag or not opt.lagBox or opt.lagMs<=0 or not active(cam,char) then
            if history.last or markers.past then fx.stopOldBox() end
            return
        end
        local root=char:FindFirstChild("HumanoidRootPart")
        local now=os.clock()
        if not root or root.Anchored or not record(history,root,now) then fx.stopOldBox() return end
        local past=readAt(history,now-opt.lagMs*.001)
        if not past then removeMarker(markers,"past") return end
        -- Use body dimensions only; held models, trails and accessories do not change bounds.
        local torso=char:FindFirstChild("Torso") or root
        local head=char:FindFirstChild("Head")
        local leg=char:FindFirstChild("Left Leg") or char:FindFirstChild("Right Leg")
        local below=leg and leg.Size.Y or torso.Size.Y
        local above=head and head.Size.Y or torso.Size.Y*.5
        local width=torso.Size.X*1.55
        local size=Vector3.new(width,torso.Size.Y+above+below,math.max(torso.Size.Z*1.55,width*.5))*opt.lagSize
        drawMarker(markers,"past",cam,past*CFrame.new(0,(above-below)*.5,0),size,
            unified or palette[opt.lagColor] or orange,opt.lagLine*.01,opt.lagFill)
    end
    on(me.CharacterRemoving,fx.stopOldBox)
end
-- Local screen effects. The dump's GunHud and Effect.Effects both use ConfirmedElim.
do
    local tau=math.pi*2
    local random=Random.new()
    local screen,frameFn,start,duration,previewing
    local lastRandom=0
    local accents,painted={},nil
    local function remember(node,key,color)
        if color~=white then accents[#accents+1]={node,key,color} end
        return node
    end
    local function clear()
        if screen then screen:Destroy() end
        screen,frameFn,painted=nil,nil,nil
        table.clear(accents)
    end
    fx.clearScreen=clear
    local function element(color,round)
        return remember(make("Frame",screen,{AnchorPoint=mid,BackgroundColor3=color,BorderSizePixel=0,
            BackgroundTransparency=1,Size=px(0,0)},round),"BackgroundColor3",color)
    end
    local function makeLine(color,round)
        local node=element(color,round)
        return function(x,y,ex,ey,w,a)
            local dx,dy=ex-x,ey-y
            node.Position=px((x+ex)*.5,(y+ey)*.5)
            node.Size=px(math.sqrt(dx*dx+dy*dy),w)
            node.Rotation=math.deg(math.atan2(dy,dx))
            node.BackgroundTransparency=1-math.clamp(a,0,1)
        end
    end
    local function ring(color)
        local obj=element(color,.5)
        obj.Position=UDim2.fromScale(.5,.5)
        local pen=make("UIStroke",obj,{Color=color,Transparency=1,Thickness=1})
        remember(pen,"Color",color)
        return function(radius,w,a)
            obj.Size=px(2*radius,2*radius)
            pen.Thickness=math.max(1,w)
            pen.Transparency=1-math.clamp(a,0,1)
        end
    end
    local function edges(color)
        local list={}
        for i=1,4 do
            local edge=element(color)
            edge.Size=UDim2.fromScale(1,1)
            edge.Position=UDim2.fromScale(.5,.5)
            make("UIGradient",edge,{Rotation=90*(i-1),
                Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),
                NumberSequenceKeypoint.new(.24,1),NumberSequenceKeypoint.new(1,1)})})
            list[i]=edge
        end
        return function(alpha)
            for _,edge in ipairs(list) do edge.BackgroundTransparency=1-alpha end
        end
    end
    local function build(style,color)
        if style=="White Flash" then
            local glow=element(Color3.new(1,1,1))
            glow.Position=UDim2.fromScale(.5,.5)
            glow.Size=UDim2.fromScale(1,1)
            return function(t,x,y,s,a)
                glow.BackgroundTransparency=1-.46*a*(1-t)^3
            end
        elseif style=="Hologram" then
            local points,links={},{}
            for i=0,7 do
                for _,bit in ipairs({1,2,4}) do
                    if math.floor(i/bit)%2==0 then
                        table.insert(links,{i,i+bit,makeLine(bit==2 and white or color,.5)})
                    end
                end
            end
            local scanner=makeLine(color)
            local badge=text(screen,"E L I M I N A T E D",0,0,180,18,11)
            badge.AnchorPoint=mid
            badge.TextXAlignment=Enum.TextXAlignment.Center
            badge.TextColor3=color
            remember(badge,"TextColor3",color)
            badge.TextStrokeTransparency=.4
            return function(t,x,y,s,a)
                local theta=.5+t*2.5
                local radius=s*.068*(1-(1-math.min(t*6,1))^3)
                local cy=y+s*(.22-.05*t)
                for i=0,7 do
                    local u,v,w=(i%2)*2-1,(math.floor(i/2)%2)*2-1,math.floor(i/4)*2-1
                    local X=u*math.cos(theta)-w*math.sin(theta)
                    local Z=u*math.sin(theta)+w*math.cos(theta)
                    local k=radius/(1+.13*Z)
                    points[i]={x+X*k,cy+(v*.88+Z*.46)*k,Z}
                end
                for _,seg in ipairs(links) do
                    local p,q=points[seg[1]],points[seg[2]]
                    seg[3](p[1],p[2],q[1],q[2],1.6,a*(.77-.075*(p[3]+q[3])))
                end
                local fy=cy+radius*1.5*math.sin(t*tau)
                scanner(x-radius*1.9,fy,x+radius*1.9,fy,2,a)
                badge.Position=px(x,cy+s*.135)
                badge.TextTransparency=1-a
                badge.TextStrokeTransparency=1-.6*a
            end
        elseif style=="Pulse" or style=="Tunnel" then
            local rings={}
            local tunnel=style=="Tunnel"
            for i=1,tunnel and 7 or 3 do rings[i]=ring(i==1 and white or color) end
            return function(t,x,y,s,a)
                for i,drawRing in ipairs(rings) do
                    local u=math.clamp((t-(i-1)*.075)/.55,0,1)
                    local r=tunnel and (1-u)^2*.88+.06 or .05+.45*(1-(1-u)^2)
                    drawRing(s*r,1+3*(1-u),a*math.sin(math.pi*u))
                end
            end
        elseif style=="Lightning" then
            local paths={}
            for j=1,4 do
                local path={}
                for i=1,9 do
                    path[i]={random:NextNumber(-.048,.048),makeLine(color),makeLine(white)}
                end
                paths[j]=path
            end
            return function(t,x,y,s,a)
                for j,path in ipairs(paths) do
                    local sx,sy=j%2==0 and 1 or -1,j>2 and 1 or -1
                    local ax,ay=x+sx*s*.08,y+sy*s*.055
                    for i,v in ipairs(path) do
                        local bx=x+sx*(s*.08+x*.108*i)
                        local by=y+sy*(s*.055+y*.09*i+s*v[1])
                        local f=math.clamp(t*14-i*.16,0,1)*a*(1-t)
                        v[2](ax,ay,bx,by,5,f*.55)
                        v[3](ax,ay,bx,by,1.5,f)
                        ax,ay=bx,by
                    end
                end
            end
        elseif style=="Glitch" then
            local bands={}
            for i=1,21 do
                bands[i]={makeLine(i%3==0 and rgb(255,197,42) or color),
                    random:NextNumber(-.45,.45),random:NextNumber(.05,.35),random:NextNumber(.2,.8)}
            end
            return function(t,x,y,s,a)
                for i,b in ipairs(bands) do
                    local side=i%2==1 and 1 or -1
                    local ax=x+side*x*(b[4]+t*.7+.06*math.sin(i+t*24))
                    local ay=y+b[2]*s
                    b[1](ax,ay,ax+side*x*b[3],ay,2+i%6,a*(1-t))
                end
            end
        elseif style=="Aurora" then
            local strips={}
            for i=1,3 do
                local band=element(i==2 and color:Lerp(rgb(255,194,43),.65) or color)
                band.Size=UDim2.fromScale(1.8,.62)
                band.Rotation=i*9-27
                make("UIGradient",band,{Rotation=90,Transparency=NumberSequence.new({
                    NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.56,0),NumberSequenceKeypoint.new(1,1)})})
                strips[i]=band
            end
            return function(t,x,y,s,a)
                for i,b in ipairs(strips) do
                    b.Position=UDim2.fromScale(.5,1.15-t*1.68+i*.105)
                    b.BackgroundTransparency=1-a*.29
                end
            end
        elseif style=="Hexagon" then
            local sides={}
            for i=1,18 do sides[i]=makeLine(i<=6 and white or color) end
            return function(t,x,y,s,a)
                for i,L in ipairs(sides) do
                    local k=math.floor((i-1)/6)
                    local angle=i*tau/6+t*(k==1 and -1 or 1)
                    local r=s*(.06+.024*k+.21*t*t)
                    local b=angle+tau/6
                    L(x+r*math.cos(angle),y+r*math.sin(angle),x+r*math.cos(b),y+r*math.sin(b),2,a*(1-.21*k))
                end
            end
        elseif style=="Heartbeat" then
            local wave={0,0,0,-.2,.3,-1,.68,-.1,0,0,-.2,0,0,0}
            local beats={}
            for i=1,#wave-1 do beats[i]=makeLine(color,.5) end
            return function(t,x,y,s,a)
                for i,L in ipairs(beats) do
                    local ax=x+(i-7.5)*s*.036
                    local h=y+s*.17
                    L(ax,h+wave[i]*s*.067,ax+s*.036,h+wave[i+1]*s*.067,2.5,
                        a*math.clamp(t*24-i,0,1))
                end
            end
        end
        local rays={}
        local wave=style=="Shockwave" and ring(color)
        for i=1,32 do
            rays[i]={makeLine(i%4==0 and white or color,.5),random:NextNumber(.3,.84),random:NextNumber(.025,.12)}
        end
        return function(t,x,y,s,a)
            local u=1-(1-t)^3
            if wave then wave(s*(.05+.65*u),4-3*u,a*(1-t)) end
            for i,v in ipairs(rays) do
                local vortex=style=="Vortex"
                local angle=i*tau/32+(vortex and t*3+v[2]*2 or 0)
                local r=s*(.06+v[2]*(vortex and 1-t or u))
                local len=s*v[3]*(1-t)
                local ax,ay=x+r*math.cos(angle),y+r*math.sin(angle)
                if style=="Shards" then ay=ay+s*t*t*.43 angle=angle+t*4
                elseif vortex then angle=angle+1.2 end
                v[1](ax,ay,ax+len*math.cos(angle),ay+len*math.sin(angle),
                    style=="Shards" and 3+i%5 or 2,a)
            end
        end
    end
    function fx.kill(test)
        if dead or (not test and not opt.killFX) then return end
        clear()
        local style=opt.killStyle
        if style=="Random" then
            local names=pages[11][3][1][3]
            local i=random:NextInteger(1,#names-1)
            if i==lastRandom then i=i%(#names-1)+1 end
            lastRandom=i
            style=names[i]
        end
        local color=palette[opt.killColor]
        screen=make("Frame",gui,{Name="MondayElim",ZIndex=3,BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
        local glow=edges(style=="White Flash" and white or color)
        local paint=build(style,color)
        start,duration,previewing=os.clock(),opt.fxTime,test
        local power=opt.fxPower/100
        frameFn=function(t)
            local size=screen.AbsoluteSize
            local alpha=power*math.clamp((1-t)*2,0,1)
            glow(.27*alpha*(1-t))
            paint(t,size.X/2,size.Y/2,math.min(size.X,size.Y),alpha)
        end
    end
    function fx.screenStep(now)
        if not frameFn then return end
        if painted~=unified then
            painted=unified
            local light=unified and unified:Lerp(white,.42)
            for _,v in ipairs(accents) do
                v[1][v[2]]=unified and (v[3]==palette[opt.killColor] and unified or light) or v[3]
            end
        end
        local t=(now-start)/duration
        if t>=1 or not (opt.killFX or previewing) then clear() else frameFn(t) end
    end
    fxStatus.Text="Waiting for ConfirmedElim"
    task.spawn(function()
        local remotes=game:GetService("ReplicatedStorage"):WaitForChild("Remotes",20)
        local event=remotes and remotes:WaitForChild("ConfirmedElim",20)
        if dead then return end
        if event and (event:IsA("RemoteEvent") or event:IsA("UnreliableRemoteEvent")) then
            on(event.OnClientEvent,function() fx.kill(false) end)
            fxStatus.Text="ConfirmedElim connected"
        else fxStatus.Text="Kill Effects • preview only" end
    end)
end

-- One non-colliding local anchor per effect. Reuse attachments and beams across frames.
do
    local tau=math.pi*2
    local V=Vector3.new
    local lines,phase,lastTick=nil,0,0
    local jumps={}
    local previewEnd,previewKey
    local function anchor(cam,name,position)
        return make("Part",cam,{Name=name,Size=V(.1,.1,.1),CFrame=CFrame.new(position),
            Transparency=1,Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false})
    end
    local function beam(parent,a,b,width,color,alpha)
        return make("Beam",parent,{Attachment0=a,Attachment1=b,FaceCamera=true,LightEmission=.82,
            LightInfluence=0,Width0=width,Width1=width,Color=ColorSequence.new(color),
            Transparency=NumberSequence.new(1-alpha),Segments=1})
    end
    local function resetLines()
        if lines then lines.part:Destroy() lines=nil end
    end
    local function cleanJumps()
        for _,jump in ipairs(jumps) do jump.part:Destroy() end
        jumps={}
    end
    local function spawnRing(cam,point,test)
        if #jumps>=3 then table.remove(jumps,1).part:Destroy() end
        local parent=anchor(cam,"MondayJump",point)
        local ring={part=parent,start=os.clock(),duration=opt.jumpTime,radius=opt.jumpRadius,
            nodes={},curves={},test=test}
        for i=1,4 do
            local a=(i-1)*tau/4
            local node=make("Attachment",parent,{Axis=V(-math.sin(a),0,math.cos(a)),SecondaryAxis=V(0,1,0)})
            ring.nodes[i]=node
        end
        for i=1,4 do
            local arc=beam(parent,ring.nodes[i],ring.nodes[i%4+1],.1,unified or palette[opt.jumpColor],.85)
            arc.Segments=12
            ring.curves[i]=arc
        end
        table.insert(jumps,ring)
    end
    local function updateRings(cam,now)
        for i=#jumps,1,-1 do
            local j=jumps[i]
            local t=(now-j.start)/j.duration
            if t>=1 or j.part.Parent~=cam or not (opt.jumpFX or j.test) then
                j.part:Destroy()
                table.remove(jumps,i)
            else
                local tint=unified or palette[opt.jumpColor]
                if j.tint~=tint then
                    j.tint=tint
                    local seq=ColorSequence.new(tint)
                    for _,arc in ipairs(j.curves) do arc.Color=seq end
                end
                local radius=.25+j.radius*(1-(1-t)^2)
                local fade=NumberSequence.new(.1+.9*t*t)
                for k,node in ipairs(j.nodes) do
                    local a=(k-1)*tau/4
                    node.Position=V(math.cos(a)*radius,0,math.sin(a)*radius)
                    local arc=j.curves[k]
                    arc.CurveSize0=radius*.55228475
                    arc.CurveSize1=arc.CurveSize0
                    arc.Width0=.04+.14*(1-t)
                    arc.Width1=arc.Width0
                    arc.Transparency=fade
                end
            end
        end
    end
    local function createLines(cam,center)
        resetLines()
        local part=anchor(cam,"MondayLines",center)
        lines={part=part,mode=opt.lineStyle,n=opt.lineCount,items={}}
        for i=1,lines.n do
            local a=make("Attachment",part,{})
            local b=make("Attachment",part,{})
            local ray=beam(part,a,b,.08,white,.5)
            lines.items[i]={a=a,b=b,ray=ray}
        end
    end
    local function nodeAt(style,i,n,r,p)
        local a=i*tau/n
        if style=="Aurora" then
            local k=a+p*.24
            return V(r*math.cos(k),r*(.68+.18*math.sin(3*a+p)+.08*math.sin(2*a-p)),r*math.sin(k))
        elseif style=="Orbit" then
            local k=a+p*.68
            return V(math.cos(k)*r,1.5+r*.2*math.sin(k*2+p),math.sin(k)*r)
        elseif style=="Helix" then
            local k=a*2+p
            return V(math.cos(k)*r*.55,r*(i/n*1.55-.08),math.sin(k)*r*.55)
        end
        local k=a+.13*p
        local d=r*(.8+.2*math.sin(i*57.3))
        return V(math.cos(k)*d,r*(.6+.24*math.sin(i*7.71+p*.32)),math.sin(k)*d)
    end
    local function updateLines(cam,center,now)
        if not lines or lines.part.Parent~=cam or lines.mode~=opt.lineStyle or lines.n~=opt.lineCount then
            createLines(cam,center)
            lastTick=0
        end
        lines.part.CFrame=CFrame.new(center)
        if now-lastTick<1/40 then return end
        phase=(phase+math.min(.06,now-lastTick)*opt.lineSpeed)
        lastTick=now
        local n,mode,r=lines.n,lines.mode,opt.lineRadius
        local width=math.max(.05,r*.0045)
        local alpha=opt.lineAlpha/100
        local profile=NumberSequence.new({NumberSequenceKeypoint.new(0,mode=="Meteors" and 1 or 1-alpha*.6),
            NumberSequenceKeypoint.new(.6,1-alpha),NumberSequenceKeypoint.new(1,1-alpha*.7)})
        for i,seg in ipairs(lines.items) do
            local a,b
            local style,k,total=mode,i,n
            if mode=="Hybrid" then
                local split=math.floor(n/2)
                if i<=split then style,total="Aurora",split
                else style,k,total="Orbit",i-split,n-split end
            end
            local beamObj=seg.ray
            if style=="Meteors" then
                local angle=tau*i/n
                local t=(phase*.46+i*.618034)%1
                a=V(r*math.cos(angle)+r*(.5-t),r*(1.25-t),r*math.sin(angle))
                b=a+V(-.23*r,-.23*r,0)
            elseif style=="Constellation" then
                a=nodeAt(style,k-1,total,r,phase)
                b=nodeAt(style,k%total,total,r,phase)
            else
                -- Cubic arcs share tangent directions at the joins.
                local function sample(q) return nodeAt(style,q,total,r,phase) end
                a,b=sample(k-1),sample(k)
                local da=(sample(k-.99)-sample(k-1.01))*(1/.06)
                local db=(sample(k+.01)-sample(k-.01))*(1/.06)
                seg.a.Axis=da.Unit
                seg.b.Axis=db.Unit
                beamObj.CurveSize0=da.Magnitude
                beamObj.CurveSize1=db.Magnitude
                beamObj.Segments=math.clamp(math.ceil(72/total),4,28)
            end
            seg.a.Position=a
            seg.b.Position=b
            local color=unified or opt.rainbow and Color3.fromHSV((phase*.1+i/n)%1,.68,1) or palette[opt.lineColor]
            local ray=seg.ray
            ray.Color=ColorSequence.new(color,color:Lerp(white,.33))
            ray.Width0=mode=="Meteors" and .01 or width
            ray.Width1=width
            ray.Transparency=profile
        end
    end
    -- Local trail rig. Its forward axis follows actual displacement, including strafes.
    local trailRig
    local function resetTrails()
        if trailRig then trailRig.part:Destroy() trailRig=nil end
    end
    local function buildRig(cam,cf,owner,test)
        resetTrails()
        local part=anchor(cam,"MondayTrails",cf.Position)
        part.CFrame=cf
        local mode=opt.trailStyle
        local rig={part=part,mode=mode,owner=owner,test=test,tracks={},pos=cf.Position,
            age=0,stamp=os.clock(),lastColor=-1,rot=cf.Rotation}
        trailRig=rig
        local function strip(x,y,w,h,fade,kind,offset)
            local a=make("Attachment",part,{})
            local b=make("Attachment",part,{})
            local tr=make("Trail",part,{Attachment0=a,Attachment1=b,Enabled=false,FaceCamera=kind~="flat",
                LightEmission=.93,LightInfluence=0,Lifetime=opt.trailLife,MinLength=.045,
                WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
                    NumberSequenceKeypoint.new(.6,.72),NumberSequenceKeypoint.new(1,.02)})})
            table.insert(rig.tracks,{x=x,y=y,w=w,h=h,fade=fade,kind=kind,offset=offset or 0,a=a,b=b,tr=tr})
        end
        if mode=="Ribbon" then
            strip(0,-.2,0,1.55,.8)
        elseif mode=="Neon" then
            strip(0,-.25,0,.9,.18)
            strip(0,-.25,0,.28,.56)
            strip(0,-.25,0,.085,1)
        elseif mode=="Twin" then
            for _,d in ipairs({-1,1}) do strip(.72*d,-.64,0,.32,1) end
        elseif mode=="Wings" then
            for _,d in ipairs({-1,1}) do
                for j=0,3 do strip(d*(.8+.37*j),.12+.34*j,.14*d,.22,1-j*.11) end
            end
        elseif mode=="Helix" then
            for j=0,1 do strip(0,0,0,.23,.95,"spin",j*math.pi) end
        elseif mode=="Wave" then
            for j=0,2 do strip((j-1)*.55,0,0,.18,.94,"wave",j*2.09) end
        elseif mode=="Comet" then
            strip(0,-.3,0,1.05,.28)
            strip(0,-.3,0,.32,1)
        elseif mode=="Rails" then
            for _,d in ipairs({-1,1}) do strip(.56*d,-2.7,.31,0,.95,"flat") end
        elseif mode=="Prism" then
            for j=0,5 do strip(0,(j-2.5)*.225,0,.23,.92,"prism",j/6) end
        elseif mode=="Vortex" then
            for j=0,3 do strip(0,0,0,.11,.88,"spin",j*math.pi*.5) end
        elseif mode=="Pulse" then
            strip(0,-.25,0,.95,.97,"pulse")
        end
        if mode=="Comet" or mode=="Sparks" then
            rig.dust=make("ParticleEmitter",part,{Enabled=false,Rate=mode=="Sparks" and 65 or 36,
                Texture="rbxasset://textures/particles/sparkles_main.dds",LightEmission=1,LightInfluence=0,
                Speed=NumberRange.new(.7,2.8),Lifetime=NumberRange.new(.4,.7),
                SpreadAngle=Vector2.new(165,165),LockedToPart=false,VelocityInheritance=0,
                Acceleration=V(0,-1.8,0),Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-100,100)})
        end
        return rig
    end
    local function trailStep(cam,now,test)
        if not cam or not (opt.trails or test) then resetTrails() return end
        local char=me.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local cf
        if test then
            local t=now*2.5
            cf=cam.CFrame*CFrame.new(math.sin(t)*4,math.sin(t*2)*.9,-10+math.cos(t)*1.4)
        elseif root and active(cam,char) then cf=root.CFrame
        else resetTrails() return end
        local rig=trailRig
        if not rig or rig.owner~=root or rig.test~=test or rig.mode~=opt.trailStyle or rig.part.Parent~=cam then
            rig=buildRig(cam,cf,root,test)
        end
        local elapsed=math.max(0,now-rig.stamp)
        rig.stamp=now
        local delta=cf.Position-rig.pos
        if delta.Magnitude>math.max(8,math.min(elapsed,.15)*100) or elapsed>.45 then
            resetTrails()
            return
        end
        local moving=delta.Magnitude>.01
        if moving then
            rig.pos=cf.Position
            rig.age=rig.age+math.min(.1,elapsed)
            local planar=V(delta.X,0,delta.Z)
            if planar.Magnitude>.01 then rig.rot=CFrame.lookAt(V(0,0,0),planar).Rotation end
        end
        rig.part.CFrame=CFrame.new(rig.pos)*rig.rot
        local w=opt.trailWidth
        local dirty=rig.w~=w or rig.life~=opt.trailLife or rig.alpha~=opt.trailOpacity
        local baseColor=unified or palette[opt.trailColor]
        local rainbow=not unified and opt.trailRainbow
        local colorDirty=rig.color~=baseColor or rig.rainbow~=rainbow or
            (rainbow and now-rig.lastColor>.05)
        local function colorOf(k)
            if rainbow then return Color3.fromHSV((now*.18+k)%1,.8,1) end
            return baseColor
        end
        local alpha=opt.trailOpacity/100
        local function fade(intensity)
            return NumberSequence.new({NumberSequenceKeypoint.new(0,1-intensity*alpha),
                NumberSequenceKeypoint.new(.55,1-.58*intensity*alpha),NumberSequenceKeypoint.new(1,1)})
        end
        for _,s in ipairs(rig.tracks) do
            local tr=s.tr
            local x,y,h=s.x,s.y,s.h
            local a=rig.age*opt.trailFlow*6+s.offset
            if s.kind=="spin" then x,y=math.cos(a)*.93,math.sin(a)*.93-.24
            elseif s.kind=="wave" then y=math.sin(a)*.67-.25
            elseif s.kind=="pulse" then h=h*(.85+.59*math.sin(a*1.8)) end
            local pos=V(x,y,test and .05 or .68)
            local half=V(s.w,h,0)*(.5*w)
            s.a.Position=pos+half
            s.b.Position=pos-half
            if dirty then tr.Lifetime=opt.trailLife tr.Transparency=fade(s.fade) end
            if colorDirty then
                local color=colorOf(s.offset*.08)
                if s.kind=="prism" then
                    color=rainbow and colorOf(s.offset) or baseColor:Lerp(white,s.offset*.8)
                end
                tr.Color=ColorSequence.new(color:Lerp(white,.25),color)
            end
            tr.Enabled=moving
        end
        if rig.dust then
            if dirty then
                rig.dust.Size=NumberSequence.new(.32*w,0)
                rig.dust.Transparency=fade(1)
                rig.dust.Lifetime=NumberRange.new(opt.trailLife*.6,opt.trailLife)
            end
            if colorDirty then rig.dust.Color=ColorSequence.new(white,colorOf(0)) end
            rig.dust.Enabled=moving
        end
        if colorDirty then rig.lastColor=now end
        rig.w,rig.life,rig.alpha=w,opt.trailLife,opt.trailOpacity
        rig.color,rig.rainbow=baseColor,rainbow
    end
    local jumpConn
    local function bindJump(char)
        resetTrails()
        if jumpConn then jumpConn:Disconnect() jumpConn=nil end
        cleanJumps()
        resetLines()
        if not char then return end
        task.spawn(function()
            local h=char:WaitForChild("Humanoid",10)
            if not h or dead or me.Character~=char then return end
            if jumpConn then jumpConn:Disconnect() end
            jumpConn=h.StateChanged:Connect(function(_,mode)
                if not opt.jumpFX or mode~=Enum.HumanoidStateType.Jumping then return end
                local root=char:FindFirstChild("HumanoidRootPart")
                local cam=workspace.CurrentCamera
                if root and active(cam,char) then
                    local ray=filter(char)
                    ray.RespectCanCollide=true
                    local floor=workspace:Raycast(root.Position,V(0,-7,0),ray)
                    if floor then spawnRing(cam,floor.Position+V(0,.09,0),false) end
                end
            end)
        end)
    end
    on(me.CharacterAdded,bindJump)
    on(me.CharacterRemoving,function() bindJump(nil) end)
    bindJump(me.Character)
    function fx.preview(key)
        local cam=workspace.CurrentCamera
        if not cam or dead then return end
        previewKey=key
        previewEnd=os.clock()+((key=="lines" or key=="trails" or key=="tracers") and 4 or key=="jumpFX" and opt.jumpTime or opt.fxTime)+.12
        panel.Visible=false
        if key=="killFX" then fx.kill(true)
        elseif key=="jumpFX" then
            spawnRing(cam,cam.CFrame:PointToWorldSpace(V(0,-opt.jumpRadius*.5,-opt.jumpRadius*2)),true)
        end
    end
    local function step()
        if dead then return end
        local now=os.clock()
        if previewEnd and (now>=previewEnd or panel.Visible) then
            previewEnd,previewKey=nil,nil
            panel.Visible=true
        end
        fx.screenStep(now)
        local cam=workspace.CurrentCamera
        if fx.traceStep then fx.traceStep(cam,now,previewKey=="tracers") end
        updateRings(cam,now)
        trailStep(cam,now,previewKey=="trails")
        if not cam or not (opt.lines or previewKey=="lines") then resetLines() return end
        local char=me.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if previewKey=="lines" then
            updateLines(cam,cam.CFrame.Position,now)
        elseif root and active(cam,char) then
            updateLines(cam,root.Position,now)
        else resetLines() end
    end
    on(run.RenderStepped,step)
    function fx.cleanup()
        if fx.stopTracers then fx.stopTracers() end
        resetTrails()
        if jumpConn then jumpConn:Disconnect() end
        fx.clearScreen()
        cleanJumps()
        resetLines()
    end
end

local token=cfg.step..tostring(os.clock())
-- Shot cosmetics consume the local visual renderer's origin and impact only.
do
    local V=Vector3.new
    local trails={}
    local budget=0
    local pendingSound,signal,previewAt,previewStart
    local renderer,oldCast,oldDelete,cast,finish
    local lastCast=-math.huge
    local function drop(i)
        local t=table.remove(trails,i)
        budget=budget-#t.rays
        t.anchor:Destroy()
    end
    local function clear()
        for i=#trails,1,-1 do drop(i) end
        pendingSound,signal,previewAt,previewStart=nil,nil,nil,nil
        lastCast=-math.huge
    end
    local function valid(p)
        return typeof(p)=="Vector3" and p.Magnitude<1e7
    end
    local function colorAt(c)
        if opt.traceRainbow then return Color3.fromHSV((os.clock()*.32)%1,.79,1) end
        return palette[c] or orange
    end
    local function geometry(t)
        local delta=t.goal-t.start
        local d=delta.Magnitude
        if d<.06 then return end
        local line=CFrame.lookAt(t.start,t.goal)
        local right,up=line.RightVector,line.UpVector
        local radius=math.min(d*.019,t.width*2.7)
        for _,node in ipairs(t.nodes) do
            node.a.Position=delta*node.u+(right*node.x+up*node.y)*radius
        end
        if t.flash then t.flash.CFrame=CFrame.new(t.goal) end
        t.delta=delta
    end
    local function emit(cam,origin,goal,id,hit,test)
        if not valid(origin) or not valid(goal) or (goal-origin).Magnitude<.06 then return end
        local kind=opt.traceStyle
        local tint=colorAt(opt.traceColor)
        local core=tint:Lerp(white,.78)
        local width=opt.traceWidth*.01
        local anchor=make("Part",cam,{Name="MondayTracer",Size=V(.1,.1,.1),CFrame=CFrame.new(origin),
            Transparency=1,Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false})
        local t={anchor=anchor,cam=cam,start=origin,goal=goal,id=id,born=os.clock(),life=opt.traceLife,
            tint=tint,core=core,nodes={},rays={},width=width,alpha=opt.traceAlpha*.01,test=test,style=kind}
        local function node(u,x,y)
            local a=make("Attachment",anchor,{Position=V(0,0,0)})
            table.insert(t.nodes,{a=a,u=u,x=x or 0,y=y or 0})
            return a
        end
        local function ray(a,b,w0,w1,c,opacity,last)
            local beam=make("Beam",anchor,{Attachment0=a,Attachment1=b,FaceCamera=true,LightEmission=1,
                LightInfluence=0,Width0=width*w0,Width1=width*w1,Segments=1,
                Color=last and ColorSequence.new(c,last) or ColorSequence.new(c),
                Transparency=NumberSequence.new(1-opacity*t.alpha)})
            table.insert(t.rays,{object=beam,first=c,last=last,x=width*w0,y=width*w1,opacity=opacity})
        end
        local a,b=node(0),node(1)
        if kind=="Neon" then
            ray(a,b,3.8,2.5,tint,.22)
            ray(a,b,1.6,1,tint,.92)
            ray(a,b,.58,.28,white,1)
        elseif kind=="Comet" or kind=="Pulse" then
            ray(a,b,.34,.34,tint,.38)
            t.tail,t.tip=node(0),node(.04)
            ray(t.tail,t.tip,.04,3.8,tint,.34,core)
            ray(t.tail,t.tip,.04,1.6,tint,1,white)
        elseif kind=="Rail" then
            for _,s in ipairs({-1,1}) do
                ray(node(0,s*.46),node(1,s*.46),.62,.62,tint,1,core)
            end
            ray(a,b,.25,.25,white,.85)
        elseif kind=="Dashes" then
            for i=0,8 do ray(node(i/9),node((i+.67)/9),1.28,.78,tint,1,core) end
        elseif kind=="Lightning" or kind=="Helix" then
            local prev=a
            local n=kind=="Helix" and 16 or 9
            ray(a,b,.38,.38,tint,.58)
            for i=1,n do
                local u=i/n
                local x,y
                if kind=="Helix" then
                    local theta=u*math.pi*5
                    x,y=math.cos(theta),math.sin(theta)
                else
                    x,y=math.sin(i*73+t.born*33)*1.7,math.cos(i*21+t.born*27)*1.7
                end
                local nextNode=i==n and b or node(u,x,y)
                ray(prev,nextNode,.9,.88,i%2==0 and core or tint,1)
                prev=nextNode
            end
        else
            ray(a,b,1.32,.18,core,1,tint)
        end
        if opt.traceSpark then
            t.flash=make("Part",anchor,{Name="Impact",Shape=Enum.PartType.Ball,Material=Enum.Material.Neon,
                Size=V(.1,.1,.1),CFrame=CFrame.new(goal),Color=core,Anchored=true,CanCollide=false,
                CanTouch=false,CanQuery=false,CastShadow=false,Transparency=1})
            if hit then t.hitAt=t.born end
        end
        geometry(t)
        while #trails>0 and (#trails>=20 or budget+#t.rays>120) do drop(1) end
        budget=budget+#t.rays
        table.insert(trails,t)
    end
    local function update(t,age,now)
        if t.accent~=unified then
            t.accent=unified
            local light=unified and unified:Lerp(white,.78) or t.core
            local function shade(c)
                if c==t.tint then return unified or c end
                if c==t.core then return light end
                return c
            end
            if t.flash then t.flash.Color=light end
            for _,r in ipairs(t.rays) do
                local first=shade(r.first)
                r.object.Color=r.last and ColorSequence.new(first,shade(r.last)) or ColorSequence.new(first)
            end
        end
        local fade=(1-age*age)^2
        if t.tip then
            local u=t.style=="Pulse" and (age*2)%1 or math.min(1,age*2.9+.05)
            local tail=t.style=="Pulse" and math.max(0,u-.16) or math.max(0,age*1.4-.4)
            t.tail.Position=t.delta*tail
            t.tip.Position=t.delta*u
        end
        for _,r in ipairs(t.rays) do
            r.object.Width0=math.max(.001,r.x*(1-age*.67))
            r.object.Width1=math.max(.001,r.y*(1-age*.67))
            r.object.Transparency=NumberSequence.new(1-r.opacity*t.alpha*fade)
        end
        if t.flash and t.hitAt then
            local f=math.clamp((now-t.hitAt)/.17,0,1)
            local s=t.width*(1.7+f*4)
            t.flash.Size=V(s,s,s)
            t.flash.Transparency=1-t.alpha*(1-f)^2
        end
    end
    local function launch(cam,origin,endpoint,id,eye)
        eye=eye or cam.CFrame.Position
        local dir=endpoint-eye
        if dir.Magnitude<.06 then return end
        local params=filter(me.Character)
        local ignore={}
        for _,v in ipairs(params.FilterDescendantsInstances) do table.insert(ignore,v) end
        for _,name in ipairs({"bulletStorage","HitEffect"}) do
            local f=workspace:FindFirstChild(name)
            if f then table.insert(ignore,f) end
        end
        params.FilterDescendantsInstances=ignore
        local result=workspace:Raycast(eye,dir,params)
        local from=fx.visualMuzzle and fx.visualMuzzle() or origin
        if not valid(from) then from=origin end
        if (from-eye).Magnitude<.1 then from=cam.CFrame:PointToWorldSpace(V(.28,-.22,-.7)) end
        emit(cam,from,result and result.Position or endpoint,id,result~=nil,false)
    end
    local function observeCast(data)
        local cam=workspace.CurrentCamera
        if not me.Character or data.Owner~=me.Character or not active(cam,me.Character) then return end
        if not valid(data.Origin) or not valid(data.Endpoint) then return end
        launch(cam,data.Origin,data.Endpoint,data.Index)
        lastCast=os.clock()
        pendingSound,signal=nil,nil
    end
    local function impact(data)
        if not data.Index or not data.CFrame or not valid(data.CFrame.Position) then return end
        local point=data.CFrame.Position
        local closest,best=nil,-math.huge
        -- Pellets from one shot may have the same index, so match by direction.
        for _,t in ipairs(trails) do
            if t.id==data.Index and not t.done and (point-t.start).Magnitude>.06 then
                local score=t.delta.Unit:Dot((point-t.start).Unit)
                if score>best then closest,best=t,score end
            end
        end
        if closest then
            closest.done,closest.goal,closest.hitAt=true,point,os.clock()
            geometry(closest)
        end
    end
    local function detach()
        if not renderer then return end
        if renderer.Cast==cast then renderer.Cast=oldCast end
        if renderer.Delete==finish then renderer.Delete=oldDelete end
        renderer=nil
    end
    local function attach(lib)
        if dead or not opt.tracers or renderer or type(lib)~="table" or table.isfrozen(lib)
            or type(lib.Cast)~="function" or type(lib.Delete)~="function" then return end
        local originalCast,originalDelete=lib.Cast,lib.Delete
        local function wrapper(self,data,...)
            if not dead and opt.tracers and renderer==lib and cast==wrapper then pcall(observeCast,data) end
            return originalCast(self,data,...)
        end
        local function ending(self,data,...)
            if not dead and opt.tracers and renderer==lib and finish==ending then pcall(impact,data) end
            return originalDelete(self,data,...)
        end
        renderer,oldCast,oldDelete,cast,finish=lib,originalCast,originalDelete,wrapper,ending
        lib.Cast,lib.Delete=wrapper,ending
    end
    -- A standalone module cache may never see Cast. Use the local weapon's
    -- per-shot sound in that case. An IsFiring edge covers muted weapons.
    local function cue(tool,sound)
        local cam=workspace.CurrentCamera
        if dead or not opt.tracers or not tool or tool.Parent~=me.Character or not active(cam,me.Character) then return end
        local muz=tool:FindFirstChild("Muz")
        if not muz or not muz:IsA("BasePart") then return end
        local loc=muz:FindFirstChild("LOC")
        local from=loc and loc:IsA("Attachment") and loc.WorldPosition or muz.Position
        local now=os.clock()
        if now-lastCast<.015 then return end
        local q={tool=tool,cam=cam,at=now,from=from,eye=cam.CFrame.Position,goal=cam.CFrame.Position+cam.CFrame.LookVector*800}
        if sound then
            signal=nil
            pendingSound=q
        else signal=q end
    end
    function fx.traceShot(tool) cue(tool,false) end
    local listen
    local function listenTo(char)
        clear()
        if listen then listen:Disconnect() listen=nil end
        if char then
            listen=char.DescendantAdded:Connect(function(o)
                if not opt.tracers or not o:IsA("Sound") or not char:GetAttribute("IsFiring") then return end
                local p=o.Parent
                if not p or (p.Name~="Audio" and p.Name~="Muz") then return end
                local tool=char:FindFirstChildOfClass("Tool")
                if tool and p:IsDescendantOf(tool) then cue(tool,true) end
            end)
        end
    end
    local nextTry,loading=0,false
    function fx.traceStep(cam,now,preview)
        if opt.tracers then
            -- Desktop keeps the existing local sound / attribute fallback only.
            if not cfg.noGameImports and not renderer and not loading and now>=nextTry then
                loading,nextTry=true,now+4
                task.spawn(function()
                    local ok,lib=pcall(module,"ModuleScripts.GunModules.ProjectileRender")
                    if ok then pcall(attach,lib) end
                    loading=false
                end)
            end
            local q=pendingSound or signal
            if q and now-q.at>=(pendingSound and .025 or .1) then
                pendingSound,signal=nil,nil
                if q.cam==cam and q.tool.Parent==me.Character and active(cam,me.Character) and now-q.at<.4 then
                    launch(cam,q.from,q.goal,nil,q.eye)
                end
            end
        else
            if renderer then detach() end
            pendingSound,signal=nil,nil
        end
        if preview and cam then
            if not previewStart then previewStart=now end
            if not previewAt or now>=previewAt then
                local x=math.sin((now-previewStart)*5)*4
                local cf=cam.CFrame
                emit(cam,cf:PointToWorldSpace(V(1.4,-.8,-2.5)),cf:PointToWorldSpace(V(x,.6,-12)),nil,true,true)
                previewAt=now+math.max(.25,opt.traceLife*.65)
            end
        else previewAt,previewStart=nil,nil end
        for i=#trails,1,-1 do
            local t=trails[i]
            local age=(now-t.born)/t.life
            if t.cam~=cam or age>=1 or (t.test and not preview) or (not t.test and not opt.tracers) then
                drop(i)
            else update(t,math.max(0,age),now) end
        end
    end
    on(me.CharacterAdded,listenTo)
    on(me.CharacterRemoving,function() listenTo(nil) end)
    listenTo(me.Character)
    function fx.stopTracers()
        listenTo(nil)
        detach()
    end
end
-- Local winter scenery. No map surfaces, avatar joints or physics flags are edited.
do
    local V,N,A=Vector3.new,CFrame.new,CFrame.Angles
    local pi,sin,cos=math.pi,math.sin,math.cos
    local snow=rgb(246,252,255)
    local cold=rgb(142,217,255)
    local lastWinterAccent
    local function remove(p) if p then p:Destroy() end end
    local function part(parent,cf,size,tint,material,alpha,kind)
        return make(kind or "Part",parent,{Name="Frost",CFrame=cf,Size=size,Color=tint,
            Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,
            Material=material or Enum.Material.SmoothPlastic,Transparency=alpha or 0})
    end
    local function ball(parent,cf,w,h,d,c)
        local p=part(parent,cf,V(w,h,d),c)
        make("SpecialMesh",p,{MeshType=Enum.MeshType.Sphere,Scale=V(1,1,1)})
        return p
    end
    local lightSky
    local function clearSky()
        local s=lightSky
        if not s then return end
        lightSky=nil
        remove(s.root)
        if s.own then remove(s.sky)
        elseif s.sky.Parent==lighting then
            s.sky.StarCount=s.stars
            s.sky.MoonAngularSize=s.moon
            s.sky.CelestialBodiesShown=s.bodies
        end
    end
    local function heavens(cam,t)
        local theme=opt.sky and opt.theme
        if not cam or not (theme=="Aurora" or theme=="Frost Moon" or theme=="Winter Dawn") then
            clearSky() return
        end
        local s=lightSky
        if s and (s.theme~=theme or s.sky.Parent~=lighting or s.cam~=cam) then clearSky() s=nil end
        if not s then
            local prior=lighting:FindFirstChildOfClass("Sky")
            local sky=prior or make("Sky",lighting,{Name="WinterSky"})
            s={sky=sky,theme=theme,cam=cam,own=not prior,stars=sky.StarCount,moon=sky.MoonAngularSize,
                bodies=sky.CelestialBodiesShown,points={},last=-1}
            lightSky=s
            sky.StarCount=theme=="Frost Moon" and 4600 or 2850
            sky.MoonAngularSize=theme=="Frost Moon" and 28 or 17
            sky.CelestialBodiesShown=true
            if theme=="Frost Moon" then return end
            s.root=part(cam,N(cam.CFrame.Position),V(1,1,1),snow,nil,1)
            local dawn=theme=="Winter Dawn"
            local colors=dawn and {rgb(255,128,115),rgb(255,190,102),rgb(231,146,255)}
                or {rgb(60,253,186),rgb(94,201,255),rgb(164,119,255)}
            if unified then colors={unified,snow,unified:Lerp(cs.p[3],.45)} end
            local n=26
            local function color(j)
                local k=(j%n)*3/n
                local i=math.floor(k)
                return colors[1+i]:Lerp(colors[1+(i+1)%3],k-i)
            end
            for j=1,n do s.points[j]=make("Attachment",s.root,{}) end
            for j=1,n do
                for layer=1,3 do
                    local width=layer==1 and 115 or layer==2 and 62 or 21
                    local opacity=layer==1 and .055 or layer==2 and .085 or .133
                    local function alpha(i)
                        local u=i*2*pi/n
                        return 1-opacity*(.87+.24*sin(5*u)+.13*cos(9*u))
                    end
                    make("Beam",s.root,{Attachment0=s.points[j],Attachment1=s.points[j%n+1],
                        Width0=width,Width1=width,FaceCamera=true,Segments=5,CurveSize0=29,CurveSize1=29,LightEmission=.95,LightInfluence=0,
                        Color=ColorSequence.new(color(j-1),color(j)),Transparency=NumberSequence.new(alpha(j-1),alpha(j%n))})
                end
            end
        end
        if not s.root then return end
        s.root.CFrame=N(cam.CFrame.Position)
        if t-s.last<.06 then return end
        s.last=t
        for j,a in ipairs(s.points) do
            local phase=j*2*pi/#s.points
            local r=345+32*sin(phase*4+t*.18)
            local y=198+43*sin(phase*3+t*.34)+18*cos(phase*5-t*.47)
            local slope=(129*cos(phase*3+t*.34)-90*sin(phase*5-t*.47))/r
            a.CFrame=N(cos(phase)*r,y,sin(phase)*r)*A(0,-phase-pi*.5,0)*A(0,0,math.atan(slope))
        end
    end

    local snowfall
    local function clearSnow()
        if snowfall then remove(snowfall.root) snowfall=nil end
    end
    local function blizzard(cam,t)
        local mode=opt.snowfall
        if not cam or not opt.atmosphere or mode=="Off" then clearSnow() return end
        local s=snowfall
        if s and (s.cam~=cam or s.mode~=mode) then clearSnow() s=nil end
        if not s then
            local root=make("Folder",cam,{Name="December"})
            s={cam=cam,root=root,mode=mode,layers={},last=-1}
            snowfall=s
            local scale=mode=="Soft" and .58 or mode=="Storm" and 1.54 or 1
            for j=1,3 do
                local span=({26,54,66})[j]
                local p=part(root,N(cam.CFrame.Position),V(span,2,span),snow,nil,1)
                local haze=j==3
                local speed=({4.5,7.5,2.8})[j]*(mode=="Storm" and 1.5 or 1)
                local size=({.165,.29,6.5})[j]
                local alpha=haze and .944 or j==1 and .12 or .34
                local emitter=make("ParticleEmitter",p,{
                    Texture=haze and "rbxasset://textures/particles/smoke_main.dds" or "rbxasset://textures/particles/sparkles_main.dds",
                    EmissionDirection=Enum.NormalId.Bottom,Rate=0,
                    Speed=NumberRange.new(speed*.8,speed*1.25),Lifetime=NumberRange.new(4.5,6),
                    LightEmission=haze and .07 or .45,LightInfluence=.12,
                    Rotation=NumberRange.new(-180,180),RotSpeed=NumberRange.new(-55,55),
                    SpreadAngle=Vector2.new(13,13),Color=ColorSequence.new(snow,cold),
                    Size=NumberSequence.new(size),Transparency=NumberSequence.new({
                        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.13,alpha),
                        NumberSequenceKeypoint.new(.72,alpha),NumberSequenceKeypoint.new(1,1)})})
                s.layers[j]={p=p,e=emitter,rate=({44,112,6})[j]*scale}
            end
        end
        if t-s.last<.05 then return end
        s.last=t
        local gust=opt.wind*(.82+.26*sin(t*.87)+.13*cos(t*1.9))
        local cf=cam.CFrame
        local ahead=cf.LookVector
        for j,l in ipairs(s.layers) do
            local distance=j==1 and 5 or 12
            local h=j==1 and 10 or j==2 and 17 or 5
            l.p.CFrame=N(cf.Position+V(ahead.X*distance-gust,h,ahead.Z*distance))
            l.e.Acceleration=V(gust*.56,0,.64*sin(.7*t+j))
            l.e.Rate=math.min(190,l.rate*opt.snowRate/100)
        end
    end

    local rim,rimStrength
    local branches,edges={},{}
    local function clearRim()
        remove(rim)
        rim,rimStrength=nil,nil
        branches,edges={},{}
    end
    local function frost()
        if not opt.atmosphere or opt.frost==0 then clearRim() return end
        if rimStrength==opt.frost then return end
        rimStrength=opt.frost
        local amount=opt.frost*.01
        if rim then
            for _,q in ipairs(branches) do q.BackgroundTransparency=1-.84*amount end
            for _,q in ipairs(edges) do q.BackgroundTransparency=1-.52*amount end
            return
        end
        rim=make("Frame",gui,{Name="Hoarfrost",Size=UDim2.fromScale(1,1),
            BackgroundTransparency=1,ClipsDescendants=true,ZIndex=1})

        for i=0,3 do
            local horizontal=i%2==0
            local edge=make("Frame",rim,{BorderSizePixel=0,BackgroundColor3=cold,
                Size=UDim2.fromScale(horizontal and 1 or .09,horizontal and .16 or 1),
                Position=UDim2.fromScale(i==1 and .91 or 0,i==2 and .84 or 0),
                BackgroundTransparency=1-amount*.52})
            edges[#edges+1]=edge
            make("UIGradient",edge,{Rotation=(i+1)*90%360,Transparency=NumberSequence.new(0,1)})
        end
        local function branch(x,y,sx,sy,ax,ay,bx,by,w)
            local dx,dy=sx*(bx-ax),sy*(by-ay)
            local b=tile(rim,0,0,math.sqrt(dx*dx+dy*dy)+1,w,snow)
            branches[#branches+1]=b
            b.AnchorPoint=mid
            b.Position=UDim2.new(x,sx*(ax+bx)/2,y,sy*(ay+by)/2)
            b.Rotation=math.deg(math.atan2(dy,dx))
            b.BackgroundTransparency=1-.84*amount
        end
        for x=0,1 do for y=0,1 do
            local sx,sy=1-2*x,1-2*y
            for j=1,3 do
                local a=j*.34+.12
                local len=j==2 and 86 or 65
                local dx,dy=len*cos(a),len*sin(a)
                branch(x,y,sx,sy,0,0,dx,dy,2)
                for k=1,4 do
                    local z=.16*k
                    for sign=-1,1,2 do
                        local l=(1-z)*len*.43
                        branch(x,y,sx,sy,z*dx,z*dy,z*dx+l*cos(a+sign*.76),z*dy+l*sin(a+sign*.76),1.35)
                    end
                end
            end
        end end
    end

    local garden
    local function clearIce() if garden then remove(garden.root) garden=nil end end
    local function ice(cam,t)
        if not cam or not opt.atmosphere or not opt.ice then clearIce() return end
        if garden and garden.cam~=cam then clearIce() end
        if garden and garden.count~=opt.crystals then
            for i=opt.crystals+1,garden.count do
                if garden.patches[i] then
                    remove(garden.patches[i].model)
                    garden.patches[i]=nil
                end
            end
            garden.count=opt.crystals
        end
        if not garden then
            garden={cam=cam,count=opt.crystals,root=make("Folder",cam,{Name="IceGarden"}),patches={},last=-1,cursor=0}
        end
        local g=garden
        if t-g.last<.115 then return end
        g.last=t
        local pos=cam.CFrame.Position
        local excluded={cam}
        for _,pl in ipairs(players:GetPlayers()) do if pl.Character then table.insert(excluded,pl.Character) end end
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances=excluded
        params.RespectCanCollide=true
        for _=1,3 do
            local i=g.cursor%g.count+1
            g.cursor=i
            local slot=g.patches[i]
            if slot and (not slot.floor.Parent or (slot.pos-pos).Magnitude>54 or (slot.pos-pos).Magnitude<5) then
                remove(slot.model)
                g.patches[i]=nil
                slot=nil
            end
            if not slot then
                local phi=i*2.39996+math.floor(t/6)*.35
                local r=11+(i*17%31)
                local hit=workspace:Raycast(pos+V(cos(phi)*r,3,sin(phi)*r),V(0,-25,0),params)
                if hit and hit.Normal.Y>.94 and hit.Instance:IsA("BasePart") and hit.Instance.Anchored then
                    local model=make("Model",g.root,{Name="Glacier"})
                    g.patches[i]={pos=hit.Position,model=model,floor=hit.Instance}
                    local base=N(hit.Position)*A(0,phi,0)
                    local sz=.55+(i*11%9)*.075
                    local frostPatch=ball(model,base,2.25*sz,.105,1.45*sz,cold)
                    frostPatch.Material=Enum.Material.Ice
                    frostPatch.Transparency=.32
                    for j=-1,1 do
                        local h=sz*(j==0 and 1.44 or .9+.17*j)
                        local stem=base*N(j*sz*.36,0,j*.15)*A(.12*j,.46*j,-.34*j)
                        part(model,stem*N(0,h*.44,0),V(.32*sz,h,.4*sz),j==0 and snow or cold,Enum.Material.Ice,.23,"WedgePart")
                        part(model,stem*N(.075*sz,h*.35,-.045),V(.08*sz,h*.76,.15*sz),cold,Enum.Material.Neon,.43,"WedgePart")
                    end
                end
            end
        end
    end
    -- Hats have their own Style toggle. Only the local hat follows Third Person.
    local hats={}
    local function dropHat(pl)
        local hat=hats[pl]
        if hat then remove(hat.model) hats[pl]=nil end
    end
    local function clearHats() for pl in pairs(hats) do dropHat(pl) end end
    local function dress(pl,head,cam,skin)
        local model=make("Model",nil,{Name="WinterHat"})
        local h={model=model,head=head,shape=opt.hatShape,color=opt.hatColor,size=opt.hatSize,skin=skin,parts={}}
        hats[pl]=h
        local c=unified or palette[h.color] or orange
        local scale=opt.hatSize/100*(skin and 1.24 or 1)
        local function puff(x,y,z,w,d,l,tint,tilt)
            local p=ball(model,N(x*scale,y*scale,z*scale)*A(0,0,tilt or 0),w*scale,d*scale,l*scale,tint)
            h.parts[#h.parts+1]=p
        end
        if h.shape=="Beanie" then
            puff(0,.26,0,1.68,1.29,1.54,c)
            puff(0,.99,0,.46,.44,.46,snow)
            puff(0,.42,0,1.68,.18,1.53,c:Lerp(snow,.35))
        elseif h.shape=="Elf" then
            for i=0,6 do
                local z=i/6
                local w=1.67-1.36*z
                puff(-.53*z*z,.2+1.13*z,0,w,.55-z*.26,w*.91,i%2==0 and c or snow,z*.56)
            end
            puff(-.66,1.52,0,.34,.34,.34,unified or gold)
        else
            puff(0,.238,0,1.67,.964,1.47,c)
            puff(.14,.553,0,1.25,.787,1.14,c,.3)
            puff(.48,.742,0,1.104,.52,.74,c,-.13)
            puff(.856,.514,.038,.474,.799,.552,c,.42)
            puff(.986,.186,.057,.517,.52,.52,snow)
        end
        puff(0,.027,0,1.83,.42,1.63,snow)
        for j=1,9 do
            local a=j*pi*2/9
            puff(.716*sin(a),.016,.629*cos(a),.426,.4,.416,snow)
        end
        model.WorldPivot=N()
        model.Parent=cam
        return h
    end
    local function headwear(cam)
        if not cam or not opt.hats then clearHats() return end
        local keep={}
        local pos=cam.CFrame.Position
        for _,pl in ipairs(players:GetPlayers()) do
            local self=pl==me
            local show=self and opt.third and opt.hatWho~="Others" and savedCam==cam and shoulder.fade<.99
                or not self and opt.hatWho~="Self"
            local head=show and pl.Character and pl.Character:FindFirstChild("Head")
            if head and head:IsA("BasePart") and (self or (head.Position-pos).Magnitude<=140 and head.Transparency<1 and head.LocalTransparencyModifier<1) then
                local h=hats[pl]
                local skin=self and opt.skin and opt.skinName or false
                if h and (h.head~=head or h.shape~=opt.hatShape or h.size~=opt.hatSize or h.color~=opt.hatColor
                    or h.model.Parent~=cam or h.skin~=skin) then dropHat(pl) h=nil end
                h=h or dress(pl,head,cam,skin)
                keep[pl]=true
                local height=skin and .856 or .51
                if skin=="Котокрол" then height=1.01 elseif skin=="Capybara" then height=1.39 end
                h.model:PivotTo(head.CFrame*N(0,height+opt.hatLift,0))
                local fade=self and shoulder.fade or head.LocalTransparencyModifier
                if h.fade~=fade then
                    for _,p in ipairs(h.parts) do p.LocalTransparencyModifier=fade end
                    h.fade=fade
                end
            end
        end
        for pl in pairs(hats) do if not keep[pl] then dropHat(pl) end end
    end
    local retry={}
    local function update(f,clean,cam,t)
        if retry[f] and t<retry[f] then return end
        local ok,err=pcall(f,cam,t)
        if not ok then
            if not retry[f] then warn("Monday winter",err) end
            retry[f]=t+3
            pcall(clean)
        end
    end
    function fx.clearWinter()
        clearHats() clearSnow() clearIce() clearRim() clearSky()
    end
    function fx.winterFrame()
        if dead then return end
        local cam,t=workspace.CurrentCamera,os.clock()
        if unified~=lastWinterAccent then
            fx.clearWinter()
            lastWinterAccent=unified
            cold=unified or rgb(142,217,255)
            snow=unified and unified:Lerp(rgb(246,252,255),.76) or rgb(246,252,255)
        end
        if opt.sky or lightSky then update(heavens,clearSky,cam,t) end
        if opt.atmosphere or snowfall or garden or rim then
            update(blizzard,clearSnow,cam,t)
            update(frost,clearRim,cam,t)
            update(ice,clearIce,cam,t)
        end
        if opt.hats or next(hats) then update(headwear,clearHats,cam,t) end
    end
end
-- Local costumes for the place's six-part avatars. Each decoration follows
-- the corresponding existing limb. No extra Humanoid, constraints or tools.
do
    local V,N,A=Vector3.new,CFrame.new,CFrame.Angles
    local pi=math.pi
    local parts={"Torso","Head","Left Arm","Right Arm","Left Leg","Right Leg"}
    local rest={N(),N(0,1.5,0),N(-1.5,0,0),N(1.5,0,0),N(-.5,-2,0),N(.5,-2,0)}
    local function color(n)
        return rgb(math.floor(n/65536),math.floor(n/256)%256,n%256)
    end
    local black,snow,cream,pink=color(0x131621),color(0xFAF9F5),color(0xFCE8CC),color(0xEE9C9E)
    local accents={Gold=color(0xFFB438),Ice=color(0x61DEFA),Rose=color(0xFA668B)}
    -- Coat, muzzle, eye, contour and the shape of the ears.
    local styles={
        ["Котокрол"]={0xA6ACB9,0xF8F6F0,0x839EC6,"bunny"},
        ["Big Floppa"]={0xBA7446,0xFBE6C7,0xACBD87,"caracal"},
        Maxwell={0x24242D,0xFFFAF1,0xCFD66C,"cat"},
        Doge={0xDF9A50,0xF9E5C5,0x79452B,"shiba"},
        Cheems={0xDEA958,0xFFF0C9,0x6B4526,"shiba"},
        Bingus={0xDDABA6,0xF3CCC4,0x91BEB4,"sphynx"},
        ["OIIA Cat"]={0x877A70,0xDACBB9,0xB5B275,"tabby"},
        ["Pop Cat"]={0xFFFAED,0xFFFFFF,0x97B692,"cat"},
        ["Keyboard Cat"]={0xDA8942,0xFFE3B9,0xBDC77C,"tabby"},
        ["Grumpy Cat"]={0xE8DACA,0xFFF7E9,0x83C3E9,"cat"},
        Jinx={0x21212D,0x292938,0xE8D55F,"cat"},
        Smudge={0xF0EDE5,0xFFFFFF,0xA6BC7B,"cat"},
        Walter={0xF2EDE5,0xFFFDFA,0x5B4834,"bull"},
        Gabe={0xF2E5D3,0xFFF8F0,0x533825,"spitz"},
        Pedro={0x827F80,0xF7F1E7,0x764826,"raccoon"},
        ["Moo Deng"]={0x7D757F,0xD3979A,0x573D44,"hippo"},
        Pesto={0x5D483C,0x44322C,0x3B2926,"penguin"},
        Niko={0xA0A3A7,0xD9D7CF,0x302D2D,"seal"},
        Capybara={0xAA7349,0x815031,0x6D4526,"capy"},
        Punch={0x95644B,0xEDAB8E,0x724026,"monkey"}
    }
    local function build(rig)
        local name=opt.skinName
        local def=styles[name] or styles["Котокрол"]
        local fur,bib,iris,kind=color(def[1]),color(def[2]),color(def[3]),def[4]
        local shade=fur:Lerp(black,.34)
        local light=fur:Lerp(snow,.2)
        local socks=name=="Maxwell" or name=="Котокрол" or kind=="shiba"
        local shirt=name=="Keyboard Cat" and color(0x72BBE6)
        local flipper=kind=="seal" or kind=="penguin"
        local hefty=kind=="hippo" or flipper or name=="Cheems" or name=="OIIA Cat"
        local enamel=Enum.Material.SmoothPlastic
        local model=Instance.new("Model")
        model.Name="MondayCostume"
        rig.model,rig.objects,rig.localCF,rig.frames,rig.links=model,{},{},{},{}
        local bone=1
        local function add(shape,c,x,y,z,w,h,d,rz,rx,ry,m)
            local p=Instance.new(shape=="w" and "WedgePart" or "Part")
            p.Name=parts[bone]
            p.Anchored=true
            p.CastShadow=false
            p.CanCollide=false
            p.CanQuery=false
            p.CanTouch=false
            p.Color=c
            p.Material=m or enamel
            p.Size=V(w,h,d)
            if shape=="o" then
                local mesh=Instance.new("SpecialMesh")
                mesh.MeshType=Enum.MeshType.Sphere
                mesh.Scale=V(1,1,1)
                mesh.Parent=p
            elseif shape=="c" then p.Shape=Enum.PartType.Cylinder end
            local cf=N(x,y,z)*A(rx or 0,ry or 0,rz or 0)
            local i=#rig.objects+1
            rig.objects[i],rig.localCF[i],rig.links[i]=p,cf,bone
            p.CFrame=rest[bone]*cf
            p.Parent=model
            return p
        end
        local function box(...)return add("b",...)end
        local function oval(...)return add("o",...)end
        local function coin(c,x,y,z,size,d,m)
            return add("c",c,x,y,z,d,size,size,0,0,pi/2,m)
        end
        local function disk(c,x,y,z,size,h)
            return add("c",c,x,y,z,h,size,size,pi/2)
        end
        local function stripe(c,x,y,z,w,h,d,a)
            oval(c,x,y,z,w,h,d,a or 0)
        end
        local function furball(c,x,y,z,size)
            oval(c,x,y,z,size,size,size)
        end
        local function curl(c,scale)
            for i=0,8 do
                local a=i*.48
                local r=(.61-.029*i)*scale
                oval(i>5 and bib or c,math.sin(a)*r,-.23-math.cos(a)*r,.706+.337*math.min(1,i/2)+(hefty and .16 or 0),.725*scale,.514*scale,.554*scale,a)
            end
        end
        -- The torso and paw pads follow the original pose, including jumps.
        local width=hefty and 2.56 or 2.17
        local depth=hefty and 1.94 or 1.59
        local coat=shirt or fur
        oval(coat,0,-.02,0,width,2.49,depth)
        oval(coat,0,.55,0,2.04,1.59,1.54)
        if not shirt and kind~="penguin" and kind~="capy" then
            oval(bib,0,.02,-depth*.337,1.47,2.126,depth*.406)
        end
        if opt.skinTail then
            if kind=="bunny" then
                furball(snow,0,-.62,.935,.888)
                for j=0,4 do
                    local a=j*pi*.4
                    furball(j%2==0 and bib or snow,.235*math.sin(a),-.62+.244*math.cos(a),1.12,.41)
                end
            elseif kind=="shiba" or kind=="spitz" then curl(fur,1)
            elseif kind=="raccoon" or kind=="tabby" or kind=="cat" or kind=="monkey"
                or kind=="sphynx" or kind=="caracal" or kind=="bull" then
                local length=kind=="caracal" and 10 or 14
                for i=0,length do
                    local a=i/length
                    local x=math.sin(a*2.96)*.78
                    local y=-.815+1.417*a
                    local col=fur
                    if kind=="raccoon" then col=i%4<2 and black or light
                    elseif kind=="tabby" then col=i%4<2 and shade or fur
                    elseif kind=="caracal" and a>=.76 then col=black
                    elseif name=="Grumpy Cat" then col=color(0x5C433A)
                    elseif kind=="monkey" then col=shade end
                    local d=kind=="raccoon" and .64 or kind=="sphynx" and .195 or .361
                    local tangent=-math.atan(2.309*math.cos(a*2.96)/1.417)
                    d=d*(1-.21*a)
                    oval(col,x,y,.59+.56*math.min(1,a*2.6)+(hefty and .16 or 0),
                        d,d+.275,d+.052,tangent)
                end
            elseif flipper then
                for s=-1,1,2 do oval(shade,s*.29,-.889,.74,.522,.38,.965,0,.4,s*.54) end
            elseif kind=="hippo" then oval(shade,0,-.678,.885,.19,.55,.17,.134) end
        end
        if kind=="tabby" or kind=="bunny" then
            for i=-1,1 do
                for s=-1,1,2 do
                    stripe(shade,s*.554,i*.373+.042,depth*.418,.705,.104,.162,s*.32)
                end
            end
        elseif kind=="seal" then
            for i=1,8 do
                oval(shade,.62*math.sin(i*3.65),.071+.62*math.cos(i*1.42),.879,.173,.137,.122)
            end
        end
        local accent=opt.skinAccent~="Off" and (unified or accents[opt.skinAccent])
        if accent then
            oval(accent,0,.907,0,2.074,.336,1.775)
            coin(accent,0,.682,-.873,.327,.106,Enum.Material.Metal)
            coin(cream,0,.689,-.934,.147,.051)
            box(accent,0,.89,.878,.328,.271,.077)
        end
        for s=-1,1,2 do
            bone=s<0 and 3 or 4
            local arm=shirt or (kind=="raccoon" and shade or fur)
            oval(arm,-s*.093,.099,0,flipper and .88 or 1.085,2.042,flipper and 1.193 or 1.049)
            if shirt then
                oval(shirt,-s*.093,.479,0,1.163,1.333,1.125)
                oval(fur,-s*.065,-.519,0,.988,.932,.901)
            end
            local paw=socks and bib or kind=="raccoon" and black or kind=="monkey" and bib or fur
            if not flipper then
                oval(paw,0,-.785,-.047,.909,.687,.99)
                for j=-1,1 do oval(paw,j*.222,-.871,-.34,.355,.389,.462) end
                oval(kind=="hippo" and shade or pink,0,-1.111,-.087,.382,.079,.364)
            end
            bone=s<0 and 5 or 6
            local foot=kind=="penguin" and black or paw
            oval(fur,0,.105,0,1.026,2.08,1.144)
            oval(foot,0,-.684,-.177,1.022,.711,1.335)
            for j=-1,1 do
                oval(foot,j*.255,-.735,-.625,.425,.491,.627)
                if kind=="hippo" or kind=="penguin" then oval(shade,j*.255,-.817,-.936,.161,.214,.137) end
            end
            if kind=="tabby" then oval(shade,0,-.355,.426,.726,.102,.227) end
        end
        bone=2
        local dark=color(0x503731)
        local headW=kind=="bull" and 1.941 or kind=="caracal" and 2.03 or 2.244
        local headH=kind=="bull" and 2.11 or kind=="bunny" and 1.942 or 1.863
        local eyeX,eyeY,eyeZ,eyeD=.435,.126,-.856,.384
        local dog=kind=="shiba" or kind=="spitz" or kind=="bull"
        local grumpy=name=="Grumpy Cat"
        local pop=name=="Pop Cat"
        oval(fur,0,.06,0,headW,headH,1.904)
        if kind=="bunny" then
            for s=-1,1,2 do
                oval(fur,s*.477,1.323,.076,.66,1.856,.604,-s*.198)
                oval(pink,s*.48,1.367,-.112,.391,1.494,.329,-s*.198)
                oval(bib,s*.699,-.195,-.443,.875,.648,.744)
            end
            eyeD=.515
        elseif kind=="hippo" then
            eyeX,eyeY,eyeZ,eyeD=.627,.292,-.777,.242
            for s=-1,1,2 do
                oval(fur,s*.862,.759,.106,.425,.529,.342,-s*.55)
                oval(pink,s*.865,.775,-.013,.238,.316,.153,-s*.55)
                oval(fur,s*.638,.287,-.623,.433,.434,.361)
                oval(pink,s*.822,-.063,-.604,.448,.235,.232)
            end
        elseif kind=="monkey" or kind=="capy" or kind=="raccoon" then
            for s=-1,1,2 do
                local x=kind=="monkey" and 1.016 or .778
                local y=kind=="monkey" and .144 or .714
                oval(fur,s*x,y,0,.65,.642,.394)
                oval(kind=="monkey" and bib or shade,s*x,y,-.137,.411,.433,.201)
                if kind=="monkey" then oval(bib,s*.323,.102,-.709,.983,1.076,.528) end
                if kind=="raccoon" then
                    oval(bib,s*.519,.107,-.722,1.183,.87,.341,-s*.442)
                    oval(black,s*.535,.048,-.871,1.014,.576,.243,-s*.413)
                end
            end
            if kind=="capy" then
                eyeX,eyeY,eyeZ,eyeD=.65,.09,-.796,.164
                oval(color(0xFF861F),0,1.124,0,.815,.674,.809)
                oval(color(0x528F39),.139,1.46,0,.452,.131,.245,.278)
            elseif kind=="monkey" then eyeZ=-.979 eyeD=.467
            else eyeZ=-1 eyeD=.316 end
        elseif kind=="penguin" then
            eyeX,eyeY,eyeZ,eyeD=.561,.161,-.808,.251
            for j=-2,2 do oval(shade,j*.266,.862-.04*math.abs(j),0,.292,.398,.493,-j*.161) end
        elseif kind=="seal" then
            eyeX,eyeY,eyeD=.524,.148,.284
            for s=-1,1,2 do oval(bib,s*.224,-.23,-.861,.723,.626,.514)end
        else
            local h=kind=="caracal" and 1.244 or kind=="sphynx" and 1.342 or kind=="bull" and 1.043 or .867
            for s=-1,1,2 do
                local ear=grumpy and dark or pop and color(0xAE7650) or fur
                local tilt=kind=="caracal" and -.401 or kind=="sphynx" and -.52 or -.254
                if name=="Jinx" then tilt=-.94 end
                local x,y=s*(kind=="sphynx" and .927 or .756),.677
                oval(ear,x,y,.067,.773,h,.62,s*tilt)
                oval(pink:Lerp(fur,.12),x,y+.014,-.103,.544,h*.735,.345,s*tilt)
                oval(ear,x-s*math.sin(tilt)*h*.371,y+h*.356,.041,.402,.55*h,.387,s*tilt)
                if kind=="caracal" then
                    oval(black,s*.981,1.184,.101,.31,.64,.391,s*tilt)
                    for j=1,3 do oval(black,s*(1.03+j*.042),1.572,0,.061,.733-j*.056,.097,-s*(.161+j*.094)) end
                    box(black,s*.746,-.038,-.754,.072,.484,.046,-s*.812)
                end
                if grumpy then oval(dark,s*.503,.138,-.736,.773,.869,.458,-s*.414) eyeZ=-.964 end
                if pop then oval(ear,s*.751,.468,.252,.796,.734,.982) end
                if kind=="shiba" then oval(cream,s*.458,.396,-.781,.334,.134,.154,s*.13) end
                if kind=="spitz" then
                    for j=1,5 do oval(snow,s*(.82+.185*math.sin(j*.75)),.887-j*.302,-.128,.52,.69,.78,s*.357) end
                end
            end
            if kind=="sphynx" or kind=="tabby" then
                for j=-1,1 do oval(shade,j*.214,.667,-.689,.085,.501,.128,-j*.38,-.601)end
                for j=-2,2 do stripe(shade,j*.29,.44,.761-.034*j*j,.114,.764,.211,-j*.254)end
            end
            if name=="Jinx" then eyeD=.617 eyeZ=-.868 end
            if name=="Maxwell" then
                oval(bib,0,-.284,-.892,.583,.791,.23)
                oval(bib,0,-.525,-.714,1.246,.73,.319)
            end
            if name=="Cheems" then eyeD=.24 eyeY=.084
            elseif name=="Doge" then eyeD=.304
            elseif kind=="bull" then eyeD=.16 eyeX=.612 eyeZ=-.754
            elseif kind=="caracal" then eyeD=.327 eyeX=.514 end
        end
        for s=-1,1,2 do
            local x=s*eyeX
            local shift=name=="Doge" and -.049 or 0
            if name=="Cheems" or name=="Smudge" or kind=="capy" then
                oval(black,x,eyeY,eyeZ,.291,.091,.122,-s*.19)
            else
                oval(black,x,eyeY,eyeZ,eyeD*1.086,eyeD*1.032,.151)
                oval(iris,x,eyeY,eyeZ-.042,eyeD*.976,eyeD*.941,.132)
                oval(black,x+shift,eyeY,eyeZ-.092,eyeD*.661,eyeD*.811,.122)
                local glint=eyeD*.228
                furball(snow,x+shift-eyeD*.149,eyeY+eyeD*.182,eyeZ-.151,glint)
                if grumpy then box(dark,x,eyeY+.142,eyeZ-.116,.446,.119,.095,s*.374)end
            end
        end
        if kind=="hippo" then
            oval(black,0,-.484,-.884,1.7,.785,.722)
            oval(pink,0,-.683,-1.036,1.29,.336,.634)
            oval(bib,0,-.165,-1.096,1.72,.64,.756)
            for s=-1,1,2 do oval(shade,s*.43,-.073,-1.401,.213,.172,.122)end
        elseif kind=="penguin" then
            oval(black,0,-.124,-1.097,.522,.458,.977)
            oval(color(0xD89950),0,-.258,-1.29,.426,.113,.621)
        elseif kind=="capy" or kind=="bull" then
            oval(kind=="bull" and snow or bib,0,-.283,-.842,1.298,1.117,1.124)
            oval(black,0,-.185,-1.36,kind=="bull" and .749 or .478,.392,.254)
            for s=-1,1,2 do oval(shade,s*.172,-.133,-1.486,.102,.066,.064)end
        elseif kind=="monkey" then
            oval(bib,0,-.364,-.961,1.071,.72,.417)
            for s=-1,1,2 do oval(dark,s*.052,-.177,-1.158,.066,.078,.054)end
            oval(dark,0,-.481,-1.16,.175,.141,.075)
        elseif pop then
            oval(black,0,-.443,-.951,1.102,.943,.35)
            oval(color(0xED8489),0,-.715,-1.068,.653,.281,.114)
            oval(pink,0,.004,-1.041,.161,.108,.092)
        elseif dog then
            oval(bib,0,-.32,-.807,1.511,.82,.651)
            oval(black,0,-.411,-1.114,.537,.231,.134)
            if kind=="spitz" then oval(pink,0,-.54,-1.164,.262,.298,.101)end
            oval(black,0,-.125,-1.117,.397,.235,.186)
        else
            local z=kind=="seal" and -1.065 or name=="Maxwell" and -1.027 or -.952
            for s=-1,1,2 do
                oval(bib,s*.176,-.224,z,.504,.389,.299)
                for j=1,3 do
                    box(name=="Jinx" and light or shade,s*.649,-.226-j*.085,z-.069,.66,.022,.025,-s*(j-2)*.157)
                end
                if grumpy or name=="Smudge" then box(black,s*.117,-.377,z-.158,.299,.057,.052,-s*.456)end
            end
            oval(kind=="seal" and black or kind=="caracal" and black or pink,0,-.11,z-.163,.212,.128,.096)
            if name=="Smudge" then oval(dark,0,-.427,z-.129,.392,.182,.116)end
        end
        model.WorldPivot=N()
    end
    local live,sampleRig={},{}
    local function discard(rig)
        if rig.model then rig.model:Destroy() end
        table.clear(rig)
    end
    local function ensure(rig,parent)
        if rig.model and (rig.name~=opt.skinName or rig.accent~=opt.skinAccent or rig.tint~=unified or rig.tail~=opt.skinTail
            or rig.model.Parent~=parent) then discard(rig) end
        if not rig.model then
            build(rig)
            rig.name,rig.accent,rig.tail=opt.skinName,opt.skinAccent,opt.skinTail
            rig.tint=unified
            rig.started=os.clock()
            rig.model.Parent=parent
        end
    end
    local function preview()
        local ui=fx.skinPreview
        if not ui or not panel.Visible or menu~=style or not ui.page.Visible then
            if sampleRig.model then discard(sampleRig) end
            return
        end
        ensure(sampleRig,ui.viewport)
        local t=os.clock()-sampleRig.started
        local yaw=opt.skinSpin and math.max(0,t-.85)*.94 or 0
        local y=opt.skinName=="Котокрол" and .41 or .11
        ui.camera.CFrame=CFrame.lookAt(V(math.sin(yaw)*12.64,y+.47,-math.cos(yaw)*12.64),V(0,y,0))
    end
    local targets={}
    local function fit(char)
        if not opt.skin or not opt.third or not char or not savedCam or savedCam~=workspace.CurrentCamera or dead then
            if live.model then discard(live) end
            return
        end
        for i,name in ipairs(parts) do
            local p=char:FindFirstChild(name)
            if not p or not p:IsA("BasePart") then discard(live) return end
            targets[i]=p.CFrame
        end
        ensure(live,savedCam)
        local fade=shoulder.fade
        for i,p in ipairs(live.objects) do
            live.frames[i]=targets[live.links[i]]*live.localCF[i]
            if fade~=live.fade then p.LocalTransparencyModifier=fade end
        end
        live.fade=fade
        workspace:BulkMoveTo(live.objects,live.frames,Enum.BulkMoveMode.FireCFrameChanged)
        -- Hide only the native appearance. Keep tools and viewmodel decisions intact.
        for _,p in ipairs(char:GetChildren()) do
            if p:IsA("BasePart") then
                if p.LocalTransparencyModifier~=1 then
                    if transparency[p]==nil then transparency[p]=p.LocalTransparencyModifier end
                    p.LocalTransparencyModifier=1
                end
                if p.Name=="Head" then show(p,1) end
            elseif p:IsA("Accessory") then show(p,1) end
        end
    end
    local warned=false
    local function runSkin(f,rig,arg)
        if rig.retry and os.clock()<rig.retry then return end
        local ok,err=pcall(f,arg)
        if not ok then
            discard(rig)
            rig.retry=os.clock()+1
            if not warned then warn("Monday Skin",err) warned=true end
        end
    end
    function fx.skinFrame(char)
        if dead then return end
        if sampleRig.model or (fx.skinPreview and menu==style and fx.skinPreview.page.Visible and panel.Visible) then
            runSkin(preview,sampleRig)
        end
        if opt.skin or live.model then runSkin(fit,live,char) end
    end
    function fx.clearSkin()
        discard(live)
        discard(sampleRig)
    end
end
-- Reticle geometry is rebuilt only on a style change.
local function installOptics()
    local function buildSight(parent)
        parent:ClearAllChildren()
        local style,l,g,w=opt.reticle,opt.length,opt.gap,opt.weight
        local color=unified or palette[opt.crossColor]
        local function stroke(x,y,s,h,angle,ring)
            local p=tile(parent,x,y,s,h,color)
            p.AnchorPoint=mid
            p.Rotation=angle
            if ring then
                p.BackgroundTransparency=1
                make("UIStroke",p,{Thickness=w,Color=color})
            elseif opt.border then
                make("UIStroke",p,{Thickness=1,Color=ink,Transparency=.14})
            end
            return p
        end
        local function line(x,y,u,v)
            local dx,dy=u-x,v-y
            stroke((x+u)*.5,(y+v)*.5,math.sqrt(dx*dx+dy*dy)+w,w,math.deg(math.atan2(dy,dx)))
        end
        local function dot() stroke(0,0,w+1,w+1,0) end
        local function ring(r)
            if opt.border then
                for _,radius in ipairs({r-1,r+w}) do
                    local p=tile(parent,0,0,2*radius,2*radius,ink)
                    p.AnchorPoint=mid
                    p.BackgroundTransparency=1
                    make("UIStroke",p,{Thickness=1,Color=ink})
                end
            end
            stroke(0,0,2*r,2*r,0,true)
        end
        local function spokes(n,start,inner,outer)
            for j=0,n-1 do
                local a=math.rad(start+j*360/n)
                local x,y=math.cos(a),math.sin(a)
                line(x*inner,y*inner,x*outer,y*outer)
            end
        end
        local r=l+g
        if style=="Dot" then stroke(0,0,w+math.ceil(l/3),w+math.ceil(l/3),0)
        elseif style=="Plus" then line(-r,0,r,0) line(0,-r,0,r)
        elseif style=="X" then spokes(4,45,g,r)
        elseif style=="T" or style=="Inverted T" then
            spokes(2,0,g,r)
            spokes(1,style=="T" and 90 or -90,g,r)
        elseif style=="Ring" or style=="Bullseye" then
            ring(r)
            if style=="Bullseye" then dot() end
        elseif style=="Scope" then
            ring(r)
            spokes(4,0,g,r+w+2)
            dot()
        elseif style=="Chevron" or style=="Double V" then
            for j=1,(style=="Chevron" and 1 or 2) do
                local y=(j-1)*(g+w+2)
                line(-l,y+l,0,y) line(0,y,l,y+l)
            end
        elseif style=="Diamond" or style=="Hexagon" then
            local n=style=="Diamond" and 4 or 6
            for j=1,n do
                local a,b=(j-1)*2*math.pi/n,j*2*math.pi/n
                line(r*math.cos(a),r*math.sin(a),r*math.cos(b),r*math.sin(b))
            end
        elseif style=="Box" or style=="Corners" or style=="Brackets" then
            for _,x in ipairs({-r,r}) do
                for _,y in ipairs({-r,r}) do
                    line(x,y,style=="Box" and 0 or x*.5,y)
                    line(x,y,x,style=="Corners" and y*.5 or 0)
                end
            end
        elseif style=="Star" then spokes(8,0,g,r)
        elseif style=="Triad" then spokes(3,-90,g,r) dot()
        elseif style=="Wings" then
            line(-r,-l*.5,-g,0) line(g,0,r,-l*.5) dot()
        else
            spokes(4,0,g,r)
            if style=="Cross Dot" then dot() end
        end
    end
    local sight=make("Frame",gui,{Name="MondayReticle",Size=px(0,0),ZIndex=2,BackgroundTransparency=1,Visible=false})
    local styleKey,mask,hudRef,scope,aiming
    -- GunHud.SetAiming owns Scope.Visible and the reticle fade. Only mask
    -- its drawing, leaving the scoped state, FOV and CodeCrosshair untouched.
    local scopeMask
    local function maskScope(target)
        if scopeMask and (not target or scopeMask.Parent~=target) then
            scopeMask:Destroy()
            scopeMask=nil
        end
        if target and not scopeMask then
            scopeMask=make("UIScale",target,{Name="MondayScopeMask",Scale=0})
        end
    end
    local function unmask()
        if mask then mask:Destroy() mask=nil end
    end
    local function reticle(live,overlay)
        local show=live and opt.cross and overlay and overlay.Enabled
        local screen=show and overlay:FindFirstChild("ScreenSize")
        local native=screen and screen:FindFirstChild("CodeCrosshair")
        if native and not native:IsA("GuiObject") then native=nil end
        if mask and (not native or mask.Parent~=native) then unmask() end
        -- Preserve native visibility decisions, including CrossWhileScoped.
        if native and not mask then mask=make("UIScale",native,{Scale=0}) end
        sight.Visible=show and (not native or native.Visible) and (not screen or screen.Visible) or false
        if sight.Visible then sight.Position=ringPosition() end
        if sight.Visible or (panel.Visible and menu==views.Crosshair.tab and views.Crosshair.frame.Visible) then
            local key=table.concat({opt.reticle,unified and opt.guiTheme or opt.crossColor,opt.length,opt.gap,opt.weight,tostring(opt.border)},"/")
            if key~=styleKey then
                buildSight(sight)
                buildSight(sample)
                styleKey=key
            end
        end
    end
    task.spawn(function()
        -- Desktop already has the live scope UI. Avoid reinitialising game input modules.
        if cfg.noGameImports then return end
        local ok,bus=pcall(module,cfg.signals)
        if not dead and ok and type(bus)=="table" and type(bus.Connect)=="function" then
            local link=bus.Connect("AimStateChanged",function(v) aiming=v==true end)
            if link then table.insert(connections,link) end
        end
    end)
    local fcam,original,applied
    local function cameraFov(cam,enabled)
        if fcam and (not enabled or fcam~=cam) then
            if fcam.Parent and fcam.FieldOfView==applied then fcam.FieldOfView=original end
            fcam=nil
        end
        if not enabled then return end
        if not fcam or cam.FieldOfView~=applied then original=cam.FieldOfView end
        fcam=cam
        if cam.FieldOfView~=opt.screenFov then cam.FieldOfView=opt.screenFov end
        applied=cam.FieldOfView
    end
    local part,basePose,appliedPose
    local function removeOffset()
        if part and part.Parent and part.CFrame==appliedPose then part.CFrame=basePose end
        part=nil
    end
    local function hands(cam,vm)
        local root=vm and vm:IsA("Model") and vm.PrimaryPart
        if not root or not root.Parent then return end
        local offset=cam.CFrame:VectorToWorldSpace(Vector3.new(opt.horiz,opt.vert,-opt.depth)*vm:GetScale())
        part,basePose=root,root.CFrame
        root.CFrame=(basePose+offset)*CFrame.Angles(0,0,math.rad(opt.roll))
        appliedPose=root.CFrame
    end
    -- First person uses a separate rig, so keep a bounded visual offset on that rig.
    -- The full angle is read from the character, never applied to the camera.
    local posedChar,bodyYaw,bodyPitch
    local function firstPose(cam,vm,withHands)
        if not vm or not vm:IsA("Model") or not vm.PrimaryPart then return end
        if withHands then hands(cam,vm)
        else part=vm.PrimaryPart basePose=part.CFrame end
        local yaw=bodyYaw
        local pitch=opt.pitchMode=="Natural" and 0 or bodyPitch
        local side=math.sin(yaw)
        local back=(1-math.cos(yaw))*.5
        local shift=Vector3.new(.16*side,.15*back,-.12*back)*vm:GetScale()
        local rotation=CFrame.Angles(pitch*.24,side*.32,back*.38-side*.16)
        local basis=cam.CFrame.Rotation
        local cf=part.CFrame
        part.CFrame=CFrame.new(cf.Position+basis:VectorToWorldSpace(shift))*basis*rotation*basis:Inverse()*cf.Rotation
        appliedPose=part.CFrame
    end
    local function renderHands(cam,scoped)
        local useHands=opt.hands and not (opt.keepHands and scoped)
        if opt.anti and posedChar==me.Character and opt.fpPose and not scoped then
            firstPose(cam,workspace:FindFirstChild(cfg.view),useHands)
        elseif useHands then hands(cam,workspace:FindFirstChild(cfg.view)) end
    end
    local function updateView()
        if dead then return end
        local cam=workspace.CurrentCamera
        local live=(opt.customFov or opt.hands or opt.cross or opt.anti or opt.dynamic or opt.customHand) and active(cam,me.Character)
        local hide=opt.noRender and opt.hideScope
        local overlay=(live or hide) and pg:FindFirstChild("GunOverlay")
        if overlay~=hudRef or (overlay and (not scope or not scope:IsDescendantOf(overlay))) then
            hudRef=overlay
            scope=overlay and overlay:FindFirstChild("Scope",true)
            if scope and not scope:IsA("GuiObject") then scope=nil end
        end
        local scoped=aiming or (scope and scope.Parent and scope.Visible)
        maskScope(hide and overlay and overlay.Enabled and scope and scope.Visible and scope or nil)
        fx.scoped=scoped==true
        cameraFov(cam,live and opt.customFov and not (opt.keepScope and scoped))
        if live and not opt.third then renderHands(cam,scoped) end
        reticle(live,overlay)
    end
    run:BindToRenderStep(token.."ResetHands",Enum.RenderPriority.Camera.Value-1,removeOffset)
    run:BindToRenderStep(token.."Optics",Enum.RenderPriority.Camera.Value+2,updateView)
    -- Body yaw uses the same AlignOrientation as Client.Camera.JitterFix.
    -- Pitch is a local pose on the R6 joints used by CharacterPoser.
    local lastTick,randomYaw,phase=nil,0,0
    local pattern={0,0,1,1,0,-1,-1,0}
    local function angles(t,moving)
        local mode=opt.yawMode
        local tick=math.floor(t*2)
        local sign=tick%2==0 and 1 or -1
        local y=180
        if mode=="HvH" then
            -- A held rear stance at rest, short alternating turns while moving.
            local step=math.floor(t*2)%8+1
            local n=moving and sign or pattern[step]
            y=180+opt.swing*n
        elseif mode=="3-Way" then y=180+opt.swing*((tick%3)-1)
        elseif mode=="Static" then y=0
        elseif mode=="Jitter" then y=180+opt.swing*sign
        elseif mode=="Spin" then y=t*360
        elseif mode=="Sway" then y=180+opt.swing*math.sin(2*math.pi*t)
        elseif mode=="Switch" then y=90*sign
        elseif mode=="Random" then
            if tick~=lastTick then randomYaw=math.random()*2-1 lastTick=tick end
            y=180+randomYaw*opt.swing
        end
        local p=opt.pitchMode
        local tilt=p=="Down" and (mode=="HvH" and -78 or -68) or p=="Up" and 54 or p=="Jitter" and 48*sign or 0
        return math.rad((y+opt.yawOffset)%360),math.rad(tilt)
    end
    -- CharacterPoser uses one integer degree value for the local player's standard
    -- weapon pose. No acknowledgement is available from this one-way event.
    local channel,lastSent,lastNative,lastOwner,lastTime=nil,nil,nil,nil,-math.huge
    local function poseEvent()
        if channel and channel.Parent then return channel end
        local folder=game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        local e=folder and folder:FindFirstChild("AimPitch")
        if e and (e:IsA("RemoteEvent") or e:IsA("UnreliableRemoteEvent")) then channel=e return e end
    end
    local function nativePitch(cam)
        return math.floor(math.deg(math.asin(math.clamp(cam.CFrame.LookVector.Y,-1,1)))+.5)
    end
    local function stopSharing()
        local char=lastOwner
        lastOwner,lastSent,lastNative=nil,nil,nil
        if char and char==me.Character and char.Parent and channel and channel.Parent and workspace.CurrentCamera then
            pcall(function() channel:FireServer(nativePitch(workspace.CurrentCamera)) end)
        end
    end
    local function publishPitch()
        local char=posedChar
        if dead or not char or char~=me.Character or not opt.anti or not opt.sharePitch or
            opt.pitchMode=="Natural" or not char:FindFirstChildOfClass("Tool") then
            if lastOwner then stopSharing() end
            return
        end
        local now=os.clock()
        if now-lastTime<1/12 then return end
        local degrees=math.clamp(math.floor(math.deg(bodyPitch)+.5),-90,90)
        local native=char:GetAttribute("AimPitch")
        if lastOwner==char and lastSent==degrees and lastNative==native then return end
        lastTime=now
        local event=poseEvent()
        if event and pcall(function() event:FireServer(degrees) end) then
            lastOwner,lastSent,lastNative=char,degrees,native
        end
    end
    on(run.Heartbeat,publishPitch)
    local function bendPitch()
        if opt.pitchMode=="Natural" then return 0 end
        return math.clamp(bodyPitch*.26,math.rad(-22),math.rad(16))
    end
    local function visualPart(src,parent)
        if not src or not src:IsA("BasePart") or not src.Archivable then return end
        local p=src:Clone()
        if not p then return end
        for _,item in ipairs(p:GetDescendants()) do
            if item:IsA("Decal") then item.LocalTransparencyModifier=0
            elseif not (item:IsA("DataModelMesh") or item:IsA("SurfaceAppearance")) then item:Destroy() end
        end
        p.Anchored=true
        p.CanCollide=false
        p.CanTouch=false
        p.CanQuery=false
        p.CastShadow=false
        p.LocalTransparencyModifier=0
        p.Parent=parent
        return p
    end
    -- Desktop never imports or writes the game's animation state.
    local anim,poseState
    if not cfg.noGameImports then
        task.spawn(function()
            local ok,w=pcall(module,"Shared.Animation.WeaponPose")
            if dead or not ok or type(w)~="table" then return end
            local ok2,s=pcall(module,"Shared.Animation.PoseState")
            if ok2 and type(s)=="table" and not dead then anim,poseState=w,s end
        end)
    end
    -- FpsController writes this flag before CharacterPoser.Stepped. Keep
    -- native jogging active for the real R6, including when AntiAim is off.
    local walkOwner
    function fx.restoreWalk()
        if walkOwner and walkOwner.LocalFirstPerson==false then walkOwner.LocalFirstPerson=true end
        walkOwner=nil
    end
    local function evaluate(char,torso,grip,viewPitch)
        local rs,ls,neck=torso:FindFirstChild("Right Shoulder"),torso:FindFirstChild("Left Shoulder"),torso:FindFirstChild("Neck")
        if cfg.noGameImports or not (anim and rs and ls and grip and grip.Part1) then return end
        local hold=anim.HoldFor(char)
        if not hold then return end
        local stateCopy={}
        for k,v in pairs(poseState.Get(char)) do stateCopy[k]=v end
        stateCopy.pitch=viewPitch or math.deg(bodyPitch-(opt.third and bendPitch() or 0))
        local c0=grip.Part0==torso and grip.C0 or rs.C0*CFrame.Angles(0,-math.pi*.5,0)*CFrame.new(-1,-.5,0)
        local r,l,g,n=anim.Evaluate(hold,stateCopy,os.clock(),{
            firstPerson=false,scale=1,rsC0=rs.C0,lsC0=ls.C0,tgC0=c0,neckC0=neck and neck.C0})
        if not (r and l and g) then return end
        return {["Right Shoulder"]=r,["Left Shoulder"]=l,ToolGrip=g,Neck=n},c0*g
    end
    -- The native ToolGrip can point to ViewModel.Torso while Monday's shoulder camera
    -- is active. Render a local, full-size visual copy without moving the live tool.
    local proxy,sourceTool,sourcePart,gunPose,sourceScale
    local function clearGun()
        if proxy then proxy:Destroy() end
        proxy,sourceTool,sourcePart,sourceScale=nil,nil,nil,nil
    end
    local function copyGun(tool,attach,scaleFactor)
        local model=Instance.new("Model")
        model.Name="MondayHeldVisual"
        for _,p in ipairs(tool:GetDescendants()) do
            if p:IsA("BasePart") and (p==attach or p.Transparency<1) then
                local copy=visualPart(p,model)
                if copy and p==attach then model.PrimaryPart=copy end
            end
        end
        if not model.PrimaryPart then model:Destroy() return end
        model:ScaleTo(1/scaleFactor)
        proxy,sourceTool,sourcePart,sourceScale=model,tool,attach,scaleFactor
    end
    local function drawGun(torsoPose,char,weapon)
        if dead or not savedCam or not char or not opt.third then clearGun() return end
        local torso=char:FindFirstChild("Torso")
        local grip=torso and torso:FindFirstChild("ToolGrip")
        local tool=char:FindFirstChildOfClass("Tool")
        local attach=grip and grip.Part1
        if not (tool and attach and grip.Part0~=torso and attach:IsDescendantOf(tool)) then clearGun() return end
        local scaleFactor=tool:GetScale()
        if scaleFactor~=scaleFactor or scaleFactor<.02 or scaleFactor>5 then clearGun() return end
        local target
        if cfg.noGameImports then
            -- Read only the displayed hand-relative transform. A missing or
            -- changing viewmodel must never make the real tool invisible.
            local vm=workspace:FindFirstChild(cfg.view)
            local hand=vm and vm:FindFirstChild("Right Arm")
            local arm=char:FindFirstChild("Right Arm")
            if not (arm and hand and arm:IsA("BasePart") and hand:IsA("BasePart")
                and grip.Part0 and grip.Part0:IsDescendantOf(vm) and hand.Size.Y>.001) then
                clearGun() return
            end
            local ratio=arm.Size.Y/hand.Size.Y
            if ratio~=ratio or ratio<=0 or ratio>100 then clearGun() return end
            local relative=hand.CFrame:ToObjectSpace(attach.CFrame)
            target=arm.CFrame*CFrame.new(relative.Position*ratio)*relative.Rotation
        elseif weapon then
            local c1=grip.C1
            target=torsoPose*weapon*(CFrame.new(c1.Position/scaleFactor)*c1.Rotation):Inverse()
        else
            clearGun() return
        end
        if sourceTool~=tool or sourcePart~=attach or math.abs(scaleFactor-sourceScale)>.001 then
            clearGun()
            copyGun(tool,attach,scaleFactor)
        end
        if proxy then
            proxy:PivotTo(target*proxy.PrimaryPart.PivotOffset)
            show(proxy,shoulder.fade)
            proxy.Parent=savedCam
            show(tool,1)
            return true
        end
    end
    -- Original, local geometry. The pivot is the centre of the grip.
    local function makeItem(name)
        local model=Instance.new("Model")
        model.Name="MondayCustomHand"
        local V,N,A=Vector3.new,CFrame.new,CFrame.Angles
        local pi=math.pi
        local hot=unified or palette[opt.skinColor] or orange
        local dark=rgb(31,34,46)
        local wrap=rgb(62,65,79)
        local steel=rgb(155,177,201)
        local edge=rgb(233,246,255)
        local goldTrim=hot:Lerp(unified and edge or rgb(255,236,169),.57)
        local shade=hot:Lerp(dark,.53)
        local function part(cf,x,y,z,c,shape)
            local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
            if shape=="ball" then p.Shape=Enum.PartType.Ball end
            if shape=="disc" then p.Shape=Enum.PartType.Cylinder end
            p.Anchored=true
            p.CanCollide=false
            p.CanTouch=false
            p.CanQuery=false
            p.CastShadow=false
            p.Size=V(x,y,z)
            p.CFrame=cf
            p.Color=c
            if (c==hot or c==goldTrim) and opt.finish=="Neon" then
                p.Material=Enum.Material.Neon
            elseif opt.finish=="Matte" or c==wrap then
                p.Material=Enum.Material.SmoothPlastic
            else
                p.Material=Enum.Material.Metal
            end
            p.Parent=model
            return p
        end
        local function box(x,y,w,h,d,c,r,z)
            part(N(x,y,z or 0)*A(0,0,r or 0),w,h,d,c)
        end
        local function ball(x,y,w,c,z)
            part(N(x,y,z or 0),w,w,w,c,"ball")
        end
        local function disc(x,y,w,d,c,z)
            part(N(x,y,z or 0)*A(0,pi/2,0),d,w,w,c,"disc")
        end
        local function line(x,y,u,v,w,d,c,z)
            local a,b=u-x,v-y
            box((x+u)/2,(y+v)/2,w,math.sqrt(a*a+b*b)+.008,d,c,-math.atan2(a,b),z)
        end
        -- Right triangle with a vertical cutting edge and a horizontal base.
        local function tip(x,y,w,h,d,c,rotation)
            local sy=h<0 and -1 or 1
            local sx=w<0 and -1 or 1
            local cf=N(x,y,0)*A(0,0,rotation or 0)*N(w/2,h/2,0)
            part(cf*CFrame.fromMatrix(V(0,0,0),V(0,0,sx*sy),V(0,sy,0)),d,math.abs(h),math.abs(w),c,"wedge")
        end
        local function point(x,y,w,h,c)
            tip(x,y,w/2,h,.105,c)
            tip(x,y,-w/2,h,.105,edge)
        end
        local function ring(x,y,r,w,c,n,tilt)
            for j=1,n do
                local a=(j-.5)*2*pi/n
                local at=N(x,y,0)*A(tilt or 0,0,0)*A(0,0,a)*N(r,0,0)
                part(at,w,2*(r+w*.3)*math.tan(pi/n),w,c)
            end
        end
        local function grip(length)
            box(0,0,.235,length,.225,dark)
            for i=-2,2 do box(0,i*.166,.25,.09,.24,wrap,.22) end
            for _,s in ipairs({-1,1}) do box(0,s*length*.46,.27,.068,.26,hot) end
        end
        local function guard(width)
            box(0,.53,width,.105,.28,shade)
            box(0,.59,width*.87,.045,.29,goldTrim)
            disc(0,.52,.21,.315,dark)
            disc(0,.52,.113,.335,hot)
        end
        local function blade(x,y,w,h,core)
            box(x,y+h/2,w,h,.115,core or steel)
            box(x-w*.43,y+h/2,w*.14,h,.126,edge)
            box(x+w*.24,y+h*.46,.034,h*.85,.132,hot)
        end
        local function curved(nodes)
            for i=2,#nodes do
                local a,b=nodes[i-1],nodes[i]
                if i>2 then
                    disc(a[1],a[2],a[3],.148,steel)
                    disc(a[1],a[2],a[3]*.67,.162,shade)
                end
                line(a[1],a[2],b[1],b[2],a[3],.15,steel)
                line(a[1],a[2],b[1],b[2],a[3]*.67,.164,shade)
                line(a[1],a[2],b[1],b[2],.035,.17,hot)
            end
        end
        if name=="Butterfly" then
            for _,s in ipairs({-1,1}) do
                box(.11*s,-.04,.184,1.22,.18,dark)
                box(.166*s,-.05,.032,1.07,.192,hot)
                for i=-2,2 do disc(.088*s,i*.194,.08,.197,steel) end
                disc(.11*s,.53,.154,.215,goldTrim)
            end
            blade(0,.57,.32,.87)
            tip(-.16,1.44,.32,.55,.115,steel)
            line(-.16,1.44,-.16,1.98,.036,.125,edge)
        elseif name=="Karambit" or name=="Kukri" or name=="Scythe" then
            local long=name=="Scythe"
            grip(long and 2.7 or 1.05)
            if name=="Karambit" then
                ring(0,-.67,.177,.068,hot,12)
                curved({{0,.46,.31},{.03,.76,.31},{-.09,1.04,.26},{-.32,1.26,.19},{-.61,1.37,.10},{-.86,1.36}})
                tip(-.84,1.4,-.29,-.09,.115,edge,.27)
                for j=1,3 do box(-.124,(j-2)*.2,.12,.058,.245,hot,.2) end
            elseif long then
                curved({{.24,1.29,.32},{-.28,1.39,.32},{-.78,1.29,.23},{-1.15,1.04,.14},{-1.45,.68}})
                tip(-1.4,.7,-.14,-.4,.11,edge,-.12)
                disc(0,1.34,.36,.24,dark)
                disc(0,1.34,.22,.25,hot)
            else
                guard(.55)
                curved({{0,.58,.25},{.13,.97,.32},{.08,1.29,.41},{-.18,1.68,.38},{-.38,1.97}})
                tip(-.27,1.88,-.29,.47,.131,edge,.12)
            end
        elseif name=="Kunai" or name=="Crystal" then
            grip(1)
            local w=name=="Kunai" and .37 or .53
            if name=="Kunai" then ring(0,-.61,.15,.055,hot,12) end
            for _,s in ipairs({-1,1}) do
                local col=s==1 and shade or steel
                tip(0,.95,w*s,-.51,.15,col)
                tip(0,.95,w*s,1.32,.15,col)
                line(w*s,.95,0,2.27,.04,.17,s==1 and hot or edge)
            end
            box(0,1.22,.063,1.07,.165,hot)
            box(0,.95,.21,.21,.2,goldTrim,pi/4)
            if name=="Crystal" then ring(0,1.08,.71,.047,hot,16,1.2) end
        elseif name=="Tanto" or name=="Katana" then
            local long=name=="Katana"
            grip(1.1)
            guard(long and .69 or .5)
            local w=long and .215 or .36
            local h=long and 2.27 or 1.04
            blade(0,.59,w,h)
            tip(w/2,h+.59,-w,.36,.12,steel)
            line(-w/2,h+.59,w/2,h+.95,.046,.13,edge)
            if long then
                for j=-2,2 do box(0,j*.161,.092,.092,.25,hot,pi/4) end
            end
        elseif name=="Stiletto" or name=="Solar Saber" or name=="Push Dagger" then
            local small=name=="Push Dagger"
            if small then
                box(0,0,1.01,.22,.24,dark)
                for _,s in ipairs({-1,1}) do disc(.409*s,0,.115,.265,hot) end
                box(0,0,.13,.93,.15,wrap,pi/2)
                box(0,.28,.2,.48,.17,shade)
                guard(.75)
            else grip(1.08) guard(name=="Solar Saber" and .9 or .56) end
            local h=small and .45 or name=="Stiletto" and 1.1 or 1.67
            local w=small and .61 or name=="Stiletto" and .21 or .32
            blade(0,.6,w,h,name=="Solar Saber" and shade or steel)
            point(0,.6+h,w,.52,hot)
            if name=="Solar Saber" then
                for _,s in ipairs({-1,1}) do
                    line(.17*s,.54,.49*s,.86,.087,.156,hot)
                    box(s*.17,1.44,.05,1.69,.144,hot)
                end
                box(0,1.47,.046,1.54,.16,goldTrim)
            end
        elseif name=="Cleaver" then
            grip(1.1)
            box(-.19,1.24,.77,1.37,.135,steel)
            box(-.56,1.24,.084,1.37,.145,edge)
            box(.13,1.24,.1,1.37,.15,dark)
            disc(-.35,1.72,.175,.15,dark)
            disc(-.35,1.72,.101,.16,hot)
            for j=1,3 do box(-.12,.72+j*.15,.28,.053,.16,shade,.33) end
        elseif name=="Trident" then
            grip(2.5)
            for i=-1,1 do
                local h=i==0 and .84 or .55
                box(i*.43,1.19+h*.5,.119,h,.14,steel)
                point(i*.43,1.19+h,.31,.43,hot)
            end
            box(0,1.2,1,.156,.17,shade)
            box(0,1.21,.27,.27,.2,hot,pi/4)
        elseif name=="Twin Axe" or name=="War Hammer" then
            grip(2)
            local axe=name=="Twin Axe"
            box(0,1.02,axe and 1.05 or 1.38,.53,.48,dark)
            for _,s in ipairs({-1,1}) do
                if axe then
                    box(.55*s,1.02,.33,.64,.19,steel)
                    for _,k in ipairs({-1,1}) do tip(.715*s,1.02+k*.32,-.33*s,.29*k,.19,steel) end
                    box(.71*s,1.02,.063,1.19,.2,hot)
                else
                    box(.65*s,1.02,.12,.61,.54,hot)
                    box(.8*s,1.02,.2,.7,.61,steel)
                    box(.34*s,1.02,.082,.54,.5,wrap)
                end
            end
            box(0,1.02,.297,.297,.51,hot,pi/4)
            box(0,1.02,.16,.16,.53,edge,pi/4)
        elseif name=="Black Hole" or name=="Saturn" then
            grip(1.36)
            local void=name=="Black Hole"
            box(0,.74,.16,.27,.16,goldTrim)
            ball(0,1.25,.91,void and dark or shade)
            ring(0,1.25,.74,.081,hot,18,1.15)
            if void then ring(0,1.25,.5,.06,goldTrim,16)
            else
                ball(.71,1.72,.21,goldTrim)
                ring(0,1.25,.89,.04,edge,18,1.15)
            end
        elseif name=="Star Wand" or name=="Bloom" then
            grip(1.68)
            local star=name=="Star Wand"
            local n=star and 5 or 8
            for i=1,n do
                local a=2*pi*i/n
                local x,y=-math.sin(a),math.cos(a)
                if star then
                    tip(.18*x,1.28+.18*y,.235,.55,.17,hot,a)
                    tip(.18*x,1.28+.18*y,-.235,.55,.17,goldTrim,a)
                else ball(x*.365,1.28+y*.365,.335,i%2==0 and hot or goldTrim) end
            end
            disc(0,1.28,star and .51 or .53,.23,star and goldTrim or shade)
            disc(0,1.28,.265,.245,star and edge or goldTrim)
        elseif name=="Lantern" then
            grip(1.28)
            box(0,1.19,.58,.83,.58,hot)
            for _,s in ipairs({-1,1}) do
                box(0,1.19+s*.44,.8,.105,.8,dark)
                for _,k in ipairs({-1,1}) do box(.32*s,1.19,.075,.85,.075,wrap,0,.32*k) end
            end
            box(0,1.74,.53,.14,.53,shade)
            ring(0,1.91,.16,.054,goldTrim,12)
        elseif name=="Lollipop" then
            box(0,.1,.14,1.66,.14,edge)
            disc(0,1.33,1.16,.23,hot)
            for i=1,28 do
                local a,b=i*.42,(i-1)*.42
                local x,y=i*.018,(i-1)*.018
                line(math.sin(a)*x,1.33+math.cos(a)*x,math.sin(b)*y,1.33+math.cos(b)*y,.072,.25,edge)
            end
        elseif name=="Arcade" then
            grip(.95)
            box(0,.97,1.08,1.68,.34,wrap)
            box(0,1.21,.92,.81,.361,dark)
            box(0,1.21,.77,.64,.38,shade)
            for _,s in ipairs({-1,1}) do
                box(s*.156,1.3,.08,.13,.39,hot)
                disc(.24+s*.107,.49+s*.066,.136,.4,hot)
            end
            box(0,1.1,.25,.06,.4,hot)
            box(-.24,.48,.31,.1,.39,dark)
            box(-.24,.48,.1,.31,.4,dark)
        elseif name=="Volt" then
            grip(1.03)
            tip(.24,1.27,-.65,1.23,.17,hot)
            tip(-.04,1.27,.46,-.86,.17,goldTrim)
            line(-.41,1.27,.42,1.27,.062,.185,edge)
        elseif name=="Ice Pop" then
            box(0,.27,.24,1.61,.155,rgb(220,161,96))
            box(0,1.29,.88,1.31,.429,hot)
            for i=-1,1 do
                ball(.23*i,1.94,.437,hot)
                box(.23*i,1.42,.092,.86,.441,shade)
            end
            box(0,.79,.89,.14,.44,edge)
        else model:Destroy() return end
        model.WorldPivot=N()
        return model
    end
    do
        local display,held={},{}
        function fx.visualMuzzle()
            if held.model and held.model.Parent then return held.model:GetPivot().Position end
            if opt.third and proxy and proxy.Parent then
                local muz=proxy:FindFirstChild("Muz")
                if muz then return muz.Position end
            end
        end
        local function clear(cache)
            if cache.model then cache.model:Destroy() end
            cache.model,cache.scale,cache.parent,cache.fade=nil,nil,nil,nil
        end
        local function get(cache,name,parent)
            if cache.model and (cache.name~=name or cache.tint~=(unified or opt.skinColor) or cache.finish~=opt.finish
                or cache.parent~=parent or cache.model.Parent~=parent) then clear(cache) end
            if not cache.model and name~="Stock" then
                cache.model=makeItem(name)
                if cache.model then
                    cache.name,cache.tint,cache.finish,cache.parent=name,unified or opt.skinColor,opt.finish,parent
                    cache.model.Parent=parent
                    return cache.model,true
                end
            end
            return cache.model,false
        end
        local function previewItem()
            local picker=panel.Visible and fx.activePicker
            if not picker then clear(display) return end
            local item,fresh=get(display,picker.read(),picker.viewport)
            if not item then return end
            if fresh then
                local bounds,size=item:GetBoundingBox()
                display.center=CFrame.new(bounds.Position):Inverse()
                local span=math.max(size.Y*.56,math.sqrt(size.X^2+size.Z^2),.5)
                picker.camera.CFrame=CFrame.new(0,0,span*2.32+size.Z*.5)
            end
            item:PivotTo(CFrame.Angles(0,0,-1.48)*CFrame.Angles(0,.67*math.sin(os.clock()*1.6),0)*display.center)
        end
        local function place(char)
            local cam=workspace.CurrentCamera
            if not opt.customHand or not active(cam,char) or (opt.stockScope and fx.scoped) then return end
            local third=opt.third
            if third and (savedCam~=cam or shoulder.fade>=1) then return end
            local tool=char:FindFirstChildOfClass("Tool")
            local rig=third and char or workspace:FindFirstChild(cfg.view)
            local arm=rig and rig:FindFirstChild("Right Arm")
            if not tool or not arm or not arm:IsA("BasePart") or arm.Transparency>=1 then return end
            local knife=tool:HasTag("Knife")
            if not cfg.noGameImports and not knife and anim then
                local _,kind=anim.HoldFor(char)
                knife=kind=="Knife"
            end
            local name=knife and opt.skinKnife or opt.skinGun
            if name=="Stock" then return end
            local scale=third and 1 or rig:GetScale()
            if scale~=scale or scale<.02 or scale>5 then return end
            local basis=cam.CFrame
            if third then
                local torso=char:FindFirstChild("Torso")
                if not torso then return end
                basis=torso.CFrame
            end
            local wrist=arm.CFrame
            local palm=wrist.Position-wrist.UpVector*(arm.Size.Y*(third and .418 or .455))
            local axis=-wrist.UpVector*.78+basis.UpVector*.57
            local normal=basis.RightVector:Cross(axis)
            if normal.Magnitude<.02 then normal=basis.LookVector:Cross(axis) end
            local up=axis.Unit
            local pivot=CFrame.fromMatrix(palm,up:Cross(normal.Unit),up,normal.Unit)
                *CFrame.Angles(0,math.rad(-18),math.rad(opt.skinTilt))
            local item=get(held,name,cam)
            if not item then return end
            local size=scale*opt.skinScale
            if not held.scale or math.abs(held.scale-size)>.0001 then
                item:ScaleTo(size)
                held.scale=size
            end
            item:PivotTo(pivot)
            local fade=third and shoulder.fade or 0
            if fade~=held.fade then
                for _,p in ipairs(item:GetChildren()) do p.LocalTransparencyModifier=fade end
                held.fade=fade
            end
            -- The original tool remains equipped, including all of its joints.
            show(tool,1)
            return true
        end
        local warned=false
        function fx.handFrame(char)
            if dead then return end
            if display.model or (panel.Visible and fx.activePicker) then
                local ok,err=pcall(previewItem)
                if not ok then
                    clear(display)
                    if not warned then warn("Monday preview",err) warned=true end
                end
            end
            if opt.customHand then
                local ok,shown=pcall(place,char)
                if ok and shown then return true end
                if not ok and not warned then warn("Monday CustomHand",shown) warned=true end
            end
            if held.model then clear(held) end
        end
        function fx.clearHand() clear(held) clear(display) end
    end
    local gunOwner,gunGrip,gunTilted
    local function drawCharacter()
        local char=me.Character
        local custom=fx.handFrame and fx.handFrame(char)
        if fx.skinFrame then fx.skinFrame(char) end
        if fx.winterFrame then fx.winterFrame() end
        if dead or not opt.third or not char or not savedCam or savedCam~=workspace.CurrentCamera then
            clearGun()
            return
        end
        if not cfg.noGameImports and poseState and poseState.LocalFirstPerson==true and not table.isfrozen(poseState) then
            walkOwner=poseState
            poseState.LocalFirstPerson=false
        end
        local torso=char:FindFirstChild("Torso")
        local root=char:FindFirstChild("HumanoidRootPart")
        if not torso or not root then clearGun() return end
        local enabled=opt.anti and posedChar==char and not root.Anchored and
            not (opt.pauseShot and char:GetAttribute("IsFiring"))
        local grip=torso:FindFirstChild("ToolGrip")
        -- Read the displayed torso; never compute a second body from camera yaw.
        if custom or shoulder.fade>=1 or not grip or grip.Part0==torso then
            clearGun()
        else
            local weapon=gunTilted==enabled and gunOwner==char and gunGrip==grip.Part1 and gunPose
            if not cfg.noGameImports and not weapon then
                local ok,_,g=pcall(evaluate,char,torso,grip,nativePitch(savedCam))
                if ok then weapon=g end
            end
            -- The native tool stays visible unless drawGun installed its replacement.
            drawGun(torso.CFrame,char,weapon)
        end
    end
    run:BindToRenderStep(token.."HeldVisual",Enum.RenderPriority.Last.Value+1,drawCharacter)
    local owner,prior,align,priorGoal,goal
    local originalPose,written={},{}
    local function clearPose()
        for joint,cf in pairs(originalPose) do
            if joint.Parent and joint.Transform==written[joint] then joint.Transform=cf end
            originalPose[joint],written[joint]=nil,nil
        end
    end
    local function release()
        gunOwner,gunGrip,posedChar,gunPose,gunTilted=nil,nil,nil,nil,nil
        clearPose()
        if owner and owner.Parent and owner.AutoRotate==false then owner.AutoRotate=prior end
        if align and align.Parent and align.CFrame==goal then align.CFrame=priorGoal end
        owner,align=nil,nil
    end
    local function setMotion(joint,motion)
        originalPose[joint]=joint.Transform
        joint.Transform=motion
        written[joint]=joint.Transform
    end
    -- Only tilt the live torso. The root already carries yaw. Compensate
    -- both hips so the game's stride stays on the ground, in the same frame.
    local function bendRig(root,torso)
        local spine=root:FindFirstChild("RootJoint")
        local left,right=torso:FindFirstChild("Left Hip"),torso:FindFirstChild("Right Hip")
        local function valid(j,b)
            return j and j:IsA("Motor6D") and j.Enabled and j.Part0==b and j.Part1
        end
        if not valid(spine,root) or spine.Part1~=torso or not valid(left,torso) or not valid(right,torso) then return end
        local roll=math.rad(opt.bodyLean)*math.clamp(math.sin(bodyYaw)*1.5,-1,1)
        if opt.yawMode=="HvH" then roll=roll*.36 end
        local hip=CFrame.new(0,-torso.Size.Y*.5,0)
        local bend=hip*CFrame.Angles(bendPitch(),0,roll)*hip:Inverse()
        setMotion(spine,spine.Transform*spine.C1:Inverse()*bend*spine.C1)
        local inverse=bend:Inverse()
        setMotion(left,left.C0:Inverse()*inverse*left.C0*left.Transform)
        setMotion(right,right.C0:Inverse()*inverse*right.C0*right.Transform)
    end
    local joints={"Right Shoulder","Left Shoulder","ToolGrip","Neck"}
    local function turn(dt)
        clearPose()
        local char,cam=me.Character,workspace.CurrentCamera
        if dead or not (opt.anti or opt.third) or not active(cam,char) then release() return end
        if not opt.anti or (opt.pauseShot and char:GetAttribute("IsFiring")) then
            release()
            -- First-person tools can be scaled. Match the real shoulders to
            -- the full-size grip without touching root yaw or hip animations.
            if opt.third and savedCam==cam then
                local torso=char:FindFirstChild("Torso")
                local grip=torso and torso:FindFirstChild("ToolGrip")
                if grip and grip.Part0~=torso and grip.Part1 then
                    local ok,pose,weapon=pcall(evaluate,char,torso,grip,nativePitch(cam))
                    if ok and pose then
                        gunOwner,gunGrip,gunPose,gunTilted=char,grip.Part1,weapon,false
                        for name,motion in pairs(pose) do
                            local j=torso:FindFirstChild(name)
                            if j and j:IsA("Motor6D") and j.Part0==torso and j.Part1 then setMotion(j,motion) end
                        end
                    end
                end
            end
            return
        end
        local hum=char:FindFirstChildOfClass("Humanoid")
        local root=char:FindFirstChild("HumanoidRootPart")
        if not root or root.Anchored or hum.Sit or hum.PlatformStand then release() return end
        local a=root:FindFirstChild(cfg.align)
        if a and (not a:IsA("AlignOrientation") or not a.Enabled) then a=nil end
        if owner~=hum or align~=a then
            release()
            owner,prior=hum,hum.AutoRotate
            align,priorGoal=a,a and a.CFrame
        end
        if hum.AutoRotate then prior=true end
        hum.AutoRotate=false
        phase=(phase+dt*opt.tempo)%1024
        local yaw,tilt=angles(phase,hum.MoveDirection and hum.MoveDirection.Magnitude>.08)
        posedChar,bodyYaw,bodyPitch=char,yaw,opt.pitchMode=="Natural" and math.rad(nativePitch(cam)) or tilt
        local right=cam.CFrame.RightVector
        local facing=CFrame.Angles(0,math.atan2(-right.Z,right.X)+yaw,0)
        if a then
            if a.CFrame~=goal then priorGoal=a.CFrame end
            a.CFrame=facing
            goal=a.CFrame
        end
        -- Use a pure yaw about the current root position. No camera or velocity edits.
        if not a or root.CFrame.LookVector:Dot(facing.LookVector)<.99996 then
            root.CFrame=CFrame.new(root.Position)*facing
        end
        gunOwner,gunGrip,gunPose=nil,nil,nil
        local torso=char:FindFirstChild("Torso")
        if torso then
            if opt.third then bendRig(root,torso) end
            local grip=torso:FindFirstChild("ToolGrip")
            local ok,pose,weapon=pcall(evaluate,char,torso,grip)
            if ok and pose then gunOwner,gunGrip,gunPose,gunTilted=char,grip.Part1,weapon,true else pose=nil end
            local pitch=math.rad(math.clamp(tonumber(char:GetAttribute("AimPitch")) or 0,-90,90))
            for _,name in ipairs(joints) do
                local j=torso:FindFirstChild(name)
                if j and j:IsA("Motor6D") and j.Part0==torso and j.Part1 then
                    local target=pose and pose[name]
                    if not target and opt.pitchMode~="Natural" then
                        local pivot=name=="Neck" and j.C0.Rotation or CFrame.new(0,-.5,0)*j.C0
                        local delta=(tilt-(opt.third and bendPitch() or 0)-pitch)*(name=="Neck" and .8 or 1)
                        target=pivot:Inverse()*CFrame.Angles(delta,0,0)*pivot*j.Transform
                    end
                    if target then setMotion(j,target) end
                end
            end
        end
    end
    on(run.PreAnimation,clearPose)
    on(run.PreSimulation,turn)
    local function reset()
        removeOffset()
        cameraFov(nil,false)
        maskScope(nil)
        unmask()
        stopSharing()
        undo()
        resetShoulder()
        if fx.clearHand then fx.clearHand() end
        if fx.clearSkin then fx.clearSkin() end
        clearGun()
        release()
        fx.scoped=false
        aiming,scope,hudRef=false,nil,nil
    end
    on(me.CharacterRemoving,reset)
    function fx.resetView()
        run:UnbindFromRenderStep(token.."ResetHands")
        run:UnbindFromRenderStep(token.."HeldVisual")
        run:UnbindFromRenderStep(token.."Optics")
        reset()
    end
end

installOptics()
local before,after=token.."Undo",token.."View"
-- Also called directly by Ctrl+End, before destruction can defer callbacks.
function fx.shutdown()
    if dead then return end
    dead=true
    local function finish(f)
        if f then
            local ok,err=pcall(f)
            if not ok then warn("Monday cleanup",err) end
        end
    end
    finish(fx.releaseTrigger)
    finish(fx.detachControls)
    for _,c in ipairs(connections) do c:Disconnect() end
    if fireConn then fireConn:Disconnect() end
    run:UnbindFromRenderStep(before)
    run:UnbindFromRenderStep(after)
    run:UnbindFromRenderStep(token.."ESP")
    finish(fx.resetView)
    finish(fx.cleanup)
    finish(fx.clearWinter)
    finish(fx.stopOldBox)
    finish(resetLag)
    finish(stopStrafe)
    finish(clearESP)
    finish(resetWorld)
    finish(resetLight)
    finish(clearHeads)
    finish(undo)
    finish(cfg.finishStorage)
    if hud and customFeedback and hud.HitFeedback==customFeedback then hud.HitFeedback=oldFeedback end
end
on(gui.Destroying,fx.shutdown)
run:BindToRenderStep(before,Enum.RenderPriority.Camera.Value-2,undo)
run:BindToRenderStep(after,Enum.RenderPriority.Last.Value-1,renderCamera)
run:BindToRenderStep(token.."ESP",Enum.RenderPriority.Last.Value,render)
-- Local UI cues, independent of weapon feedback. Short mono PCM one-shots.
do
    -- start Hz, end Hz, duration, decay, noise mix, fallback asset, speed
    local presets={
        Click={1550,480,.058,6,.35,ids.Marker,1.6},
        Glass={1750,1620,.19,5,.01,ids.Bell,1.35},
        Drop={380,850,.125,5,.012,ids.Ping,.88},
        Velvet={630,280,.11,5,.055,ids.Marker,.75},
        Pulse={940,1470,.095,4,.025,ids.Spark,1.5},
        Wood={440,240,.082,6,.22,ids.Spark,.86}
    }
    local function wav(p)
        local rate=22050
        local n=math.floor(rate*p[3])
        local function u16(x) return string.char(x%256,math.floor(x/256)%256) end
        local function u32(x) return u16(x)..u16(math.floor(x/65536)) end
        local samples={}
        local seed=427
        for i=0,n-1 do
            local t,x=i/rate,i/n
            seed=seed*16807%2147483647
            local phase=2*math.pi*t*(p[1]+.5*(p[2]-p[1])*x)
            local body=.73*math.sin(phase)+.26*math.sin(phase*2.37)
            local envelope=math.min(1,i/32,(n-1-i)/96)*math.exp(-p[4]*x)
            local signal=(1-p[5])*body+p[5]*(seed/1073741824-1)
            samples[i+1]=u16(math.floor(29500*envelope*signal))
        end
        local data=table.concat(samples)
        return "RIFF"..u32(36+#data).."WAVEfmt "..u32(16)..u16(1)..u16(1)..
            u32(rate)..u32(2*rate)..u16(2)..u16(16).."data"..u32(#data)..data
    end
    local pool,serial={},0
    local function build(name,p)
        local asset=getcustomasset or getsynasset
        if type(asset)=="function" and type(writefile)=="function" then
            local ok,path=pcall(function()
                local key="MondayUI_40_"..name..".wav"
                writefile(key,wav(p))
                return asset(key)
            end)
            if ok and type(path)=="string" and path~="" then
                return make("Sound",gui,{Name="MondayUI_"..name,SoundId=path}),1
            end
        end
        return make("Sound",gui,{Name="MondayUI_"..name,SoundId="rbxassetid://"..p[6]}),p[7]
    end
    local function play(name,preview,ticket)
        local p=presets[name]
        if not p or dead then return end
        local slot=pool[name]
        if not slot then
            local snd,speed=build(name,p)
            slot={sound=snd,speed=speed}
            pool[name]=slot
        end
        if dead or (not preview and not opt.systemSounds) then return end
        local snd=slot.sound
        local function start()
            snd:Stop()
            snd.TimePosition=0
            snd.Volume=opt.sysVolume*.01
            snd.PlaybackSpeed=slot.speed*opt.sysPitch
            snd:Play()
        end
        start()
        if preview then cs.audioNote.Text=name..(slot.speed==1 and "  •  Local" or "  •  Fallback") end
        if not snd.IsLoaded then
            task.delay(1.5,function()
                if dead or slot.sound~=snd or snd.IsLoaded then return end
                if slot.speed==1 then
                    snd:Stop()
                    snd.SoundId="rbxassetid://"..p[6]
                    slot.speed=p[7]
                    if preview and ticket==serial then
                        cs.audioNote.Text=name.."  •  Fallback"
                        start()
                        task.delay(2,function()
                            if not dead and ticket==serial and not snd.IsLoaded then cs.audioNote.Text="Audio unavailable" end
                        end)
                    end
                elseif preview and ticket==serial then
                    cs.audioNote.Text="Audio unavailable"
                end
            end)
        end
    end
    function cs.cue(event,preview)
        if dead or (not opt.systemSounds and not preview) then return end
        local name=opt[event]
        if preview then
            serial=serial+1
            for _,slot in pairs(pool) do slot.sound:Stop() end
            if name=="Off" then cs.audioNote.Text="Muted" return end
        end
        if not presets[name] or opt.sysVolume<=0 then
            if preview then cs.audioNote.Text="Muted" end
            return
        end
        local ticket=serial
        task.defer(function()
            if dead or (preview and ticket~=serial) then return end
            local ok=pcall(play,name,preview,ticket)
            if not ok and preview and not dead then cs.audioNote.Text="Audio unavailable" end
        end)
    end
end
-- Interface is a passive overlay. It only reads existing bind and avatar state.
function fx.installInterface()
    local function passive(obj)
        obj.Active=false
        obj.Selectable=false
        obj.Interactable=false
        return obj
    end
    local edges={}
    local function plate(name,w,h,r,ax,ay)
        local obj=passive(tile(gui,0,0,w,h,white,r))
        obj.Name=name
        obj.AnchorPoint=Vector2.new(ax,ay)
        obj.Visible=false
        obj.BackgroundTransparency=.07
        obj.ZIndex=2
        obj.BackgroundColor3=cs.p[1]
        edges[obj]=make("UIStroke",obj,{Color=cs.p[4],Thickness=1,Transparency=.53})
        return obj,make("UIScale",obj,{Scale=1})
    end
    local function caption(parent,s,x,y,w,h,size,align)
        local t=passive(text(parent,s,x,y,w,h,size))
        t.TextColor3=cs.fg
        t.TextTruncate=Enum.TextTruncate.AtEnd
        t.TextXAlignment=align or Enum.TextXAlignment.Center
        return t
    end
    local function put(t,s)
        if t.Text~=s then t.Text=s end
    end
    local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
    local bar,bs=plate("MondayWatermark",opt.barWidth,24,.5,.5,0)
    local brand=passive(tile(bar,3,3,65,18,orange,.5))
    local logo=cs.monogram(brand,10,9,.53,cs.black)
    local mark=caption(brand,"Monday",19,0,42,18,10)
    mark.Font=Enum.Font.GothamBold
    local nick=caption(bar,me.Name,72,0,68,24,10)
    local fps=caption(bar,"– FPS",145,0,45,24,10)
    local ping=caption(bar,"– ms",192,0,40,24,10)
    local function separator()
        local line=passive(tile(bar,0,7,1,10,cs.dim))
        line.BackgroundTransparency=.64
        return line
    end
    local div1,div2=separator(),separator()
    local keys,ks=plate("MondayHotkeys",opt.keysWidth,30,.5,0,0)
    keys.ClipsDescendants=true
    local keyCorner=keys:FindFirstChildOfClass("UICorner")
    local titleKey=caption(keys,"Hotkeys",8,1,62,28,12,left)
    titleKey.Font=Enum.Font.GothamBold
    local count=caption(keys,"",73,1,32,28,10,right)
    local line=passive(tile(keys,8,29,opt.keysWidth-16,1,white))
    line.BackgroundTransparency=.8
    local speed,ss=plate("MondaySpeed",opt.speedWidth,36,.5,1,1)
    local value=caption(speed,"0.0",32,0,49,36,16,right)
    value.Font=Enum.Font.GothamBold
    local unit=caption(speed,"studs/s",86,1,43,36,11,left)
    local stripes,levels={},{}
    for i=1,3 do
        local h=5+i*4
        local stripe=passive(tile(speed,7+i*6,(36-h)*.5,4,h,orange))
        stripe.Rotation=17
        stripes[i]=stripe
    end
    local rows,allKeys={},{}
    local lastHeight,lastWidth,keyWidth=0,0,opt.keysWidth
    local short={LeftControl="LCtrl",RightControl="RCtrl",LeftShift="LShift",
        LeftAlt="LAlt",RightAlt="RAlt",Backspace="Bksp",CapsLock="Caps",Return="Enter"}
    local function showBinds(h,scale,accent)
        local entering=not keys.Visible
        if entering then
            keys.BackgroundTransparency=.85
            animate(keys,{BackgroundTransparency=.07})
        end
        local n=0
        for _,def in ipairs(pages) do
            local b=binds[def[2]]
            if b and opt[def[2]] and (b.code or not cfg.pc) then
                n=n+1
                allKeys[n]=def
            end
        end
        keys.Visible=true
        local capacity=math.max(1,math.floor((h*(cfg.pc and .66 or .46)/scale-36)/22))
        local total=math.max(1,math.ceil(n/capacity))
        local page=fx.hudEditing and 0 or math.floor(os.clock()/4)%total
        local first=page*capacity
        local visible=math.min(n-first,capacity)
        local height=n==0 and 30 or 36+visible*22
        local widthChanged=lastWidth~=keyWidth or keys.Size.X.Offset~=keyWidth
        if lastHeight~=height or widthChanged then
            if keyCorner then
                local radius=math.min(.5,19/math.min(height,keyWidth))
                animate(keyCorner,{CornerRadius=UDim.new(radius,0)},.22)
            end
            local target=px(keyWidth,height)
            if lastHeight==0 or fx.hudEditing or widthChanged then keys.Size=target
            else animate(keys,{Size=target},.22) end
            lastHeight,lastWidth=height,keyWidth
        end
        line.Visible=n>0
        count.Visible=total>1
        titleKey.Size=px(keyWidth-(total>1 and 47 or 16),28)
        titleKey.TextSize=total>1 and keyWidth<108 and 11 or 12
        put(count,total>1 and (page+1).."/"..total or "")
        -- Keep rows by module ID. Reordering should move existing labels, not replay their entrance.
        for _,row in pairs(rows) do row.used=false end
        for i=1,visible do
            local def=allKeys[first+i]
            local id=def[2]
            local row=rows[id]
            local y=33+(i-1)*22
            if not row then
                local wrap=passive(tile(keys,0,y,keyWidth,22,cs.fg))
                wrap.Name="Hotkey_"..id
                wrap.BackgroundTransparency=1
                wrap.Visible=false
                local badge=passive(tile(wrap,0,2,24,18,accent))
                row={wrap=wrap,name=caption(wrap,def[1],7,0,60,22,11,left),badge=badge,
                    code=caption(badge,"",0,0,24,18,10)}
                rows[id]=row
            end
            row.used=true
            local code=binds[id].code or "Touch"
            put(row.code,"["..(short[code] or code).."]")
            local bw=math.clamp(#row.code.Text*5+5,23,math.min(52,keyWidth-58))
            local room=keyWidth-bw-16
            row.wrap.Size=px(keyWidth,22)
            row.badge.Size=px(bw,18)
            row.badge.Position=px(keyWidth-bw-6,2)
            row.code.Size=row.badge.Size
            row.code.TextSize=#row.code.Text>7 and 9 or 10
            row.name.Size=px(room,22)
            row.name.TextSize=room<62 and 10 or 11
            row.badge.BackgroundColor3=accent
            row.code.TextColor3=accent
            if not row.wrap.Visible or entering then
                row.wrap.Position=px(0,y+7)
                row.name.TextTransparency=1
                row.code.TextTransparency=1
                row.badge.BackgroundTransparency=1
                row.wrap.Visible=true
                animate(row.wrap,{Position=px(0,y)},.27)
                animate(row.name,{TextTransparency=0},.27)
                animate(row.code,{TextTransparency=0},.27)
                animate(row.badge,{BackgroundTransparency=.82},.27)
            elseif row.y~=y then
                animate(row.wrap,{Position=px(0,y)},.2)
            end
            row.y=y
        end
        for _,row in pairs(rows) do
            if not row.used then row.wrap.Visible=false end
        end
    end
    local function reveal(obj,yes)
        if yes and not obj.Visible then
            obj.BackgroundTransparency=.85
            animate(obj,{BackgroundTransparency=.07})
        end
        obj.Visible=yes
    end
    local function measure()
        local char=me.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if not (root and root:IsA("BasePart") and hum and hum.Health>0) then return 0 end
        local v=root.AssemblyLinearVelocity
        local s=math.sqrt(v.X*v.X+v.Z*v.Z)
        if s~=s or s==math.huge or s<.05 then return 0 end
        return s
    end
    local function pingSeconds() return me:GetNetworkPing() end
    -- Keep the requested scale while changing width. Shrink the whole
    -- widget only if even the minimum width cannot fit on this screen.
    local function fitWidth(w,requested,minimum,scale)
        local actual=math.min(scale,(w-16)/minimum)
        return math.min(requested,math.floor((w-16)/actual+.001)),actual
    end
    local lastW,lastH,lastScale,lastTint,lastTheme,lastBar,lastKeys,lastSpeed,light
    local oldBW,oldKW,oldSW
    local function layoutHud(w,h)
        local scale=opt.hudScale*.01
        local theme=cs.p
        local accent=unified or opt.hudFollow and theme[4] or palette[opt.hudAccent] or orange
        if w~=lastW or h~=lastH or scale~=lastScale or opt.barScale~=lastBar
            or opt.keysScale~=lastKeys or opt.speedScale~=lastSpeed
            or opt.barWidth~=oldBW or opt.keysWidth~=oldKW or opt.speedWidth~=oldSW then
            lastW,lastH,lastScale=w,h,scale
            lastBar,lastKeys,lastSpeed=opt.barScale,opt.keysScale,opt.speedScale
            oldBW,oldKW,oldSW=opt.barWidth,opt.keysWidth,opt.speedWidth
            local width,sw
            width,bs.Scale=fitWidth(w,oldBW,208,math.min(scale*lastBar*.01,(h-12)/24))
            keyWidth,ks.Scale=fitWidth(w,oldKW,96,math.min(scale*lastKeys*.01,(h-16)/58))
            sw,ss.Scale=fitWidth(w,oldSW,112,math.min(scale*lastSpeed*.01,(h-16)/36))
            bar.Size=px(width,24)
            local stats=math.clamp(math.floor((width-225)*.22),0,25)
            local split=width-96-stats
            local gap=width-47-math.floor(stats*.5)
            nick.Size=px(split-75,24)
            div1.Position=px(split,7)
            div2.Position=px(gap,7)
            fps.Position=px(split+2,0)
            fps.Size=px(gap-split-4,24)
            ping.Position=px(gap+1,0)
            ping.Size=px(width-gap-6,24)
            count.Position=px(keyWidth-39,1)
            line.Size=px(keyWidth-16,1)
            speed.Size=px(sw,36)
            local endX=math.floor((sw+27)*.5)
            value.Position=px(27,0)
            value.Size=px(endX-27,36)
            unit.Position=px(endX+4,0)
            unit.Size=px(sw-endX-6,36)
            unit.TextSize=sw<124 and 10 or 11
        end
        if accent~=lastTint or lastTheme~=theme then
            lastTint,lastTheme=accent,theme
            light=accent:Lerp(cs.fg,.23)
            for _,obj in ipairs({bar,keys,speed}) do
                local edge=edges[obj]
                animate(obj,{BackgroundColor3=theme[1]})
                animate(edge,{Color=accent})
            end
            animate(brand,{BackgroundColor3=accent})
            local bright=.21*accent.R+.72*accent.G+.07*accent.B
            mark.TextColor3=bright>.48 and cs.black or cs.fg
            for _,segment in ipairs(logo) do segment.BackgroundColor3=mark.TextColor3 end
            for _,obj in ipairs({fps,ping,titleKey,count}) do animate(obj,{TextColor3=light}) end
            for _,stripe in ipairs(stripes) do animate(stripe,{BackgroundColor3=accent}) end
        end
        return light
    end
    -- Only the editor has input surfaces. The three HUD panels stay passive.
    local items={
        {id="bar",label="Watermark",setting="barScale",width="barWidth",obj=bar,scale=bs},
        {id="keys",label="Hotkeys",setting="keysScale",width="keysWidth",obj=keys,scale=ks},
        {id="speed",label="Speed",setting="speedScale",width="speedWidth",obj=speed,scale=ss}
    }
    local rules={}
    for _,entry in ipairs(pages) do
        if entry[2]=="interface" then
            for _,r in ipairs(entry[3]) do rules[r[2]]=r end
            break
        end
    end
    local held
    local tools=tile(cfg.controls,0,0,300,122,ink,.14)
    tools.Name="MondayHudTools"
    tools.Visible=false
    tools.AnchorPoint=Vector2.new(.5,1)
    tools.Position=UDim2.new(.5,0,1,-8)
    tools.ZIndex=15
    local zoom=make("UIScale",tools,{Scale=1})
    local function button(label,x,w)
        local b=text(tools,label,x,6,w,34,12,true)
        b.BackgroundTransparency=0
        b.TextColor3=cs.fg
        cs.tint(b,"BackgroundColor3",2)
        return b
    end
    cs.tint(tools,"BackgroundColor3",1)
    local side=button("↕",6,33)
    local which=button("Watermark",44,107)
    local reset=button("Reset",156,65)
    local done=button("Done",226,68)
    cs.tint(done,"BackgroundColor3",4)
    done.TextColor3=cs.black
    cs.tint(which,"TextColor3",4)
    local function editorSlider(id,label,y)
        local btn=text(tools,"",7,y,286,39,12,true)
        btn.Name=id
        local rail=tile(btn,56,18,164,4,rgb(79,82,91))
        local fill=cs.tint(tile(rail,0,0,0,4,orange),"BackgroundColor3",4)
        local thumb=cs.tint(tile(rail,0,0,14,14,orange),"BackgroundColor3",4)
        thumb.AnchorPoint=Vector2.new(.5,.5)
        caption(btn,label,4,0,46,39,11,left)
        local readout=caption(btn,"",228,0,53,39,11,right)
        return {btn=btn,rail=rail,fill=fill,thumb=thumb,label=readout}
    end
    local sizeSlider=editorSlider("HudResize","Scale",41)
    local widthSlider=editorSlider("HudWidth","Width",80)
    local function display(slider,key)
        local rule=rules[key]
        local value=opt[key]
        local f=(value-rule[3])/(rule[4]-rule[3])
        put(slider.label,value..rule[6])
        slider.thumb.Position=UDim2.fromScale(f,.5)
        slider.fill.Size=UDim2.fromScale(f,1)
    end
    local chosen=1
    local function selectItem(index)
        chosen=index
        local item=items[index]
        which.Text=item.label.."  ›"
        display(sizeSlider,item.setting)
        display(widthSlider,item.width)
        for i,v in ipairs(items) do
            v.edge.Color=i==index and cs.p[4] or cs.dim
            v.edge.Thickness=i==index and 2 or 1
            v.hit.BackgroundColor3=cs.p[4]
        end
    end
    on(which.Activated,function()
        if not held then selectItem(chosen%#items+1) cs.cue("sysControl") end
    end)
    local function adjust(i)
        local rail=held.slider.rail
        local x=math.clamp((i.Position.X-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X),0,1)
        local rule=rules[held.field]
        opt[held.field]=rule[3]+rule[5]*math.floor(x*(rule[4]-rule[3])/rule[5]+.5)
        selectItem(chosen)
        saveProfile(true)
    end
    for _,slider in ipairs({sizeSlider,widthSlider}) do
        on(slider.btn.InputBegan,function(i)
            if not fx.hudEditing or held then return end
            if i.UserInputType~=Enum.UserInputType.Touch and i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
            local item=items[chosen]
            held={item=item,input=i,sizing=true,slider=slider,field=slider==widthSlider and item.width or item.setting}
            adjust(i)
        end)
    end
    local function position(item)
        local obj=item.obj
        local screen=gui.AbsoluteSize
        local w,h=screen.X,screen.Y
        local sw,sh=obj.Size.X.Offset*item.scale.Scale,obj.Size.Y.Offset*item.scale.Scale
        local dx,dy=math.max(0,w-sw-8),math.max(0,h-sh-8)
        local u,v=opt[item.x],opt[item.y]
        if u<0 or v<0 then
            if obj==bar then u,v=.5,0
            elseif obj==keys then u,v=8/math.max(1,dx),.46
            else u,v=1-10/math.max(1,dx),1-(cfg.pc and 10 or 20)/math.max(1,dy) end
        else
            u,v=u/10000,v/10000
        end
        local x,y=4+dx*math.clamp(u,0,1),4+dy*math.clamp(v,0,1)
        if obj==keys then
            -- Anchor to the saved fraction so a height tween stays inside the screen.
            local anchor=math.clamp(v,0,1)
            obj.AnchorPoint=Vector2.new(0,anchor)
            obj.Position=px(x,4+(h-8)*anchor)
        else
            obj.Position=px(x+sw*obj.AnchorPoint.X,y+sh*obj.AnchorPoint.Y)
        end
        item.left,item.top,item.dx,item.dy=x,y,dx,dy
        if fx.hudEditing then
            local hit=item.hit
            hit.Size=px(sw,sh)
            hit.Position=px(x,y)
            hit.Visible=true
        end
    end
    local function stopDrag()
        if not held then return end
        if held.sizing then cs.cue("sysControl") end
        selectItem(chosen)
        held=nil
        saveProfile()
    end
    for index,item in ipairs(items) do
        item.x,item.y="hud_"..item.id.."X","hud_"..item.id.."Y"
        local hit=tile(cfg.controls,0,0,1,1,gold,.3)
        hit.Name="Move_"..item.id
        hit.ZIndex=12
        hit.Active=true
        hit.Visible=false
        hit.BackgroundTransparency=.95
        item.hit=hit
        item.edge=make("UIStroke",hit,{Color=gold,Thickness=1.5})
        on(hit.InputBegan,function(i)
            if not fx.hudEditing or held or not item.left then return end
            if i.UserInputType~=Enum.UserInputType.Touch and i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
            selectItem(index)
            held={item=item,input=i,x=i.Position.X,y=i.Position.Y,left=item.left,top=item.top}
            item.edge.Color=white
        end)
    end
    on(input.InputChanged,function(i)
        if not held then return end
        if held.input~=i and not (held.input.UserInputType==Enum.UserInputType.MouseButton1
            and i.UserInputType==Enum.UserInputType.MouseMovement) then return end
        if held.sizing then adjust(i) return end
        local item=held.item
        local x=held.left+i.Position.X-held.x-4
        local y=held.top+i.Position.Y-held.y-4
        opt[item.x]=math.floor(math.clamp(x/math.max(1,item.dx),0,1)*10000+.5)
        opt[item.y]=math.floor(math.clamp(y/math.max(1,item.dy),0,1)*10000+.5)
        position(item)
        saveProfile(true)
    end)
    on(input.InputEnded,function(i) if held and held.input==i then stopDrag() end end)
    on(input.WindowFocusReleased,stopDrag)
    on(gui:GetPropertyChangedSignal("AbsoluteSize"),stopDrag)
    on(side.Activated,function()
        local y=1-tools.AnchorPoint.Y
        tools.AnchorPoint=Vector2.new(.5,y)
        tools.Position=UDim2.new(.5,0,y,y==1 and -8 or 8)
    end)
    on(reset.Activated,function()
        stopDrag()
        for _,item in ipairs(items) do
            opt[item.setting]=100
            opt[item.width]=fx.defaults[item.width]
            opt[item.x],opt[item.y]=-1,-1
            position(item)
        end
        opt.hudScale=100
        for _,k in ipairs({"hudScale","barScale","keysScale","speedScale","barWidth","keysWidth","speedWidth"}) do if refreshers[k] then refreshers[k]() end end
        selectItem(chosen)
        cs.cue("sysControl")
        saveProfile()
    end)
    function fx.endHud(reopen)
        if not fx.hudEditing then return end
        stopDrag()
        fx.hudEditing=false
        for _,item in ipairs(items) do
            refreshers[item.setting]()
            refreshers[item.width]()
        end
        tools.Visible=false
        done.Modal=false
        for _,item in ipairs(items) do
            item.hit.Visible=false
            item.obj.Parent=gui
            item.obj.Visible=false
        end
        fab.Visible=not cfg.pc
        if not reopen then cs.cue("sysClose") end
        openMenu(reopen)
        fx.bindRefresh()
        if fx.syncPointer then fx.syncPointer() end
    end
    on(done.Activated,function() fx.endHud(true) end)
    on(fx.editHud.Activated,function()
        endSlide()
        fx.hudEditing=true
        cs.cue("sysEditor")
        selectItem(chosen)
        tools.Visible=true
        tools.BackgroundTransparency=.75
        animate(tools,{BackgroundTransparency=0})
        done.Modal=cfg.pc
        fab.Visible=false
        for _,item in ipairs(items) do item.obj.Parent=cfg.controls end
        panel.Visible=false
        fx.bindRefresh()
        if fx.syncPointer then fx.syncPointer() end
    end)
    local function metric(obj,str)
        if obj.Text==str then return end
        obj.Text=str
        obj.TextTransparency=.26
        animate(obj,{TextTransparency=0})
    end
    local ticks,frames,elapsed,delay=0,0,0,1
    local running=false
    on(run.RenderStepped,function(dt)
        if dead then return end
        local size=gui.AbsoluteSize
        local edit=fx.hudEditing
        if (not opt.interface and not edit) or size.X<80 or size.Y<80 then
            if running then
                bar.Visible,keys.Visible,speed.Visible=false,false,false
                ticks,frames,elapsed,delay=0,0,0,1
                running=false
            end
            return
        end
        ticks=ticks+dt
        if opt.watermark or edit then
            frames=frames+1
            elapsed=elapsed+dt
            delay=delay+dt
        else
            frames,elapsed,delay=0,0,1
        end
        if running and ticks<.1 and not edit and not editing then return end
        ticks=ticks%.1
        running=true
        local accent=layoutHud(size.X,size.Y)
        reveal(bar,edit or (opt.watermark and not editing))
        if bar.Visible then
            if elapsed>=.5 then
                metric(fps,math.floor(frames/elapsed+.5).." FPS")
                elapsed,frames=0,0
            end
            if delay>=1 then
                delay=0
                local ok,s=pcall(pingSeconds)
                local valid=ok and type(s)=="number" and s>=0 and s<math.huge
                metric(ping,valid and (math.floor(s*1000+.5).." ms") or "– ms")
            end
        end
        if opt.hotkeys or edit then showBinds(size.Y,ks.Scale,accent) else keys.Visible=false end
        reveal(speed,edit or (opt.hudSpeed and not editing))
        if speed.Visible then
            local s=measure()
            local number=s>=999.95 and string.format("%.0f",s) or string.format("%.1f",s)
            value.TextSize=#number>4 and 13 or 16
            put(value,number)
            for i,stripe in ipairs(stripes) do
                local alpha=s>=math.max(.05,(i-1)*8) and .02 or .72
                if levels[i]~=alpha then
                    levels[i]=alpha
                    animate(stripe,{BackgroundTransparency=alpha})
                end
            end
        end
        if edit then zoom.Scale=math.min(1,(size.X-12)/300,(size.Y-16)/122) end
        for _,item in ipairs(items) do if item.obj.Visible then position(item) end end
    end)
end
fx.installInterface()
task.spawn(function()
    -- The game owns UI.State. A second module cache can re-run its startup writes.
    if cfg.noGameImports then return end
    local ok,s=pcall(module,cfg.state)
    if dead then return end
    if ok and type(s)=="table" and type(s.Is)=="function" then state=s end
end)
