-- X-ZENO v7.0 - AIMBOT SMOOTHNESS FIXED
-- made by notevenminimumwage on discord

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Config = {
    ESP = {
        Enabled = true,
        Boxes = true,
        Names = true,
        Tracers = true,
        Skeleton = true,
        HealthBar = true,
        Distance = true,
        TeamCheck = false,
        MaxDistance = 1500
    },
    Aimbot = {
        Enabled = false,
        TeamCheck = true,
        Smoothness = 15, -- Changed to integer for slider (15 = 15%)
        FOV = 150,
        ShowFOV = true
    },
    Misc = {
        Fly = false,
        FlySpeed = 50,
        Speed = false,
        WalkSpeed = 100,
        InfiniteJump = false,
        NoClip = false
    }
}

local FlyBodyGyro, FlyBodyVelocity, NoClipLoop, SpeedLoop
local ESPObjects = {}
local FOV_Circle = Drawing.new("Circle")
FOV_Circle.Thickness = 1.5
FOV_Circle.NumSides = 64

local function GetFullSkeleton(char)
    local connections = {}
    local function add(a, b) if a and b and a:IsA("BasePart") and b:IsA("BasePart") then table.insert(connections, {From = a, To = b}) end end
    
    local head = char:FindFirstChild("Head")
    local torso = char:FindFirstChild("Torso")
    local upperTorso = char:FindFirstChild("UpperTorso")
    local lowerTorso = char:FindFirstChild("LowerTorso")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    
    if upperTorso and lowerTorso then
        if head then add(head, upperTorso) end
        add(upperTorso, lowerTorso)
        if hrp then add(hrp, lowerTorso) end
        
        add(upperTorso, char:FindFirstChild("LeftUpperArm"))
        add(char:FindFirstChild("LeftUpperArm"), char:FindFirstChild("LeftLowerArm"))
        add(char:FindFirstChild("LeftLowerArm"), char:FindFirstChild("LeftHand"))
        
        add(upperTorso, char:FindFirstChild("RightUpperArm"))
        add(char:FindFirstChild("RightUpperArm"), char:FindFirstChild("RightLowerArm"))
        add(char:FindFirstChild("RightLowerArm"), char:FindFirstChild("RightHand"))
        
        add(lowerTorso, char:FindFirstChild("LeftUpperLeg"))
        add(char:FindFirstChild("LeftUpperLeg"), char:FindFirstChild("LeftLowerLeg"))
        add(char:FindFirstChild("LeftLowerLeg"), char:FindFirstChild("LeftFoot"))
        
        add(lowerTorso, char:FindFirstChild("RightUpperLeg"))
        add(char:FindFirstChild("RightUpperLeg"), char:FindFirstChild("RightLowerLeg"))
        add(char:FindFirstChild("RightLowerLeg"), char:FindFirstChild("RightFoot"))
        
    elseif torso then
        if head then add(head, torso) end
        if hrp then add(hrp, torso) end
        add(torso, char:FindFirstChild("Left Arm"))
        add(torso, char:FindFirstChild("Right Arm"))
        add(torso, char:FindFirstChild("Left Leg"))
        add(torso, char:FindFirstChild("Right Leg"))
    end
    
    return connections
end

local function StartNoClip()
    if NoClipLoop then NoClipLoop:Disconnect() end
    NoClipLoop = RunService.Stepped:Connect(function()
        if not Config.Misc.NoClip then return end
        local char = LocalPlayer.Character
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end)
end

local function StopNoClip()
    if NoClipLoop then
        NoClipLoop:Disconnect()
        NoClipLoop = nil
    end
    local char = LocalPlayer.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = true
            end
        end
    end
end

local function W2S(pos)
    local s = Camera:WorldToViewportPoint(pos)
    return s.Z > 0 and Vector2.new(s.X, s.Y) or nil
end

local function CreateDrawing(t, p)
    local ok, d = pcall(Drawing.new, t)
    if ok and d then
        for k, v in pairs(p or {}) do d[k] = v end
        d.Visible = false
        return d
    end
end

local function GetObj(p)
    if ESPObjects[p] then return ESPObjects[p] end
    local o = {
        Box = CreateDrawing("Square", {Thickness = 2}),
        Name = CreateDrawing("Text", {Size = 13, Center = true, Outline = true}),
        Tracer = CreateDrawing("Line"),
        HealthBar = CreateDrawing("Square", {Filled = true}),
        HealthOutline = CreateDrawing("Square", {Filled = false, Thickness = 1, Color = Color3.new(0,0,0)}),
        Skeleton = {}
    }
    ESPObjects[p] = o
    return o
