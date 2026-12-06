getgenv().NUL_AUTHORIZED = false

local function runAuth()
    local Players      = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local RunService   = game:GetService("RunService")
    local UIS          = game:GetService("UserInputService")
    local LP           = Players.LocalPlayer
    local PG           = LP:WaitForChild("PlayerGui")
    local ValidKey     = "NUL_TYU"

    local old = PG:FindFirstChild("NUL_CardAuth")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "NUL_CardAuth"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = PG

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(3, 4, 10)
    bg.BorderSizePixel = 0
    bg.Parent = gui
    local bgGrad = Instance.new("UIGradient")
    bgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,    Color3.fromRGB(8, 4, 24)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(18, 8, 42)),
        ColorSequenceKeypoint.new(0.65, Color3.fromRGB(8, 16, 42)),
        ColorSequenceKeypoint.new(1,    Color3.fromRGB(4, 8, 24)),
    })
    bgGrad.Rotation = 135
    bgGrad.Parent = bg

    local nebulaLayer = Instance.new("Frame")
    nebulaLayer.Size = UDim2.fromScale(1, 1)
    nebulaLayer.BackgroundTransparency = 1
    nebulaLayer.Parent = gui

    local function makeNebula(color, size, trans)
        local n = Instance.new("Frame")
        n.Size = UDim2.fromScale(size, size)
        n.AnchorPoint = Vector2.new(0.5, 0.5)
        n.Position = UDim2.fromScale(0.5, 0.5)
        n.BackgroundColor3 = color
        n.BackgroundTransparency = trans
        n.BorderSizePixel = 0
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = n
        n.Parent = nebulaLayer
        return n
    end

    local nebula1 = makeNebula(Color3.fromRGB(120, 60, 255), 0.7, 0.9)
    local nebula2 = makeNebula(Color3.fromRGB(255, 60, 160), 0.6, 0.92)
    local nebula3 = makeNebula(Color3.fromRGB(60, 180, 255), 0.65, 0.92)

    local nebAngle = 0
    local nebConn = RunService.Heartbeat:Connect(function(dt)
        nebAngle += dt * 0.4
        nebula1.Position = UDim2.fromScale(0.5 + math.cos(nebAngle) * 0.28, 0.5 + math.sin(nebAngle * 0.7) * 0.22)
        nebula2.Position = UDim2.fromScale(0.5 + math.cos(nebAngle + 2.1) * 0.3, 0.5 + math.sin(nebAngle * 0.9 + 2.1) * 0.25)
        nebula3.Position = UDim2.fromScale(0.5 + math.cos(nebAngle + 4.2) * 0.26, 0.5 + math.sin(nebAngle * 0.8 + 4.2) * 0.24)
    end)

    local starLayer = Instance.new("Frame")
    starLayer.Size = UDim2.fromScale(1, 1)
    starLayer.BackgroundTransparency = 1
    starLayer.Parent = gui

    local stars = {}
    for _ = 1, 90 do
        local s = Instance.new("Frame")
        local size = math.random(1, 3)
        s.Size = UDim2.fromOffset(size, size)
        s.BackgroundColor3 = Color3.fromRGB(220, 230, 255)
        s.BackgroundTransparency = math.random(20, 80) / 100
        s.BorderSizePixel = 0
        s.Position = UDim2.fromScale(math.random(), math.random())
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = s
        s.Parent = starLayer
        stars[#stars + 1] = {
            obj = s,
            twinkle = math.random() * math.pi * 2,
            speed = math.random(2, 6),
        }
    end

    local meteorLayer = Instance.new("Frame")
    meteorLayer.Size = UDim2.fromScale(1, 1)
    meteorLayer.BackgroundTransparency = 1
    meteorLayer.ClipsDescendants = true
    meteorLayer.Parent = gui

    local function spawnMeteor()
        local m = Instance.new("Frame")
        m.Size = UDim2.fromOffset(math.random(80, 160), 1)
        m.BackgroundColor3 = Color3.fromRGB(200, 220, 255)
        m.BackgroundTransparency = 0.3
        m.BorderSizePixel = 0
        m.Rotation = 30
        m.Position = UDim2.fromScale(math.random() * 0.9, math.random() * 0.5)
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = m
        local g = Instance.new("UIGradient")
        g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 160, 255))
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        })
        g.Parent = m
        m.Parent = meteorLayer
        TweenService:Create(m, TweenInfo.new(0.9 + math.random() * 0.4), {
            Position = m.Position + UDim2.fromScale(0.22, 0.3),
            BackgroundTransparency = 1,
        }):Play()
        task.delay(1.5, function() if m then m:Destroy() end end)
    end

    task.spawn(function()
        while gui.Parent do
            spawnMeteor()
            task.wait(1.2 + math.random() * 1.5)
        end
    end)

    local starConn = RunService.Heartbeat:Connect(function(dt)
        for _, st in ipairs(stars) do
            if st.obj and st.obj.Parent then
                st.twinkle += dt * st.speed
                st.obj.BackgroundTransparency = 0.25 + math.sin(st.twinkle) * 0.35
            end
        end
    end)

    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(440, 340)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
    card.BackgroundTransparency = 0.05
    card.BorderSizePixel = 0
    card.Parent = gui
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 22); cc.Parent = card
    local cg = Instance.new("UIGradient")
    cg.Color = ColorSequence.new(Color3.fromRGB(18, 16, 30), Color3.fromRGB(26, 14, 40))
    cg.Rotation = 45
    cg.Parent = card

    local stroke1 = Instance.new("UIStroke")
    stroke1.Thickness = 2
    stroke1.Parent = card
    local strokeGrad1 = Instance.new("UIGradient")
    strokeGrad1.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,    Color3.fromRGB(100, 200, 255)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(180, 100, 255)),
        ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 100, 200)),
        ColorSequenceKeypoint.new(1,    Color3.fromRGB(100, 200, 255)),
    })
    strokeGrad1.Parent = stroke1

    local stroke2 = Instance.new("UIStroke")
    stroke2.Thickness = 6
    stroke2.Transparency = 0.75
    stroke2.Parent = card
    local strokeGrad2 = Instance.new("UIGradient")
    strokeGrad2.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,    Color3.fromRGB(100, 200, 255)),
        ColorSequenceKeypoint.new(0.5,  Color3.fromRGB(255, 100, 200)),
        ColorSequenceKeypoint.new(1,    Color3.fromRGB(100, 200, 255)),
    })
    strokeGrad2.Parent = stroke2

    local borderAngle = 0
    local borderConn = RunService.Heartbeat:Connect(function(dt)
        borderAngle = (borderAngle + dt * 60) % 360
        strokeGrad1.Rotation = borderAngle
        strokeGrad2.Rotation = -borderAngle * 0.7
        stroke2.Transparency = 0.7 + math.sin(tick() * 2) * 0.1
    end)

    card.Position = UDim2.new(0.5, 0, 0.5, 100)
    card.Size = UDim2.fromOffset(380, 280)
    card.BackgroundTransparency = 1
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    TweenService:Create(card, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(440, 340),
        BackgroundTransparency = 0.05,
    }):Play()

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 46)
    title.Position = UDim2.fromOffset(0, 26)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 28
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Text = ""
    title.TextTransparency = 1
    title.Parent = card
    local tg = Instance.new("UIGradient")
    tg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(140, 220, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 140, 255)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 160, 220)),
    })
    tg.Parent = title

    task.delay(0.15, function()
        TweenService:Create(title, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
    end)

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, 0, 0, 20)
    sub.Position = UDim2.fromOffset(0, 78)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.GothamMedium
    sub.TextSize = 13
    sub.TextColor3 = Color3.fromRGB(150, 160, 200)
    sub.Text = "◆  请输入卡密以继续  ◆"
    sub.TextTransparency = 1
    sub.Parent = card
    task.delay(0.25, function()
        TweenService:Create(sub, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
    end)

    local inputBox = Instance.new("Frame")
    inputBox.Size = UDim2.new(1, -70, 0, 54)
    inputBox.Position = UDim2.fromOffset(35, 122)
    inputBox.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
    inputBox.BackgroundTransparency = 1
    inputBox.BorderSizePixel = 0
    inputBox.Parent = card
    local ibc = Instance.new("UICorner"); ibc.CornerRadius = UDim.new(0, 12); ibc.Parent = inputBox
    local ibs = Instance.new("UIStroke"); ibs.Thickness = 1.5; ibs.Color = Color3.fromRGB(80, 90, 130); ibs.Parent = inputBox
    task.delay(0.3, function()
        TweenService:Create(inputBox, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
    end)

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -24, 1, 0)
    box.Position = UDim2.fromOffset(16, 0)
    box.BackgroundTransparency = 1
    box.Font = Enum.Font.GothamBold
    box.TextSize = 16
    box.PlaceholderText = "输入你的卡密..."
    box.PlaceholderColor3 = Color3.fromRGB(90, 100, 140)
    box.TextColor3 = Color3.fromRGB(240, 245, 255)
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.Text = ""
    box.TextTransparency = 1
    box.Parent = inputBox
    task.delay(0.35, function()
        TweenService:Create(box, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
    end)

    local focusGlow = Instance.new("UIStroke")
    focusGlow.Thickness = 3
    focusGlow.Color = Color3.fromRGB(120, 180, 255)
    focusGlow.Transparency = 1
    focusGlow.Parent = inputBox

    box.Focused:Connect(function()
        TweenService:Create(ibs, TweenInfo.new(0.25), { Color = Color3.fromRGB(130, 170, 255) }):Play()
        TweenService:Create(focusGlow, TweenInfo.new(0.3), { Transparency = 0.4 }):Play()
    end)
    box.FocusLost:Connect(function()
        TweenService:Create(ibs, TweenInfo.new(0.25), { Color = Color3.fromRGB(80, 90, 130) }):Play()
        TweenService:Create(focusGlow, TweenInfo.new(0.3), { Transparency = 1 }):Play()
    end)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -70, 0, 22)
    status.Position = UDim2.fromOffset(35, 184)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.GothamMedium
    status.TextSize = 12
    status.TextColor3 = Color3.fromRGB(255, 100, 100)
    status.Text = ""
    status.TextTransparency = 1
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = card

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -70, 0, 54)
    btn.Position = UDim2.new(0, 35, 1, -84)
    btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 16
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = "◆  验 证 卡 密  ◆"
    btn.TextTransparency = 1
    btn.AutoButtonColor = false
    btn.Parent = card
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 12); bc.Parent = btn
    local bg2 = Instance.new("UIGradient")
    bg2.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(80, 160, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 100, 255)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 120, 200)),
    })
    bg2.Parent = btn
    task.delay(0.4, function()
        TweenService:Create(btn, TweenInfo.new(0.4), {
            BackgroundTransparency = 0,
            TextTransparency = 0,
        }):Play()
    end)

    local btnGlow = Instance.new("UIStroke")
    btnGlow.Thickness = 0
    btnGlow.Color = Color3.fromRGB(200, 220, 255)
    btnGlow.Transparency = 0.5
    btnGlow.Parent = btn

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.2), {
            Size = UDim2.new(1, -62, 0, 58),
        }):Play()
        btn.Position = UDim2.new(0, 31, 1, -86)
        TweenService:Create(btnGlow, TweenInfo.new(0.2), { Thickness = 4, Transparency = 0 }):Play()
        bg2.Rotation = 45
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.2), {
            Size = UDim2.new(1, -70, 0, 54),
        }):Play()
        btn.Position = UDim2.new(0, 35, 1, -84)
        TweenService:Create(btnGlow, TweenInfo.new(0.2), { Thickness = 0, Transparency = 0.5 }):Play()
        bg2.Rotation = 0
    end)

    local function ripple(x, y)
        local r = Instance.new("Frame")
        r.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        r.BackgroundTransparency = 0.6
        r.BorderSizePixel = 0
        r.Size = UDim2.fromOffset(0, 0)
        r.Position = UDim2.fromOffset(x, y)
        r.AnchorPoint = Vector2.new(0.5, 0.5)
        r.ZIndex = btn.ZIndex + 1
        local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = r
        r.Parent = btn
        local ts = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2
        TweenService:Create(r, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.fromOffset(ts, ts),
            BackgroundTransparency = 1,
        }):Play()
        task.delay(0.7, function() if r then r:Destroy() end end)
    end

    btn.MouseButton1Down:Connect(function()
        local mx = UIS:GetMouseLocation().X - btn.AbsolutePosition.X
        local my = UIS:GetMouseLocation().Y - btn.AbsolutePosition.Y
        ripple(mx, my)
    end)

    local verifying = false
    local done = false

    local function doVerify()
        if verifying or done then return end
        local key = box.Text:gsub("%s+", "")
        if key == "" then
            status.Text = "❌ 请输入卡密"
            status.TextColor3 = Color3.fromRGB(255, 100, 100)
            status.TextTransparency = 0
            return
        end
        verifying = true
        btn.Text = "验证中..."
        status.Text = "⏳ 正在验证..."
        status.TextColor3 = Color3.fromRGB(180, 180, 220)
        status.TextTransparency = 0
        bg2.Color = ColorSequence.new(Color3.fromRGB(80, 80, 100), Color3.fromRGB(120, 120, 140))

        task.wait(0.6)

        if key == ValidKey then
            done = true
            status.Text = "✅ 验证成功"
            status.TextColor3 = Color3.fromRGB(100, 255, 150)
            btn.Text = "✓ 成功"
            bg2.Color = ColorSequence.new(Color3.fromRGB(60, 220, 130), Color3.fromRGB(80, 200, 255))

            for i = 1, 16 do
                task.spawn(function()
                    local p = Instance.new("Frame")
                    p.Size = UDim2.fromOffset(6, 6)
                    p.BackgroundColor3 = Color3.fromRGB(120, 255, 180)
                    p.BorderSizePixel = 0
                    p.Position = UDim2.fromScale(0.5, 0.5)
                    p.AnchorPoint = Vector2.new(0.5, 0.5)
                    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(1, 0); pc.Parent = p
                    p.Parent = card
                    local a = (i / 16) * math.pi * 2
                    TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Position = UDim2.fromScale(0.5 + math.cos(a) * 0.48, 0.5 + math.sin(a) * 0.48),
                        BackgroundTransparency = 1,
                        Size = UDim2.fromOffset(0, 0),
                    }):Play()
                    task.delay(0.85, function() if p then p:Destroy() end end)
                end)
            end

            task.wait(0.9)

            local shrink = TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
                Size = UDim2.fromOffset(0, 0),
                BackgroundTransparency = 1,
            })
            shrink:Play()
            TweenService:Create(bg, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()

            shrink.Completed:Wait()

            if starConn then starConn:Disconnect() end
            if borderConn then borderConn:Disconnect() end
            if nebConn then nebConn:Disconnect() end
            gui:Destroy()
            getgenv().NUL_AUTHORIZED = true
        else
            status.Text = "❌ 卡密错误，请重试"
            status.TextColor3 = Color3.fromRGB(255, 100, 100)
            btn.Text = "◆  验 证 卡 密  ◆"
            bg2.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0,   Color3.fromRGB(80, 160, 255)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 100, 255)),
                ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 120, 200)),
            })
            local op = card.Position
            for _ = 1, 6 do
                card.Position = op + UDim2.fromOffset(math.random(-8, 8), 0)
                task.wait(0.04)
            end
            card.Position = op
            verifying = false
        end
    end

    btn.MouseButton1Click:Connect(doVerify)
    box.FocusLost:Connect(function(enter) if enter then doVerify() end end)

    task.delay(0.6, function()
        if box then pcall(function() box:CaptureFocus() end) end
    end)

    do
        local dragging, dragStart, startPos
        card.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true; dragStart = i.Position; startPos = card.Position
            end
        end)
        UIS.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - dragStart
                card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        UIS.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
    end
