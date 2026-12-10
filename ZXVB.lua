local doneGlobal = false

local NUL = (function()
    local SALT1 = "aX9#kL2$mQ7!wE4@"
    local SALT2 = "bW8&sR5^tY1!uI6*"
    local VALID_HASH = "0000000000000000"
    local AUTH_FILE  = "NUL_Auth_key.txt"
    local authorized = false

    local bxor = (bit32 and bit32.bxor) or function(a, b)
        local r, p = 0, 1
        for _ = 1, 32 do
            if a % 2 ~= b % 2 then r = r + p end
            a = math.floor(a / 2); b = math.floor(b / 2); p = p * 2
        end
        return r
    end

    local function mul32(a, b)
        local a_lo, a_hi = a % 65536, math.floor(a / 65536)
        local b_lo, b_hi = b % 65536, math.floor(b / 65536)
        local lo = a_lo * b_lo + ((a_hi * b_lo + a_lo * b_hi) % 65536) * 65536
        return lo % 4294967296
    end

    local function fnv(str)
        local h = 2166136261
        for i = 1, #str do
            h = bxor(h, string.byte(str, i))
            h = mul32(h, 16777619)
        end
        return h
    end

    local function hashKey(k)
        local s = SALT1 .. k .. SALT2
        local a = fnv(s)
        local b = fnv("2" .. s .. tostring(a))
        return string.format("%08x%08x", math.floor(a), math.floor(b))
    end

    local function xorStr(str)
        local out, klen = {}, #SALT1
        for i = 1, #str do
            local b = bxor(string.byte(str, i), string.byte(SALT1, (i - 1) % klen + 1))
            out[i] = string.char(b)
        end
        return table.concat(out)
    end

    local function readSaved()
        if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
        local ok, ex = pcall(isfile, AUTH_FILE)
        if not ok or not ex then return nil end
        local ok2, c = pcall(readfile, AUTH_FILE)
        if ok2 and type(c) == "string" then
            local ok3, plain = pcall(xorStr, c)
            if ok3 then return plain:match("^%s*(.-)%s*$") end
        end
        return nil
    end

    local function save(key)
        if type(writefile) ~= "function" then return false end
        return pcall(writefile, AUTH_FILE, xorStr(key))
    end

    local function clear()
        if type(delfile) ~= "function" then return false end
        return pcall(delfile, AUTH_FILE)
    end

    local function envOK()
        if type(getgenv) == "function" then
            local ok, g = pcall(getgenv)
            if ok and type(g) == "table" and rawget(g, "NUL_AUTHORIZED") ~= nil then
                return false
            end
        end
        return true
    end

    return {
        hashKey       = hashKey,
        readSaved     = readSaved,
        save          = save,
        clear         = clear,
        envOK         = envOK,
        needSetup     = function() return VALID_HASH == "0000000000000000" end,
        setAuthorized = function() authorized = true end,
        isAuthorized  = function() return authorized end,
        check = function(k)
            if VALID_HASH == "0000000000000000" then
                return k == "NUL_TYU" and envOK()
            end
            return hashKey(k) == VALID_HASH and envOK()
        end,
    }
end)()

local VERIFY_URL = "https://你的worker.workers.dev/verify?key="

local function remoteCheck(key)
    if not VERIFY_URL or VERIFY_URL:find("你的worker") then return false end
    local HS = game:GetService("HttpService")
    local url = VERIFY_URL .. HS:UrlEncode(key)
    local ok, body = pcall(function() return game:HttpGet(url, true) end)
    if not ok or not body then return false end
    local ok2, data = pcall(function() return HS:JSONDecode(body) end)
    return ok2 and type(data) == "table" and data.valid == true
end