end

local function HideESP(p)
    local o = ESPObjects[p]
    if not o then return end
    if o.Box then o.Box.Visible = false end
    if o.Name then o.Name.Visible = false end
    if o.Tracer then o.Tracer.Visible = false end
    if o.HealthBar then o.HealthBar.Visible = false end
    if o.HealthOutline then o.HealthOutline.Visible = false end
    for _, l in ipairs(o.Skeleton) do if l then l.Visible = false end end
end

local function DelObj(p)
    local o = ESPObjects[p]
    if not o then return end
    for _, v in pairs({"Box", "Name", "Tracer", "HealthBar", "HealthOutline"}) do
        if o[v] then o[v]:Remove() end
    end
    for _, l in ipairs(o.Skeleton) do if l then l:Remove() end end
    ESPObjects[p] = nil
end

local function GetBounds(char)
    local minX, minY, minZ = math.huge, math.huge, math.huge
    local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
    for _, p in pairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            local pos, size = p.Position, p.Size
            minX = math.min(minX, pos.X - size.X/2)
            minY = math.min(minY, pos.Y - size.Y/2)
            minZ = math.min(minZ, pos.Z - size.Z/2)
            maxX = math.max(maxX, pos.X + size.X/2)
            maxY = math.max(maxY, pos.Y + size.Y/2)
            maxZ = math.max(maxZ, pos.Z + size.Z/2)
        end
    end
    if minX == math.huge then return nil end
    return {Min = Vector3.new(minX, minY, minZ), Max = Vector3.new(maxX, maxY, maxZ), Center = Vector3.new((minX+maxX)/2, (minY+maxY)/2, (minZ+maxZ)/2)}
end

local function StopFly()
    if FlyBodyGyro then FlyBodyGyro:Destroy() FlyBodyGyro = nil end
    if FlyBodyVelocity then FlyBodyVelocity:Destroy() FlyBodyVelocity = nil end
    local char = LocalPlayer.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.Velocity = Vector3.new(0, 0, 0) end
    end
end

local function SetupFly()
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    StopFly()
    FlyBodyGyro = Instance.new("BodyGyro")
    FlyBodyGyro.P = 9e4
    FlyBodyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    FlyBodyGyro.CFrame = hrp.CFrame
    FlyBodyGyro.Parent = hrp
    FlyBodyVelocity = Instance.new("BodyVelocity")
    FlyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
    FlyBodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    FlyBodyVelocity.Parent = hrp
end

local function UpdateFly()
    if not Config.Misc.Fly then StopFly() return end
    local char = LocalPlayer.Character
    if not char then StopFly() return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then StopFly() return end
    if not FlyBodyGyro or not FlyBodyVelocity then SetupFly() return end
    
    local camCF = Camera.CFrame
    local dir = Vector3.new(0, 0, 0)
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + camCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - camCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - camCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + camCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end
    
    FlyBodyGyro.CFrame = camCF
    if dir.Magnitude > 0 then
        FlyBodyVelocity.Velocity = dir.Unit * Config.Misc.FlySpeed
    else
        FlyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
    end
end

local function StartSpeed()
    if SpeedLoop then SpeedLoop:Disconnect() end
    SpeedLoop = RunService.Heartbeat:Connect(function()
        if not Config.Misc.Speed then return end
        local char = LocalPlayer.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = Config.Misc.WalkSpeed end
    end)
end

local function StopSpeed()
    if SpeedLoop then SpeedLoop:Disconnect() SpeedLoop = nil end
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 16 end
    end
end