end

runAuth()

repeat task.wait(0.1) until getgenv().NUL_AUTHORIZED

local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local gamename = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name or "Unknown Game"
getgenv = getgenv or function() return _G end
if getgenv().TransparencyEnabled == nil then
    getgenv().TransparencyEnabled = false
end
local themes = {"Dark", "Light"}
local currentThemeIndex = 1

local Window = WindUI:CreateWindow({
    Title = "NUL私人脚本",
    IconThemed = true,
    Folder = "tnine",
    Size = UDim2.fromOffset(150, 100),
    Transparent = getgenv().TransparencyEnabled,
    Theme = "Dark",
    Resizable = true,
    SideBarWidth = 150,
    BackgroundImageTransparency = 0.8,
    HideSearchBar = true,
    Background = "https://raw.githubusercontent.com/tnine-n9/n9/refs/heads/main/tnine.png",
    BackgroundImageTransparency = 0.5,
    ScrollBarEnabled = true,
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function()
            currentThemeIndex = currentThemeIndex + 1
            if currentThemeIndex > #themes then currentThemeIndex = 1 end
            local newTheme = themes[currentThemeIndex]
            WindUI:SetTheme(newTheme)
            WindUI:Notify({ Title = "主题已切换", Content = "已切换至 " .. newTheme .. " 主题!", Duration = 2, Icon = "palette" })
        end,
    },
})

Window:EditOpenButton({
    Title = "NUL私人脚本",
    CornerRadius = UDim.new(4,16),
    StrokeThickness = 1.25,
    Draggable = true,
})

Window:Tag({ Title = "免费", Radius = 5, Color = Color3.fromHex("#FFB347") })
Window:SetToggleKey(Enum.KeyCode.F, true)

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local LP         = Players.LocalPlayer

