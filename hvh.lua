-- Monday HvH 2.4 | client Luau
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
local old=pg:FindFirstChild(cfg.step)
if old then old:Destroy() end
local function module(path)
    local obj=game:GetService("ReplicatedStorage")
    for key in path:gmatch("[^.]+") do
        obj=obj:FindFirstChild(key)
        if not obj then return end
    end
    if obj:IsA("ModuleScript") then return require(obj) end
end
local opt={aim=false,ring=true,radius=70,part="Head",chance=100,bots=true,
    teams=false,box=false,expand=2,third=false,zoom=7,side=2,width=1,visual=true,
    hop=false,gain=3,cap=36,window=.3,sound=false,tone="Marker",volume=60,pitch=1,
    sky=false,theme="Sunset",glow=30,contrast=10,fog=false,mist="Gold",density=30,haze=2,
    esp=false,names=true,hpText=true,distance=true,range=450,visibleOnly=false,
    openColor="Gold",wallColor="Orange",strafe=false,boost=14,
    world=false,toneWorld="Amber",lightMix=15,saturation=15,exposure=0,rays=12,
    weather="Off",rate=100,shadow=true,clock=18,customTime=false,
    killFX=false,killStyle="Hologram",killColor="Orange",fxPower=75,fxTime=1.1,
    lines=false,lineStyle="Hybrid",lineColor="Gold",rainbow=false,lineCount=12,
    lineSpeed=1,lineRadius=32,lineAlpha=60,
    jumpFX=false,jumpColor="Orange",jumpRadius=6,jumpTime=.85,
    trails=false,trailStyle="Neon",trailColor="Orange",trailRainbow=false,
    trailWidth=1,trailLife=.8,trailFlow=1,trailOpacity=90,
    cross=false,reticle="Classic",crossColor="Gold",length=7,gap=3,weight=2,border=true,
    anti=false,yawMode="HvH",yawOffset=0,pitchMode="Down",swing=48,tempo=3,pauseShot=true,poseMeter=true,sharePitch=true,fpPose=true,bodyLean=16,
    customFov=false,screenFov=90,keepScope=true,
    hands=false,depth=.35,horiz=0,vert=0,roll=0,keepHands=true}
local connections={}
local function on(event,fn)
    table.insert(connections,event:Connect(fn))
end
local function make(kind,parent,props,round)
    local obj=Instance.new(kind)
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
    DisplayOrder=500,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