-- ==========================================
-- MAIN LOOP (WITH FIXED AIMBOT)
-- ==========================================
RunService.RenderStepped:Connect(function()
    if Config.Misc.Fly then UpdateFly() end
    
    FOV_Circle.Position = UserInputService:GetMouseLocation()
    FOV_Circle.Radius = Config.Aimbot.FOV
    FOV_Circle.Color = Color3.fromRGB(88, 101, 242)
    FOV_Circle.Visible = Config.Aimbot.Enabled and Config.Aimbot.ShowFOV
    
    if not Config.ESP.Enabled then
        for _, o in pairs(ESPObjects) do HideESP(nil, o) end
    else
        for _, p in ipairs(Players:GetPlayers()) do
            if p == LocalPlayer then continue end
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            
            if not char or not hum or hum.Health <= 0 then
                HideESP(p)
                continue
            end
            
            if Config.ESP.TeamCheck and p.Team == LocalPlayer.Team then
                HideESP(p)
                continue
            end
            
            local bounds = GetBounds(char)
            if not bounds then
                HideESP(p)
                continue
            end
            
            local dist = (bounds.Center - Camera.CFrame.Position).Magnitude
            if dist > Config.ESP.MaxDistance then
                HideESP(p)
                continue
            end
            
            local corners = {}
            for _, c in ipairs({
                Vector3.new(bounds.Min.X, bounds.Min.Y, bounds.Min.Z),
                Vector3.new(bounds.Max.X, bounds.Min.Y, bounds.Min.Z),
                Vector3.new(bounds.Min.X, bounds.Max.Y, bounds.Min.Z),
                Vector3.new(bounds.Max.X, bounds.Max.Y, bounds.Min.Z),
                Vector3.new(bounds.Min.X, bounds.Min.Y, bounds.Max.Z),
                Vector3.new(bounds.Max.X, bounds.Min.Y, bounds.Max.Z),
                Vector3.new(bounds.Min.X, bounds.Max.Y, bounds.Max.Z),
                Vector3.new(bounds.Max.X, bounds.Max.Y, bounds.Max.Z)
            }) do
                local pos = W2S(c)
                if pos then table.insert(corners, pos) end
            end
            
            if #corners < 2 then
                HideESP(p)
                continue
            end
            
            local minX, minY = math.huge, math.huge
            local maxX, maxY = -math.huge, -math.huge
            for _, c in ipairs(corners) do
                minX = math.min(minX, c.X)
                minY = math.min(minY, c.Y)
                maxX = math.max(maxX, c.X)
                maxY = math.max(maxY, c.Y)
            end
            
            local w, h = maxX - minX, maxY - minY
            local o = GetObj(p)
            
            if Config.ESP.Boxes and o.Box then
                o.Box.Size = Vector2.new(w, h)
                o.Box.Position = Vector2.new(minX, minY)
                o.Box.Color = Color3.fromRGB(88, 101, 242)
                o.Box.Visible = true
            elseif o.Box then o.Box.Visible = false end
            
            if Config.ESP.Names and o.Name then
                o.Name.Text = p.Name .. (Config.ESP.Distance and " [" .. math.floor(dist) .. "m]" or "")
                o.Name.Position = Vector2.new(minX + w/2, minY - 20)
                o.Name.Color = Color3.new(1, 1, 1)
                o.Name.Visible = true
            elseif o.Name then o.Name.Visible = false end
            
            if Config.ESP.Tracers and o.Tracer then
                o.Tracer.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
                o.Tracer.To = Vector2.new(minX + w/2, maxY)
                o.Tracer.Color = Color3.new(1, 1, 1)
                o.Tracer.Visible = true
           	elseif o.Tracer then o.Tracer.Visible = false end
            
            if Config.ESP.HealthBar and o.HealthBar and o.HealthOutline then
                local hp = math.clamp(hum.Health/hum.MaxHealth, 0, 1)
                local barH = h * 0.8
                o.HealthOutline.Size = Vector2.new(4, barH)
                o.HealthOutline.Position = Vector2.new(minX - 10, minY + (h-barH)/2)
                o.HealthOutline.Visible = true
                o.HealthBar.Color = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(0, 255, 100), hp)
                o.HealthBar.Size = Vector2.new(3, barH * hp - 1)
                o.HealthBar.Position = Vector2.new(minX - 9.5, minY + (h-barH)/2 + barH*(1-hp) + 0.5)
                o.HealthBar.Visible = true
            else
                if o.HealthBar then o.HealthBar.Visible = false end
                if o.HealthOutline then o.HealthOutline.Visible = false end
            end
            
            if Config.ESP.Skeleton then
                local conns = GetFullSkeleton(char)
                while #o.Skeleton < #conns do
                    local l = CreateDrawing("Line", {Thickness = 1.5})
                    if l then table.insert(o.Skeleton, l) end
                end
                while #o.Skeleton > #conns do
                    o.Skeleton[#o.Skeleton]:Remove()
                    table.remove(o.Skeleton)
                end
                for i, conn in ipairs(conns) do
                    local f = W2S(conn.From.Position)
                    local t = W2S(conn.To.Position)
                    if f and t then
                        o.Skeleton[i].From = f
                        o.Skeleton[i].To = t
                        o.Skeleton[i].Color = Color3.fromRGB(255, 100, 100)
                        o.Skeleton[i].Visible = true
                    else
                        o.Skeleton[i].Visible = false
                    end
                end
            else
                for _, l in ipairs(o.Skeleton) do if l then l.Visible = false end end
            end
        end
    end
    
    -- ==========================================
    -- FIXED AIMBOT (Smoothness divided by 100)
    -- ==========================================
    if Config.Aimbot.Enabled and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local target, best = nil, Config.Aimbot.FOV
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LocalPlayer then continue end
            if Config.Aimbot.TeamCheck and plr.Team == LocalPlayer.Team then continue end
            local ch = plr.Character
            if not ch then continue end
            local hm = ch:FindFirstChildOfClass("Humanoid")
            if not hm or hm.Health <= 0 then continue end
            local hd = ch:FindFirstChild("Head")
            if not hd then continue end
            local pos = W2S(hd.Position)
            if not pos then continue end
            local d = (pos - UserInputService:GetMouseLocation()).Magnitude
            if d < best then best, target = d, hd.Position end
        end
        
        if target then
            local scrPos = Camera:WorldToViewportPoint(target)
            local mousePos = UserInputService:GetMouseLocation()
            
            -- FIX: Divide by 100 to convert percentage (1-100) to decimal (0.01-1.0)
            local smooth = math.clamp(Config.Aimbot.Smoothness / 100, 0.01, 1)
            
            local deltaX = scrPos.X - mousePos.X
            local deltaY = scrPos.Y - mousePos.Y
            
            local moveX = deltaX * smooth
            local moveY = deltaY * smooth
            
            if math.abs(moveX) > 0.5 or math.abs(moveY) > 0.5 then
                pcall(function() mousemoverel(moveX, moveY) end)
            end
        end
    end
end)