do
    local CFG = { Enabled = false, Target = nil, Offset = CFrame.new(0, 0, -4) }
    local ST  = { conn = nil }

    local function getChar(p)
        local c = p and p.Character
        if c and c.Parent then return c end
        return nil
    end
    local function getHRP(c) return c and c:FindFirstChild("HumanoidRootPart") end
    local function getHum(c) return c and c:FindFirstChildOfClass("Humanoid") end

    local shp = sethiddenproperty
    local IH  = getrenv and getrenv().InstanceHandle
    local hasIH = IH ~= nil

    local function setRepRoot(inst, target)
        if type(shp) ~= "function" then return end
        if hasIH then
            local ok = pcall(shp, inst, "PhysicsRepRootRef", IH.new(target))
            if ok then return end
        end
        pcall(shp, inst, "PhysicsRepRootPart", target)
    end

    local function startFollow()
        if ST.conn then ST.conn:Disconnect() end
        ST.conn = RunService.Heartbeat:Connect(function()
            if not CFG.Enabled or not CFG.Target then return end
            local myChar = getChar(LP)
            local tChar  = getChar(CFG.Target)
            local myHRP  = getHRP(myChar)
            local tHRP   = getHRP(tChar)
            local hum    = getHum(myChar)
            if not (myHRP and tHRP) then return end

            for _, part in ipairs(myChar:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                    part.Massless = true
                end
            end
            if hum then
                pcall(function()
                    hum.AutoRotate = false
                    hum.PlatformStand = true
                end)
            end

            myHRP.CFrame = tHRP.CFrame * CFG.Offset
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            setRepRoot(myHRP, tHRP)
        end)
    end

    local function stopFollow()
        if ST.conn then ST.conn:Disconnect(); ST.conn = nil end
        local myChar = getChar(LP)
        local myHRP  = getHRP(myChar)
        local hum    = getHum(myChar)
        if hum then
            pcall(function()
                hum.PlatformStand = false
                hum.AutoRotate = true
            end)
        end
        if myHRP then
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            setRepRoot(myHRP, myHRP)
        end
    end

    local NoDelay = {}
    function NoDelay:SetTarget(player)
        CFG.Target = player
        if CFG.Enabled and player then startFollow() end
    end
    function NoDelay:Enable(state)
        CFG.Enabled = state
        if state and CFG.Target then startFollow() else stopFollow() end
    end
    function NoDelay:SetOffset(cf)
        CFG.Offset = cf or CFrame.new(0, 0, -4)
    end
    function NoDelay:Cleanup()
        CFG.Enabled = false
        CFG.Target = nil
        stopFollow()
    end
    function NoDelay:GetTarget()
        return CFG.Target
    end

    getgenv().NoDelay = NoDelay

    LP.CharacterAdded:Connect(function()
        NoDelay:Cleanup()
    end)
end

local NoDelayTab = Window:Tab({ Title = "无延迟", Icon = "zap", Locked = false })

NoDelayTab:Paragraph({ Title = "说明", Desc = "基于 PhysicsRepRootPart 劫持，视觉无延迟贴目标" })

local NoDelayToggle
NoDelayToggle = NoDelayTab:Toggle({
    Title = "启用无延迟",
    Desc = "开启后本地角色贴到目标身后",
    Value = false,
    Callback = function(s)
        if getgenv().NoDelay then getgenv().NoDelay:Enable(s) end
    end,
})

local NoDelayDropdown
NoDelayDropdown = NoDelayTab:Dropdown({
    Title = "选择目标",
    Desc = "选择要贴住的玩家",
    Values = (function()
        local t = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then t[#t + 1] = p.Name end
        end
        table.sort(t)
        return t
    end)(),
    Callback = function(v)
        local p = v and Players:FindFirstChild(v)
        if getgenv().NoDelay then getgenv().NoDelay:SetTarget(p) end
    end,
})

local function buildNoDelayNames()
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then names[#names + 1] = p.Name end
    end
    table.sort(names)
    return names
end

local function syncNoDelayDropdown(names)
    if not NoDelayDropdown then return end
    pcall(function() NoDelayDropdown:SetValues(names) end)
    pcall(function() NoDelayDropdown:Refresh(names) end)
end

NoDelayTab:Button({
    Title = "刷新玩家列表",
    Icon = "refresh-cw",
    Callback = function()
        syncNoDelayDropdown(buildNoDelayNames())
    end,
})

Players.PlayerRemoving:Connect(function(player)
    local nd = getgenv().NoDelay
    if nd and nd:GetTarget() == player then
        nd:Cleanup()
        if NoDelayToggle then pcall(function() NoDelayToggle:Set(false) end) end
    end
    task.defer(function() syncNoDelayDropdown(buildNoDelayNames()) end)
end)

Players.PlayerAdded:Connect(function(player)
    if player == LP then return end
    task.defer(function()
        task.wait(0.2)
        syncNoDelayDropdown(buildNoDelayNames())
    end)
end)

NoDelayTab:Space()
NoDelayTab:Input({
    Title = "偏移 X", Placeholder = "0", Value = "0",
    Callback = function(v)
        local n = tonumber(v)
        if n and getgenv().NoDelay then
            getgenv().NoDelay:SetOffset(CFrame.new(n, 0, -4))
        end
    end,
})

NoDelayTab:Input({
    Title = "偏移 Y", Placeholder = "0", Value = "0",
    Callback = function(v)
        local n = tonumber(v)
        if n and getgenv().NoDelay then
            getgenv().NoDelay:SetOffset(CFrame.new(0, n, -4))
        end
    end,
})

NoDelayTab:Input({
    Title = "偏移 Z", Placeholder = "-4", Value = "-4",
    Callback = function(v)
        local n = tonumber(v)
        if n and getgenv().NoDelay then
            getgenv().NoDelay:SetOffset(CFrame.new(0, 0, n))
        end
    end,
})

NoDelayTab:Space()
NoDelayTab:Button({
    Title = "释放并清理", Desc = "关闭无延迟并恢复状态", Icon = "rotate-ccw",
    Callback = function()
        if getgenv().NoDelay then getgenv().NoDelay:Cleanup() end
        if NoDelayToggle then pcall(function() NoDelayToggle:Set(false) end) end
    end,
})

local BangTab = Window:Tab({ Title = "Bang", Icon = "music", Locked = false })

do
    local CFG = { Enabled = false, AnimSpeed = 1, MainTrack = nil, AnimIndex = 1, AnimTimer = 0, Connection = nil }

    local BangAnims = {
        R6  = { { Id = "rbxassetid://214738896" }, { Id = "rbxassetid://189854234" } },
        R15 = { { Id = "rbxassetid://139634392782942" } },
    }

    local function getRigType(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        return hum and hum.RigType or nil
    end

    local function getBangAnims(char)
        return getRigType(char) == Enum.HumanoidRigType.R15 and BangAnims.R15 or BangAnims.R6
    end

    local function stopCurrentTrack()
        if CFG.MainTrack then
            pcall(function() CFG.MainTrack:Stop() end)
            CFG.MainTrack = nil
        end
    end

    local function playAnim(anims, index)
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        local data = anims[index]
        if not data then return end
        stopCurrentTrack()
        local anim = Instance.new("Animation")
        anim.AnimationId = data.Id
        CFG.MainTrack = hum:LoadAnimation(anim)
        CFG.MainTrack.Priority = Enum.AnimationPriority.Action4
        CFG.MainTrack:Play(0.1, 1, CFG.AnimSpeed)
        pcall(function() CFG.MainTrack:AdjustSpeed(CFG.AnimSpeed) end)
    end

    local function stopBang()
        CFG.Enabled = false
        if CFG.Connection then CFG.Connection:Disconnect(); CFG.Connection = nil end
        stopCurrentTrack()
        CFG.AnimIndex = 1
        CFG.AnimTimer = 0
    end

    local function startBang()
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then
            WindUI:Notify({ Title = "失败", Content = "自己没有角色", Icon = "x", Duration = 3 })
            return
        end
        stopBang()
        CFG.Enabled = true
        CFG.AnimIndex = 1
        CFG.AnimTimer = 0
        local anims = getBangAnims(char)
        CFG.Connection = RunService.Heartbeat:Connect(function(dt)
            if not CFG.Enabled then return end
            CFG.AnimTimer += dt
            if CFG.AnimTimer >= 0.5 then
                playAnim(anims, CFG.AnimIndex)
                CFG.AnimIndex += 1
                if CFG.AnimIndex > #anims then CFG.AnimIndex = 1 end
                CFG.AnimTimer = 0
            end
        end)
    end

    local BangToggle
    BangToggle = BangTab:Toggle({
        Title = "启用 Bang 动作",
        Desc = "只播放本地角色动画，不吸附、不改位置",
        Value = false,
        Callback = function(state)
            if state then startBang() else stopBang() end
        end,
    })

    BangTab:Input({
        Title = "动作速度", Desc = "实时调整 Bang 动画播放速度", Placeholder = "1", Value = "1",
        Callback = function(text)
            local n = tonumber(text)
            if n and n > 0 then
                CFG.AnimSpeed = math.clamp(n, 0.1, 5)
                if CFG.MainTrack then
                    pcall(function() CFG.MainTrack:AdjustSpeed(CFG.AnimSpeed) end)
                end
                if getgenv().BangAnim then
                    getgenv().BangAnim.SetSpeed(CFG.AnimSpeed)
                end
            end
        end,
    })

    BangTab:Space()
    BangTab:Button({
        Title = "停止并清理", Desc = "关闭 Bang 动作并停止动画", Icon = "square",
        Callback = function()
            stopBang()
            if BangToggle then pcall(function() BangToggle:Set(false) end) end
            if getgenv().BangAnim then getgenv().BangAnim.Stop() end
            WindUI:Notify({ Title = "已停止", Content = "Bang 动作已关闭", Icon = "check", Duration = 2 })
        end,
    })

    LP.CharacterAdded:Connect(function()
        local wasEnabled = CFG.Enabled
        stopBang()
        if BangToggle then pcall(function() BangToggle:Set(false) end) end
        if wasEnabled then
            task.wait(0.3)
            startBang()
            if BangToggle then pcall(function() BangToggle:Set(true) end) end
        end
    end)
end

local NoticeTab = Window:Tab({ Title = "公告", Icon = "megaphone", Locked = false })
NoticeTab:Paragraph({ Title = "欢迎使用", Desc = "NUL私人脚本" })
NoticeTab:Paragraph({
    Title = "玩家信息",
    Desc = "用户名: " .. LP.Name .. "\n显示名称: " .. LP.DisplayName .. "\n账号年龄: " .. LP.AccountAge .. " 天\n用户ID: " .. LP.UserId,
    Image = "user", ImageSize = 20
})

local FlyTab = Window:Tab({ Title = "通用功能", Icon = "plane", Locked = false })

do
    local CONFIG = { Enabled = false, FlySpeed = 50, Speed = 1 }
    local STATE  = { Flying = false, Connection = nil, TPConnection = nil }
    local SpeedValue = 100
    local SpeedConn = nil

    local function startTPWalk()
        if STATE.TPConnection then STATE.TPConnection:Disconnect() end
        STATE.TPConnection = RunService.Heartbeat:Connect(function()
            if not CONFIG.Enabled then return end
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hum and hum.Parent and hum.MoveDirection.Magnitude > 0 then
                for _ = 1, CONFIG.Speed do char:TranslateBy(hum.MoveDirection) end
            end
        end)
    end

    local function stopTPWalk()
        if STATE.TPConnection then STATE.TPConnection:Disconnect(); STATE.TPConnection = nil end
    end

    local function stopFly()
        STATE.Flying = false
        if STATE.Connection then STATE.Connection:Disconnect(); STATE.Connection = nil end
        local char = LP.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end) end
            if char:FindFirstChild("Animate") then char.Animate.Disabled = false end
        end
    end

    local function startFly()
        local char = LP.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) then return end
        if char:FindFirstChild("Animate") then char.Animate.Disabled = true end
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
        STATE.Flying = true
        STATE.Connection = RunService.RenderStepped:Connect(function(dt)
            if not STATE.Flying then return end
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local cam = workspace.CurrentCamera.CFrame
            local moveVector = Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then moveVector += cam.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then moveVector -= cam.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then moveVector -= cam.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then moveVector += cam.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then moveVector += Vector3.new(0, 1, 0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then moveVector -= Vector3.new(0, 1, 0) end
            if moveVector.Magnitude > 0 then
                moveVector = moveVector.Unit
                hrp.CFrame = hrp.CFrame + (moveVector * CONFIG.FlySpeed * dt)
            end
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
    end

    LP.CharacterAdded:Connect(function() stopFly(); stopTPWalk() end)

    local FlyToggle
    FlyToggle = FlyTab:Toggle({
        Title = "启用飞行 (CFrame绕过)", Desc = "纯坐标平移，不生成物理组件，更难被检测",
        Value = false,
        Callback = function(state)
            CONFIG.Enabled = state
            if state then startFly(); startTPWalk() else stopFly(); stopTPWalk() end
        end,
    })

    FlyTab:Input({
        Title = "飞行速度", Desc = "建议 30~100，太快可能被服务器拉回", Placeholder = "50", Value = "50",
        Callback = function(text) local n = tonumber(text); if n then CONFIG.FlySpeed = math.clamp(n, 10, 500) end end,
    })

    FlyTab:Input({
        Title = "地面加速倍率", Placeholder = "1", Value = "1",
        Callback = function(text) local n = tonumber(text); if n then CONFIG.Speed = math.clamp(math.floor(n), 1, 20) end end,
    })

    FlyTab:Space()

    FlyTab:Input({
        Title = "行走加速数值", Desc = "建议 50~150，配合执行器 hookmetamethod", Placeholder = "100", Value = "100",
        Callback = function(text) local n = tonumber(text); if n then SpeedValue = n end end,
    })

    local SpeedToggle
    SpeedToggle = FlyTab:Toggle({
        Title = "暴力加速 (尝试绕过)", Value = false,
        Callback = function(state)
            if state then
                if not hookmetamethod or not newcclosure then
                    WindUI:Notify({ Title = "不支持", Content = "执行器缺少 hookmetamethod", Icon = "x", Duration = 3 })
                    if SpeedToggle then pcall(function() SpeedToggle:Set(false) end) end
                    return
                end
                local oldIndex
                local newIndex = function(self, key, value)
                    if key == "WalkSpeed" then
                        local char = LP.Character
                        if char and self == char:FindFirstChildOfClass("Humanoid") then
                            return oldIndex(self, key, SpeedValue)
                        end
                    end
                    return oldIndex(self, key, value)
                end
                oldIndex = hookmetamethod(game, "__newindex", newcclosure(newIndex))
                if SpeedConn then SpeedConn:Disconnect() end
                SpeedConn = RunService.Heartbeat:Connect(function()
                    local char = LP.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if hum then hum.WalkSpeed = SpeedValue end
                end)
            else
                if SpeedConn then SpeedConn:Disconnect(); SpeedConn = nil end
                local char = LP.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then hum.WalkSpeed = 16 end
            end
        end,
    })

    FlyTab:Space()
    FlyTab:Button({
        Title = "向上传送", Desc = "点击后向上移动 5 格", Icon = "arrow-up",
        Callback = function()
            local char = LP.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame = root.CFrame * CFrame.new(0, 5, 0) end
        end,
    })

    FlyTab:Button({
        Title = "向下传送", Desc = "点击后向下移动 5 格", Icon = "arrow-down",
        Callback = function()
            local char = LP.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame = root.CFrame * CFrame.new(0, -5, 0) end
        end,
    })

    FlyTab:Space()
    FlyTab:Button({
        Title = "紧急停止", Desc = "关闭所有功能并恢复状态", Icon = "square",
        Callback = function()
            CONFIG.Enabled = false
            if FlyToggle then pcall(function() FlyToggle:Set(false) end) end
            if SpeedToggle then pcall(function() SpeedToggle:Set(false) end) end
            stopFly(); stopTPWalk()
            if SpeedConn then SpeedConn:Disconnect(); SpeedConn = nil end
            local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = 16 end
            WindUI:Notify({ Title = "已停止", Content = "已恢复常规状态", Icon = "check", Duration = 2 })
        end,
    })
end

local BangPlayers    = Players
local BangRunService = RunService
local BangLP         = LP

local BangAnimCfg = { Play = true, Speed = 1 }
local BangState = { Track = nil, Anim = nil }

local function stopBangAnim()
    if BangState.Track then
        pcall(function() BangState.Track:Stop(0.1) end)
        BangState.Track = nil
    end
    if BangState.Anim then
        pcall(function() BangState.Anim:Destroy() end)
        BangState.Anim = nil
    end
end

local function playBangAnim()
    stopBangAnim()
    if not BangAnimCfg.Play then return end
    local myChar = BangLP.Character
    local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local bangAnim = Instance.new("Animation")
    if hum.RigType ~= Enum.HumanoidRigType.R15 then
        bangAnim.AnimationId = "rbxassetid://148840371"
    else
        bangAnim.AnimationId = "rbxassetid://5918726674"
    end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator", hum)
    end
    local okAnim, bangTrack = pcall(function()
        return animator:LoadAnimation(bangAnim)
    end)
    if okAnim and bangTrack then
        bangTrack.Priority = Enum.AnimationPriority.Action4
        bangTrack.Looped = true
        pcall(function() bangTrack:Play(0.1, 1, BangAnimCfg.Speed) end)
        BangState.Track = bangTrack
    end
    BangState.Anim = bangAnim
end

local function setBangSpeed(speed)
    local n = tonumber(speed)
    if not n or n <= 0 then return end
    BangAnimCfg.Speed = math.clamp(n, 0.1, 5)
    if BangState.Track then
        pcall(function() BangState.Track:AdjustSpeed(BangAnimCfg.Speed) end)
    end
end

local function setBangEnabled(state)
    BangAnimCfg.Play = state
    if state then playBangAnim() else stopBangAnim() end
end

BangLP.CharacterAdded:Connect(function()
    stopBangAnim()
    if BangAnimCfg.Play then
        task.wait(0.3)
        playBangAnim()
    end
end)

getgenv().BangAnim = {
    Play = playBangAnim,
    Stop = stopBangAnim,
    SetEnabled = setBangEnabled,
    SetSpeed = setBangSpeed,
}

local OrbitTab = Window:Tab({ Title = "吸附", Icon = "magnet", Locked = false })

do
    local CONFIG = {
        Enabled = false, Mode = "上", AttachDistance = 5,
        OrbitRadius = 8, OrbitSpeed = 180, ShowBox = true, TargetName = nil,
    }
    local STATE = { Target = nil, Root = nil, Hum = nil, OrbitAngle = 0, LastTime = tick(), Box = nil }

    local function getGuiParent()
        if type(gethui) == "function" then
            local ok, hui = pcall(gethui)
            if ok and hui then return hui end
        end
        local ok, cg = pcall(function() return game:GetService("CoreGui") end)
        if ok and cg then
            local probe = Instance.new("Folder")
            local ok2 = pcall(function() probe.Parent = cg end)
            probe:Destroy()
            if ok2 then return cg end
        end
        return LP:WaitForChild("PlayerGui")
    end

    local function ensureBox()
        if STATE.Box and STATE.Box.Parent then return STATE.Box end
        local bb = Instance.new("BillboardGui")
        bb.Name = "_OrbitTarget"
        bb.Size = UDim2.fromScale(3.5, 5)
        bb.AlwaysOnTop = true
        bb.LightInfluence = 0
        bb.Enabled = false
        bb.Parent = getGuiParent()
        local function line(size, pos)
            local f = Instance.new("Frame")
            f.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
            f.BorderSizePixel = 0
            f.Size = size
            f.Position = pos
            f.Parent = bb
        end
        line(UDim2.new(1, 0, 0, 2), UDim2.new(0, 0, 0, 0))
        line(UDim2.new(1, 0, 0, 2), UDim2.new(0, 0, 1, -2))
        line(UDim2.new(0, 2, 1, 0), UDim2.new(0, 0, 0, 0))
        line(UDim2.new(0, 2, 1, 0), UDim2.new(1, -2, 0, 0))
        STATE.Box = bb
        return bb
    end

    local function setBoxTarget(model)
        local box = ensureBox()
        if model and CONFIG.ShowBox then
            box.Adornee = model
            box.Enabled = true
        else
            box.Adornee = nil
            box.Enabled = false
        end
    end

    local function bindPhysics(root, targetRoot)
        if getrenv and type(sethiddenproperty) == "function" then
            local ok, IH = pcall(function() return getrenv().InstanceHandle end)
            if ok and IH then
                local ok2 = pcall(function()
                    sethiddenproperty(root, "PhysicsRepRootRef", IH.new(targetRoot))
                end)
                if ok2 then return true end
            end
            local ok3 = pcall(sethiddenproperty, root, "PhysicsRepRootPart", targetRoot)
            if ok3 then return true end
        end
        return false
    end

    local function unbindPhysics(root)
        if not root or not getrenv or type(sethiddenproperty) ~= "function" then return end
        local ok, IH = pcall(function() return getrenv().InstanceHandle end)
        if ok and IH then
            pcall(function() sethiddenproperty(root, "PhysicsRepRootRef", IH.new(root)) end)
        end
    end

    local function resolveTarget()
        local name = CONFIG.TargetName
        if not name or name == "" then return nil end
        local pl = Players:FindFirstChild(name)
        if not pl or pl == LP then return nil end
        local char = pl.Character
        if not char or not char.Parent then return nil end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return nil end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return nil end
        return char, root, hum
    end

    local function clearTarget()
        local myChar = LP.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if myRoot then unbindPhysics(myRoot) end
        local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
            hum.AutoRotate = true
        end
        if getgenv().BangAnim then getgenv().BangAnim.Stop() end
        STATE.Target, STATE.Root, STATE.Hum = nil, nil, nil
        if STATE.Box then
            STATE.Box.Adornee = nil
            STATE.Box.Enabled = false
        end
    end

    local function setTarget(model, root, hum)
        STATE.Target, STATE.Root, STATE.Hum = model, root, hum
        setBoxTarget(model)
    end

    RunService.PreSimulation:Connect(function(dt)
        if not CONFIG.Enabled then return end
        local tRoot = STATE.Root
        if not tRoot or not tRoot.Parent then return end
        if not STATE.Target or not STATE.Target.Parent then clearTarget(); return end
        if STATE.Hum and STATE.Hum.Health <= 0 then clearTarget(); return end
        local myChar = LP.Character
        if not myChar then return end
        local myRoot = myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        if dt <= 0 then return end
        if dt > 0.1 then dt = 0.1 end

        local targetCF = tRoot.CFrame
        local dist = CONFIG.AttachDistance
        local mode = CONFIG.Mode
        local newPos
        if mode == "上" then newPos = (targetCF * CFrame.new(0, dist, 0)).Position
        elseif mode == "下" then newPos = (targetCF * CFrame.new(0, -dist, 0)).Position
        elseif mode == "左" then newPos = (targetCF * CFrame.new(-dist, 0, 0)).Position
        elseif mode == "右" then newPos = (targetCF * CFrame.new(dist, 0, 0)).Position
        elseif mode == "前" then newPos = (targetCF * CFrame.new(0, 0, -dist)).Position
        elseif mode == "后" then newPos = (targetCF * CFrame.new(0, 0, dist)).Position
        elseif mode == "环绕" then
            local now = tick()
            local delta = now - STATE.LastTime
            STATE.LastTime = now
            if delta > 0.5 then delta = 0 end
            STATE.OrbitAngle = (STATE.OrbitAngle + math.rad(CONFIG.OrbitSpeed) * delta) % (math.pi * 2)
            local lx = math.cos(STATE.OrbitAngle) * CONFIG.OrbitRadius
            local lz = math.sin(STATE.OrbitAngle) * CONFIG.OrbitRadius
            newPos = (targetCF * CFrame.new(lx, 0, lz)).Position
        else newPos = targetCF.Position end

        myRoot.CFrame = CFrame.lookAt(newPos, tRoot.Position)
        myRoot.AssemblyLinearVelocity = Vector3.zero
        myRoot.AssemblyAngularVelocity = Vector3.zero
    end)

    RunService.Stepped:Connect(function()
        if not CONFIG.Enabled then return end
        local tRoot = STATE.Root
        if not tRoot or not tRoot.Parent then return end
        local myChar = LP.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        bindPhysics(myRoot, tRoot)
    end)

    RunService.Heartbeat:Connect(function()
        if not CONFIG.Enabled then
            if STATE.Box then STATE.Box.Enabled = false end
            return
        end
        local model, root, hum = resolveTarget()
        if not model then
            if STATE.Target then clearTarget() end
            return
        end
        if STATE.Target ~= model then
            setTarget(model, root, hum)
        else
            STATE.Root, STATE.Hum = root, hum
            setBoxTarget(model)
        end
    end)

    local function playerNames()
        local t = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then t[#t + 1] = p.Name end
        end
        table.sort(t)
        return t
    end

    local OrbitToggle
    OrbitToggle = OrbitTab:Toggle({
        Title = "启用吸附", Desc = "无延迟吸附",
        Value = CONFIG.Enabled,
        Callback = function(state)
            CONFIG.Enabled = state
            if not state then
                clearTarget()
            else
                STATE.LastTime = tick()
                local model, root, hum = resolveTarget()
                if model then setTarget(model, root, hum) end
                if getgenv().BangAnim then getgenv().BangAnim.Play() end
            end
        end,
    })

    local TargetDropdown
    TargetDropdown = OrbitTab:Dropdown({
        Title = "选择目标", Desc = "选择要吸附的玩家",
        Values = playerNames(),
        Value = CONFIG.TargetName,
        Callback = function(v)
            CONFIG.TargetName = (type(v) == "string" and v ~= "") and v or nil
            clearTarget()
            if CONFIG.Enabled then
                local model, root, hum = resolveTarget()
                if model then setTarget(model, root, hum) end
                if getgenv().BangAnim then getgenv().BangAnim.Play() end
            end
        end,
    })

    OrbitTab:Button({
        Title = "刷新玩家列表", Desc = "重新刷新",
        Callback = function()
            local names = playerNames()
            if TargetDropdown then
                pcall(function() TargetDropdown:Refresh(names, CONFIG.TargetName) end)
                pcall(function() TargetDropdown:SetValues(names) end)
            end
        end,
    })

    OrbitTab:Button({
        Title = "清除选择", Desc = "取消目标",
        Callback = function()
            CONFIG.TargetName = nil
            clearTarget()
            if TargetDropdown then pcall(function() TargetDropdown:Set(CONFIG.TargetName) end) end
        end,
    })

    OrbitTab:Dropdown({
        Title = "吸附模式", Desc = "选择方向",
        Values = { "上", "下", "左", "右", "前", "后", "环绕" },
        Value = CONFIG.Mode,
        Callback = function(v) CONFIG.Mode = v end,
    })

    OrbitTab:Input({
        Title = "吸附距离", Desc = "上下左右前后的距离", Placeholder = "5", Value = tostring(CONFIG.AttachDistance),
        Callback = function(text) local n = tonumber(text); if n then CONFIG.AttachDistance = math.clamp(n, 1, 30) end end,
    })

    OrbitTab:Input({
        Title = "环绕半径", Desc = "仅环绕模式", Placeholder = "8", Value = tostring(CONFIG.OrbitRadius),
        Callback = function(text) local n = tonumber(text); if n then CONFIG.OrbitRadius = math.clamp(n, 1, 30) end end,
    })

    OrbitTab:Input({
        Title = "环绕速度", Desc = "仅环绕模式", Placeholder = "180", Value = tostring(CONFIG.OrbitSpeed),
        Callback = function(text) local n = tonumber(text); if n then CONFIG.OrbitSpeed = math.clamp(math.floor(n), 30, 720) end end,
    })

    OrbitTab:Toggle({
        Title = "显示框", Value = CONFIG.ShowBox,
        Callback = function(s)
            CONFIG.ShowBox = s
            if s and STATE.Target then
                setBoxTarget(STATE.Target)
            elseif STATE.Box then
                STATE.Box.Enabled = false
            end
        end,
    })

    LP.CharacterAdded:Connect(function()
        if CONFIG.Enabled then
            CONFIG.Enabled = false
            if OrbitToggle then pcall(function() OrbitToggle:Set(false) end) end
        end
        clearTarget()
    end)
end

WindUI:Notify({ Title = "公告", Content = "此为二改脚本", Duration = 3, Icon = "bell-ring" })

local OtherScriptsTab = Window:Tab({ Title = "其他脚本", Icon = "file-code", Locked = false })

OtherScriptsTab:Paragraph({ Title = "夜脚本", Desc = "点击下方按钮加载脚本" })
OtherScriptsTab:Button({
    Title = "夜脚本", Desc = "执行远程脚本", Icon = "download",
    Callback = function()
        local ok, err = pcall(function()
            loadstring(game:HttpGet("https://raw.githubusercontent.com/ylt410/roblox-Script/refs/heads/main/yejiaoben"))()
        end)
        if ok then
            WindUI:Notify({ Title = "加载成功", Content = "夜脚本已执行", Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "加载失败", Content = tostring(err), Icon = "x", Duration = 5 })
        end
    end,
})

OtherScriptsTab:Space()
OtherScriptsTab:Paragraph({ Title = "皮脚本", Desc = "QQ群 711757444" })
OtherScriptsTab:Button({
    Title = "皮脚本", Desc = "执行远程脚本", Icon = "download",
    Callback = function()
        local ok, err = pcall(function()
            getgenv().XiaoPi = "皮脚本QQ群711757444"
            loadstring(game:HttpGet("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/QQ1002100032-Roblox-Pi-script.lua"))()
        end)
        if ok then
            WindUI:Notify({ Title = "加载成功", Content = "皮脚本已执行", Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "加载失败", Content = tostring(err), Icon = "x", Duration = 5 })
        end
    end,
})

OtherScriptsTab:Space()
OtherScriptsTab:Paragraph({ Title = "TSB Revenant", Desc = "The Strongest Battlegrounds - Revenant" })
OtherScriptsTab:Button({
    Title = "加载 TSB Revenant", Desc = "执行远程脚本", Icon = "download",
    Callback = function()
        local ok, err = pcall(function()
            loadstring(game:HttpGet("https://scriptblox.com/raw/The-Strongest-Battlegrounds-Revenant-227279"))()
        end)
        if ok then
            WindUI:Notify({ Title = "加载成功", Content = "TSB Revenant 已执行", Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "加载失败", Content = tostring(err), Icon = "x", Duration = 5 })
        end
    end,
})

local NoCollideFling = {}
do
    local CFG = {
        Enabled = false, Target = nil, Power = 20000, Interval = 0.01,
        Mode = "旋转", Restore = true, AllPlayers = false, FlingDuration = 4,
    }
    local ST = { conn = nil, origPos = nil, origRepRoot = nil, origHipHeight = nil, origParts = {} }

    local function getChar(p) local c = p and p.Character; return (c and c.Parent) and c or nil end
    local function getHRP(c) return c and c:FindFirstChild("HumanoidRootPart") end
    local function getHum(c) return c and c:FindFirstChildOfClass("Humanoid") end

    local function setRepRoot(inst, target)
        if type(sethiddenproperty) ~= "function" then return end
        local IH = getrenv and getrenv().InstanceHandle
        if IH then
            local ok = pcall(sethiddenproperty, inst, "PhysicsRepRootRef", IH.new(target))
            if ok then return end
        end
        pcall(sethiddenproperty, inst, "PhysicsRepRootPart", target)
    end

    local function getRepRoot(inst)
        if type(gethiddenproperty) ~= "function" then return nil end
        local ok, res = pcall(gethiddenproperty, inst, "PhysicsRepRootPart")
        if ok and typeof(res) == "Instance" then return res end
        return nil
    end

    local function disableAllCollisions(char)
        ST.origParts = {}
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                ST.origParts[part] = { collide = part.CanCollide, massless = part.Massless }
                part.CanCollide = false
                part.Massless = true
                part.CanQuery = false
                part.CanTouch = false
            end
        end
    end

    local function restoreAllCollisions(char)
        for part, orig in pairs(ST.origParts) do
            if part and part.Parent then
                pcall(function()
                    part.CanCollide = orig.collide
                    part.Massless = orig.massless
                end)
            end
        end
        ST.origParts = {}
    end

    local function stopFling()
        CFG.Enabled = false
        if ST.conn then ST.conn:Disconnect(); ST.conn = nil end
        local myChar = getChar(LP)
        local myHRP  = getHRP(myChar)
        local hum    = getHum(myChar)
        if myHRP then
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            setRepRoot(myHRP, ST.origRepRoot or myHRP)
        end
        if hum then
            pcall(function()
                hum.PlatformStand = false
                hum.AutoRotate = true
                if ST.origHipHeight then hum.HipHeight = ST.origHipHeight end
            end)
        end
        if myChar then restoreAllCollisions(myChar) end
        if CFG.Restore and ST.origPos and myHRP then myHRP.CFrame = ST.origPos end
        ST.origPos, ST.origRepRoot, ST.origHipHeight = nil, nil, nil
    end

    local function startFling()
        if not CFG.Target and not CFG.AllPlayers then return false, "请先选择目标" end
        local myChar = getChar(LP)
        local myHRP  = getHRP(myChar)
        local hum    = getHum(myChar)
        if not (myHRP and hum) then return false, "自己没有角色" end
        if not CFG.AllPlayers and not getHRP(getChar(CFG.Target)) then
            return false, "目标没有角色"
        end

        stopFling()
        CFG.Enabled = true
        ST.origPos = myHRP.CFrame
        ST.origRepRoot = getRepRoot(myHRP) or myHRP
        ST.origHipHeight = hum.HipHeight

        disableAllCollisions(myChar)
        pcall(function()
            hum.AutoRotate = false
            hum.PlatformStand = true
            hum.HipHeight = 0.001
        end)

        local tickCounter = 0
        local currentIndex = 1
        local targetStartTime = tick()

        ST.conn = RunService.Heartbeat:Connect(function()
            if not CFG.Enabled then return end
            local myChar2 = getChar(LP)
            local myHRP2  = getHRP(myChar2)
            if not myHRP2 then stopFling(); return end

            tickCounter += 1
            local power = CFG.Power

            local targets = {}
            if CFG.AllPlayers then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LP then
                        local tHRP = getHRP(getChar(p))
                        if tHRP then targets[#targets + 1] = tHRP end
                    end
                end
            else
                local tHRP = getHRP(getChar(CFG.Target))
                if tHRP then targets[1] = tHRP end
            end
            if #targets == 0 then stopFling(); return end

            local tHRP2
            if CFG.AllPlayers then
                local now = tick()
                if now - targetStartTime >= CFG.FlingDuration then
                    targetStartTime = now
                    currentIndex += 1
                    if currentIndex > #targets then currentIndex = 1 end
                end
                if currentIndex > #targets then currentIndex = 1 end
                tHRP2 = targets[currentIndex]
            else
                tHRP2 = targets[1]
            end

            if CFG.Mode == "旋转" then
                myHRP2.CFrame = tHRP2.CFrame
                myHRP2.AssemblyAngularVelocity = Vector3.new(power, power, power)
                myHRP2.AssemblyLinearVelocity = Vector3.zero
            elseif CFG.Mode == "抖动" then
                local angle = tick() * 60
                local offset = CFrame.new(math.cos(angle) * 2, math.sin(angle * 1.3) * 2, math.sin(angle) * 2)
                myHRP2.CFrame = tHRP2.CFrame * offset
                myHRP2.AssemblyAngularVelocity = Vector3.new(power, power, power)
                myHRP2.AssemblyLinearVelocity = Vector3.new(
                    math.random(-power, power), math.random(-power, power), math.random(-power, power)
                ) * 0.01
            elseif CFG.Mode == "瞬移" then
                local offset = CFrame.new(math.random(-3, 3), math.random(-3, 3), math.random(-3, 3))
                myHRP2.CFrame = tHRP2.CFrame * offset
                myHRP2.AssemblyAngularVelocity = Vector3.new(power, power, power)
            end

            setRepRoot(myHRP2, tHRP2)

            if tickCounter % math.max(1, math.floor(CFG.Interval / 0.016)) == 0 then
                myHRP2.AssemblyLinearVelocity = Vector3.zero
            end
        end)
        return true
    end

    function NoCollideFling:SetTarget(p) CFG.Target = p end
    function NoCollideFling:SetAllPlayers(b) CFG.AllPlayers = b end
    function NoCollideFling:SetPower(n) CFG.Power = math.clamp(n, 100, 50000) end
    function NoCollideFling:SetInterval(n) CFG.Interval = math.clamp(n, 0.005, 0.2) end
    function NoCollideFling:SetMode(m) CFG.Mode = m end
    function NoCollideFling:SetRestore(b) CFG.Restore = b end
    function NoCollideFling:SetDuration(n) CFG.FlingDuration = math.clamp(n, 1, 30) end
    function NoCollideFling:Start() return startFling() end
    function NoCollideFling:Stop() stopFling() end
    function NoCollideFling:IsRunning() return CFG.Enabled end

    getgenv().NoCollideFling = NoCollideFling
    LP.CharacterAdded:Connect(function() stopFling() end)
end

local FlingTab = Window:Tab({ Title = "无碰撞甩飞", Icon = "wind", Locked = false })

FlingTab:Paragraph({ Title = "说明", Desc = "关闭本地所有零件碰撞 + 高速角速度甩飞，视觉无碰撞箱" })

local FlingTargetDropdown
FlingTargetDropdown = FlingTab:Dropdown({
    Title = "选择目标", Desc = "要甩飞的玩家",
    Values = (function()
        local t = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then t[#t + 1] = p.Name end
        end
        table.sort(t)
        return t
    end)(),
    Callback = function(v)
        local p = v and Players:FindFirstChild(v)
        getgenv().NoCollideFling:SetTarget(p)
    end,
})

FlingTab:Button({
    Title = "刷新玩家列表", Icon = "refresh-cw",
    Callback = function()
        local names = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then names[#names + 1] = p.Name end
        end
        table.sort(names)
        pcall(function() FlingTargetDropdown:Refresh(names) end)
        pcall(function() FlingTargetDropdown:SetValues(names) end)
    end,
})

FlingTab:Toggle({
    Title = "全部甩飞", Desc = "轮流甩飞所有玩家，每个持续 4 秒",
    Value = false,
    Callback = function(s) getgenv().NoCollideFling:SetAllPlayers(s) end,
})

FlingTab:Input({
    Title = "每个玩家甩飞时长", Desc = "全部甩飞模式下，每个玩家持续甩多少秒",
    Placeholder = "4", Value = "4",
    Callback = function(v) local n = tonumber(v); if n then getgenv().NoCollideFling:SetDuration(n) end end,
})

FlingTab:Dropdown({
    Title = "甩飞模式", Values = { "旋转", "抖动", "瞬移" }, Value = "旋转",
    Callback = function(v) getgenv().NoCollideFling:SetMode(v) end,
})

FlingTab:Input({
    Title = "力度", Desc = "角速度强度，建议 5000~20000",
    Placeholder = "20000", Value = "20000",
    Callback = function(v) local n = tonumber(v); if n then getgenv().NoCollideFling:SetPower(n) end end,
})

FlingTab:Input({
    Title = "间隔", Desc = "速度清零间隔（秒），越小越猛",
    Placeholder = "0.01", Value = "0.01",
    Callback = function(v) local n = tonumber(v); if n then getgenv().NoCollideFling:SetInterval(n) end end,
})

FlingTab:Toggle({
    Title = "结束时回原位", Value = true,
    Callback = function(s) getgenv().NoCollideFling:SetRestore(s) end,
})

FlingTab:Space()
FlingTab:Toggle({
    Title = "启用无碰撞甩飞", Desc = "开启后立即开始甩飞目标",
    Value = false,
    Callback = function(s)
        if s then
            local ok, err = getgenv().NoCollideFling:Start()
            if not ok then
                WindUI:Notify({ Title = "失败", Content = tostring(err), Icon = "x", Duration = 3 })
            end
        else
            getgenv().NoCollideFling:Stop()
        end
    end,
})

FlingTab:Button({
    Title = "紧急停止", Desc = "立即停止并恢复自己", Icon = "square",
    Callback = function()
        getgenv().NoCollideFling:Stop()
        WindUI:Notify({ Title = "已停止", Content = "无碰撞甩飞已关闭", Icon = "check", Duration = 2 })
    end,
})

local NoDelayFlingTab = Window:Tab({ Title = "普通甩飞", Icon = "wind", Locked = false })

do
    local CFG = {
        Target = nil, Enabled = false, Power = 5000, Interval = 0.03,
        Mode = "抖动", Restore = true, AllPlayers = false, FlingDuration = 4,
    }
    local ST = { conn = nil, origPos = nil, origRepRoot = nil }

    local function getChar(p) local c = p and p.Character; return (c and c.Parent) and c or nil end
    local function getHRP(c) return c and c:FindFirstChild("HumanoidRootPart") end
    local function getHum(c) return c and c:FindFirstChildOfClass("Humanoid") end

    local function setRepRoot(inst, target)
        if type(sethiddenproperty) ~= "function" then return end
        local IH = getrenv and getrenv().InstanceHandle
        if IH then
            local ok = pcall(sethiddenproperty, inst, "PhysicsRepRootRef", IH.new(target))
            if ok then return end
        end
        pcall(sethiddenproperty, inst, "PhysicsRepRootPart", target)
    end

    local function getRepRoot(inst)
        if type(gethiddenproperty) ~= "function" then return nil end
        local ok, res = pcall(gethiddenproperty, inst, "PhysicsRepRootPart")
        if ok and typeof(res) == "Instance" then return res end
        return nil
    end

    local function stopFling()
        CFG.Enabled = false
        if ST.conn then ST.conn:Disconnect(); ST.conn = nil end
        local myHRP = getHRP(getChar(LP))
        local hum   = getHum(getChar(LP))
        if myHRP then
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            setRepRoot(myHRP, ST.origRepRoot or myHRP)
        end
        if hum then
            pcall(function()
                hum.PlatformStand = false
                hum.AutoRotate = true
            end)
        end
        if CFG.Restore and ST.origPos and myHRP then myHRP.CFrame = ST.origPos end
        ST.origPos = nil
        ST.origRepRoot = nil
    end

    local function startFling()
        if not CFG.Target and not CFG.AllPlayers then return false, "请先选择目标" end
        local myChar = getChar(LP)
        local myHRP  = getHRP(myChar)
        local hum    = getHum(myChar)
        if not (myHRP and hum) then return false, "自己没有角色" end

        stopFling()
        CFG.Enabled = true
        ST.origPos = myHRP.CFrame
        ST.origRepRoot = getRepRoot(myHRP) or myHRP

        for _, part in ipairs(myChar:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
        pcall(function()
            hum.AutoRotate = false
            hum.PlatformStand = true
        end)

        local tickCounter = 0
        ST.conn = RunService.Heartbeat:Connect(function()
            if not CFG.Enabled then return end
            local myHRP2 = getHRP(getChar(LP))
            if not myHRP2 then stopFling(); return end
            tickCounter += 1
            local targets = {}
            if CFG.AllPlayers then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LP then
                        local t = getHRP(getChar(p))
                        if t then targets[#targets + 1] = t end
                    end
                end
            else
                local t = getHRP(getChar(CFG.Target))
                if t then targets[1] = t end
            end
            if #targets == 0 then stopFling(); return end
            local tHRP = targets[1]
            myHRP2.CFrame = tHRP.CFrame * CFrame.new(0, 0, 2)
            myHRP2.AssemblyAngularVelocity = Vector3.new(CFG.Power, CFG.Power, CFG.Power)
            setRepRoot(myHRP2, tHRP)
        end)
        return true
    end

    function CFG.SetTarget(p) CFG.Target = p end

    NoDelayFlingTab:Paragraph({ Title = "说明", Desc = "普通甩飞，零件可能被墙卡住" })

    local TD
    TD = NoDelayFlingTab:Dropdown({
        Title = "选择目标", Desc = "要甩飞的玩家",
        Values = (function()
            local t = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP then t[#t + 1] = p.Name end
            end
            table.sort(t)
            return t
        end)(),
        Callback = function(v) CFG.Target = v and Players:FindFirstChild(v) or nil end,
    })

    NoDelayFlingTab:Button({
        Title = "刷新玩家列表", Icon = "refresh-cw",
        Callback = function()
            local names = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP then names[#names + 1] = p.Name end
            end
            table.sort(names)
            pcall(function() TD:Refresh(names) end)
            pcall(function() TD:SetValues(names) end)
        end,
    })

    NoDelayFlingTab:Toggle({
        Title = "全部甩飞", Value = false,
        Callback = function(s) CFG.AllPlayers = s end,
    })

    NoDelayFlingTab:Input({
        Title = "力度", Placeholder = "5000", Value = "5000",
        Callback = function(v) local n = tonumber(v); if n then CFG.Power = math.clamp(n, 100, 50000) end end,
    })

    NoDelayFlingTab:Toggle({
        Title = "结束时回原位", Value = true,
        Callback = function(s) CFG.Restore = s end,
    })

    NoDelayFlingTab:Space()
    NoDelayFlingTab:Toggle({
        Title = "启用普通甩飞", Value = false,
        Callback = function(s)
            if s then
                local ok, err = startFling()
                if not ok then WindUI:Notify({ Title = "失败", Content = tostring(err), Icon = "x", Duration = 3 }) end
            else
                stopFling()
            end
        end,
    })

    NoDelayFlingTab:Button({
        Title = "紧急停止", Icon = "square",
        Callback = function()
            stopFling()
            WindUI:Notify({ Title = "已停止", Content = "普通甩飞已关闭", Icon = "check", Duration = 2 })
        end,
    })

    LP.CharacterAdded:Connect(function() stopFling() end)
end

local ESPTab = Window:Tab({ Title = "玩家 ESP", Icon = "eye", Locked = false })

do
    local PlayerGui = LP:WaitForChild("PlayerGui")
    local ESP = {
        Enabled = false, ShowOutline = true, ShowName = true, ShowDistance = true,
        ShowHealth = false, Color = Color3.fromRGB(255, 85, 85), Entries = {}, Connections = {},
    }

    local function removePlayerESP(player)
        local entry = ESP.Entries[player]
        if not entry then return end
        if entry.Highlight then entry.Highlight:Destroy() end
        if entry.Billboard then entry.Billboard:Destroy() end
        ESP.Entries[player] = nil
    end

    local function updateLabel(player, entry)
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local myCharacter = LP.Character
        local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")
        if not (root and myRoot and entry.Label) then return end
        local parts = {}
        if ESP.ShowName then parts[#parts + 1] = player.DisplayName .. "  (" .. player.Name .. ")" end
        if ESP.ShowDistance then parts[#parts + 1] = tostring(math.floor((root.Position - myRoot.Position).Magnitude + 0.5)) .. " studs" end
        if ESP.ShowHealth and humanoid then
            parts[#parts + 1] = "HP: " .. tostring(math.floor(humanoid.Health)) .. "/" .. tostring(math.floor(humanoid.MaxHealth))
        end
        entry.Label.Text = table.concat(parts, "\n")
        entry.Billboard.Enabled = ESP.Enabled and #parts > 0
        entry.Billboard.Adornee = root
    end

    local function createPlayerESP(player)
        if player == LP or not ESP.Enabled then return end
        removePlayerESP(player)
        local character = player.Character
        if not character then return end
        local highlight = Instance.new("Highlight")
        highlight.Name = "NUL_PlayerESP_Highlight"
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillTransparency = 1
        highlight.OutlineTransparency = 0
        highlight.OutlineColor = ESP.Color
        highlight.Enabled = ESP.ShowOutline
        highlight.Parent = character

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "NUL_PlayerESP_Info"
        billboard.Size = UDim2.fromOffset(220, 64)
        billboard.StudsOffset = Vector3.new(0, 3.2, 0)
        billboard.AlwaysOnTop = true
        billboard.LightInfluence = 0
        billboard.MaxDistance = 10000
        billboard.Enabled = false
        billboard.Parent = PlayerGui

        local label = Instance.new("TextLabel")
        label.Name = "Info"
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromScale(1, 1)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.TextStrokeTransparency = 0.15
        label.TextWrapped = true
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.Parent = billboard

        local entry = { Highlight = highlight, Billboard = billboard, Label = label }
        ESP.Entries[player] = entry
        updateLabel(player, entry)
    end

    local function refreshAll()
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LP then
                if ESP.Enabled then createPlayerESP(player) else removePlayerESP(player) end
            end
        end
    end

    local function setESPEnabled(state)
        ESP.Enabled = state
        refreshAll()
    end

    ESPTab:Paragraph({ Title = "玩家透视说明", Desc = "本地显示其他玩家轮廓、名字和距离；只改变你自己的画面。" })
    ESPTab:Toggle({ Title = "启用玩家 ESP", Desc = "总开关", Value = false, Callback = setESPEnabled })
    ESPTab:Toggle({
        Title = "轮廓高亮（隔墙可见）", Value = true,
        Callback = function(state)
            ESP.ShowOutline = state
            for _, entry in pairs(ESP.Entries) do
                if entry.Highlight then entry.Highlight.Enabled = state and ESP.Enabled end
            end
        end,
    })
    ESPTab:Toggle({
        Title = "显示玩家名字", Value = true,
        Callback = function(state)
            ESP.ShowName = state
            for player, entry in pairs(ESP.Entries) do updateLabel(player, entry) end
        end,
    })
    ESPTab:Toggle({
        Title = "显示距离", Value = true,
        Callback = function(state)
            ESP.ShowDistance = state
            for player, entry in pairs(ESP.Entries) do updateLabel(player, entry) end
        end,
    })
    ESPTab:Toggle({
        Title = "显示血量", Value = false,
        Callback = function(state)
            ESP.ShowHealth = state
            for player, entry in pairs(ESP.Entries) do updateLabel(player, entry) end
        end,
    })
    ESPTab:Button({ Title = "刷新 ESP", Icon = "refresh-cw", Callback = refreshAll })

    table.insert(ESP.Connections, Players.PlayerAdded:Connect(function(player)
        player.CharacterAdded:Connect(function()
            if ESP.Enabled then task.wait(0.5); createPlayerESP(player) end
        end)
    end))
    table.insert(ESP.Connections, Players.PlayerRemoving:Connect(removePlayerESP))
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
            player.CharacterAdded:Connect(function()
                if ESP.Enabled then task.wait(0.5); createPlayerESP(player) end
            end)
        end
    end
    table.insert(ESP.Connections, RunService.Heartbeat:Connect(function()
        if not ESP.Enabled then return end
        for player, entry in pairs(ESP.Entries) do
            if not player.Parent or not player.Character then
                removePlayerESP(player)
            else
                updateLabel(player, entry)
                if entry.Highlight then
                    entry.Highlight.Enabled = ESP.ShowOutline
                    entry.Highlight.Adornee = player.Character
                end
            end
        end
    end))
    LP.CharacterAdded:Connect(function()
        task.wait(0.5)
        if ESP.Enabled then
            for player, entry in pairs(ESP.Entries) do updateLabel(player, entry) end
        end
    end)
end

local SettingsTab = Window:Tab({ Title = "设置", Icon = "settings", Locked = false })

SettingsTab:Toggle({
    Title = "切换透明窗口",
    Callback = function(e) Window:ToggleTransparency(e) end,
    Value = WindUI:GetTransparency(),
})

local themeList = {
    "Dark", "Amber", "Plant", "Cotton Candy", "Monokai Pro",
    "Crimson", "Violet", "Midnight", "Rose", "Mellowsi",
    "Sky", "Indigo", "Red", "Emerald"
}

SettingsTab:Dropdown({
    Title = "切换主题", Values = themeList, Value = "Dark",
    Callback = function(selected) WindUI:SetTheme(selected) end,
})

SettingsTab:Space()
SettingsTab:Button({
    Title = "重新加入当前服务器", Desc = "自动读取当前服务器 ID 并重新加入", Icon = "refresh-cw",
    Callback = function()
        local jobId = game.JobId
        if jobId and jobId ~= "" then
            local success = pcall(function()
                game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, jobId, LP)
            end)
            if success then
                WindUI:Notify({ Title = "正在重连", Content = "正在返回当前服务器...", Icon = "check", Duration = 3 })
            else
                WindUI:Notify({ Title = "重连失败", Content = "无法返回当前服务器，可能已满员或已关闭。", Icon = "x", Duration = 5 })
            end
        else
            WindUI:Notify({ Title = "重连失败", Content = "无法获取当前服务器 ID", Icon = "x", Duration = 3 })
        end
    end,
})

SettingsTab:Space()
SettingsTab:Button({
    Title = "服务器跳跃", Desc = "寻找一个新的随机服务器", Icon = "globe",
    Callback = function()
        local TS = game:GetService("TeleportService")
        local HS = game:GetService("HttpService")
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
        local success, res = pcall(function() return HS:JSONDecode(game:HttpGet(url)) end)
        if success and res and res.data and #res.data > 0 then
            local chosen = res.data[math.random(1, #res.data)]
            TS:TeleportToPlaceInstance(game.PlaceId, chosen.id, LP)
        else
            WindUI:Notify({ Title = "跳跃失败", Content = "没有找到可用的服务器，请稍后再试", Icon = "x" })
        end
    end,
})

SettingsTab:Space()
SettingsTab:Button({
    Title = "加入人少的服务器", Desc = "自动寻找并加入当前在线人数最少的服务器", Icon = "users",
    Callback = function()
        local TS = game:GetService("TeleportService")
        local HS = game:GetService("HttpService")
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
        local success, res = pcall(function() return HS:JSONDecode(game:HttpGet(url)) end)
        if success and res and res.data and #res.data > 0 then
            table.sort(res.data, function(a, b) return a.playing < b.playing end)
            local chosenServer = nil
            for _, server in ipairs(res.data) do
                if server.playing < server.maxPlayers then chosenServer = server; break end
            end
            if not chosenServer then chosenServer = res.data[1] end
            TS:TeleportToPlaceInstance(game.PlaceId, chosenServer.id, LP)
            WindUI:Notify({
                Title = "正在跳跃",
                Content = "正在加入人数较少的服务器（当前人数：" .. chosenServer.playing .. "）",
                Icon = "check",
                Duration = 3
            })
        else
            WindUI:Notify({ Title = "跳跃失败", Content = "没有找到可用的服务器，请稍后再试", Icon = "x" })
        end
    end,
})

SettingsTab:Space()
SettingsTab:Button({
    Title = "复制当前服务器 ID", Desc = "将当前服务器的 ID 复制到剪贴板", Icon = "copy",
    Callback = function()
        local jobId = game.JobId
        if jobId and jobId ~= "" then
            setclipboard(jobId)
            WindUI:Notify({ Title = "复制成功", Content = "服务器 ID 已复制到剪贴板", Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "复制失败", Content = "无法获取当前服务器 ID", Icon = "x", Duration = 3 })
        end
    end,
})

SettingsTab:Space()

local TargetJobId = ""
SettingsTab:Input({
    Title = "输入服务器 ID", Desc = "粘贴你想加入的服务器 JobId", Icon = "hash",
    Callback = function(value) TargetJobId = value end,
})

SettingsTab:Space()
SettingsTab:Button({
    Title = "加入特定服务器", Desc = "使用上方输入框中的 ID 加入对应服务器", Icon = "log-in",
    Callback = function()
        if not TargetJobId or TargetJobId == "" then
            WindUI:Notify({ Title = "加入失败", Content = "请先在输入框粘贴服务器 ID", Icon = "alert-triangle", Duration = 3 })
            return
        end
        local TS = game:GetService("TeleportService")
        local success, err = pcall(function()
            TS:TeleportToPlaceInstance(game.PlaceId, TargetJobId, LP)
        end)
        if success then
            WindUI:Notify({ Title = "正在传送", Content = "正在加入服务器: " .. TargetJobId, Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "加入失败", Content = tostring(err), Icon = "x", Duration = 5 })
        end
    end,
})

print("脚本加载完成")