gui.ScreenInsets=Enum.ScreenInsets.None
local tween=game:GetService("TweenService")
local mid=Vector2.new(.5,.5)
local function animate(obj,props)
    tween:Create(obj,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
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
    return obj
end
local panel=tile(gui,0,0,258,322,white,.115)
panel.Active=true
panel.ZIndex=5
panel.AnchorPoint=mid
panel.Position=UDim2.fromScale(.5,.5)
gradient(panel,rgb(52,35,21),rgb(19,15,13))
make("UIStroke",panel,{Color=orange,Transparency=.55,Thickness=1})
local scale=make("UIScale",panel,{Scale=1})
local title=text(panel,"Monday",19,7,184,40,21)
title.Font=Enum.Font.GothamBold
title.TextColor3=gold
local close=text(panel,"×",210,9,34,34,22,true)
close.BackgroundColor3=slate
close.BackgroundTransparency=0
close.TextColor3=gold
local fab=text(gui,"",20,86,46,46,20,true)
fab.ZIndex=6
fab.BackgroundColor3=rgb(29,18,10)
fab.BackgroundTransparency=0
make("UIStroke",fab,{Color=orange,Thickness=1})
-- Monday-10.0.lua / MondayMark, orange launcher
do
    local ink,white=orange,rgb(255,180,33)
    local function monogram(parent,x,y,size)
        local logo=tile(parent,x,y,size,size,ink)
        logo.BackgroundTransparency=1
        local k=size/28
        local bars={}
        local function segment(ax,ay,bx,by)
            local dx,dy=bx-ax,by-ay
            local line=tile(logo,0,0,(math.sqrt(dx*dx+dy*dy)+4)*k,4.5*k,ink)
            line.AnchorPoint=Vector2.new(.5,.5)
            line.Position=px((ax+bx)*k*.5,(ay+by)*k*.5)
            line.Rotation=math.deg(math.atan2(dy,dx))
            table.insert(bars,line)
        end
        segment(3,22,7,7)
        segment(7,7,13,17)
        segment(13,17,20,7)
        segment(20,7,24,22)
        local dot=tile(logo,11*k,1*k,4*k,4*k,white)
        bars[2].BackgroundColor3=rgb(255,87,8)
    end
    monogram(fab,9,9,28)
end
local saveProfile=function() end
local buttonX,buttonY
local function layout()
    local s=gui.AbsoluteSize
    scale.Scale=math.clamp(math.min((s.X-14)/258,(s.Y-14)/panel.Size.Y.Offset),.1,1)
    if buttonX and buttonY and s.X>46 and s.Y>46 then
        fab.Position=px(math.floor(buttonX*(s.X-46)+.5),math.floor(buttonY*(s.Y-46)+.5))
        return
    end
    if s.X<=46 or s.Y<=46 then return end
    fab.Position=px(math.clamp(fab.Position.X.Offset,0,math.max(0,s.X-46)),
        math.clamp(fab.Position.Y.Offset,0,math.max(0,s.Y-46)))
end
layout()
on(gui:GetPropertyChangedSignal("AbsoluteSize"),layout)
local sliding,editing
local function openMenu(yes)
    sliding=nil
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
on(input.InputBegan,function(i,used)
    if not editing and not used and i.KeyCode==Enum.KeyCode.RightShift then openMenu(not panel.Visible) end
end)
local playSound
local muted=rgb(231,182,116)
local function group()
    return make("Frame",panel,{BackgroundTransparency=1,Position=px(12,49),
        Size=UDim2.new(1,-24,1,-49),Visible=false})
end
local home=group()
local visuals=group()
local effects=group()
local more=group()
local refreshers,widgets={},{}
local function toggle(key)
    opt[key]=not opt[key]
    refreshers[key]()
    saveProfile()
end
local fx={}
local menu=home
local current=home
home.Visible=true
local function view(page,name,height)
    sliding=nil
    current.Visible=false
    current=page
    title.Text=name
    close.Text=page==menu and "×" or "‹"
    panel.Size=px(258,height)
    layout()
    page.Position=px(12,54)
    page.Visible=true
    animate(page,{Position=px(12,49)})
    saveProfile()
end
on(close.Activated,function()
    if current==menu then openMenu(false) else view(menu,"Monday",322) end
end)
local function switch(parent,y,name,key,main)
    local row=tile(parent,0,y,234,40,slate)
    local caption=text(row,name,14,0,128,40,14)
    local x=main and 134 or 180
    local track=tile(row,x,9,40,22,ink)
    local dot=tile(track,3,3,16,16,white)
    local click=text(row,"",0,0,main and 183 or 234,40,12,true)
    local function update()
        local yes=opt[key]
        animate(row,{BackgroundColor3=yes and rgb(83,48,17) or slate})
        animate(track,{BackgroundColor3=yes and orange or rgb(94,69,47)})
        animate(dot,{Position=px(yes and 21 or 3,3),BackgroundColor3=yes and ink or white})
        animate(caption,{TextColor3=yes and gold or white})
    end
    refreshers[key]=function()
        update()
        if widgets[key] then widgets[key]() end
    end
    on(click.Activated,function() toggle(key) end)
    update()
    return row
end
local function slider(parent,y,r)
    local name,key,lo,hi,step,unit=table.unpack(r)
    local row=tile(parent,0,y,234,56,slate,.39)
    text(row,name,14,3,130,24,13)
    local val=text(row,"",143,3,77,24,13)
    val.TextColor3=gold
    val.TextXAlignment=Enum.TextXAlignment.Right
    local rail=tile(row,16,37,202,4,rgb(92,66,42))
    local fill=tile(rail,0,0,0,4,Color3.new(1,1,1))
    gradient(fill,orange,gold)
    local knob=tile(rail,0,0,15,15,gold)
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
    local touch=text(row,"",0,20,234,36,12,true)
    on(touch.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
            sliding={input=i,change=change}
            change(i.Position.X)
        end
    end)
end
on(input.InputChanged,function(i)
    if sliding and (i==sliding.input or (sliding.input.UserInputType==Enum.UserInputType.MouseButton1
        and i.UserInputType==Enum.UserInputType.MouseMovement)) then sliding.change(i.Position.X) end
end)
on(input.InputEnded,function(i) if sliding and i==sliding.input then sliding=nil saveProfile() end end)
on(input.WindowFocusReleased,function() sliding=nil drag=nil end)
local function options(parent,y,key,names)
    local row=tile(parent,0,y,234,40,slate)
    local buttons={}
    local function refresh()
        for i,b in ipairs(buttons) do
            local selected=names[i]==opt[key]
            b.TextColor3=selected and ink or muted
            b.BackgroundTransparency=selected and 0 or 1
        end
    end
    local w=226/#names
    for i,name in ipairs(names) do
        local b=text(row,name,4+(i-1)*w,4,w,32,13,true)
        b.BackgroundColor3=gold
        buttons[i]=b
        on(b.Activated,function() opt[key]=name refresh() saveProfile() end)
    end
    refresh()
end
for _,tab in ipairs({home,visuals,effects,more}) do
    for i,entry in ipairs({{home,"Play"},{visuals,"Visuals"},{effects,"FX"},{more,"More"}}) do
        local btn=text(tab,entry[2],(i-1)*59,226,57,34,12,true)
        btn.BackgroundTransparency=0
        btn.BackgroundColor3=tab==entry[1] and gold or slate
        btn.TextColor3=tab==entry[1] and ink or white
        on(btn.Activated,function() menu=entry[1] view(menu,"Monday",322) end)
    end
end
local palette={Orange=orange,Mint=rgb(110,239,201),Red=rgb(255,76,85),Blue=rgb(87,174,255),Gold=gold,
    Pink=rgb(255,107,215),White=Color3.new(1,1,1)}
local function swatches(parent,y,caption,key)
    local row=tile(parent,0,y,234,42,slate)
    text(row,caption,10,0,76,42,12)
    local rings={}
    local function refresh()
        for name,ring in pairs(rings) do ring.Enabled=opt[key]==name end
    end
    for i,name in ipairs({"Gold","Orange","Mint","Red","Blue","Pink","White"}) do
        local b=text(row,"",78+(i-1)*22,4,22,34,12,true)
        local dot=tile(b,3,9,16,16,palette[name])
        rings[name]=make("UIStroke",dot,{Color=white,Thickness=2})
        local mark=text(dot,"",0,0,16,16,12)
        mark.TextColor3=ink
        mark.TextXAlignment=Enum.TextXAlignment.Center
        local function check() mark.Text=opt[key]==name and "✓" or "" end
        on(rings[name]:GetPropertyChangedSignal("Enabled"),check)
        on(b.Activated,function() opt[key]=name refresh() saveProfile() end)
        check()
    end
    refresh()
end
local pages={
    {"Shot Aim","aim",{{"FOV","radius",5,400,1," px"},{"Line width","width",1,4,1," px"},
        {"Show FOV","ring"},{"Target","part",{"Head","Torso"}},{"Chance","chance",0,100,1,"%"},
        {"Include bots","bots"},{"Team check","teams"}}},
    {"Third Person","third",{{"Distance","zoom",3,14,.5},{"Shoulder","side",-3,3,.25}}},
    {"Hitbox","box",{{"Head size","expand",1,6,.1,"×"},{"Show heads","visual"}}},
    {"BunnyHop","hop",{{"Per jump","gain",1,12,.5},{"Speed limit","cap",16,65,1},
        {"Chain window","window",.1,.6,.05," s"}}},
    {"Strafe","strafe",{{"Extra speed","boost",1,45,1," st/s"}}},
    {"Sky Shaders","sky",{{"Style","theme",{"Sunset","Dusk","Polar","Rose"}},{"Bloom","glow",0,100,1,"%"},{"Contrast","contrast",0,35,1,"%"},
        {"Custom time","customTime"},{"Time of day","clock",0,23.75,.25," h"}}},
    {"Fog","fog",{{"Color","mist",{"Ice","Lilac","Gold"}},{"Density","density",0,65,1,"%"},{"Haze","haze",0,6,.1}}},
    {"BoxESP","esp",{{"Visible","openColor","palette"},{"Behind wall","wallColor","palette"},
        {"Names","names"},{"HP number","hpText"},{"Distance","distance"},{"Visible only","visibleOnly"},
        {"Range","range",30,800,10}}},
    {"World","world",{{"Tone","toneWorld",{"Neutral","Cold","Amber","Violet"}},
        {"Weather","weather",{"Off","Snow","Rain","Ash"}},{"Particles","rate",10,220,5,"/s"},
        {"Ambient","lightMix",0,65,1,"%"},{"Saturation","saturation",-100,80,5,"%"},
        {"Exposure","exposure",-1,1,.05},{"Sun rays","rays",0,35,1,"%"},{"Shadows","shadow"}}},
    {"Hit Sound","sound",{{"Tone","tone",{"Marker","Bell","Ping","Spark"}},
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
        {"First person","fpPose"},{"Pose indicator","poseMeter"},{"Share pitch","sharePitch"}}},
    {"Custom FOV","customFov",{{"Camera FOV","screenFov",40,120,1,"°"},{"Keep scope zoom","keepScope"}}},
    {"Hands","hands",{{"Distance","depth",-1,2,.05},{"Horizontal","horiz",-1,1,.05},
        {"Vertical","vert",-1,1,.05},{"Roll","roll",-45,45,1,"°"},{"Reset in scope","keepHands"}}}
}
local binds={}
-- Two alternating local JSON snapshots. A partial write leaves the other version usable.
local function installProfile()
    local json=game:GetService("HttpService")
    local prefix="MondayHvH_"..tostring(cfg.place).."_"..tostring(me.UserId).."_"
    local rev,slot=0,0
    local available=type(readfile)=="function" and type(writefile)=="function"
    local status=text(panel,"",139,13,65,25,10)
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
        if finite(data.x) and finite(data.y) then
            buttonX,buttonY=math.clamp(data.x,0,1),math.clamp(data.y,0,1)
        end
        local taken={}
        for _,def in ipairs(pages) do
            local k=def[2]
            local b=type(data.binds)=="table" and data.binds[k]
            if type(b)=="table" and finite(b.x) and finite(b.y) and finite(b.size) then
                local code=b.code
                if type(code)~="string" or #code>24 or code=="RightShift" or code=="Unknown" or taken[code] then code=nil end
                if code then taken[code]=true end
                binds[k]={x=math.clamp(b.x,0,1),y=math.clamp(b.y,0,1),size=math.clamp(math.floor(b.size+.5),64,176),code=code}
            end
        end
        if data.tab=="More" then menu=more elseif data.tab=="Visuals" then menu=visuals elseif data.tab=="FX" then menu=effects end
        if type(data.open)=="boolean" then panel.Visible=data.open end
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
            local payload={schema=1,colorRevision=1,rev=rev+1,options=opt,binds=binds,tab=menu==more and "More" or menu==effects and "FX" or menu==visuals and "Visuals" or "Play",
                page=current~=menu and title.Text or "",open=editing or panel.Visible,x=buttonX,y=buttonY}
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
    on(gui.Destroying,function() flush() ready=false end)
    return function(views)
        local page=best and views[best.page]
        if page and page.tab==menu then view(page.frame,best.page,page.height)
        else view(menu,"Monday",322) end
        ready=true
        if not best or not best.colorRevision then saveProfile() end
    end
end
local finishProfile=installProfile()
local views={}
local function cycle(parent,y,key,names)
    local row=tile(parent,0,y,234,40,slate)
    local index=1
    for i,n in ipairs(names) do if opt[key]==n then index=i end end
    local value=text(row,"",40,0,154,40,14,true)
    value.TextColor3=gold
    local function change(step)
        index=(index-1+step)%#names+1
        opt[key]=names[index]
        value.Text=names[index]
        if step~=0 then saveProfile() end
    end
    local left=text(row,"‹",0,0,40,40,24,true)
    local right=text(row,"›",194,0,40,40,24,true)
    on(left.Activated,function() change(-1) end)
    on(right.Activated,function() change(1) end)
    on(value.Activated,function() change(1) end)
    change(0)
end
local preview,info,sample
local fxStatus=text(effects,"",4,186,226,20,11)
fxStatus.TextColor3=muted
fxStatus.TextXAlignment=Enum.TextXAlignment.Center
for i,def in ipairs(pages) do
    local tab=i<=5 and home or (i<=10 and visuals or i<=14 and effects or more)
    local row=switch(tab,(i>=15 and i-15 or (i-1)%5)*45,def[1],def[2],true)
    local gear=text(row,"⚙",193,3,34,34,20,true)
    gear.BackgroundColor3=ink
    gear.BackgroundTransparency=.35
    gear.TextColor3=muted
    local page=group()
    local y=0
    for _,r in ipairs(def[3]) do
        if r[3]=="palette" then swatches(page,y,r[1],r[2])
        elseif type(r[3])=="table" and #r[3]>4 then cycle(page,y,r[2],r[3])
        elseif type(r[3])=="table" then options(page,y,r[2],r[3])
        elseif r[3] then slider(page,y,r) y=y+16
        else switch(page,y,r[1],r[2],false) end
        y=y+45
    end
    if def[2]=="cross" then
        local card=tile(page,0,y,234,64,ink,.38)
        gradient(card,rgb(33,29,27),rgb(69,53,42))
        sample=make("Frame",card,{Size=px(0,0),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1})
        y=y+69
    end
    if def[2]=="sound" then
        preview=text(page,"▶   Preview",0,y,234,38,14,true)
        preview.BackgroundColor3=gold
        preview.BackgroundTransparency=0
        preview.TextColor3=ink
        info=text(page,"",2,y+41,230,20,11)
        info.TextColor3=muted
        on(preview.Activated,function() playSound(true) end)
        y=y+67
    end
    if tab==effects then
        local test=text(page,(def[2]=="lines" or def[2]=="trails") and "Preview  •  4 s" or "Preview",0,y,234,38,14,true)
        test.BackgroundTransparency=0
        test.BackgroundColor3=gold
        test.TextColor3=ink
        on(test.Activated,function() fx.preview(def[2]) end)
        y=y+44
    end
    views[def[1]]={frame=page,height=y+59,tab=tab}
    on(gear.Activated,function() view(page,def[1],y+59) end)
end
finishProfile(views)
-- Bind positions are fractions of the usable area after subtracting the button size.
do
    local buttons,selected,holding,waiting={},1,nil,false
    local open=text(more,"Edit binds",0,180,234,40,14,true)
    open.BackgroundTransparency=0
    open.BackgroundColor3=gold
    open.TextColor3=ink
    local dock=tile(gui,0,0,316,98,ink,.26)
    dock.AnchorPoint=Vector2.new(.5,0)
    dock.Position=UDim2.new(.5,0,0,12)
    dock.Active=true
    dock.ZIndex=10
    dock.Visible=false
    local ds=make("UIScale",dock,{Scale=1})
    make("UIStroke",dock,{Color=orange,Transparency=.3})
    local function chip(label,x,y,w,accent)
        local b=text(dock,label,x,y,w,36,13,true)
        b.BackgroundTransparency=0
        b.BackgroundColor3=accent and gold or slate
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
    local fill=tile(rail,0,0,0,4,orange)
    local knob=tile(rail,0,0,15,15,gold)
    knob.AnchorPoint=mid
    local amount=text(resize,"",132,0,47,38,12)
    amount.TextXAlignment=Enum.TextXAlignment.Center
    local function key() return pages[selected][2] end
    local function layoutBind(k)
        local b,btn=binds[k],buttons[k]
        btn.Visible=b~=nil
        if not b then return end
        local s=gui.AbsoluteSize
        local w,h=b.size,math.floor(b.size*.44+.5)
        btn.Size=px(w,h)
        btn.TextSize=math.floor(w*.137)
        btn.Position=px(math.floor(b.x*math.max(0,s.X-w)+.5),math.floor(b.y*math.max(0,s.Y-h)+.5))
        btn.BackgroundColor3=opt[k] and orange or ink
        btn.TextColor3=opt[k] and ink or white
        btn.ZIndex=editing and (key()==k and 9 or 8) or 3
        btn.Edge.Color=editing and key()==k and white or gold
        btn.Edge.Thickness=editing and key()==k and 2 or 1
        btn.Edge.Transparency=(editing or opt[k]) and 0 or .46
    end
    local function refresh()
        ds.Scale=math.clamp((gui.AbsoluteSize.X-16)/316,.25,1)
        local b=binds[key()]
        name.Text=pages[selected][1]
        add.Text=b and "Delete" or "Add"
        add.TextColor3=b and rgb(255,149,96) or gold
        keyBtn.Visible=b~=nil
        resize.Visible=b~=nil
        if b then
            keyBtn.Text=waiting and "Press…" or b.code or "Key"
            keyBtn.TextSize=#keyBtn.Text>8 and 10 or 13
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
        local btn=text(gui,def[1],0,0,96,42,13,true)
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
    on(prev.Activated,function() focus(selected-1) end)
    local function advance() focus(selected+1) end
    on(nextBtn.Activated,advance)
    on(name.Activated,advance)
    on(flip.Activated,function()
        local y=1-dock.AnchorPoint.Y
        dock.AnchorPoint=Vector2.new(.5,y)
        dock.Position=UDim2.new(.5,0,y,y==1 and -12 or 12)
    end)
    on(add.Activated,function()
        local k=key()
        if binds[k] then binds[k]=nil
        else
            local n=0
            for _ in pairs(binds) do n=n+1 end
            binds[k]={x=.14+(n%4)*.24,y=.36+(math.floor(n/4)%5)*.13,size=100}
        end
        focus(selected)
        saveProfile()
    end)
    on(keyBtn.Activated,function()
        if binds[key()] then waiting=not waiting refresh() end
    end)
    on(input.InputBegan,function(i,used)
        if i.UserInputType~=Enum.UserInputType.Keyboard or input:GetFocusedTextBox() then return end
        local code=i.KeyCode.Name
        if code=="Unknown" or code=="RightShift" then return end
        if editing and waiting then
            if code~="Escape" then
                for _,b in pairs(binds) do if b.code==code then b.code=nil end end
                binds[key()].code=code~="Backspace" and code or nil
                saveProfile()
            end
            waiting=false
            refresh()
        elseif not editing and not used then
            for k,b in pairs(binds) do if b.code==code then toggle(k) break end end
        end
    end)
    on(open.Activated,function()
        editing,dock.Visible,panel.Visible,fab.Visible=true,true,false,false
        focus(selected)
    end)
    on(done.Activated,function()
        editing,dock.Visible,fab.Visible=false,false,true
        focus(selected)
        openMenu(true)
    end)
    refresh()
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
local function choose(cam,char,allowAim)
    local ray=filter(char)
    local center=cam.ViewportSize*.5
    local origin=cam.CFrame.Position
    local best,chosen=math.huge,nil
    local function check(model,isPlayer)
        if not model or model==char or not model:IsDescendantOf(workspace) then return end
        local hum=model:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 then return end
        local function candidate(name,box)
            local part=model:FindFirstChild(name)
            if not part or not part:IsA("BasePart") then return end
            local delta=part.Position-origin
            if delta.Magnitude<.01 or delta.Magnitude>800 then return end
            local p,visible=cam:WorldToViewportPoint(part.Position)
            if not visible or p.Z<=0 then return end
            local d=(Vector2.new(p.X,p.Y)-center).Magnitude
            if d>=best then return end
            if box then
                if not intersects(part,origin,cam.CFrame.LookVector,opt.expand) then return end
            elseif d>opt.radius then return end
            local hit=workspace:Raycast(origin,delta,ray)
            if hit and not hit.Instance:IsDescendantOf(model) then return end
            best,chosen=d,part
        end
        if isPlayer and opt.box then candidate("Head",true) end
        if allowAim then candidate(opt.part,false) end
    end
    for _,pl in ipairs(players:GetPlayers()) do
        if pl~=me and not (opt.teams and me.Team and not me.Neutral and not pl.Neutral and me.Team==pl.Team) then
            check(pl.Character,true)
        end
    end
    local bots=allowAim and opt.bots and workspace:FindFirstChild(cfg.bots)
    if bots then for _,bot in ipairs(bots:GetChildren()) do check(bot,false) end end
    return chosen
end
local state,dead
local function active(cam,char)
    if not cam or not char or cam.CameraType==Enum.CameraType.Scriptable then return false end
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health<=0 or (cam.CameraSubject~=hum and cam.CameraSubject~=char and not (cam.CameraSubject and cam.CameraSubject:IsDescendantOf(char))) then return false end
    if state then return state.Is("Match") end
    return me.CameraMode==Enum.CameraMode.LockFirstPerson
end
-- Local cosmetic heads. Only appearance objects are copied into the scene.
local copies={}
local function clearHeads()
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
local function heads(live)
    if not (live and opt.box and opt.visual and opt.expand>1) then
        if next(copies) then clearHeads() end
        return
    end
    for _,entry in pairs(copies) do entry.keep=false end
    for _,pl in ipairs(players:GetPlayers()) do
        local char=pl.Character
        if pl~=me and char and not (opt.teams and me.Team and not me.Neutral and not pl.Neutral and me.Team==pl.Team) then
            local head=char:FindFirstChild("Head")
            local hum=char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health>0 and head and head:IsA("BasePart") and head.Transparency<1
                and head.LocalTransparencyModifier<1 and head:IsDescendantOf(workspace) then
                local entry=copies[head]
                if not entry then
                    entry=createHead(head)
                    copies[head]=entry
                end
                if entry then
                    entry.keep=true
                    if entry.factor~=opt.expand then
                        entry.model:ScaleTo(opt.expand)
                        entry.factor=opt.expand
                    end
                    entry.copy.CFrame=head.CFrame
                    entry.copy.Transparency=head.Transparency
                    entry.copy.Color=head.Color
                end
            end
        end
    end
    for head,entry in pairs(copies) do
        if not entry.keep then entry.model:Destroy() copies[head]=nil end
    end
end
-- Jump chains only add horizontal speed. Never alter WalkSpeed or jump height.
local lighting=game:GetService("Lighting")
local skies={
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
        lighting.OutdoorAmbient=preset[3]
        skyState.cc.TintColor=preset[2]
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
        a.Color=fogColors[opt.mist]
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
    local tint=tones[opt.toneWorld]
    lighting.GlobalShadows=opt.shadow
    lighting.Ambient=worldState.ambient:Lerp(tint,opt.lightMix/100)
    lighting.ExposureCompensation=opt.exposure
    worldState.grade.Saturation=opt.saturation/100
    worldState.grade.TintColor=tint
    worldState.sun.Intensity=opt.rays/100
    worldState.sun.Enabled=opt.rays>0
    local cam=workspace.CurrentCamera
    if weather and (weather.mode~=opt.weather or weather.part.Parent~=cam) then
        weather.part:Destroy()
        weather=nil
    end
    if opt.weather=="Off" or not cam then return end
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
            Color=ColorSequence.new(ember and rgb(255,135,53) or snow and white or rgb(255,190,86)),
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
local corners={}
for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
    table.insert(corners,Vector3.new(x*.5,y*.5,z*.5))
end end end
local function bodyBounds(cam,item,now)
    if now>=item.partsAt then
        item.partsAt=now+.25
        item.parts={}
        for _,part in ipairs(item.char:GetChildren()) do
            if part:IsA("BasePart") and part.Name~="HumanoidRootPart" and
                (part.Name=="Head" or part.Name:find("Torso") or part.Name:find("Arm") or
                 part.Name:find("Leg") or part.Name:find("Hand") or part.Name:find("Foot")) then
                table.insert(item.parts,part)
            end
        end
    end
    local l,t,r,b=math.huge,math.huge,-math.huge,-math.huge
    for _,part in ipairs(item.parts) do
        if part.Parent==item.char then
            local cf,size=part.CFrame,part.Size
            for _,corner in ipairs(corners) do
                local p=cam:WorldToViewportPoint(cf*(size*corner))
                if p.Z>.15 then
                    l,t=math.min(l,p.X),math.min(t,p.Y)
                    r,b=math.max(r,p.X),math.max(b,p.Y)
                end
            end
        end
    end
    local v=cam.ViewportSize
    if r<=l or b<=t or l>v.X or t>v.Y or r<0 or b<0 then return end
    return math.floor(l)-1,math.floor(t)-1,math.ceil(r)+1,math.ceil(b)+1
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
    local x,y,r,b=bodyBounds(cam,item,now)
    if not x then item.box.Visible=false return end
    if now>=item.checkAt then
        item.checkAt=now+.065
        local torso=item.char:FindFirstChild("UpperTorso") or item.char:FindFirstChild("Torso") or root
        item.seen=sight(eye,head,ray) or sight(eye,torso,ray) or sight(eye,root,ray)
    end
    if opt.visibleOnly and not item.seen then item.box.Visible=false return end
    local tint=palette[item.seen and opt.openColor or opt.wallColor]
    item.box.Position=px(x,y)
    item.box.Size=px(r-x,b-y)
    item.outline.Color=tint
    item.name.Text=pl.DisplayName
    item.name.Visible=opt.names
    item.name.TextColor3=tint
    item.distance.Text=tostring(math.floor(dist+.5)).." st"
    item.distance.Visible=opt.distance
    local frac=math.clamp(h.Health/math.max(1,h.MaxHealth),0,1)
    item.bar.Size=UDim2.new(0,2,frac,0)
    item.bar.BackgroundColor3=rgb(255,78,12):Lerp(rgb(255,226,66),frac)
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
local function moveStep()
    if not opt.strafe and not opt.hop and not boosted and not lastHum then return end
    local char=me.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or root.Anchored or hum.WalkSpeed<=0 or hum.Sit or hum.PlatformStand
        or not active(workspace.CurrentCamera,char) then
        stopStrafe()
        resetChain()
        return
    end
    local mode=hum:GetState()
    local air=mode==HS.Jumping or mode==HS.Freefall
    if not air and mode~=HS.Running and mode~=HS.Landed and mode~=HS.RunningNoPhysics then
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
local function soundFor(name)
    if not cache[name] then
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
            if not sound.IsLoaded then info.Text="Audio unavailable • try another" return end
            emit(sound)
            info.Text=customFeedback and "Preview" or "Enable in-game Hit Sound"
        end)
    elseif sound.IsLoaded then emit(sound) return true end
    return false
end
local lastHit=-math.huge
task.spawn(function()
    for _,name in ipairs({"Marker","Bell","Ping","Spark"}) do soundFor(name) end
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
        if dead or not char:GetAttribute("IsFiring") then pending=nil return end
        if not (opt.aim or opt.box) then return end
        local cam=workspace.CurrentCamera
        if not active(cam,char) then return end
        local tool=char:FindFirstChildOfClass("Tool")
        if not tool or not tool:FindFirstChild("Muz") then return end
        local allow=opt.aim and math.random(100)<=opt.chance
        local part=choose(cam,char,allow)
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
local function undo()
    if savedCam and savedCam.Parent and savedCam.CFrame==renderFrame then
        savedCam.CFrame=eyeFrame
    end
    savedCam=nil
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
local function renderCamera()
    local cam,char=workspace.CurrentCamera,me.Character
    local live=active(cam,char)
    draw(live and opt.aim and opt.ring)
    heads(live)
    local shot=pending
    pending=nil
    if live and shot and shot.cam==cam and os.clock()-shot.time<.12 and
        shot.tool.Parent==char and shot.part:IsDescendantOf(workspace) and (opt.aim or opt.box) then
        face(cam,shot.part)
    else
        shot=nil
    end
    if not live or not opt.third then return end
    local cf=cam.CFrame
    local offset=cf:VectorToWorldSpace(Vector3.new(opt.side,.65,opt.zoom))
    local params=filter(char)
    params.RespectCanCollide=true
    local hit=workspace:Spherecast(cf.Position,.24,offset,params)
    local distance=hit and math.max(0,hit.Distance-.12) or offset.Magnitude
    if distance<1 then
        if fx.closeView then fx.closeView(cam) end
        return
    end
    savedCam,eyeFrame=cam,cf
    cam.CFrame=cf+offset.Unit*distance
    if shot then face(cam,shot.part) end
    renderFrame=cam.CFrame
    show(char,0)
    show(workspace:FindFirstChild(cfg.view),1)
end
local function render()
    local cam=workspace.CurrentCamera
    local char=me.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local live=cam and hum and hum.Health>0 and ((state and state.Is("Match")) or active(cam,char))
    overlay(cam,live)
end
-- Local screen effects. The dump's GunHud and Effect.Effects both use ConfirmedElim.
do
    local tau=math.pi*2
    local random=Random.new()
    local screen,frameFn,start,duration,previewing
    local lastRandom=0
    local function clear()
        if screen then screen:Destroy() end
        screen,frameFn=nil,nil
    end
    fx.clearScreen=clear
    local function element(color,round)
        return make("Frame",screen,{AnchorPoint=mid,BackgroundColor3=color,BorderSizePixel=0,
            BackgroundTransparency=1,Size=px(0,0)},round)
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
            local arc=beam(parent,ring.nodes[i],ring.nodes[i%4+1],.1,palette[opt.jumpColor],.85)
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
            local color=opt.rainbow and Color3.fromHSV((phase*.1+i/n)%1,.68,1) or palette[opt.lineColor]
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
        local colorDirty=rig.color~=opt.trailColor or rig.rainbow~=opt.trailRainbow or
            (opt.trailRainbow and now-rig.lastColor>.05)
        local baseColor=palette[opt.trailColor]
        local function colorOf(k)
            if opt.trailRainbow then return Color3.fromHSV((now*.18+k)%1,.8,1) end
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
                    color=opt.trailRainbow and colorOf(s.offset) or baseColor:Lerp(white,s.offset*.8)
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
        rig.color,rig.rainbow=opt.trailColor,opt.trailRainbow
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
        previewEnd=os.clock()+((key=="lines" or key=="trails") and 4 or key=="jumpFX" and opt.jumpTime or opt.fxTime)+.12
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
        resetTrails()
        if jumpConn then jumpConn:Disconnect() end
        fx.clearScreen()
        cleanJumps()
        resetLines()
    end
end

local token=cfg.step..tostring(os.clock())
-- Reticle geometry is rebuilt only on a style change.
local function installOptics()
    local function buildSight(parent)
        parent:ClearAllChildren()
        local style,l,g,w=opt.reticle,opt.length,opt.gap,opt.weight
        local color=palette[opt.crossColor]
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
        if sight.Visible or (panel.Visible and current==views.Crosshair.frame) then
            local key=table.concat({opt.reticle,opt.crossColor,opt.length,opt.gap,opt.weight,tostring(opt.border)},"/")
            if key~=styleKey then
                buildSight(sight)
                buildSight(sample)
                styleKey=key
            end
        end
    end
    task.spawn(function()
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
    -- This meter measures local orientation only.
    local monitor,needle,caption
    local function showPose(cam,char,visibleTorso)
        if not opt.poseMeter or not char or char~=posedChar or not opt.anti or not cam then
            if monitor then monitor.Visible=false end
            return
        end
        local root=char:FindFirstChild("HumanoidRootPart")
        if not root then if monitor then monitor.Visible=false end return end
        if not monitor then
            monitor=tile(gui,0,0,150,38,ink)
            monitor.BackgroundTransparency=.14
            monitor.AnchorPoint=Vector2.new(.5,1)
            monitor.Position=UDim2.new(.5,0,1,-22)
            monitor.ZIndex=2
            make("UIStroke",monitor,{Thickness=1,Color=orange,Transparency=.48})
            local disc=tile(monitor,4,4,30,30,slate)
            needle=make("Frame",disc,{BackgroundTransparency=1,Size=px(30,30)})
            tile(needle,14,5,2,18,gold)
            tile(needle,9,8,9,2,gold).Rotation=-48
            tile(needle,12,8,9,2,gold).Rotation=48
            tile(needle,13,19,4,4,orange)
            caption=text(monitor,"",41,0,106,38,12)
            caption.TextColor3=gold
        end
        local r,c=root.CFrame.RightVector,cam.CFrame.RightVector
        local heading=math.atan2(-r.Z,r.X)
        if visibleTorso then
            local forward=visibleTorso.CFrame.LookVector
            heading=math.atan2(-forward.X,-forward.Z)
        end
        local y=math.deg(heading-math.atan2(-c.Z,c.X))
        y=math.floor(y+.5)%360
        if y>180 then y=y-360 end
        local p=math.floor(math.deg(bodyPitch)+.5)
        monitor.Visible=true
        needle.Rotation=-y
        caption.Text=string.format("Y %d°  P %d°",y,p)
    end
    local function renderHands(cam,scoped)
        local useHands=opt.hands and not (opt.keepHands and scoped)
        if opt.anti and posedChar==me.Character and opt.fpPose and not scoped then
            firstPose(cam,workspace:FindFirstChild(cfg.view),useHands)
        elseif useHands then hands(cam,workspace:FindFirstChild(cfg.view)) end
    end
    function fx.closeView(cam)
        renderHands(cam,aiming or (scope and scope.Parent and scope.Visible))
    end
    local function updateView()
        if dead then return end
        local cam=workspace.CurrentCamera
        local live=(opt.customFov or opt.hands or opt.cross or opt.anti) and active(cam,me.Character)
        local overlay=live and pg:FindFirstChild("GunOverlay")
        if overlay~=hudRef then
            hudRef=overlay
            scope=overlay and overlay:FindFirstChild("Scope",true)
        end
        local scoped=aiming or (scope and scope.Parent and scope.Visible)
        cameraFov(cam,live and opt.customFov and not (opt.keepScope and scoped))
        if live and not opt.third then renderHands(cam,scoped) end
        if not opt.third or not live then showPose(cam,live and me.Character) end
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
    -- Build one local render rig per R6 appearance. The FPS camera may reorient
    -- the live assembly between simulation and display. Draw all parts from
    -- the same absolute pose that drives the character and its held model.
    local function bendPitch()
        if opt.pitchMode=="Natural" then return 0 end
        return math.clamp(bodyPitch*.26,math.rad(-22),math.rad(16))
    end
    local function bodyFrames(root,torso,view,enabled)
        local right=view.RightVector
        local yaw=enabled and bodyYaw or 0
        local facing=math.atan2(-right.Z,right.X)+yaw
        local hipY=-torso.Size.Y*.5
        local side=math.clamp(math.sin(yaw)*1.5,-1,1)
        local roll=math.rad(opt.bodyLean)*side
        if opt.yawMode=="HvH" then roll=roll*.36 end
        local spine=root:FindFirstChild("RootJoint")
        local position=root.CFrame.Position
        if spine and spine:IsA("Motor6D") and spine.Part0==root and spine.Part1==torso then
            position=(root.CFrame*spine.C0*spine.Transform*spine.C1:Inverse()).Position
        end
        local lower=CFrame.new(position)*CFrame.Angles(0,facing,0)
        if not enabled then return lower,lower end
        local upper=lower*CFrame.new(0,hipY,0)*CFrame.Angles(bendPitch(),0,roll)*CFrame.new(0,-hipY,0)
        return upper,lower
    end
    local bones={
        {"Head","Neck"},{"Left Arm","Left Shoulder"},{"Right Arm","Right Shoulder"},
        {"Left Leg","Left Hip",true},{"Right Leg","Right Hip",true}
    }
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
    local avatar,failedChar,retryAt
    local function clearAvatar()
        if avatar then
            for _,link in ipairs(avatar.links) do link:Disconnect() end
            avatar.model:Destroy()
            avatar=nil
        end
    end
    local function buildAvatar(char,root,torso)
        local model=Instance.new("Model")
        model.Name="MondayThirdPerson"
        local rig={model=model,char=char,root=root,torso=torso,parts={},extras={},links={}}
        local function add(name,src)
            local copy=visualPart(src,model)
            if copy then rig.parts[name]=copy end
            return copy
        end
        if not add("Torso",torso) then model:Destroy() return end
        for _,entry in ipairs(bones) do
            local part=char:FindFirstChild(entry[1])
            local joint=torso:FindFirstChild(entry[2])
            if not (joint and joint:IsA("Motor6D") and joint.Part0==torso and joint.Part1==part
                and add(entry[1],part)) then model:Destroy() return end
        end
        for _,item in ipairs(char:GetChildren()) do
            if item:IsA("Accessory") then
                local h=item:FindFirstChild("Handle")
                local weld=h and h:FindFirstChild("AccessoryWeld")
                local base=weld and weld:IsA("JointInstance") and (weld.Part0==h and weld.Part1 or weld.Part0)
                if base and rig.parts[base.Name] then
                    local copy=visualPart(h,model)
                    if copy then
                        table.insert(rig.extras,{part=copy,base=rig.parts[base.Name],offset=base.CFrame:ToObjectSpace(h.CFrame)})
                    end
                end
            elseif item.Archivable and (item:IsA("Clothing") or item:IsA("ShirtGraphic")
                or item:IsA("CharacterMesh") or item:IsA("BodyColors")) then
                local copy=item:Clone()
                if copy then copy:ClearAllChildren() copy.Parent=model end
            end
        end
        -- A passive Humanoid lets Roblox draw classic clothing on named limbs.
        local hum=Instance.new("Humanoid")
        hum.RequiresNeck=false
        hum.EvaluateStateMachine=false
        hum.AutoRotate=false
        hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
        hum.Parent=model
        local function dirty(item)
            if item:IsA("Accessory") or item:IsA("BasePart") or item:IsA("Clothing")
                or item:IsA("CharacterMesh") or item:IsA("ShirtGraphic") then rig.dirty=true end
        end
        rig.links={char.ChildAdded:Connect(dirty),char.ChildRemoved:Connect(dirty)}
        return rig
    end
    local function drawAvatar(char,root,torso,upper,lower,pose)
        if avatar and (avatar.char~=char or avatar.root~=root or avatar.torso~=torso or avatar.dirty
            or avatar.model.Parent~=savedCam) then clearAvatar() end
        if not avatar then
            if failedChar==char and os.clock()<retryAt then return end
            local ok,rig=pcall(buildAvatar,char,root,torso)
            if not ok or not rig then
                if failedChar~=char then warn("Monday: R6 appearance not ready",rig) end
                failedChar,retryAt=char,os.clock()+.5
                return
            end
            failedChar,avatar=nil,rig
        end
        local parts=avatar.parts
        parts.Torso.CFrame=upper
        for _,entry in ipairs(bones) do
            local joint=torso:FindFirstChild(entry[2])
            if not joint or not joint.Part1 or joint.Part1.Parent~=char then clearAvatar() return end
            local motion=(pose and pose[entry[2]]) or joint.Transform
            local basis=entry[3] and lower or upper
            parts[entry[1]].CFrame=basis*joint.C0*motion*joint.C1:Inverse()
        end
        for _,e in ipairs(avatar.extras) do e.part.CFrame=e.base.CFrame*e.offset end
        avatar.model.Parent=savedCam
        return parts.Torso
    end
    -- Reuse the place's own third-person animation evaluator, including reloads.
    local anim,poseState
    task.spawn(function()
        local ok,w=pcall(module,"Shared.Animation.WeaponPose")
        local ok2,s=pcall(module,"Shared.Animation.PoseState")
        if ok and ok2 and type(w)=="table" and type(s)=="table" and not dead then anim,poseState=w,s end
    end)
    local function evaluate(char,torso,grip,viewPitch)
        local rs,ls,neck=torso:FindFirstChild("Right Shoulder"),torso:FindFirstChild("Left Shoulder"),torso:FindFirstChild("Neck")
        if not (anim and rs and ls and grip and grip.Part1) then return end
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
    local function drawGun(torsoPose,fullBody,char,weapon)
        if dead or not savedCam or not char or not weapon or not opt.third then clearGun() return end
        local torso=char:FindFirstChild("Torso")
        local grip=torso and torso:FindFirstChild("ToolGrip")
        local tool=char:FindFirstChildOfClass("Tool")
        local attach=grip and grip.Part1
        if not (tool and attach and (fullBody or grip.Part0~=torso) and attach:IsDescendantOf(tool)) then clearGun() return end
        local scaleFactor=tool:GetScale()
        if scaleFactor~=scaleFactor or scaleFactor<.02 or scaleFactor>5 then clearGun() return end
        if sourceTool~=tool or sourcePart~=attach or math.abs(scaleFactor-sourceScale)>.001 then
            clearGun()
            copyGun(tool,attach,scaleFactor)
        end
        if proxy then
            local c1=grip.C1
            local target=torsoPose*weapon*(CFrame.new(c1.Position/scaleFactor)*c1.Rotation):Inverse()
            proxy:PivotTo(target*proxy.PrimaryPart.PivotOffset)
            proxy.Parent=savedCam
            show(tool,1)
            return true
        end
    end
    local poseFrame
    local function drawCharacter()
        local char=me.Character
        if dead or not opt.third or not char or not savedCam or savedCam~=workspace.CurrentCamera then
            clearGun()
            clearAvatar()
            if opt.third and monitor then monitor.Visible=false end
            return
        end
        local root=char:FindFirstChild("HumanoidRootPart")
        local torso=char:FindFirstChild("Torso")
        if not root or not torso then clearGun() clearAvatar() return end
        local enabled=opt.anti and posedChar==char and not root.Anchored and
            not (opt.pauseShot and char:GetAttribute("IsFiring"))
        local upper,lower=bodyFrames(root,torso,savedCam.CFrame,enabled)
        local pose,weapon=poseFrame,gunPose
        if not enabled then
            -- Keep the same shoulder-camera presentation when firing or disabling AntiAim.
            local ok,p,g=pcall(evaluate,char,torso,torso:FindFirstChild("ToolGrip"),nativePitch(savedCam))
            pose,weapon=ok and p or nil,ok and g or nil
        end
        local visible=drawAvatar(char,root,torso,upper,lower,pose)
        if visible then
            show(char,1)
            if not drawGun(upper,true,char,weapon) then show(char:FindFirstChildOfClass("Tool"),0) end
        else
            drawGun(torso.CFrame,false,char,weapon)
        end
        showPose(savedCam,enabled and char,visible or torso)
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
        poseFrame,posedChar,gunPose=nil,nil,nil
        if monitor then monitor.Visible=false end
        clearPose()
        if owner and owner.Parent and owner.AutoRotate==false then owner.AutoRotate=prior end
        if align and align.Parent and align.CFrame==goal then align.CFrame=priorGoal end
        owner,align=nil,nil
    end
    local joints={"Right Shoulder","Left Shoulder","ToolGrip","Neck"}
    local function turn(dt)
        clearPose()
        local char,cam=me.Character,workspace.CurrentCamera
        if dead or not opt.anti or not active(cam,char) or (opt.pauseShot and char:GetAttribute("IsFiring")) then release() return end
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
        gunPose,poseFrame=nil,nil
        local torso=char:FindFirstChild("Torso")
        if torso then
            local ok,pose,weapon=pcall(evaluate,char,torso,torso:FindFirstChild("ToolGrip"))
            if ok and pose then gunPose,poseFrame=weapon,pose else pose=nil end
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
                    if target then
                        if not poseFrame then poseFrame={} end
                        poseFrame[name]=target
                        originalPose[j]=j.Transform
                        j.Transform=target
                        written[j]=j.Transform
                    end
                end
            end
        end
    end
    on(run.PreSimulation,turn)
    local function reset()
        removeOffset()
        cameraFov(nil,false)
        unmask()
        stopSharing()
        clearAvatar()
        clearGun()
        failedChar=nil
        release()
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
on(gui.Destroying,function()
    dead=true
    fx.resetView()
    fx.cleanup()
    stopStrafe()
    clearESP()
    resetWorld()
    resetLight()
    clearHeads()
    if hud and customFeedback and hud.HitFeedback==customFeedback then hud.HitFeedback=oldFeedback end
    run:UnbindFromRenderStep(before)
    run:UnbindFromRenderStep(after)
    run:UnbindFromRenderStep(token.."ESP")
    undo()
    if fireConn then fireConn:Disconnect() end
    for _,c in ipairs(connections) do c:Disconnect() end
end)
run:BindToRenderStep(before,Enum.RenderPriority.Camera.Value-2,undo)
run:BindToRenderStep(after,Enum.RenderPriority.Last.Value-1,renderCamera)
run:BindToRenderStep(token.."ESP",Enum.RenderPriority.Last.Value,render)
task.spawn(function()
    local ok,s=pcall(module,cfg.state)
    if dead then return end
    if ok and type(s)=="table" and type(s.Is)=="function" then state=s end
end)