Players.PlayerRemoving:Connect(DelObj)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.Space and Config.Misc.InfiniteJump then
        local char = LocalPlayer.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then hrp.Velocity = Vector3.new(hrp.Velocity.X, 60, hrp.Velocity.Z) end
        end
    end
end)

-- ==========================================
-- UI
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "XZenoFixed"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 550, 0, 400)
Main.Position = UDim2.new(0.5, -275, 0.5, -200)
Main.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 12)
UICorner.Parent = Main

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 40)
TitleBar.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Main

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 12)
TitleCorner.Parent = TitleBar

local TitleFix = Instance.new("Frame")
TitleFix.Size = UDim2.new(1, 0, 0, 15)
TitleFix.Position = UDim2.new(0, 0, 1, -15)
TitleFix.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
TitleFix.BorderSizePixel = 0
TitleFix.Parent = TitleBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0.6, 0, 1, 0)
Title.Position = UDim2.new(0, 15, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "X-ZENO v7.0"
Title.TextColor3 = Color3.fromRGB(88, 101, 242)
Title.Font = Enum.Font.SourceSansBold
Title.TextSize = 24
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

local Close = Instance.new("TextButton")
Close.Size = UDim2.new(0, 30, 0, 30)
Close.Position = UDim2.new(1, -35, 0, 5)
Close.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
Close.Text = "X"
Close.TextColor3 = Color3.new(1, 1, 1)
Close.Font = Enum.Font.SourceSansBold
Close.TextSize = 18
Close.Parent = TitleBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 8)
CloseCorner.Parent = Close

Close.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
    Config.ESP.Enabled = false
    Config.Misc.Fly = false
    StopFly()
    StopSpeed()
    StopNoClip()
end)

local TabFrame = Instance.new("Frame")
TabFrame.Size = UDim2.new(1, -20, 0, 35)
TabFrame.Position = UDim2.new(0, 10, 0, 45)
TabFrame.BackgroundTransparency = 1
TabFrame.Parent = Main

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TabLayout.Padding = UDim.new(0, 10)
TabLayout.Parent = TabFrame

local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1, -20, 0, 305)
ContentFrame.Position = UDim2.new(0, 10, 0, 85)
ContentFrame.BackgroundTransparency = 1
ContentFrame.Parent = Main

local TabContents = {}
local TabButtons = {}