local function runAuth()
    local Players      = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local RunService   = game:GetService("RunService")
    local UIS          = game:GetService("UserInputService")
    local LP           = Players.LocalPlayer
    local PG           = LP:WaitForChild("PlayerGui")

    -- 读取保存的卡密，但不自动登录，仅用于填充输入框
    local savedAuto = NUL.readSaved()

    local old = PG:FindFirstChild("NUL_CardAuth")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "NUL_CardAuth"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = PG

    local anims, conns = {}, {}
    local function addAnim(fn) anims[#anims + 1] = fn end

    table.insert(conns, RunService.Heartbeat:Connect(function(dt)
        local now = os.clock()
        for i = #anims, 1, -1 do
            local fn = anims[i]
            if fn then
                local ok = pcall(fn, dt, now)
                if not ok then table.remove(anims, i) end
            end
        end
    end))

    local function cleanup()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        conns = {}
        anims = {}
        if gui and gui.Parent then gui:Destroy() end
    end

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(2, 3, 10)
    bg.BorderSizePixel = 0
    bg.Parent = gui
    local bgGrad = Instance.new("UIGradient")
    bgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,    Color3.fromRGB(4, 2, 16)),
        ColorSequenceKeypoint.new(0.3,  Color3.fromRGB(14, 4, 32)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(6, 12, 36)),
        ColorSequenceKeypoint.new(0.8,  Color3.fromRGB(18, 4, 28)),
        ColorSequenceKeypoint.new(1,    Color3.fromRGB(2, 4, 14)),
    })
    bgGrad.Rotation = 135
    bgGrad.Parent = bg

    local auroraLayer = Instance.new("Frame")
    auroraLayer.Size = UDim2.fromScale(1, 1)
    auroraLayer.BackgroundTransparency = 1
    auroraLayer.ClipsDescendants = true
    auroraLayer.Parent = gui

    local auroras = {}
    local auroraDefs = {
        { c = Color3.fromRGB(80, 200, 255),  y = 0.18, h = 0.22, amp = 0.05, sp = 0.55, tr = 0.78 },
        { c = Color3.fromRGB(180, 100, 255), y = 0.36, h = 0.28, amp = 0.06, sp = 0.45, tr = 0.82 },
        { c = Color3.fromRGB(255, 100, 200), y = 0.55, h = 0.26, amp = 0.05, sp = 0.62, tr = 0.85 },
        { c = Color3.fromRGB(100, 255, 220), y = 0.74, h = 0.22, amp = 0.04, sp = 0.38, tr = 0.88 },
    }
    for i, d in ipairs(auroraDefs) do
        local band = Instance.new("Frame")
        band.Size = UDim2.new(1.4, 0, d.h, 0)
        band.Position = UDim2.fromScale(-0.2, d.y)
        band.BackgroundColor3 = d.c
        band.BackgroundTransparency = d.tr
        band.BorderSizePixel = 0
        band.Parent = auroraLayer
        local g = Instance.new("UIGradient")
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0,   1),
            NumberSequenceKeypoint.new(0.25, 0.35),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(0.75, 0.35),
            NumberSequenceKeypoint.new(1,   1),
        })
        g.Rotation = 90
        g.Parent = band
        local gc = Instance.new("UICorner")
        gc.CornerRadius = UDim.new(0.5, 0)
        gc.Parent = band
        auroras[i] = { obj = band, base = d.y, amp = d.amp, sp = d.sp, ph = i * 1.7 }
    end

    local nebulas = {}
    local nebColors = { Color3.fromRGB(120, 60, 255), Color3.fromRGB(255, 60, 160), Color3.fromRGB(60, 180, 255) }
    for i = 1, 3 do
        local n = Instance.new("Frame")
        n.Size = UDim2.fromScale(0.7 + i * 0.05, 0.7 + i * 0.05)
        n.AnchorPoint = Vector2.new(0.5, 0.5)
        n.Position = UDim2.fromScale(0.5, 0.5)
        n.BackgroundColor3 = nebColors[i]
        n.BackgroundTransparency = 0.92
        n.BorderSizePixel = 0
        n.Parent = bg
        local nc = Instance.new("UICorner"); nc.CornerRadius = UDim.new(1, 0); nc.Parent = n
        nebulas[i] = { obj = n, ph = math.random() * math.pi * 2, sp = 0.25 + i * 0.08 }
    end

    local stars = {}
    for i = 1, 110 do
        local s = Instance.new("Frame")
        local sz = math.random(1, 3)
        s.Size = UDim2.fromOffset(sz, sz)
        s.BackgroundColor3 = Color3.fromRGB(220, 235, 255)
        s.BackgroundTransparency = math.random(30, 85) / 100
        s.BorderSizePixel = 0
        s.Position = UDim2.fromScale(math.random(), math.random())
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = s
        s.Parent = bg
        stars[i] = { obj = s, ph = math.random() * math.pi * 2, sp = 1.5 + math.random() * 4 }
    end

    local dust = {}
    for i = 1, 55 do
        local d = Instance.new("Frame")
        local sz = math.random(1, 2)
        d.Size = UDim2.fromOffset(sz, sz)
        d.BackgroundColor3 = Color3.fromRGB(190, 215, 255)
        d.BackgroundTransparency = math.random(45, 75) / 100
        d.BorderSizePixel = 0
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = d
        d.Parent = bg
        dust[i] = {
            obj = d, x = math.random(), y = math.random(),
            vy = 0.008 + math.random() * 0.025,
            drift = (math.random() - 0.5) * 0.015,
            ph = math.random() * math.pi * 2,
        }
    end

    local meteorLayer = Instance.new("Frame")
    meteorLayer.Size = UDim2.fromScale(1, 1)
    meteorLayer.BackgroundTransparency = 1
    meteorLayer.ClipsDescendants = true
    meteorLayer.Parent = gui

    local function spawnMeteor()
        local m = Instance.new("Frame")
        m.Size = UDim2.fromOffset(math.random(100, 190), 1)
        m.BackgroundColor3 = Color3.fromRGB(210, 230, 255)
        m.BackgroundTransparency = 0.25
        m.BorderSizePixel = 0
        m.Rotation = 30
        m.Position = UDim2.fromScale(math.random() * 0.95, math.random() * 0.45)
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = m
        local g = Instance.new("UIGradient")
        g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 160, 255))
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        })
        g.Parent = m
        m.Parent = meteorLayer
        TweenService:Create(m, TweenInfo.new(1.0 + math.random() * 0.5, Enum.EasingStyle.Linear), {
            Position = m.Position + UDim2.fromScale(0.26, 0.32),
            BackgroundTransparency = 1,
        }):Play()
        task.delay(1.7, function() if m then m:Destroy() end end)
    end

    task.spawn(function()
        while gui.Parent do
            spawnMeteor()
            task.wait(1.6 + math.random() * 1.8)
        end
    end)

    local vignette = Instance.new("Frame")
    vignette.Size = UDim2.fromScale(1, 1)
    vignette.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    vignette.BackgroundTransparency = 0
    vignette.BorderSizePixel = 0
    vignette.Parent = gui
    local vg = Instance.new("UIGradient")
    vg.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,   0),
        NumberSequenceKeypoint.new(0.35, 0.55),
        NumberSequenceKeypoint.new(0.7,  1),
        NumberSequenceKeypoint.new(1,   0.6),
    })
    vg.Rotation = 90
    vg.Parent = vignette

    local cardShadow = Instance.new("Frame")
    cardShadow.Size = UDim2.fromOffset(480, 430)
    cardShadow.Position = UDim2.fromScale(0.5, 0.5)
    cardShadow.AnchorPoint = Vector2.new(0.5, 0.5)
    cardShadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    cardShadow.BackgroundTransparency = 0.72
    cardShadow.BorderSizePixel = 0
    cardShadow.Parent = gui
    local sC = Instance.new("UICorner"); sC.CornerRadius = UDim.new(0, 28); sC.Parent = cardShadow

    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(0, 0)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.BackgroundColor3 = Color3.fromRGB(14, 14, 26)
    card.BackgroundTransparency = 0.04
    card.BorderSizePixel = 0
    card.ClipsDescendants = false
    card.Parent = gui
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 28); cc.Parent = card
    local cg = Instance.new("UIGradient")
    cg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(22, 20, 40)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(16, 12, 30)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(28, 14, 44)),
    })
    cg.Rotation = 45
    cg.Parent = card

    local innerGlass = Instance.new("Frame")
    innerGlass.Size = UDim2.new(1, -12, 1, -12)
    innerGlass.Position = UDim2.fromOffset(6, 6)
    innerGlass.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    innerGlass.BackgroundTransparency = 0.94
    innerGlass.BorderSizePixel = 0
    innerGlass.Parent = card
    local igc = Instance.new("UICorner"); igc.CornerRadius = UDim.new(0, 23); igc.Parent = innerGlass
    local igG = Instance.new("UIGradient")
    igG.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(180, 210, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(140, 100, 220)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(100, 140, 240)),
    })
    igG.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,   0.95),
        NumberSequenceKeypoint.new(0.4, 0.82),
        NumberSequenceKeypoint.new(1,   0.98),
    })
    igG.Rotation = 135
    igG.Parent = innerGlass

    local glowStroke = Instance.new("UIStroke")
    glowStroke.Thickness = 20
    glowStroke.Color = Color3.fromRGB(120, 180, 255)
    glowStroke.Transparency = 0.92
    glowStroke.Parent = card
    addAnim(function(_, now)
        glowStroke.Transparency = 0.86 + math.sin(now * 1.4) * 0.06
        glowStroke.Thickness = 20 + math.sin(now * 1.8) * 4
    end)

    local stroke1 = Instance.new("UIStroke"); stroke1.Thickness = 2; stroke1.Parent = card
    local sg1 = Instance.new("UIGradient")
    sg1.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,    Color3.fromRGB(100, 200, 255)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(180, 100, 255)),
        ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 100, 200)),
        ColorSequenceKeypoint.new(1,    Color3.fromRGB(100, 200, 255)),
    })
    sg1.Parent = stroke1

    local stroke2 = Instance.new("UIStroke"); stroke2.Thickness = 8; stroke2.Transparency = 0.82; stroke2.Parent = card
    local sg2 = Instance.new("UIGradient")
    sg2.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(100, 200, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 100, 200)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(100, 200, 255)),
    })
    sg2.Parent = stroke2

    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(0.4, 0, 2, 0)
    topBar.Position = UDim2.new(0.5, 0, 0, 0)
    topBar.AnchorPoint = Vector2.new(0.5, 0)
    topBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    topBar.BorderSizePixel = 0
    topBar.Parent = card
    local tbg = Instance.new("UIGradient")
    tbg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 200, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 100, 200)),
    })
    tbg.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,   1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1,   1),
    })
    tbg.Parent = topBar

    TweenService:Create(card, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(470, 420),
    }):Play()

    local logoWrap = Instance.new("Frame")
    logoWrap.Size = UDim2.fromOffset(84, 84)
    logoWrap.AnchorPoint = Vector2.new(0.5, 0)
    logoWrap.Position = UDim2.new(0.5, 0, 0, 24)
    logoWrap.BackgroundTransparency = 1
    logoWrap.Parent = card

    local ring1 = Instance.new("Frame")
    ring1.Size = UDim2.fromScale(1, 1)
    ring1.BackgroundTransparency = 1
    ring1.Parent = logoWrap
    local r1c = Instance.new("UICorner"); r1c.CornerRadius = UDim.new(1, 0); r1c.Parent = ring1
    local r1s = Instance.new("UIStroke"); r1s.Thickness = 2.5; r1s.Parent = ring1
    local r1g = Instance.new("UIGradient")
    r1g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(80, 200, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(200, 100, 255)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(80, 200, 255)),
    })
    r1g.Parent = r1s

    local ring2 = Instance.new("Frame")
    ring2.Size = UDim2.fromScale(0.72, 0.72)
    ring2.AnchorPoint = Vector2.new(0.5, 0.5)
    ring2.Position = UDim2.fromScale(0.5, 0.5)
    ring2.BackgroundTransparency = 1
    ring2.Parent = logoWrap
    local r2c = Instance.new("UICorner"); r2c.CornerRadius = UDim.new(1, 0); r2c.Parent = ring2
    local r2s = Instance.new("UIStroke"); r2s.Thickness = 1.8; r2s.Parent = ring2
    local r2g = Instance.new("UIGradient")
    r2g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 160, 220)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 220, 255)),
    })
    r2g.Parent = r2s

    local ring3 = Instance.new("Frame")
    ring3.Size = UDim2.fromScale(0.5, 0.5)
    ring3.AnchorPoint = Vector2.new(0.5, 0.5)
    ring3.Position = UDim2.fromScale(0.5, 0.5)
    ring3.BackgroundTransparency = 1
    ring3.Parent = logoWrap
    local r3c = Instance.new("UICorner"); r3c.CornerRadius = UDim.new(1, 0); r3c.Parent = ring3
    local r3s = Instance.new("UIStroke"); r3s.Thickness = 1.2; r3s.Parent = ring3
    local r3g = Instance.new("UIGradient")
    r3g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(160, 255, 220)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 100)),
    })
    r3g.Parent = r3s

    local core = Instance.new("Frame")
    core.Size = UDim2.fromScale(0.32, 0.32)
    core.AnchorPoint = Vector2.new(0.5, 0.5)
    core.Position = UDim2.fromScale(0.5, 0.5)
    core.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    core.Parent = logoWrap
    local coreC = Instance.new("UICorner"); coreC.CornerRadius = UDim.new(1, 0); coreC.Parent = core
    local coreG = Instance.new("UIGradient")
    coreG.Color = ColorSequence.new(Color3.fromRGB(140, 220, 255), Color3.fromRGB(255, 140, 220))
    coreG.Parent = core
    local coreGlow = Instance.new("UIStroke")
    coreGlow.Thickness = 10
    coreGlow.Color = Color3.fromRGB(160, 200, 255)
    coreGlow.Transparency = 0.5
    coreGlow.Parent = core

    local orbitParticles = {}
    for i = 1, 6 do
        local p = Instance.new("Frame")
        p.Size = UDim2.fromOffset(3, 3)
        p.AnchorPoint = Vector2.new(0.5, 0.5)
        p.BackgroundColor3 = Color3.fromRGB(200, 230, 255)
        p.BorderSizePixel = 0
        p.Parent = logoWrap
        local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(1, 0); pc.Parent = p
        orbitParticles[i] = { obj = p, a0 = (i / 6) * math.pi * 2 }
    end

    local titleWrap = Instance.new("Frame")
    titleWrap.Size = UDim2.new(1, 0, 0, 34)
    titleWrap.Position = UDim2.fromOffset(0, 122)
    titleWrap.BackgroundTransparency = 1
    titleWrap.ClipsDescendants = true
    titleWrap.Parent = card

    local title = Instance.new("TextLabel")
    title.Size = UDim2.fromScale(1, 1)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 28
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Text = "NUL PRIVATE"
    title.TextTransparency = 1
    title.Parent = titleWrap
    local tg = Instance.new("UIGradient")
    tg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(140, 220, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 140, 255)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 160, 220)),
    })
    tg.Parent = title

    local titleShine = Instance.new("Frame")
    titleShine.Size = UDim2.new(0.35, 0, 1, 0)
    titleShine.Position = UDim2.new(-0.6, 0, 0, 0)
    titleShine.BackgroundColor3 = Color3.new(1, 1, 1)
    titleShine.BackgroundTransparency = 0.4
    titleShine.BorderSizePixel = 0
    titleShine.Parent = titleWrap
    local tShG = Instance.new("UIGradient")
    tShG.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,   1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1,   1),
    })
    tShG.Parent = titleShine

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, 0, 0, 16)
    sub.Position = UDim2.fromOffset(0, 156)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.GothamMedium
    sub.TextSize = 11
    sub.TextColor3 = Color3.fromRGB(140, 155, 195)
    sub.Text = "◆  SECURE ACCESS VERIFICATION  ◆"
    sub.TextTransparency = 1
    sub.Parent = card

    task.delay(0.2, function()
        TweenService:Create(title, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
        TweenService:Create(sub, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
    end)

    task.spawn(function()
        while gui.Parent do
            titleShine.Position = UDim2.new(-0.6, 0, 0, 0)
            TweenService:Create(titleShine, TweenInfo.new(1.3, Enum.EasingStyle.Linear), {
                Position = UDim2.new(1.2, 0, 0, 0),
            }):Play()
            task.wait(3.5)
        end
    end)

    local inputBox = Instance.new("Frame")
    inputBox.Size = UDim2.new(1, -80, 0, 56)
    inputBox.Position = UDim2.fromOffset(40, 190)
    inputBox.BackgroundColor3 = Color3.fromRGB(6, 8, 18)
    inputBox.BackgroundTransparency = 0.1
    inputBox.BorderSizePixel = 0
    inputBox.Parent = card
    local ibc = Instance.new("UICorner"); ibc.CornerRadius = UDim.new(0, 15); ibc.Parent = inputBox
    local ibg = Instance.new("UIGradient")
    ibg.Color = ColorSequence.new(Color3.fromRGB(10, 12, 24), Color3.fromRGB(16, 8, 28))
    ibg.Rotation = 30
    ibg.Parent = inputBox
    local ibs = Instance.new("UIStroke"); ibs.Thickness = 1.5; ibs.Color = Color3.fromRGB(70, 85, 130); ibs.Parent = inputBox

    local focusGlow = Instance.new("UIStroke")
    focusGlow.Thickness = 4
    focusGlow.Color = Color3.fromRGB(130, 190, 255)
    focusGlow.Transparency = 1
    focusGlow.Parent = inputBox

    local accent = Instance.new("Frame")
    accent.Size = UDim2.fromOffset(3, 22)
    accent.Position = UDim2.new(0, 14, 0.5, 0)
    accent.AnchorPoint = Vector2.new(0, 0.5)
    accent.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    accent.BorderSizePixel = 0
    accent.Parent = inputBox
    local acC = Instance.new("UICorner"); acC.CornerRadius = UDim.new(1, 0); acC.Parent = accent
    local acG = Instance.new("UIGradient")
    acG.Color = ColorSequence.new(Color3.fromRGB(100, 200, 255), Color3.fromRGB(255, 120, 200))
    acG.Rotation = 90
    acG.Parent = accent

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -50, 1, 0)
    box.Position = UDim2.fromOffset(28, 0)
    box.BackgroundTransparency = 1
    box.Font = Enum.Font.GothamBold
    box.TextSize = 16
    box.PlaceholderText = "输入你的卡密..."
    box.PlaceholderColor3 = Color3.fromRGB(90, 100, 140)
    box.TextColor3 = Color3.fromRGB(240, 245, 255)
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.Text = savedAuto or ""  -- 自动填充已保存的卡密
    box.TextTransparency = 1
    box.Parent = inputBox
    task.delay(0.35, function()
        TweenService:Create(box, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
    end)

    box.Focused:Connect(function()
        TweenService:Create(ibs, TweenInfo.new(0.25), { Color = Color3.fromRGB(140, 180, 255) }):Play()
        TweenService:Create(focusGlow, TweenInfo.new(0.3), { Transparency = 0.35 }):Play()
        TweenService:Create(accent, TweenInfo.new(0.25), { Size = UDim2.fromOffset(4, 30) }):Play()
    end)
    box.FocusLost:Connect(function()
        TweenService:Create(ibs, TweenInfo.new(0.25), { Color = Color3.fromRGB(70, 85, 130) }):Play()
        TweenService:Create(focusGlow, TweenInfo.new(0.3), { Transparency = 1 }):Play()
        TweenService:Create(accent, TweenInfo.new(0.25), { Size = UDim2.fromOffset(3, 22) }):Play()
    end)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -80, 0, 18)
    status.Position = UDim2.fromOffset(40, 252)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.GothamMedium
    status.TextSize = 12
    status.TextColor3 = Color3.fromRGB(255, 100, 100)
    status.Text = ""
    status.TextTransparency = 1
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = card

    local rememberBtn = Instance.new("TextButton")
    rememberBtn.Size = UDim2.new(0.5, 0, 0, 20)
    rememberBtn.Position = UDim2.fromOffset(40, 274)
    rememberBtn.BackgroundTransparency = 1
    rememberBtn.Font = Enum.Font.GothamMedium
    rememberBtn.TextSize = 12
    rememberBtn.TextXAlignment = Enum.TextXAlignment.Left
    rememberBtn.TextColor3 = Color3.fromRGB(130, 200, 255)
    rememberBtn.Text = "☑  记住卡密 · 自动登录"
    rememberBtn.AutoButtonColor = false
    rememberBtn.TextTransparency = 1
    rememberBtn.Parent = card
    task.delay(0.5, function()
        TweenService:Create(rememberBtn, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
    end)

    local rememberEnabled = true
    rememberBtn.MouseEnter:Connect(function()
        rememberBtn.TextColor3 = Color3.fromRGB(180, 220, 255)
    end)
    rememberBtn.MouseLeave:Connect(function()
        rememberBtn.TextColor3 = rememberEnabled
            and Color3.fromRGB(130, 200, 255)
            or Color3.fromRGB(90, 100, 140)
    end)
    rememberBtn.MouseButton1Click:Connect(function()
        rememberEnabled = not rememberEnabled
        rememberBtn.Text = (rememberEnabled and "☑  " or "☐  ") .. "记住卡密 · 自动登录"
        rememberBtn.TextColor3 = rememberEnabled
            and Color3.fromRGB(130, 200, 255)
            or Color3.fromRGB(90, 100, 140)
    end)

    local btnWrap = Instance.new("Frame")
    btnWrap.Size = UDim2.new(1, -80, 0, 56)
    btnWrap.Position = UDim2.new(0, 40, 0, 302)
    btnWrap.BackgroundTransparency = 1
    btnWrap.ClipsDescendants = false
    btnWrap.Parent = card

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromScale(1, 1)
    btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 16
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = "◆  UNLOCK  ◆"
    btn.TextTransparency = 1
    btn.AutoButtonColor = false
    btn.ClipsDescendants = true
    btn.Parent = btnWrap
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 15); bc.Parent = btn
    local bg2 = Instance.new("UIGradient")
    bg2.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(80, 160, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 100, 255)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 120, 200)),
    })
    bg2.Parent = btn

    local shine = Instance.new("Frame")
    shine.Size = UDim2.new(1, 0, 0.5, 0)
    shine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    shine.BackgroundTransparency = 0.85
    shine.BorderSizePixel = 0
    shine.Parent = btn
    local shC = Instance.new("UICorner"); shC.CornerRadius = UDim.new(0, 15); shC.Parent = shine

    local btnShine = Instance.new("Frame")
    btnShine.Size = UDim2.new(0.25, 0, 1, 0)
    btnShine.Position = UDim2.new(-0.4, 0, 0, 0)
    btnShine.BackgroundColor3 = Color3.new(1, 1, 1)
    btnShine.BackgroundTransparency = 0.55
    btnShine.BorderSizePixel = 0
    btnShine.Parent = btn
    local bsG = Instance.new("UIGradient")
    bsG.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,   1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1,   1),
    })
    bsG.Parent = btnShine

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 0, 0, 3)
    bar.Position = UDim2.new(0, 0, 1, -3)
    bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    bar.BorderSizePixel = 0
    bar.Parent = btn

    local btnGlow = Instance.new("UIStroke")
    btnGlow.Thickness = 0
    btnGlow.Color = Color3.fromRGB(200, 220, 255)
    btnGlow.Transparency = 0.5
    btnGlow.Parent = btn

    task.delay(0.45, function()
        TweenService:Create(btn, TweenInfo.new(0.4), {
            BackgroundTransparency = 0, TextTransparency = 0,
        }):Play()
    end)

    task.spawn(function()
        while gui.Parent and not doneGlobal do
            task.wait(2.4)
            if not gui.Parent then break end
            btnShine.Position = UDim2.new(-0.4, 0, 0, 0)
            TweenService:Create(btnShine, TweenInfo.new(1.1, Enum.EasingStyle.Linear), {
                Position = UDim2.new(1.2, 0, 0, 0),
            }):Play()
        end
    end)

    btn.MouseEnter:Connect(function()
        TweenService:Create(btnWrap, TweenInfo.new(0.2), {
            Size = UDim2.new(1, -72, 0, 60),
            Position = UDim2.new(0, 36, 0, 300),
        }):Play()
        TweenService:Create(btnGlow, TweenInfo.new(0.2), { Thickness = 4, Transparency = 0 }):Play()
        bg2.Rotation = 22
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btnWrap, TweenInfo.new(0.2), {
            Size = UDim2.new(1, -80, 0, 56),
            Position = UDim2.new(0, 40, 0, 302),
        }):Play()
        TweenService:Create(btnGlow, TweenInfo.new(0.2), { Thickness = 0, Transparency = 0.5 }):Play()
        bg2.Rotation = 0
    end)

    local function ripple(x, y)
        local r = Instance.new("Frame")
        r.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        r.BackgroundTransparency = 0.55
        r.BorderSizePixel = 0
        r.Size = UDim2.fromOffset(0, 0)
        r.Position = UDim2.fromOffset(x, y)
        r.AnchorPoint = Vector2.new(0.5, 0.5)
        local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = r
        r.Parent = btn
        local ts = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2.2
        TweenService:Create(r, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.fromOffset(ts, ts),
            BackgroundTransparency = 1,
        }):Play()
        task.delay(0.75, function() if r then r:Destroy() end end)
    end

    btn.MouseButton1Down:Connect(function()
        local mx = UIS:GetMouseLocation().X - btn.AbsolutePosition.X
        local my = UIS:GetMouseLocation().Y - btn.AbsolutePosition.Y
        ripple(mx, my)
    end)

    local foot = Instance.new("TextLabel")
    foot.Size = UDim2.new(1, 0, 0, 14)
    foot.Position = UDim2.new(0, 0, 1, -22)
    foot.BackgroundTransparency = 1
    foot.Font = Enum.Font.GothamMedium
    foot.TextSize = 10
    foot.TextColor3 = Color3.fromRGB(90, 100, 145)
    foot.Text = "SECURED BY NUL SHIELD"
    foot.TextTransparency = 1
    foot.Parent = card
    task.delay(0.55, function()
        TweenService:Create(foot, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
    end)

    addAnim(function(dt)
        for i, a in ipairs(auroras) do
            a.ph = a.ph + dt * a.sp
            a.obj.Position = UDim2.fromScale(-0.2, a.base + math.sin(a.ph) * a.amp)
        end
    end)

    addAnim(function(dt)
        for i, n in ipairs(nebulas) do
            n.ph = n.ph + dt * n.sp
            n.obj.Position = UDim2.fromScale(
                0.5 + math.cos(n.ph + i * 2.0) * 0.28,
                0.5 + math.sin(n.ph * 0.85 + i * 1.6) * 0.24
            )
        end
    end)

    addAnim(function(dt)
        for _, st in ipairs(stars) do
            st.ph = st.ph + dt * st.sp
            st.obj.BackgroundTransparency = 0.3 + math.sin(st.ph) * 0.35
        end
    end)

    addAnim(function(dt)
        for _, d in ipairs(dust) do
            d.y = d.y - dt * d.vy
            if d.y < -0.02 then
                d.y = 1.02
                d.x = math.random()
            end
            d.ph = d.ph + dt * 0.8
            local px = d.x + math.sin(d.ph) * d.drift
            d.obj.Position = UDim2.fromScale(px, d.y)
        end
    end)

    local borderAngle = 0
    addAnim(function(dt, now)
        borderAngle = (borderAngle + dt * 60) % 360
        sg1.Rotation = borderAngle
        sg2.Rotation = -borderAngle * 0.7
        stroke2.Transparency = 0.7 + math.sin(now * 2) * 0.1
        r1g.Rotation = borderAngle
        r2g.Rotation = -borderAngle * 1.3
        r3g.Rotation = borderAngle * 1.7
        core.Size = UDim2.fromScale(0.30 + math.sin(now * 2) * 0.025, 0.30 + math.sin(now * 2) * 0.025)
        coreGlow.Transparency = 0.5 + math.sin(now * 2) * 0.15
        for i, op in ipairs(orbitParticles) do
            local a = op.a0 + now * 1.5
            op.obj.Position = UDim2.fromScale(
                0.5 + math.cos(a) * 0.32,
                0.5 + math.sin(a) * 0.32
            )
            op.obj.BackgroundTransparency = 0.2 + math.sin(now * 3 + i) * 0.2
        end
    end)

    local verifying, done = false, false
    doneGlobal = false

    local function setStatus(text, color)
        status.Text = text
        status.TextColor3 = color
        TweenService:Create(status, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
    end

    local function shake(intensity)
        local op = card.Position
        for i = 1, 8 do
            local t = (i / 8)
            local dx = math.random(-10, 10) * intensity * (1 - t * 0.4)
            card.Position = op + UDim2.fromOffset(dx, 0)
            cardShadow.Position = card.Position
            task.wait(0.035)
        end
        card.Position = op
        cardShadow.Position = op
    end

    local function shockwave(color, count, sizeMax, duration)
        for i = 1, count do
            task.spawn(function()
                local wave = Instance.new("Frame")
                wave.Size = UDim2.fromOffset(20, 20)
                wave.Position = UDim2.fromScale(0.5, 0.5)
                wave.AnchorPoint = Vector2.new(0.5, 0.5)
                wave.BackgroundTransparency = 1
                wave.BorderSizePixel = 0
                wave.ZIndex = 5
                local wc = Instance.new("UICorner"); wc.CornerRadius = UDim.new(1, 0); wc.Parent = wave
                local ws = Instance.new("UIStroke")
                ws.Thickness = 8 - i
                ws.Color = color
                ws.Transparency = 0
                ws.Parent = wave
                wave.Parent = card
                task.wait(i * 0.08)
                TweenService:Create(wave, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.fromOffset(sizeMax, sizeMax),
                }):Play()
                TweenService:Create(ws, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Transparency = 1,
                }):Play()
                task.wait(duration + 0.1)
                if wave then wave:Destroy() end
            end)
        end
    end

    local function particleBurst(color, count, range)
        for i = 1, count do
            task.spawn(function()
                local p = Instance.new("Frame")
                p.Size = UDim2.fromOffset(5, 5)
                p.BackgroundColor3 = color
                p.BorderSizePixel = 0
                p.Position = UDim2.fromScale(0.5, 0.5)
                p.AnchorPoint = Vector2.new(0.5, 0.5)
                p.ZIndex = 6
                local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(1, 0); pc.Parent = p
                p.Parent = card
                local a = (i / count) * math.pi * 2 + math.random() * 0.3
                local dist = range * (0.6 + math.random() * 0.4)
                local dur = 0.7 + math.random() * 0.4
                TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Position = UDim2.fromScale(0.5 + math.cos(a) * dist, 0.5 + math.sin(a) * dist),
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(0, 0),
                }):Play()
                task.delay(dur + 0.05, function() if p then p:Destroy() end end)
            end)
        end
    end

    local function flashScreen(color)
        local f = Instance.new("Frame")
        f.Size = UDim2.fromScale(1, 1)
        f.BackgroundColor3 = color
        f.BackgroundTransparency = 1
        f.BorderSizePixel = 0
        f.ZIndex = 100
        f.Parent = gui
        TweenService:Create(f, TweenInfo.new(0.15), { BackgroundTransparency = 0.35 }):Play()
        task.wait(0.2)
        TweenService:Create(f, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
        task.delay(0.6, function() if f then f:Destroy() end end)
    end

    local function doVerify()
        if verifying or done then return end
        local key = (box.Text or ""):gsub("%s+", "")
        if key == "" then
            setStatus("✖  请输入卡密", Color3.fromRGB(255, 100, 100))
            shake(0.4)
            return
        end
        verifying = true
        btn.Text = "验证中..."
        setStatus("◇  正在验证...", Color3.fromRGB(180, 180, 220))
        bg2.Color = ColorSequence.new(Color3.fromRGB(80, 80, 100), Color3.fromRGB(120, 120, 140))

        bar.Size = UDim2.new(0, 0, 0, 3)
        TweenService:Create(bar, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 0, 0, 3),
        }):Play()

        task.wait(0.65)

        local ok = false
        if NUL.check(key) then
            ok = true
        else
            local okR, res = pcall(function() return remoteCheck(key) end)
            if okR and res then ok = true end
        end

        if ok then
            done = true
            doneGlobal = true
            if rememberEnabled then
                NUL.save(key)
            else
                NUL.clear()
            end
            NUL.setAuthorized()

            setStatus(
                rememberEnabled and "✔  验证成功 · 已记住卡密" or "✔  验证成功",
                Color3.fromRGB(100, 255, 150)
            )
            btn.Text = "✔  UNLOCKED"
            bg2.Color = ColorSequence.new(Color3.fromRGB(60, 220, 130), Color3.fromRGB(80, 200, 255))

            if NUL.needSetup() then
                task.spawn(function()
                    local h = NUL.hashKey(key)
                    print("========================================")
                    print("NUL 卡密系统首次部署")
                    print("请将下方值填入代码 VALID_HASH:")
                    print("VALID_HASH = \"" .. h .. "\"")
                    print("========================================")
                end)
            end

            flashScreen(Color3.fromRGB(180, 255, 220))
            shockwave(Color3.fromRGB(120, 255, 180), 3, 780, 0.95)
            particleBurst(Color3.fromRGB(120, 255, 180), 42, 0.52)
            task.wait(0.9)

            TweenService:Create(card, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
                Size = UDim2.fromOffset(0, 0),
                BackgroundTransparency = 1,
            }):Play()
            TweenService:Create(cardShadow, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(bg, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(auroraLayer, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(meteorLayer, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(vignette, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()

            task.wait(0.6)
            cleanup()
        else
            setStatus("✖  卡密错误，请重试", Color3.fromRGB(255, 100, 100))
            btn.Text = "◆  UNLOCK  ◆"
            bg2.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0,   Color3.fromRGB(80, 160, 255)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 100, 255)),
                ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 120, 200)),
            })
            bar.Size = UDim2.new(0, 0, 0, 3)
            shockwave(Color3.fromRGB(255, 90, 95), 2, 620, 0.8)
            shake(1)
            verifying = false
        end
    end

    btn.MouseButton1Click:Connect(doVerify)
    box.FocusLost:Connect(function(enter) if enter then doVerify() end end)

    task.delay(0.65, function()
        if box then pcall(function() box:CaptureFocus() end) end
    end)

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
            cardShadow.Position = card.Position
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function PlayGodTierOpening()
    local TweenService = game:GetService("TweenService")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local PG = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

    local gui = Instance.new("ScreenGui")
    gui.Name = "NUL_GodTier"
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 9999999
    gui.Parent = PG

    -- ================= 1. 极光星云背景 =================
    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(1, 0, 3)
    bg.BorderSizePixel = 0
    bg.Parent = gui

    local aurora = Instance.new("Frame")
    aurora.Size = UDim2.fromOffset(4000, 4000)
    aurora.Position = UDim2.fromScale(0.5, 0.5)
    aurora.AnchorPoint = Vector2.new(0.5, 0.5)
    aurora.BackgroundTransparency = 0.85
    aurora.Parent = bg
    local auroraG = Instance.new("UIGradient")
    auroraG.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 0, 255)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 200, 255)),
        ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 0, 150)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 0, 255)),
    })
    auroraG.Rotation = 30
    auroraG.Parent = aurora

    -- ================= 2. 底部多重魔法阵 =================
    local magicRingWrap = Instance.new("Frame")
    magicRingWrap.Size = UDim2.fromOffset(2500, 800) -- 模拟3D透视压扁
    magicRingWrap.Position = UDim2.fromScale(0.5, 1.05)
    magicRingWrap.AnchorPoint = Vector2.new(0.5, 0.5)
    magicRingWrap.BackgroundTransparency = 1
    magicRingWrap.Parent = gui

    local function createRing(sizeOffset, thickness, color, dashed)
        local r = Instance.new("Frame")
        r.Size = UDim2.fromOffset(2500 - sizeOffset, 800 - sizeOffset)
        r.Position = UDim2.fromScale(0.5, 0.5)
        r.AnchorPoint = Vector2.new(0.5, 0.5)
        r.BackgroundTransparency = 1
        r.Parent = magicRingWrap
        local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = r
        local rs = Instance.new("UIStroke")
        rs.Thickness = thickness
        rs.Color = color
        rs.Transparency = dashed and 0.6 or 0.2
        rs.Parent = r
        return r
    end

    local r1 = createRing(0, 4, Color3.fromRGB(100, 200, 255), false)
    local r2 = createRing(300, 6, Color3.fromRGB(255, 100, 255), true)
    local r3 = createRing(600, 2, Color3.fromRGB(100, 255, 200), false)

    -- ================= 3. 核心水晶 (多重折射) =================
    local crystalWrap = Instance.new("Frame")
    crystalWrap.Size = UDim2.fromOffset(400, 400)
    crystalWrap.Position = UDim2.fromScale(0.5, 0.5)
    crystalWrap.AnchorPoint = Vector2.new(0.5, 0.5)
    crystalWrap.BackgroundTransparency = 1
    crystalWrap.ZIndex = 10
    crystalWrap.Parent = gui

    -- 全屏泛光 (极亮)
    local bloom = Instance.new("Frame")
    bloom.Size = UDim2.fromOffset(1200, 1200)
    bloom.Position = UDim2.fromScale(0.5, 0.5)
    bloom.AnchorPoint = Vector2.new(0.5, 0.5)
    bloom.BackgroundColor3 = Color3.fromRGB(220, 240, 255)
    bloom.BackgroundTransparency = 0.5
    bloom.Parent = crystalWrap
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(1, 0); bc.Parent = bloom
    local bgG = Instance.new("UIGradient")
    bgG.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.15, 0.4),
        NumberSequenceKeypoint.new(0.5, 0.9),
        NumberSequenceKeypoint.new(1, 1),
    })
    bgG.Parent = bloom

    -- 外层大菱形 (线框)
    local d3 = Instance.new("Frame")
    d3.Size = UDim2.fromOffset(280, 280)
    d3.Position = UDim2.fromScale(0.5, 0.5)
    d3.AnchorPoint = Vector2.new(0.5, 0.5)
    d3.Rotation = 45
    d3.BackgroundTransparency = 1
    d3.Parent = crystalWrap
    local d3S = Instance.new("UIStroke"); d3S.Thickness = 2; d3S.Color = Color3.fromRGB(255, 150, 255); d3S.Transparency = 0.4; d3S.Parent = d3

    -- 中层菱形 (线框)
    local d2 = Instance.new("Frame")
    d2.Size = UDim2.fromOffset(180, 180)
    d2.Position = UDim2.fromScale(0.5, 0.5)
    d2.AnchorPoint = Vector2.new(0.5, 0.5)
    d2.Rotation = 45
    d2.BackgroundTransparency = 1
    d2.Parent = crystalWrap
    local d2S = Instance.new("UIStroke"); d2S.Thickness = 4; d2S.Color = Color3.fromRGB(150, 220, 255); d2S.Transparency = 0.2; d2S.Parent = d2

    -- 内层纯白实心菱形
    local d1 = Instance.new("Frame")
    d1.Size = UDim2.fromOffset(100, 100)
    d1.Position = UDim2.fromScale(0.5, 0.5)
    d1.AnchorPoint = Vector2.new(0.5, 0.5)
    d1.Rotation = 45
    d1.BackgroundColor3 = Color3.new(1, 1, 1)
    d1.Parent = crystalWrap
    local d1S = Instance.new("UIStroke"); d1S.Thickness = 15; d1S.Color = Color3.new(1, 1, 1); d1S.Transparency = 0.3; d1S.Parent = d1

    -- ================= 4. 暴力光剑扫射 =================
    local function createBlade(rotation)
        local blade = Instance.new("Frame")
        blade.Size = UDim2.new(0, 0, 0, 3)
        blade.Position = UDim2.fromScale(0.5, 0.5)
        blade.AnchorPoint = Vector2.new(0.5, 0.5)
        blade.BackgroundColor3 = Color3.new(1, 1, 1)
        blade.Rotation = rotation
        blade.ZIndex = 15
        blade.Parent = gui
        local bG = Instance.new("UIGradient")
        bG.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})
        bG.Parent = blade
        
        task.delay(0.2, function()
            TweenService:Create(blade, TweenInfo.new(1.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                Size = UDim2.new(3, 0, 0, 5)
            }):Play()
            task.wait(0.5)
            TweenService:Create(blade, TweenInfo.new(1), {BackgroundTransparency = 1}):Play()
            task.delay(1, function() blade:Destroy() end)
        end)
    end
    
    for i = 1, 4 do
        createBlade((i-1) * 45)
    end

    -- ================= 5. 文字 =================
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 100)
    title.Position = UDim2.fromScale(0.5, 0.8)
    title.AnchorPoint = Vector2.new(0.5, 0.5)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 72
    title.TextColor3 = Color3.new(1, 1, 1)
    title.TextTransparency = 1
    title.Text = "N U L"
    title.ZIndex = 20
    title.Parent = gui
    local tGrad = Instance.new("UIGradient")
    tGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(160, 220, 255), Color3.fromRGB(180, 100, 255))
    tGrad.Rotation = 90
    tGrad.Parent = title

    -- ================= 6. 动画控制 =================
    local startTime = tick()
    local isEnding = false
    local conns = {}

    -- 入场缩放
    crystalWrap.Size = UDim2.fromOffset(0, 0)
    TweenService:Create(crystalWrap, TweenInfo.new(1.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(400, 400)
    }):Play()

    task.delay(1.5, function()
        title.TextTransparency = 0
        title.Position = UDim2.fromScale(0.5, 0.7)
        TweenService:Create(title, TweenInfo.new(1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = UDim2.fromScale(0.5, 0.8)
        }):Play()
    end)

    -- 主循环渲染
    table.insert(conns, RunService.RenderStepped:Connect(function(dt)
        if isEnding then return end
        local now = tick() - startTime

        -- 背景极光
        aurora.Rotation = now * 2
        
        -- 魔法阵旋转
        r1.Rotation = now * 10
        r2.Rotation = -now * 20
        r3.Rotation = now * 30

        -- 核心泛光律动
        local pulse = 1 + math.sin(now * 4) * 0.1
        bloom.Size = UDim2.fromOffset(1200 * pulse, 1200 * pulse)
        bloom.BackgroundTransparency = 0.4 + math.sin(now * 3) * 0.15

        -- 多重菱形反向旋转
        d1.Rotation = 45 + now * 15
        d2.Rotation = 45 - now * 10
        d3.Rotation = 45 + now * 5
        
        -- 菱形呼吸缩放
        local scale = 1 + math.sin(now * 5) * 0.05
        d1.Size = UDim2.fromOffset(100 * scale, 100 * scale)
        d2.Size = UDim2.fromOffset(180 * scale, 180 * scale)
        d3.Size = UDim2.fromOffset(280 * scale, 280 * scale)
    end))

    -- ================= 7. 终极退场 (白屏+黑边) =================
    local function triggerEnd()
        if isEnding then return end
        isEnding = true

        local endLayer = Instance.new("Frame")
        endLayer.Size = UDim2.fromScale(1, 1)
        endLayer.BackgroundTransparency = 1
        endLayer.ZIndex = 50
        endLayer.Parent = gui

        -- 白屏爆闪
        local flash = Instance.new("Frame")
        flash.Size = UDim2.fromScale(1, 1)
        flash.BackgroundColor3 = Color3.new(1, 1, 1)
        flash.BackgroundTransparency = 1
        flash.ZIndex = 60
        flash.Parent = endLayer

        -- 黑边
        local topBar = Instance.new("Frame")
        topBar.Size = UDim2.fromScale(1, 0)
        topBar.Position = UDim2.fromScale(0, 0)
        topBar.BackgroundColor3 = Color3.new(0, 0, 0)
        topBar.ZIndex = 70
        topBar.Parent = endLayer

        local botBar = Instance.new("Frame")
        botBar.Size = UDim2.fromScale(1, 0)
        botBar.Position = UDim2.fromScale(0, 1)
        botBar.AnchorPoint = Vector2.new(0, 1)
        botBar.BackgroundColor3 = Color3.new(0, 0, 0)
        botBar.ZIndex = 70
        botBar.Parent = endLayer

        -- 爆炸中心
        TweenService:Create(d1, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), {
            Size = UDim2.fromOffset(3000, 3000), BackgroundTransparency = 1, Rotation = 360
        }):Play()
        TweenService:Create(bloom, TweenInfo.new(0.4), {
            Size = UDim2.fromOffset(5000, 5000), BackgroundTransparency = 1
        }):Play()

        -- 闪白
        TweenService:Create(flash, TweenInfo.new(0.15), {BackgroundTransparency = 0}):Play()
        TweenService:Create(title, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
        TweenService:Create(r1, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
        TweenService:Create(r2, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
        TweenService:Create(r3, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()

        -- 黑边夹死
        task.delay(0.15, function()
            TweenService:Create(flash, TweenInfo.new(0.6), {BackgroundTransparency = 1}):Play()
            TweenService:Create(topBar, TweenInfo.new(0.6, Enum.EasingStyle.Exponential), {Size = UDim2.fromScale(1, 0.5)}):Play()
            TweenService:Create(botBar, TweenInfo.new(0.6, Enum.EasingStyle.Exponential), {Size = UDim2.fromScale(1, 0.5)}):Play()
        end)

        task.wait(1)
        if skipConn then skipConn:Disconnect() end
        for _, c in ipairs(conns) do c:Disconnect() end
        gui:Destroy()
    end

    local skipConn
    skipConn = UIS.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            triggerEnd()
        end
    end)

    task.delay(5, function()
        if not isEnding then triggerEnd() end
    end)
end

runAuth()

-- 等待用户手动点击验证按钮
repeat task.wait(0.1) until NUL.isAuthorized()

-- 验证成功后，播放“神明降临”开场动画
PlayGodTierOpening()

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
    CornerRadius = UDim.new(4, 16),
    StrokeThickness = 1.25,
    Draggable = true,
})

Window:Tag({ Title = "PRO", Radius = 5, Color = Color3.fromHex("#FFB347") })
Window:SetToggleKey(Enum.KeyCode.F, true)

local function guard(fn)
    return function(...)
        if not NUL.isAuthorized() then
            WindUI:Notify({ Title = "未授权", Content = "卡密验证失败", Icon = "lock", Duration = 2 })
            return
        end
        return fn(...)
    end
end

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
    Callback = guard(function(s)
        if getgenv().NoDelay then getgenv().NoDelay:Enable(s) end
    end),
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

-- 玩家列表采用事件驱动更新，不使用循环扫描
local updateQueued = false

local function buildNoDelayNames()
    local names = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
            names[#names + 1] = player.Name
        end
    end
    table.sort(names)
    return names
end

local function syncNoDelayDropdown()
    if not NoDelayDropdown then return end

    local names = buildNoDelayNames()

    -- 优先调用一种刷新方法；另一种仅作为兼容回退，避免重复刷新
    local ok = pcall(function()
        NoDelayDropdown:Refresh(names)
    end)
    if not ok then
        pcall(function()
            NoDelayDropdown:SetValues(names)
        end)
    end
end

local function queueNoDelayUpdate()
    if updateQueued then return end
    updateQueued = true

    task.defer(function()
        updateQueued = false
        syncNoDelayDropdown()
    end)
end

NoDelayTab:Button({
    Title = "刷新玩家列表",
    Icon = "refresh-cw",
    Callback = function()
        syncNoDelayDropdown()
    end,
})

Players.PlayerAdded:Connect(function(player)
    if player ~= LP then
        queueNoDelayUpdate()
    end
end)

Players.PlayerRemoving:Connect(function(player)
    local nd = getgenv().NoDelay
    if nd and nd:GetTarget() == player then
        nd:Cleanup()
        if NoDelayToggle then
            pcall(function()
                NoDelayToggle:Set(false)
            end)
        end
    end

    queueNoDelayUpdate()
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
        Callback = guard(function(state)
            if state then startBang() else stopBang() end
        end),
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
        Callback = guard(function(state)
            CONFIG.Enabled = state
            if state then startFly(); startTPWalk() else stopFly(); stopTPWalk() end
        end),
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
        Callback = guard(function(state)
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
        end),
    })

    FlyTab:Space()
    FlyTab:Button({
        Title = "向上传送", Desc = "点击后向上移动 5 格", Icon = "arrow-up",
        Callback = guard(function()
            local char = LP.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame = root.CFrame * CFrame.new(0, 5, 0) end
        end),
    })

    FlyTab:Button({
        Title = "向下传送", Desc = "点击后向下移动 5 格", Icon = "arrow-down",
        Callback = guard(function()
            local char = LP.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame = root.CFrame * CFrame.new(0, -5, 0) end
        end),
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

local BangAnimCfg = { Play = false, Speed = 1 }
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
        -- 等待期间如果功能已关闭，就不再播放
        if BangAnimCfg.Play then
            playBangAnim()
        end
    end
end)

getgenv().BangAnim = {
    -- 通过统一开关同步状态，避免 Stop 后重生监听仍认为动画处于开启状态
    Play = function()
        setBangEnabled(true)
    end,
    Stop = function()
        setBangEnabled(false)
    end,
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
        Callback = guard(function(state)
            CONFIG.Enabled = state
            if not state then
                clearTarget()
            else
                STATE.LastTime = tick()
                local model, root, hum = resolveTarget()
                if model then setTarget(model, root, hum) end
                if getgenv().BangAnim then getgenv().BangAnim.Play() end
            end
        end),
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

    -- 目标玩家列表：玩家进入/退出时自动更新，并合并短时间内的刷新请求
    local orbitListUpdateQueued = false

    local function syncOrbitTargetDropdown()
        if not TargetDropdown then return end

        local names = playerNames()
        local ok = pcall(function()
            TargetDropdown:Refresh(names, CONFIG.TargetName)
        end)

        if not ok then
            pcall(function()
                TargetDropdown:SetValues(names)
            end)
        end
    end

    local function queueOrbitTargetUpdate()
        if orbitListUpdateQueued then return end
        orbitListUpdateQueued = true

        task.defer(function()
            orbitListUpdateQueued = false
            syncOrbitTargetDropdown()
        end)
    end

    Players.PlayerAdded:Connect(function(player)
        if player ~= LP then
            queueOrbitTargetUpdate()
        end
    end)

    Players.PlayerRemoving:Connect(function(player)
        if CONFIG.TargetName == player.Name then
            CONFIG.TargetName = nil
            clearTarget()
        end
        queueOrbitTargetUpdate()
    end)

    OrbitTab:Button({
        Title = "刷新玩家列表", Desc = "重新刷新",
        Callback = function()
            syncOrbitTargetDropdown()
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
    Callback = guard(function()
        local ok, err = pcall(function()
            loadstring(game:HttpGet("https://raw.githubusercontent.com/ylt410/roblox-Script/refs/heads/main/yejiaoben"))()
        end)
        if ok then
            WindUI:Notify({ Title = "加载成功", Content = "夜脚本已执行", Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "加载失败", Content = tostring(err), Icon = "x", Duration = 5 })
        end
    end),
})

OtherScriptsTab:Space()
OtherScriptsTab:Paragraph({ Title = "皮脚本", Desc = "QQ群 711757444" })
OtherScriptsTab:Button({
    Title = "皮脚本", Desc = "执行远程脚本", Icon = "download",
    Callback = guard(function()
        local ok, err = pcall(function()
            getgenv().XiaoPi = "皮脚本QQ群711757444"
            loadstring(game:HttpGet("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/QQ1002100032-Roblox-Pi-script.lua"))()
        end)
        if ok then
            WindUI:Notify({ Title = "加载成功", Content = "皮脚本已执行", Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "加载失败", Content = tostring(err), Icon = "x", Duration = 5 })
        end
    end),
})

OtherScriptsTab:Space()
OtherScriptsTab:Paragraph({ Title = "TSB Revenant", Desc = "The Strongest Battlegrounds - Revenant" })
OtherScriptsTab:Button({
    Title = "加载 TSB Revenant", Desc = "执行远程脚本", Icon = "download",
    Callback = guard(function()
        local ok, err = pcall(function()
            loadstring(game:HttpGet("https://scriptblox.com/raw/The-Strongest-Battlegrounds-Revenant-227279"))()
        end)
        if ok then
            WindUI:Notify({ Title = "加载成功", Content = "TSB Revenant 已执行", Icon = "check", Duration = 3 })
        else
            WindUI:Notify({ Title = "加载失败", Content = tostring(err), Icon = "x", Duration = 5 })
        end
    end),
})

local NoDelayFlingTab = Window:Tab({ Title = "无延迟甩飞", Icon = "wind", Locked = false })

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

    NoDelayFlingTab:Paragraph({ Title = "说明", Desc = "无延迟空中也能打到" })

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

    -- 玩家目标列表：进入/退出时自动更新，合并短时间内的刷新请求
    local flingListUpdateQueued = false

    local function buildFlingTargetNames()
        local names = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LP then
                names[#names + 1] = player.Name
            end
        end
        table.sort(names)
        return names
    end

    local function syncFlingTargetDropdown()
        if not TD then return end

        local names = buildFlingTargetNames()
        local ok = pcall(function()
            TD:Refresh(names)
        end)

        if not ok then
            pcall(function()
                TD:SetValues(names)
            end)
        end
    end

    local function queueFlingTargetUpdate()
        if flingListUpdateQueued then return end
        flingListUpdateQueued = true

        task.defer(function()
            flingListUpdateQueued = false
            syncFlingTargetDropdown()
        end)
    end

    Players.PlayerAdded:Connect(function(player)
        if player ~= LP then
            queueFlingTargetUpdate()
        end
    end)

    Players.PlayerRemoving:Connect(function(player)
        if CFG.Target == player then
            CFG.Target = nil
        end
        queueFlingTargetUpdate()
    end)

    NoDelayFlingTab:Button({
        Title = "刷新玩家列表", Icon = "refresh-cw",
        Callback = function()
            syncFlingTargetDropdown()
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
        Title = "启用无延迟甩飞", Value = false,
        Callback = guard(function(s)
            if s then
                local ok, err = startFling()
                if not ok then WindUI:Notify({ Title = "失败", Content = tostring(err), Icon = "x", Duration = 3 }) end
            else
                stopFling()
            end
        end),
    })

    NoDelayFlingTab:Button({
        Title = "紧急停止", Icon = "square",
        Callback = function()
            stopFling()
            WindUI:Notify({ Title = "已停止", Content = "无延迟甩飞已关闭", Icon = "check", Duration = 2 })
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
    ESPTab:Toggle({ Title = "启用玩家 ESP", Desc = "总开关", Value = false, Callback = guard(setESPEnabled) })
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
    -- ESP 不必每帧刷新：限制为每 0.15 秒更新一次，降低持续遍历开销
    local espUpdateElapsed = 0
    table.insert(ESP.Connections, RunService.Heartbeat:Connect(function(dt)
        if not ESP.Enabled then
            espUpdateElapsed = 0
            return
        end

        espUpdateElapsed += dt
        if espUpdateElapsed < 0.15 then return end
        espUpdateElapsed = 0

        for player, entry in pairs(ESP.Entries) do
            local character = player.Character
            if not player.Parent or not character then
                removePlayerESP(player)
            else
                updateLabel(player, entry)
                if entry.Highlight then
                    entry.Highlight.Enabled = ESP.ShowOutline
                    if entry.Highlight.Adornee ~= character then
                        entry.Highlight.Adornee = character
                    end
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
    Title = "清除记住的卡密",
    Desc = "下次执行脚本时需重新输入",
    Icon = "trash-2",
    Callback = function()
        local ok = NUL.clear()
        WindUI:Notify({
            Title = ok and "已清除" or "失败",
            Content = ok and "卡密记忆已删除" or "执行器不支持 delfile",
            Icon = ok and "check" or "x",
            Duration = 3,
        })
    end,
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

-- ==========================================
-- 通用自瞄系统 (Aimbot + FOV视觉)
-- ==========================================
local AimbotTab = Window:Tab({ Title = "自瞄", Icon = "crosshair", Locked = false })

do
    local CONFIG = {
        Enabled = false,
        TeamCheck = true,
        WallCheck = true,
        AimPart = "Head", -- 默认瞄准头部
        FOV = 150,
        MaxDistance = 500,
        Smoothness = 0.15,
        HoldToAim = true, -- 是否按住右键才自瞄
        BindKey = Enum.UserInputType.MouseButton2, -- 默认鼠标右键
        ShowFOV = true -- 新增：显示FOV范围圈
    }

    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local Workspace = game:GetService("Workspace")
    local LP = Players.LocalPlayer
    local Camera = Workspace.CurrentCamera
    local PlayerGui = LP:WaitForChild("PlayerGui")

    local isAiming = false

    -- === 创建 FOV 视觉圈 ===
    local fovGui = Instance.new("ScreenGui")
    fovGui.Name = "NUL_Aimbot_FOV"
    fovGui.ResetOnSpawn = false
    fovGui.IgnoreGuiInset = true
    fovGui.DisplayOrder = 999
    fovGui.Parent = PlayerGui

    local fovCircle = Instance.new("Frame")
    fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    fovCircle.Position = UDim2.fromScale(0.5, 0.5)
    fovCircle.BackgroundTransparency = 1
    fovCircle.BorderSizePixel = 0
    fovCircle.Visible = false -- 默认隐藏，开启自瞄或显示FOV时出现
    fovCircle.Parent = fovGui

    local fovCorner = Instance.new("UICorner")
    fovCorner.CornerRadius = UDim.new(1, 0)
    fovCorner.Parent = fovCircle

    local fovStroke = Instance.new("UIStroke")
    fovStroke.Thickness = 1.5
    fovStroke.Color = Color3.fromRGB(120, 180, 255) -- 与UI主色调一致的蓝
    fovStroke.Transparency = 0.4
    fovStroke.Parent = fovCircle
    
    -- 更新圈圈大小的函数
    local function updateFOVVisual()
        -- 直径 = 半径 * 2
        fovCircle.Size = UDim2.fromOffset(CONFIG.FOV * 2, CONFIG.FOV * 2)
        fovCircle.Visible = CONFIG.Enabled and CONFIG.ShowFOV
    end

    -- 监听屏幕大小变化，保持居中
    Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        fovCircle.Position = UDim2.fromScale(0.5, 0.5)
    end)

    -- 获取角色部件
    local function getChar(p) return p and p.Character end
    local function getHRP(c) return c and c:FindFirstChild("HumanoidRootPart") end
    local function getHum(c) return c and c:FindFirstChildOfClass("Humanoid") end

    -- 墙壁/视线检测
    local function isVisible(targetPart)
        if not CONFIG.WallCheck then return true end
        local origin = Camera.CFrame.Position
        local direction = (targetPart.Position - origin).Unit * (targetPart.Position - origin).Magnitude
        
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        -- 排除自己和目标的模型，防止射线打到自己或目标的身体部位
        raycastParams.FilterDescendantsInstances = {LP.Character, targetPart.Parent}
        
        local result = Workspace:Raycast(origin, direction, raycastParams)
        return result == nil -- 如果没打到墙，说明视线畅通
    end

    -- 寻找最佳目标
    local function getBestTarget()
        local bestTarget = nil
        local shortestDist = CONFIG.FOV
        local centerScreen = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        local myChar = getChar(LP)
        local myHRP = getHRP(myChar)

        if not myHRP then return nil end

        for _, player in ipairs(Players:GetPlayers()) do
            if player == LP then continue end
            
            -- 队伍检查
            if CONFIG.TeamCheck and player.Team == LP.Team and player.Team ~= nil then
                continue
            end

            local char = getChar(player)
            local hum = getHum(char)
            local root = getHRP(char)

            if not (char and hum and root) then continue end
            if hum.Health <= 0 then continue end
            
            -- 距离限制
            local distance = (myHRP.Position - root.Position).Magnitude
            if distance > CONFIG.MaxDistance then continue end

            -- 瞄准部位
            local aimPart = char:FindFirstChild(CONFIG.AimPart)
            if not aimPart then aimPart = root end

            -- 屏幕位置计算 (FOV)
            local screenPoint, onScreen = Camera:WorldToViewportPoint(aimPart.Position)
            if not onScreen then continue end

            local screenDist = (Vector2.new(screenPoint.X, screenPoint.Y) - centerScreen).Magnitude
            
            if screenDist < shortestDist then
                -- 墙壁检查
                if isVisible(aimPart) then
                    shortestDist = screenDist
                    bestTarget = aimPart
                end
            end
        end
        return bestTarget
    end

    -- 输入监听
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == CONFIG.BindKey then
            isAiming = true
        end
    end)

    UserInputService.InputEnded:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == CONFIG.BindKey then
            isAiming = false
        end
    end)

    -- 核心渲染循环
    RunService.RenderStepped:Connect(function(dt)
        -- FOV 圈圈自身如果可见，稍微加点呼吸特效
        if fovCircle.Visible then
            fovStroke.Transparency = 0.4 + math.sin(tick() * 3) * 0.1
        end

        if not CONFIG.Enabled then return end
        if CONFIG.HoldToAim and not isAiming then return end
        
        local targetPart = getBestTarget()
        if targetPart then
            -- 当FOV圈亮起时代表正在锁定目标，可以改颜色提示
            fovStroke.Color = Color3.fromRGB(255, 85, 85) -- 变红
            
            local targetPos = targetPart.Position
            local currentCFrame = Camera.CFrame
            local targetCFrame = CFrame.lookAt(currentCFrame.Position, targetPos)
            
            -- 平滑度处理 (利用帧时间进行插值，高帧率下不会锁太快)
            local smooth = math.clamp(CONFIG.Smoothness * (dt * 60), 0, 1)
            Camera.CFrame = currentCFrame:Lerp(targetCFrame, smooth)
        else
            fovStroke.Color = Color3.fromRGB(120, 180, 255) -- 恢复蓝色
        end
    end)

    LP.CharacterAdded:Connect(function()
        -- 重生时重置状态
        isAiming = false
        Camera = Workspace.CurrentCamera
        updateFOVVisual()
    end)

    -- ===== UI 界面 =====
    AimbotTab:Paragraph({ Title = "自瞄设置", Desc = "开启后默认按住 [鼠标右键] 触发自瞄，松开取消。" })

    AimbotTab:Toggle({
        Title = "启用自瞄 (Aimbot)",
        Value = false,
        Callback = guard(function(state) 
            CONFIG.Enabled = state 
            updateFOVVisual()
        end),
    })

    AimbotTab:Toggle({
        Title = "显示 FOV 范围圈",
        Desc = "在屏幕中心显示一个代表自瞄范围的圆圈",
        Value = true,
        Callback = function(state) 
            CONFIG.ShowFOV = state 
            updateFOVVisual()
        end,
    })

    AimbotTab:Toggle({
        Title = "按住右键才自瞄",
        Desc = "关闭则永远处于自瞄状态",
        Value = true,
        Callback = function(state) CONFIG.HoldToAim = state end,
    })

    AimbotTab:Toggle({
        Title = "队伍检查",
        Desc = "不瞄准同队伍的队友",
        Value = true,
        Callback = function(state) CONFIG.TeamCheck = state end,
    })

    AimbotTab:Toggle({
        Title = "墙壁检查",
        Desc = "不瞄准被墙壁遮挡的敌人",
        Value = true,
        Callback = function(state) CONFIG.WallCheck = state end,
    })

    AimbotTab:Dropdown({
        Title = "瞄准部位",
        Values = { "Head", "HumanoidRootPart", "UpperTorso", "Torso" },
        Value = "Head",
        Callback = function(v) CONFIG.AimPart = v end,
    })

    AimbotTab:Input({
        Title = "FOV 范围",
        Desc = "屏幕中心向外扩散的检测半径 (像素)",
        Placeholder = "150",
        Value = "150",
        Callback = function(v) 
            local n = tonumber(v)
            if n then 
                CONFIG.FOV = math.clamp(n, 10, 800) 
                updateFOVVisual()
            end
        end,
    })

    AimbotTab:Input({
        Title = "最大距离",
        Desc = "超过该距离不锁定 (Studs)",
        Placeholder = "500",
        Value = "500",
        Callback = function(v) 
            local n = tonumber(v)
            if n then CONFIG.MaxDistance = math.clamp(n, 10, 2000) end
        end,
    })

    AimbotTab:Input({
        Title = "平滑度",
        Desc = "数值越小自瞄越死锁，推荐 0.1 ~ 0.3",
        Placeholder = "0.15",
        Value = "0.15",
        Callback = function(v) 
            local n = tonumber(v)
            if n then CONFIG.Smoothness = math.clamp(n, 0.01, 1) end
        end,
    })
    
    -- 初始化显示
    updateFOVVisual()
end

print("脚本加载完成")