local function CreateTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 120, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    btn.Text = name
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.SourceSansBold
    btn.TextSize = 14
    btn.Parent = TabFrame
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 8)
    btnCorner.Parent = btn
    
    local content = Instance.new("ScrollingFrame")
    content.Name = name.."Content"
    content.Size = UDim2.new(1, 0, 1, 0)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.ScrollBarThickness = 4
    content.ScrollBarImageColor3 = Color3.fromRGB(88, 101, 242)
    content.Visible = false
    content.Parent = ContentFrame
    
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 8)
    list.Parent = content
    
    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        content.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 20)
    end)
    
    table.insert(TabButtons, btn)
    TabContents[name] = content
    
    btn.MouseButton1Click:Connect(function()
        for n, c in pairs(TabContents) do
            c.Visible = (n == name)
        end
        for _, b in ipairs(TabButtons) do
            b.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
        end
        btn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
    end)
    
    return content
end

local ESP_Content = CreateTab("ESP")
local Aim_Content = CreateTab("Aimbot")
local Misc_Content = CreateTab("Misc")
local Info_Content = CreateTab("Info")

ESP_Content.Visible = true
TabButtons[1].BackgroundColor3 = Color3.fromRGB(88, 101, 242)

local function AddSection(parent, text)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -10, 0, 25)
    lbl.BackgroundTransparency = 1
    lbl.Text = "-- " .. text .. " --"
    lbl.TextColor3 = Color3.fromRGB(88, 101, 242)
    lbl.Font = Enum.Font.SourceSansBold
    lbl.TextSize = 16
    lbl.Parent = parent
end

local function AddToggle(parent, text, cfg, key)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 35)
    frame.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    frame.BorderSizePixel = 0
    frame.Parent = parent
    
    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 8)
    frameCorner.Parent = frame
    
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.7, 0, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.Font = Enum.Font.SourceSans
    lbl.TextSize = 15
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 0, 26)
    btn.Position = UDim2.new(1, -70, 0.5, -13)
    btn.BackgroundColor3 = cfg[key] and Color3.fromRGB(88, 101, 242) or Color3.fromRGB(80, 80, 90)
    btn.Text = cfg[key] and "ON" or "OFF"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.SourceSansBold
    btn.TextSize = 14
    btn.Parent = frame
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn
    
    btn.MouseButton1Click:Connect(function()
        cfg[key] = not cfg[key]
        btn.BackgroundColor3 = cfg[key] and Color3.fromRGB(88, 101, 242) or Color3.fromRGB(80, 80, 90)
        btn.Text = cfg[key] and "ON" or "OFF"
        
        if key == "Fly" and not cfg[key] then StopFly() end
        if key == "Speed" then if cfg[key] then StartSpeed() else StopSpeed() end end
        if key == "NoClip" then if cfg[key] then StartNoClip() else StopNoClip() end end
    end)
end

local function AddSlider(parent, text, cfg, key, min, max, suf)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    frame.BorderSizePixel = 0
    frame.Parent = parent
    
    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 8)
    frameCorner.Parent = frame
    
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(cfg[key]) .. (suf or "")
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.Font = Enum.Font.SourceSans
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame
    
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, -20, 0, 8)
    bg.Position = UDim2.new(0, 10, 0, 32)
    bg.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    bg.BorderSizePixel = 0
    bg.Parent = frame
    
    local bgCorner = Instance.new("UICorner")
    bgCorner.CornerRadius = UDim.new(0, 4)
    bgCorner.Parent = bg
    
    local fill = Instance.new("Frame")
    local pct = (cfg[key] - min) / (max - min)
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
    fill.BorderSizePixel = 0
    fill.Parent = bg
    
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(0, 4)
    fillCorner.Parent = fill
    
    local dragging = false
    local function update(inp)
        local x = math.clamp((inp.Position.X - bg.AbsolutePosition.X) / bg.AbsoluteSize.X, 0, 1)
        fill.Size = UDim2.new(x, 0, 1, 0)
        cfg[key] = min + math.floor(x * (max - min))
        lbl.Text = text .. ": " .. tostring(cfg[key]) .. (suf or "")
    end
    
    bg.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            update(inp)
        end
    end)
    
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            update(inp)
        end
    end)
    
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

-- ESP Tab
AddSection(ESP_Content, "ESP Master")
AddToggle(ESP_Content, "ESP Enabled", Config.ESP, "Enabled")
AddSection(ESP_Content, "Visual Features")
AddToggle(ESP_Content, "3D Boxes", Config.ESP, "Boxes")
AddToggle(ESP_Content, "Player Names", Config.ESP, "Names")
AddToggle(ESP_Content, "Tracers", Config.ESP, "Tracers")
AddToggle(ESP_Content, "Full Body Skeleton", Config.ESP, "Skeleton")
AddToggle(ESP_Content, "Health Bars", Config.ESP, "HealthBar")
AddToggle(ESP_Content, "Show Distance", Config.ESP, "Distance")
AddToggle(ESP_Content, "Team Check", Config.ESP, "TeamCheck")
AddSection(ESP_Content, "Settings")
AddSlider(ESP_Content, "Max Distance", Config.ESP, "MaxDistance", 100, 3000, " studs")

-- Aimbot Tab
AddSection(Aim_Content, "Aimbot")
AddToggle(Aim_Content, "Aimbot Enabled", Config.Aimbot, "Enabled")
AddToggle(Aim_Content, "Show FOV Circle", Config.Aimbot, "ShowFOV")
AddSection(Aim_Content, "Filters")
AddToggle(Aim_Content, "Team Check", Config.Aimbot, "TeamCheck")
AddSection(Aim_Content, "Settings")
AddSlider(Aim_Content, "FOV Radius", Config.Aimbot, "FOV", 50, 400, " px")
AddSlider(Aim_Content, "Smoothness", Config.Aimbot, "Smoothness", 1, 100, "%")

local aimNote = Instance.new("TextLabel")
aimNote.Size = UDim2.new(1, -20, 0, 40)
aimNote.BackgroundTransparency = 1
aimNote.Text = "Fixed: Smoothness works correctly now!\nLower % = Smoother | Higher % = Snappier"
aimNote.TextColor3 = Color3.fromRGB(150, 150, 150)
aimNote.Font = Enum.Font.SourceSansItalic
aimNote.TextSize = 13
aimNote.TextWrapped = true
aimNote.Parent = Aim_Content

-- Misc Tab
AddSection(Misc_Content, "Flight")
AddToggle(Misc_Content, "Fly Mode", Config.Misc, "Fly")
AddSlider(Misc_Content, "Fly Speed", Config.Misc, "FlySpeed", 10, 200, "")
AddSection(Misc_Content, "Speed")
AddToggle(Misc_Content, "Speed Hack", Config.Misc, "Speed")
AddSlider(Misc_Content, "WalkSpeed", Config.Misc, "WalkSpeed", 20, 500, "")
AddSection(Misc_Content, "Other")
AddToggle(Misc_Content, "Infinite Jump", Config.Misc, "InfiniteJump")
AddToggle(Misc_Content, "No Clip (Full Body)", Config.Misc, "NoClip")

local noclipNote = Instance.new("TextLabel")
noclipNote.Size = UDim2.new(1, -20, 0, 40)
noclipNote.BackgroundTransparency = 1
noclipNote.Text = "Full body noclip - walk through everything!"
noclipNote.TextColor3 = Color3.fromRGB(150, 150, 150)
noclipNote.Font = Enum.Font.SourceSansItalic
noclipNote.TextSize = 13
noclipNote.TextWrapped = true
noclipNote.Parent = Misc_Content

-- Info Tab
AddSection(Info_Content, "Credits & Info")
local infoTxt = Instance.new("TextLabel")
infoTxt.Size = UDim2.new(1, -20, 0, 220)
infoTxt.BackgroundTransparency = 1
infoTxt.Text = [[made by notevenminimumwage on discord

✅ Aimbot smoothness fixed (1-100%)
✅ Full body noclip enabled
✅ ESP with full skeleton
✈️ Fly: WASD + Space/Shift
🎯 Aimbot: Hold Right Mouse

1% = Very smooth, slow aim
50% = Balanced
100% = Instant snap

RightShift = Toggle Menu]]
infoTxt.TextColor3 = Color3.new(1, 1, 1)
infoTxt.Font = Enum.Font.SourceSans
infoTxt.TextSize = 14
infoTxt.TextWrapped = true
infoTxt.TextXAlignment = Enum.TextXAlignment.Left
infoTxt.Parent = Info_Content

UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then
        ScreenGui.Enabled = not ScreenGui.Enabled
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    wait(0.3)
    if Config.Misc.Fly then SetupFly() end
    if Config.Misc.Speed then StartSpeed() end
    if Config.Misc.NoClip then StartNoClip() end
end)

print("X-ZENO v7.0 - Aimbot Smoothness Fixed!")
print("made by notevenminimumwage on discord")