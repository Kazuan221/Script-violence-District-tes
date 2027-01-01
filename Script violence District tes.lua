--[[
    VIOLENCE DISTRICT — SUPERSET SCRIPT (PC + ANDROID)
    PlaceId: 93978595733734
    Provenance: Cunzaki (MIT), BOLONG-HUB v4.1.1, Anonymouse keyless,
    Delta/KaliHub, CURE, Big Froot, hadiprasetiyo, ninjafighter1846.
    Clean-room superset. No key system.
    Executors: Codex (PC + Android), Delta (Android), Xeno/Solara (PC).
--]]

-- ============================================================
-- [0] SERVICES
-- ============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UIS               = game:GetService("UserInputService")
local VIM               = game:GetService("VirtualInputManager")
local VirtualUser       = game:GetService("VirtualUser")
local Lighting          = game:GetService("Lighting")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local TeleportService   = game:GetService("TeleportService")
local CollectionService = game:GetService("CollectionService")
local StarterGui        = game:GetService("StarterGui")

local LP     = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local IS_MOBILE = UIS.TouchEnabled and not UIS.KeyboardEnabled

-- ============================================================
-- [1] CONFIG
-- ============================================================
local CFG = {
    menuKey = Enum.KeyCode.RightShift,

    -- Survivor automation
    autoSkillCheck = true,
    skillCheckMode = "Perfect",       -- Instant | Perfect | Great | Normal | Random
    skillCheckKey  = Enum.KeyCode.E,
    autoParry      = true,
    parryKey       = Enum.KeyCode.F,
    parryRange     = 15,
    parryAngle     = 120,
    parryDelay     = 0.05,
    parryCooldown  = 0.6,
    parryIgnoreFake= true,
    autoEquipParry = true,
    autoPallet     = true,
    palletRange    = 12,
    autoVault      = true,
    vaultRange     = 10,
    autoDodge      = true,
    dodgeRange     = 12,
    autoCrouch     = true,
    autoHeal       = true,
    autoUnhook     = true,
    autoRecover    = true,
    autoFreeTrap   = true,
    autoEscape     = true,
    autoGenerator  = true,
    genSearchRange = 300,
    safeFarm       = true,
    safeDistance   = 45,
    teleportSpeed  = 35,

    -- Killer automation
    veilAimbot     = false,
    veilAimKeyHold = false,
    veilAimKey     = Enum.KeyCode.R,
    veilMaxRange   = 250,
    veilLead       = 1.0,
    veilDropComp   = 0,
    veilAutoFire   = false,
    veilAbilityKey = Enum.KeyCode.Q,
    flashlightAim  = false,
    flashlightKey  = Enum.KeyCode.G,
    autoSwing      = false,
    swingRange     = 8,
    killAura       = false,
    killAuraRange  = 12,
    hitboxExpander = false,
    hitboxSize     = 6,
    antiBlind      = true,
    antiStun       = true,
    noCooldown     = false,
    infiniteLunge  = false,
    longLunge      = false,
    autoCarry      = true,
    autoHook       = true,
    autoBreak      = true,
    twistAim       = false,

    -- ESP
    espEnabled     = true,
    espKiller      = true,
    espSurvivors   = true,
    espZombies     = true,
    espCorpses     = false,
    espGenerators  = true,
    espPallets     = true,
    espWindows     = true,
    espHooks       = true,
    espGates       = true,
    espTraps       = true,
    espItems       = false,
    espMaxDistance = 400,
    espChams       = true,
    espKillerFacing= true,

    -- Movement
    speedEnabled   = false,
    speedMultiplier= 1.2,
    legitSpeed     = false,
    legitRadius    = 40,
    noclip         = false,
    fly            = false,
    flySpeed       = 50,
    flyUp          = false,
    flyDown        = false,
    infiniteJump   = false,
    moonwalk       = false,
    orbitKiller    = false,
    orbitRadius    = 15,

    -- World
    fullbright     = false,
    noFog          = false,
    noShadows      = false,
    customFOV      = 0,
    fpsBoost       = false,
    antiAFK        = true,
}

-- ============================================================
-- [2] STATE
-- ============================================================
local S = {
    esp           = {},
    world         = { generator={}, pallet={}, window={}, hook={}, gate={}, trap={}, zombie={}, corpse={}, item={} },
    lastWorldScan = 0,
    lastWorldApply= 0,
    lastAntiBlind = 0,
    roles         = {},
    lastRoleScan  = 0,
    killer        = nil,
    skillActive   = false,
    parryLast     = 0,
    dodgeLast     = 0,
    veilLast      = 0,
    flyBV         = nil,
    orbitAngle    = 0,
    cooldowns     = {},
    gui           = nil,
    cooldownLabel = nil,
    connections   = {},
}

-- ============================================================
-- [3] UTILITY
-- ============================================================
local function getChar(p) return p and p.Character end
local function getHRP(p)  local c=getChar(p); return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum(p)  local c=getChar(p); return c and c:FindFirstChildOfClass("Humanoid") end
local function isAlive(p) local h=getHum(p); return h and h.Health > 0 end
local function dist(a,b)  return (a-b).Magnitude end
local function now()      return os.clock() end

local function safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then warn("[VD] "..tostring(err)) end
end

local function notify(title, text)
    safe(function()
        StarterGui:SetCore("SendNotification", {Title=title, Text=text, Duration=3})
    end)
end

local function pressKey(key, hold)
    if IS_MOBILE then return end
    hold = hold or 0.05
    safe(function()
        VIM:SendKeyEvent(true, key, false, false)
        task.wait(hold)
        VIM:SendKeyEvent(false, key, false, false)
    end)
end

local function clickAt(x, y)
    safe(function()
        VIM:SendMouseButtonEvent(x, y, 0, true, false)
        VIM:SendMouseButtonEvent(x, y, 0, false, false)
    end)
end

local function clickCenter()
    safe(function()
        VirtualUser:ClickButton1(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
    end)
end

local function firePrompt(prompt)
    if not prompt then return false end
    if fireproximityprompt then
        return pcall(function() fireproximityprompt(prompt) end)
    end
    if firesignal then
        return pcall(function() firesignal(prompt.Activated) end)
    end
    return pcall(function() prompt:Fire() end)
end

local function interact(inst)
    if not inst then return end
    local prompt = inst:FindFirstChildOfClass("ProximityPrompt", true)
    if prompt then
        local ok = firePrompt(prompt)
        if ok then return end
    end
    if not IS_MOBILE then
        pressKey(Enum.KeyCode.E, 0.05)
    end
end

-- ============================================================
-- [4] ROLE IDENTIFICATION
-- ============================================================
local KILLER_TOKENS = {
    "veil","spear","knife","machete","axe","butcher","abysswalker","abyss",
    "stalker","hidden","slasher","killer","murderer","weapon",
}

local function isKiller(p)
    if not p or p == LP then return false end
    local ok, res = pcall(function()
        for _, a in ipairs({"Role","IsKiller","Killer","CharacterRole"}) do
            local v = p:GetAttribute(a)
            if v == true or (type(v)=="string" and v:lower():find("killer")) then return true end
        end
        local c = p.Character
        if c then
            for _, a in ipairs({"Role","IsKiller","Killer"}) do
                local v = c:GetAttribute(a)
                if v == true or (type(v)=="string" and v:lower():find("killer")) then return true end
            end
            for _, d in ipairs(c:GetDescendants()) do
                local n = d.Name:lower()
                for _, tok in ipairs(KILLER_TOKENS) do
                    if n:find(tok) then return true end
                end
            end
        end
        if p.Team then
            local tn = p.Team.Name:lower()
            if tn:find("killer") or tn:find("slasher") or tn:find("murderer") then return true end
        end
        local ls = p:FindFirstChild("leaderstats")
        if ls and ls:FindFirstChild("Role") and tostring(ls.Role.Value):lower():find("killer") then return true end
        return false
    end)
    return ok and res or false
end

local function refreshRoles()
    if now() - S.lastRoleScan < 1 then return end
    S.lastRoleScan = now()
    S.killer = nil
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and isKiller(p) then S.killer = p; break end
    end
end

-- ============================================================
-- [5] WORLD SCAN
-- ============================================================
local WORLD_PATTERNS = {
    generator = {"generator","gen","powerbox"},
    pallet    = {"pallet","palletdrop"},
    window    = {"window","vault","barricade"},
    hook      = {"hook","meathook","sacrifice"},
    gate      = {"exit","gate","escape"},
    trap      = {"trap","beartrap","bear"},
    zombie    = {"zombie","scp","minion"},
    corpse    = {"corpse","body","ragdoll"},
    item      = {"medkit","flashlight","bandage","dagger","cure","item"},
}

local function matches(name, patterns)
    local n = name:lower()
    for _, p in ipairs(patterns) do if n:find(p) then return true end end
    return false
end

local function scanWorld()
    local interval = IS_MOBILE and 5 or 2
    if now() - S.lastWorldScan < interval then return end
    S.lastWorldScan = now()
    for kind, patterns in pairs(WORLD_PATTERNS) do
        local found, seen = {}, {}
        for _, tag in ipairs({kind, kind.."s"}) do
            for _, inst in ipairs(CollectionService:GetTagged(tag)) do
                if not seen[inst] then seen[inst]=true; table.insert(found, inst) end
            end
        end
        for _, d in ipairs(workspace:GetDescendants()) do
            if not seen[d] and (d:IsA("BasePart") or d:IsA("Model")) then
                if matches(d.Name, patterns) then seen[d]=true; table.insert(found, d) end
            end
        end
        S.world[kind] = found
    end
end

local function anchorPart(inst)
    if not inst then return nil end
    if inst:IsA("BasePart") then return inst end
    if inst.PrimaryPart then return inst.PrimaryPart end
    local hrp = inst:FindFirstChild("HumanoidRootPart"); if hrp then return hrp end
    for _, d in ipairs(inst:GetDescendants()) do if d:IsA("BasePart") then return d end end
    return nil
end

local function getProgress(inst)
    local best = nil
    local function consider(v)
        if type(v) == "number" then
            if v >= 0 and v <= 100 then best = v
            elseif v >= 0 and v <= 1 then best = v * 100 end
        end
    end
    for k, v in pairs(inst:GetAttributes()) do
        local lk = k:lower()
        if lk:find("progress") or lk:find("repair") or lk:find("percent") or lk:find("charge") then consider(v) end
    end
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("ValueBase") then
            local lk = d.Name:lower()
            if lk:find("progress") or lk:find("repair") or lk:find("percent") then consider(d.Value) end
        end
    end
    return best
end

-- ============================================================
-- [6] ESP
-- ============================================================
local ESP_STYLE = {
    killer    = {color=Color3.fromRGB(255, 50, 50),  label="KILLER"},
    survivor  = {color=Color3.fromRGB(60, 200, 255), label="SURVIVOR"},
    generator = {color=Color3.fromRGB(255, 220, 50), label="GEN"},
    pallet    = {color=Color3.fromRGB(255, 150, 50), label="PALLET"},
    window    = {color=Color3.fromRGB(100, 255, 150),label="VAULT"},
    hook      = {color=Color3.fromRGB(180, 100, 255),label="HOOK"},
    gate      = {color=Color3.fromRGB(50, 255, 50),  label="GATE"},
    trap      = {color=Color3.fromRGB(255, 255, 255),label="TRAP"},
    zombie    = {color=Color3.fromRGB(120, 255, 80), label="ZOMBIE"},
    corpse    = {color=Color3.fromRGB(160, 160, 160),label="CORPSE"},
    item      = {color=Color3.fromRGB(255, 200, 100),label="ITEM"},
}

local function createESP(inst, kind)
    local part = anchorPart(inst)
    if not part then return nil end
    local style = ESP_STYLE[kind] or ESP_STYLE.survivor
    local e = {inst=inst, part=part, kind=kind}

    local hl = Instance.new("Highlight")
    hl.Name = "VD_ESP"
    hl.Adornee = inst
    hl.FillColor = style.color
    hl.OutlineColor = style.color
    hl.FillTransparency = 0.78
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = inst
    e.hl = hl

    local bb = Instance.new("BillboardGui")
    bb.Name = "VD_ESP_BB"
    bb.Adornee = part
    bb.Size = UDim2.new(0, 110, 0, 58)
    bb.StudsOffset = Vector3.new(0, 3.2, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = CFG.espMaxDistance
    e.bb = bb

    local box = Instance.new("Frame")
    box.Name = "Box"
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 2
    box.BorderColor3 = style.color
    box.Size = UDim2.new(1, 0, 1, 0)
    box.Parent = bb
    e.box = box

    local name = Instance.new("TextLabel")
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0.35, 0)
    name.TextScaled = true
    name.TextStrokeTransparency = 0
    name.Font = Enum.Font.Code
    name.TextColor3 = style.color
    name.Parent = bb
    e.name = name

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Size = UDim2.new(1, 0, 0.3, 0)
    distLbl.Position = UDim2.new(0, 0, 0.7, 0)
    distLbl.TextScaled = true
    distLbl.TextStrokeTransparency = 0
    distLbl.Font = Enum.Font.Code
    distLbl.TextColor3 = Color3.new(1, 1, 1)
    distLbl.Parent = bb
    e.dist = distLbl

    local hpBg = Instance.new("Frame")
    hpBg.BackgroundColor3 = Color3.new(0, 0, 0)
    hpBg.BorderSizePixel = 0
    hpBg.Size = UDim2.new(0, 4, 0.8, 0)
    hpBg.Position = UDim2.new(0, -8, 0.1, 0)
    hpBg.Parent = bb
    e.hpBg = hpBg

    local hpFill = Instance.new("Frame")
    hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
    hpFill.BorderSizePixel = 0
    hpFill.Size = UDim2.new(1, 0, 1, 0)
    hpFill.Parent = hpBg
    e.hpFill = hpFill

    bb.Parent = inst
    return e
end

local function destroyESP(e)
    if not e then return end
    if e.hl then e.hl:Destroy() end
    if e.bb then e.bb:Destroy() end
end

local function updateESP()
    if not CFG.espEnabled then
        for _, e in pairs(S.esp) do destroyESP(e) end
        S.esp = {}
        return
    end
    local myHRP = getHRP(LP); if not myHRP then return end
    local myPos = myHRP.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local kind = isKiller(p) and "killer" or "survivor"
            local enabled = (kind=="killer" and CFG.espKiller) or (kind=="survivor" and CFG.espSurvivors)
            if enabled then
                local hrp = getHRP(p); local hum = getHum(p)
                if hrp then
                    local key = "p_"..p.Name
                    local e = S.esp[key]
                    if not e then e = createESP(p.Character, kind); S.esp[key]=e end
                    if e then
                        local d = dist(hrp.Position, myPos)
                        if d <= CFG.espMaxDistance then
                            e.bb.Visible = true
                            e.hl.Enabled = CFG.espChams
                            e.name.Text = (kind=="killer" and "[KILLER] " or "")..p.Name
                            e.dist.Text = string.format("%.0fm", d)
                            local hp = hum and (hum.Health / math.max(hum.MaxHealth,1)) or 1
                            e.hpFill.Size = UDim2.new(1, 0, hp, 0)
                            local sz = math.clamp(14000 / math.max(d, 1), 30, 280)
                            e.bb.Size = UDim2.new(0, sz*0.6, 0, sz)
                            if kind == "killer" and CFG.espKillerFacing then
                                local toMe = (myPos - hrp.Position).Unit
                                local dot = toMe:Dot(hrp.CFrame.LookVector)
                                local col = dot > 0.5 and Color3.fromRGB(255,50,50)
                                         or dot > 0 and Color3.fromRGB(255,220,50)
                                         or Color3.fromRGB(50,255,100)
                                e.box.BorderColor3 = col
                                e.hl.OutlineColor = col
                            end
                        else
                            e.bb.Visible = false
                        end
                    end
                end
            end
        end
    end

    for kind, list in pairs(S.world) do
        local enabled = (kind=="generator" and CFG.espGenerators)
            or (kind=="pallet" and CFG.espPallets)
            or (kind=="window" and CFG.espWindows)
            or (kind=="hook" and CFG.espHooks)
            or (kind=="gate" and CFG.espGates)
            or (kind=="trap" and CFG.espTraps)
            or (kind=="zombie" and CFG.espZombies)
            or (kind=="corpse" and CFG.espCorpses)
            or (kind=="item" and CFG.espItems)
        if enabled then
            for _, inst in ipairs(list) do
                local part = anchorPart(inst); if part then
                    local d = dist(part.Position, myPos)
                    local key = kind.."_"..tostring(inst)
                    if d <= CFG.espMaxDistance then
                        local e = S.esp[key]
                        if not e then e = createESP(inst, kind); S.esp[key]=e end
                        if e then
                            local style = ESP_STYLE[kind] or ESP_STYLE.survivor
                            e.bb.Visible = true
                            e.hl.Enabled = CFG.espChams
                            e.dist.Text = string.format("%.0fm", d)
                            local label = style.label.." "..inst.Name
                            if kind=="generator" or kind=="gate" then
                                local prog = getProgress(inst)
                                if prog then label = label..string.format(" %d%%", math.floor(prog+0.5)) end
                            end
                            e.name.Text = label
                            local sz = math.clamp(12000 / math.max(d, 1), 24, 220)
                            e.bb.Size = UDim2.new(0, sz*0.6, 0, sz)
                        end
                    else
                        local e = S.esp[key]
                        if e then e.bb.Visible = false end
                    end
                end
            end
        end
    end
end

-- ============================================================
-- [7] SKILL CHECK
-- ============================================================
local function findSkillCheckUI()
    local pg = LP:FindFirstChild("PlayerGui"); if not pg then return nil end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiObject") then
            local n = d.Name:lower()
            if n:find("skill") or n:find("check") or n:find("needle") or n:find("gear") or n:find("timing") then
                return d
            end
            for k, v in pairs(d:GetAttributes()) do
                if type(v)=="boolean" and v and (k:lower():find("skill") or k:lower():find("active")) then return d end
            end
        end
    end
    return nil
end

local function handleSkillCheck()
    if not CFG.autoSkillCheck then return end
    local ui = findSkillCheckUI()
    if not ui then S.skillActive = false; return end
    if S.skillActive then return end
    S.skillActive = true
    local mode = CFG.skillCheckMode
    local delay = 0
    if mode == "Perfect" then delay = 0
    elseif mode == "Great" then delay = 0.06
    elseif mode == "Normal" then delay = 0.12
    elseif mode == "Random" then delay = math.random()*0.1 end
        task.delay(delay, function()
        pressKey(CFG.skillCheckKey, 0.05)
        local pos = ui.AbsolutePosition + (ui.AbsoluteSize / 2)
        clickAt(pos.X, pos.Y)
        local btn = ui:FindFirstChildWhichIsA("GuiButton", true)
        if btn and firesignal then pcall(function() firesignal(btn.Activated) end) end
    end)
end

-- ============================================================
-- [8] PARRY / DODGE / PALET / VAULT / CROUCH
-- ============================================================
local function killerAttacking(killer)
    local c = getChar(killer); local h = getHum(killer)
    if not c or not h then return false end
    for _, a in ipairs({"Attacking","IsAttacking","Attack","Swinging"}) do
        if c:GetAttribute(a) == true then return true end
    end
    local ok, tracks = pcall(function() return h:GetPlayingAnimationTracks() end)
    if ok and tracks then
        for _, t in ipairs(tracks) do
            local n = t.Name:lower()
            if n:find("attack") or n:find("slash") or n:find("swing") or n:find("hit") or n:find("lunge") then return true end
        end
    end
    return false
end

local function equipParryDagger()
    local h = getHum(LP); local bp = LP:FindFirstChild("Backpack")
    if not h or not bp then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and t.Name:lower():find("parry") then
            safe(function() h:EquipTool(t) end)
            return
        end
    end
end

local function handleParry()
    if not CFG.autoParry then return end
    local killer = S.killer; if not killer then return end
    local myHRP, kHRP = getHRP(LP), getHRP(killer)
    if not myHRP or not kHRP then return end
    local d = dist(myHRP.Position, kHRP.Position)
    if d > CFG.parryRange then return end
    if now() - S.parryLast < CFG.parryCooldown then return end
    if CFG.parryAngle < 360 then
        local toMe = (myHRP.Position - kHRP.Position).Unit
        local dot = toMe:Dot(kHRP.CFrame.LookVector)
        if dot < math.cos(math.rad(CFG.parryAngle/2)) then return end
    end
    if CFG.parryIgnoreFake and not killerAttacking(killer) and d > CFG.parryRange * 0.6 then return end
    if CFG.autoEquipParry then equipParryDagger() end
    task.delay(CFG.parryDelay, function()
        if IS_MOBILE then
            clickCenter()
        else
            pressKey(CFG.parryKey, 0.05)
        end
        S.parryLast = now()
    end)
end

local function handleDodge()
    if not CFG.autoDodge or not S.killer then return end
    if now() - S.dodgeLast < 0.8 then return end
    local myHRP, kHRP = getHRP(LP), getHRP(S.killer)
    if not myHRP or not kHRP then return end
    if dist(myHRP.Position, kHRP.Position) > CFG.dodgeRange then return end
    if not killerAttacking(S.killer) then return end
    S.dodgeLast = now()
    local dir = (myHRP.Position - kHRP.Position).Unit
    local side = Vector3.new(-dir.Z, 0, dir.X)
    local hum = getHum(LP)
    if hum then
        hum:Move(side * 2, true)
        task.delay(0.35, function() if hum then hum:Move(Vector3.zero, true) end end)
    end
end

local function nearestWorld(kind, maxDist, filter)
    local myHRP = getHRP(LP); if not myHRP then return nil end
    local best, bestD = nil, maxDist or math.huge
    for _, inst in ipairs(S.world[kind] or {}) do
        local part = anchorPart(inst); if part then
            local d = dist(part.Position, myHRP.Position)
            if d < bestD and (not filter or filter(inst)) then best, bestD = inst, d end
        end
    end
    return best
end

local function handlePallet()
    if not CFG.autoPallet or not S.killer then return end
    local pallet = nearestWorld("pallet", CFG.palletRange)
    if pallet then
        local kHRP = getHRP(S.killer); local part = anchorPart(pallet)
        if kHRP and part and dist(kHRP.Position, part.Position) < CFG.palletRange + 4 then
            interact(pallet)
        end
    end
end

local function handleVault()
    if not CFG.autoVault or not S.killer then return end
    local vault = nearestWorld("window", CFG.vaultRange)
    if vault then
        local kHRP = getHRP(S.killer); local part = anchorPart(vault)
        if kHRP and part and dist(kHRP.Position, part.Position) < CFG.vaultRange + 6 then
            if IS_MOBILE then
                clickCenter()
            else
                pressKey(Enum.KeyCode.Space, 0.05)
            end
        end
    end
end

local function handleCrouch()
    if not CFG.autoCrouch or not S.killer then return end
    local myHRP, kHRP = getHRP(LP), getHRP(S.killer)
    if not myHRP or not kHRP then return end
    if dist(myHRP.Position, kHRP.Position) < CFG.parryRange and killerAttacking(S.killer) then
        if not IS_MOBILE then pressKey(Enum.KeyCode.LeftControl, 0.1) end
    end
end

-- ============================================================
-- [9] SURVIVOR AUTOMATION
-- ============================================================
local function handleHeal()
    if not CFG.autoHeal then return end
    local hum = getHum(LP); if not hum then return end
    if hum.Health >= hum.MaxHealth then return end
    if S.killer and getHRP(S.killer) and getHRP(LP) and dist(getHRP(S.killer).Position, getHRP(LP).Position) < 40 then return end
    local bp = LP:FindFirstChild("Backpack"); if not bp then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and (t.Name:lower():find("medkit") or t.Name:lower():find("bandage")) then
            safe(function() hum:EquipTool(t); task.wait(0.1); t:Activate() end)
            return
        end
    end
end

local function handleUnhook()
    if not CFG.autoUnhook then return end
    local myHRP = getHRP(LP); if not myHRP then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local c = p.Character
            if c:GetAttribute("Hooked") == true or c:GetAttribute("IsHooked") == true then
                local hrp = getHRP(p)
                if hrp and dist(hrp.Position, myHRP.Position) < 12 then interact(c) end
            end
        end
    end
end

local function handleRecover()
    if not CFG.autoRecover then return end
    local c = getChar(LP); if not c then return end
    if c:GetAttribute("Downed") == true or c:GetAttribute("IsDowned") == true then
        if IS_MOBILE then clickCenter() else pressKey(Enum.KeyCode.Space, 0.05) end
    end
end

local function handleTrap()
    if not CFG.autoFreeTrap then return end
    local c = getChar(LP); if not c then return end
    if c:GetAttribute("Trapped") == true or c:FindFirstChild("BearTrap") then
        interact(c)
    end
end

local function tweenTo(pos, speed)
    local hrp = getHRP(LP); if not hrp then return end
    local d = dist(hrp.Position, pos)
    local t = d / math.max(speed, 1)
    local tw = TweenService:Create(hrp, TweenInfo.new(t, Enum.EasingStyle.Linear), {CFrame = CFrame.new(pos)})
    tw:Play()
end

local function handleAutoGen()
    if not CFG.autoGenerator then return end
    local gen = nearestWorld("generator", CFG.genSearchRange, function(inst)
        local prog = getProgress(inst)
        return not prog or prog < 100
    end)
    if not gen then return end
    local part = anchorPart(gen); if not part then return end
    if CFG.safeFarm and S.killer then
        local kHRP = getHRP(S.killer)
        if kHRP and dist(kHRP.Position, part.Position) < CFG.safeDistance then return end
    end
    local myHRP = getHRP(LP); if not myHRP then return end
    if dist(myHRP.Position, part.Position) > 8 then
        tweenTo(part.Position + Vector3.new(0, 3, 0), CFG.teleportSpeed)
    else
        interact(gen)
    end
end

local function gensComplete()
    local count = 0
    for _, gen in ipairs(S.world.generator or {}) do
        local prog = getProgress(gen)
        if prog and prog >= 100 then count = count + 1 end
    end
    return count >= 5
end

local function handleAutoEscape()
    if not CFG.autoEscape then return end
    if not gensComplete() then return end
    local gate = nearestWorld("gate", 400)
    if not gate then return end
    local part = anchorPart(gate); if not part then return end
    local myHRP = getHRP(LP); if not myHRP then return end
    if dist(myHRP.Position, part.Position) > 8 then
        tweenTo(part.Position + Vector3.new(0, 3, 0), CFG.teleportSpeed)
    else
        interact(gate)
    end
end

-- ============================================================
-- [10] KILLER AUTOMATION
-- ============================================================
local function nearestSurvivor(maxDist)
    local myHRP = getHRP(LP); if not myHRP then return nil end
    local best, bestD = nil, maxDist or math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character and not isKiller(p) and isAlive(p) then
            local hrp = getHRP(p)
            if hrp then
                local d = dist(hrp.Position, myHRP.Position)
                if d < bestD then best, bestD = p, d end
            end
        end
    end
    return best, bestD
end

local function handleVeilAimbot()
    if not (CFG.veilAimbot or (CFG.veilAimKeyHold and UIS:IsKeyDown(CFG.veilAimKey))) then return end
    local target = nearestSurvivor(CFG.veilMaxRange)
    if not target then return end
    local hrp = getHRP(target); if not hrp then return end
    local lead = hrp.Velocity * CFG.veilLead
    local aim = hrp.Position + lead + Vector3.new(0, CFG.veilDropComp, 0)
    Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, aim)
    if CFG.veilAutoFire and now() - S.veilLast > 0.15 then
        S.veilLast = now()
        if not IS_MOBILE then pressKey(CFG.veilAbilityKey, 0.05) end
        clickCenter()
    end
end

local function handleFlashlightAim()
    if not CFG.flashlightAim then return end
    local killer = S.killer; if not killer then return end
    local kc = getChar(killer); if not kc then return end
    local head = kc:FindFirstChild("Head") or getHRP(killer)
    if head then Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, head.Position) end
end

local function handleAutoSwing()
    if not CFG.autoSwing and not CFG.killAura then return end
    local range = CFG.killAura and CFG.killAuraRange or CFG.swingRange
    local target, d = nearestSurvivor(range)
    if target and d and d <= range then
        if now() - S.veilLast > 0.12 then
            S.veilLast = now()
            clickCenter()
        end
    end
end

local function handleCooldownSpam()
    if not CFG.noCooldown then return end
    if now() - S.veilLast > 0.25 then
        S.veilLast = now()
        if not IS_MOBILE then pressKey(CFG.veilAbilityKey, 0.05) end
    end
end

local function handleCarryHook()
    if not CFG.autoCarry or not CFG.autoHook then return end
    local c = getChar(LP); if not c then return end
    if c:GetAttribute("Carrying") ~= true and c:GetAttribute("Carry") ~= true then return end
    local hook = nearestWorld("hook", 300)
    if not hook then return end
    local part = anchorPart(hook); if not part then return end
    local myHRP = getHRP(LP); if not myHRP then return end
    if dist(myHRP.Position, part.Position) > 6 then
        tweenTo(part.Position + Vector3.new(0, 3, 0), CFG.teleportSpeed)
    else
        interact(hook)
    end
end

local function handleAntiBlind()
    if not CFG.antiBlind then return end
    if now() - S.lastAntiBlind < 1 then return end
    S.lastAntiBlind = now()
    for _, d in ipairs(Lighting:GetDescendants()) do
        if d:IsA("BlurEffect") or d:IsA("ColorCorrectionEffect") or d:IsA("SunRaysEffect") then
            d.Enabled = false
        end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("BlurEffect") or d:IsA("ColorCorrectionEffect") then d.Enabled = false end
        end
    end
end

local function handleAntiStun()
    if not CFG.antiStun then return end
    local c = getChar(LP); local h = getHum(LP)
    if c and c:GetAttribute("Stunned") == true then c:SetAttribute("Stunned", false) end
    if h and not CFG.speedEnabled and h.WalkSpeed < 16 then h.WalkSpeed = 16 end
end

-- ============================================================
-- [11] COOLDOWN HUD
-- ============================================================
local function buildCooldownHUD()
    if S.cooldownLabel then return end
    local sg = Instance.new("ScreenGui")
    sg.Name = "VD_CooldownHUD"
    sg.ResetOnSpawn = false
    sg.Parent = LP:WaitForChild("PlayerGui")
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 260, 0, 90)
    lbl.Position = UDim2.new(0, 12, 0, 70)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = Color3.fromRGB(255, 220, 100)
    lbl.TextStrokeTransparency = 0
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = ""
    lbl.Parent = sg
    S.cooldownLabel = lbl
end

local function updateCooldownHUD()
    if not S.cooldownLabel or not S.killer then return end
    local lines = {"Killer: "..S.killer.Name}
    local c = getChar(S.killer)
    if c then
        for k, v in pairs(c:GetAttributes()) do
            local lk = k:lower()
            if lk:find("cooldown") or lk:find("ability") then
                table.insert(lines, k..": "..tostring(v))
            end
        end
    end
    S.cooldownLabel.Text = table.concat(lines, "\n")
end

-- ============================================================
-- [12] MOVEMENT
-- ============================================================
local function applySpeed()
    local h = getHum(LP); if not h then return end
    if CFG.moonwalk then h.WalkSpeed = -16; return end
    if not CFG.speedEnabled then return end
    local mult = CFG.speedMultiplier
    if CFG.legitSpeed and S.killer then
        local myHRP, kHRP = getHRP(LP), getHRP(S.killer)
        if myHRP and kHRP and dist(myHRP.Position, kHRP.Position) <= CFG.legitRadius then
            mult = 1 + (mult - 1) * 0.5
        end
    end
    h.WalkSpeed = 16 * mult
end

local function applyNoclip()
    local c = getChar(LP); if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = not CFG.noclip end
    end
end

local function applyFly()
    local hrp = getHRP(LP); if not hrp then return end
    if not CFG.fly then
        if S.flyBV then S.flyBV:Destroy(); S.flyBV = nil end
        return
    end
    if not S.flyBV then
        local bv = Instance.new("BodyVelocity")
        bv.Name = "VD_FlyBV"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.zero
        bv.Parent = hrp
        S.flyBV = bv
    end
    local dir = Vector3.zero
    if IS_MOBILE then
        local hum = getHum(LP)
        if hum then dir = hum.MoveDirection end
        if CFG.flyUp   then dir += Vector3.new(0, 1, 0) end
        if CFG.flyDown then dir -= Vector3.new(0, 1, 0) end
    else
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir += Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0,1,0) end
    end
    if S.flyBV then
        S.flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * CFG.flySpeed or Vector3.zero
    end
end

local function applyOrbit()
    if not CFG.orbitKiller or not S.killer then return end
    local myHRP, kHRP = getHRP(LP), getHRP(S.killer)
    if not myHRP or not kHRP then return end
    S.orbitAngle += 0.05
    local off = Vector3.new(math.cos(S.orbitAngle)*CFG.orbitRadius, 0, math.sin(S.orbitAngle)*CFG.orbitRadius)
    myHRP.CFrame = CFrame.new(kHRP.Position + off, kHRP.Position)
end

-- ============================================================
-- [13] WORLD / MISC
-- ============================================================
local function applyWorld()
    local interval = IS_MOBILE and 4 or 1
    if now() - S.lastWorldApply < interval then return end
    S.lastWorldApply = now()
    if CFG.fullbright then
        Lighting.Ambient = Color3.fromRGB(255,255,255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255,255,255)
        Lighting.Brightness = 2
    end
    if CFG.noFog then
        Lighting.FogEnd = 1e6; Lighting.FogStart = 1e6
        for _, v in ipairs(Lighting:GetDescendants()) do
            if v:IsA("Atmosphere") then v.Density = 0 end
        end
    end
    if CFG.noShadows then
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("BasePart") and v.CastShadow then v.CastShadow = false end
        end
    end
    if CFG.customFOV > 0 then Camera.FieldOfView = CFG.customFOV end
    if CFG.fpsBoost then
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") then v.Enabled = false end
        end
    end
end

local function antiAFK()
    if not CFG.antiAFK then return end
    safe(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(Vector2.new(0, 0))
    end)
end

local function serverHop()
    safe(function()
        local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
        local data = HttpService:JSONDecode(game:HttpGet(url))
        for _, srv in ipairs(data.data or {}) do
            if srv.playing < srv.maxPlayers and srv.id ~= game.JobId then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LP)
                return
            end
        end
    end)
end

local function rejoin()
    safe(function() TeleportService:Teleport(game.PlaceId, LP) end)
end

local function tpTo(kind, offset)
    local inst = nearestWorld(kind, 1000)
    if not inst then return end
    local part = anchorPart(inst); local hrp = getHRP(LP)
    if part and hrp then
        hrp.CFrame = CFrame.new(part.Position + (offset or Vector3.new(0, 4, 0)))
    end
end

-- ============================================================
-- [14] MENU (responsive for mobile)
-- ============================================================
local MENU = {
    {tab="Survivor", type="toggle", key="autoSkillCheck", label="Auto Skill Check"},
    {tab="Survivor", type="dropdown", key="skillCheckMode", label="Skill Check Mode", options={"Instant","Perfect","Great","Normal","Random"}},
    {tab="Survivor", type="toggle", key="autoParry", label="Auto Parry"},
    {tab="Survivor", type="slider", key="parryRange", label="Parry Range", min=5, max=35},
    {tab="Survivor", type="slider", key="parryDelay", label="Parry Delay", min=0, max=0.3, step=0.01},
    {tab="Survivor", type="toggle", key="autoEquipParry", label="Auto Equip Parrying Dagger"},
    {tab="Survivor", type="toggle", key="autoPallet", label="Auto Pallet Drop"},
    {tab="Survivor", type="toggle", key="autoVault", label="Auto Fast Vault"},
    {tab="Survivor", type="toggle", key="autoDodge", label="Auto Dodge"},
    {tab="Survivor", type="toggle", key="autoCrouch", label="Auto Crouch"},
    {tab="Survivor", type="toggle", key="autoHeal", label="Auto Heal"},
    {tab="Survivor", type="toggle", key="autoUnhook", label="Auto Unhook"},
    {tab="Survivor", type="toggle", key="autoRecover", label="Auto Recover"},
    {tab="Survivor", type="toggle", key="autoFreeTrap", label="Auto Free Bear Trap"},
    {tab="Survivor", type="toggle", key="autoGenerator", label="Auto Generator"},
    {tab="Survivor", type="toggle", key="safeFarm", label="Safe Farm (avoid killer)"},
    {tab="Survivor", type="toggle", key="autoEscape", label="Auto Escape"},
    {tab="Killer", type="toggle", key="veilAimbot", label="Veil Aimbot"},
        {tab="Killer", type="slider", key="veilLead", label="Veil Target Lead", min=0, max=3, step=0.1},
    {tab="Killer", type="slider", key="veilDropComp", label="Veil Drop Compensation", min=-10, max=10, step=0.5},
    {tab="Killer", type="toggle", key="veilAutoFire", label="Veil Auto Fire"},
    {tab="Killer", type="toggle", key="flashlightAim", label="Flashlight Auto Aim"},
    {tab="Killer", type="toggle", key="autoSwing", label="Auto Swing"},
    {tab="Killer", type="toggle", key="killAura", label="Kill Aura"},
    {tab="Killer", type="toggle", key="antiBlind", label="Anti-Blind"},
    {tab="Killer", type="toggle", key="antiStun", label="Anti-Stun"},
    {tab="Killer", type="toggle", key="noCooldown", label="No Cooldown"},
    {tab="Killer", type="toggle", key="infiniteLunge", label="Infinite Lunge"},
    {tab="Killer", type="toggle", key="longLunge", label="Long Lunge"},
    {tab="Killer", type="toggle", key="autoCarry", label="Auto Carry"},
    {tab="Killer", type="toggle", key="autoHook", label="Auto Hook"},
    {tab="Killer", type="toggle", key="hitboxExpander", label="Hitbox Expander"},
    {tab="ESP", type="toggle", key="espEnabled", label="ESP Master"},
    {tab="ESP", type="toggle", key="espKiller", label="Killer ESP"},
    {tab="ESP", type="toggle", key="espSurvivors", label="Survivors ESP"},
    {tab="ESP", type="toggle", key="espZombies", label="Zombies ESP"},
    {tab="ESP", type="toggle", key="espCorpses", label="Corpses ESP"},
    {tab="ESP", type="toggle", key="espGenerators", label="Generators ESP"},
    {tab="ESP", type="toggle", key="espPallets", label="Pallets ESP"},
    {tab="ESP", type="toggle", key="espWindows", label="Windows/Vaults ESP"},
    {tab="ESP", type="toggle", key="espHooks", label="Hooks ESP"},
    {tab="ESP", type="toggle", key="espGates", label="Exit Gates ESP"},
    {tab="ESP", type="toggle", key="espTraps", label="Traps ESP"},
    {tab="ESP", type="toggle", key="espItems", label="Item/Loot ESP"},
    {tab="ESP", type="toggle", key="espChams", label="Chams (Highlight)"},
    {tab="ESP", type="toggle", key="espKillerFacing", label="Killer Facing Color"},
    {tab="ESP", type="slider", key="espMaxDistance", label="ESP Max Distance", min=50, max=800, step=10},
    {tab="Movement", type="toggle", key="speedEnabled", label="Speed Boost"},
    {tab="Movement", type="slider", key="speedMultiplier", label="Speed Multiplier", min=1, max=4, step=0.1},
    {tab="Movement", type="toggle", key="legitSpeed", label="Legit Speed"},
    {tab="Movement", type="toggle", key="noclip", label="Noclip"},
    {tab="Movement", type="toggle", key="fly", label="Fly"},
    {tab="Movement", type="slider", key="flySpeed", label="Fly Speed", min=10, max=200, step=5},
    {tab="Movement", type="toggle", key="flyUp", label="Fly Up (mobile)"},
    {tab="Movement", type="toggle", key="flyDown", label="Fly Down (mobile)"},
    {tab="Movement", type="toggle", key="infiniteJump", label="Infinite Jump"},
    {tab="Movement", type="toggle", key="moonwalk", label="Moonwalk"},
    {tab="Movement", type="toggle", key="orbitKiller", label="Orbit Killer"},
    {tab="World", type="toggle", key="fullbright", label="Fullbright"},
    {tab="World", type="toggle", key="noFog", label="No Fog"},
    {tab="World", type="toggle", key="noShadows", label="No Shadows"},
    {tab="World", type="slider", key="customFOV", label="Custom FOV", min=0, max=120, step=5},
    {tab="World", type="toggle", key="fpsBoost", label="FPS Boost"},
    {tab="World", type="toggle", key="antiAFK", label="Anti-AFK"},
    {tab="World", type="button", label="Teleport: Generator", action=function() tpTo("generator") end},
    {tab="World", type="button", label="Teleport: Exit Gate", action=function() tpTo("gate") end},
    {tab="World", type="button", label="Teleport: Hook", action=function() tpTo("hook") end},
    {tab="World", type="button", label="Teleport: Killer", action=function()
        if S.killer and getHRP(S.killer) then
            local h = getHRP(LP)
            if h then h.CFrame = CFrame.new(getHRP(S.killer).Position + Vector3.new(0,4,4)) end
        end
    end},
    {tab="World", type="button", label="Server Hop", action=serverHop},
    {tab="World", type="button", label="Rejoin", action=rejoin},
}

local function buildMenu()
    local sg = Instance.new("ScreenGui")
    sg.Name = "VD_Menu"
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.DisplayOrder = 100
    sg.Parent = LP:WaitForChild("PlayerGui")

    local main = Instance.new("Frame")
    main.Name = "Main"
    if IS_MOBILE then
        main.Size = UDim2.fromScale(0.9, 0.7)
        main.Position = UDim2.fromScale(0.05, 0.15)
    else
        main.Size = UDim2.new(0, 540, 0, 440)
        main.Position = UDim2.new(0.5, -270, 0.5, -220)
    end
    main.BackgroundColor3 = Color3.fromRGB(16, 14, 22)
    main.BorderSizePixel = 0
    main.Parent = sg

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 34)
    title.BackgroundColor3 = Color3.fromRGB(28, 24, 38)
    title.BorderSizePixel = 0
    title.Text = " VIOLENCE DISTRICT — SUPERSET"..(IS_MOBILE and " [MOBILE]" or "")
    title.TextColor3 = Color3.fromRGB(255, 220, 100)
    title.Font = Enum.Font.Code
    title.TextSize = IS_MOBILE and 12 or 15
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = main

    local close = Instance.new("TextButton")
    close.Size = UDim2.new(0, 34, 0, 34)
    close.Position = UDim2.new(1, -34, 0, 0)
    close.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
    close.Text = "X"
    close.TextColor3 = Color3.new(1,1,1)
    close.Font = Enum.Font.Code
    close.Parent = main
    close.MouseButton1Click:Connect(function() sg.Enabled = false end)
        local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, 0, 0, 28)
    tabBar.Position = UDim2.new(0, 0, 0, 34)
    tabBar.BackgroundTransparency = 1
    tabBar.Parent = main
    local tabLayout = Instance.new("UIListLayout")
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0, 2)
    tabLayout.Parent = tabBar

    local content = Instance.new("ScrollingFrame")
    content.Size = UDim2.new(1, -12, 1, -72)
    content.Position = UDim2.new(0, 6, 0, 66)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.ScrollBarThickness = 6
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.Parent = main
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.Parent = content

    local function showTab(name)
        for _, c in ipairs(content:GetChildren()) do
            if c:IsA("GuiObject") and not c:IsA("UIListLayout") then c:Destroy() end
        end
        for _, def in ipairs(MENU) do
            if def.tab ~= name then continue end
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, IS_MOBILE and 34 or 28)
            row.BackgroundTransparency = 1
            row.Parent = content
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -150, 1, 0)
            lbl.BackgroundTransparency = 1
            lbl.Text = def.label or ""
            lbl.TextColor3 = Color3.new(1,1,1)
            lbl.Font = Enum.Font.Code
            lbl.TextSize = IS_MOBILE and 12 or 13
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = row

            if def.type == "toggle" then
                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(0, 48, 0, IS_MOBILE and 26 or 20)
                btn.Position = UDim2.new(1, -48, 0.5, -(IS_MOBILE and 13 or 10))
                btn.BackgroundColor3 = CFG[def.key] and Color3.fromRGB(0, 180, 120) or Color3.fromRGB(55, 50, 65)
                btn.Text = CFG[def.key] and "ON" or "OFF"
                btn.TextColor3 = Color3.new(1,1,1)
                btn.Font = Enum.Font.Code
                btn.TextSize = 10
                btn.Parent = row
                btn.MouseButton1Click:Connect(function()
                    CFG[def.key] = not CFG[def.key]
                    btn.BackgroundColor3 = CFG[def.key] and Color3.fromRGB(0, 180, 120) or Color3.fromRGB(55, 50, 65)
                    btn.Text = CFG[def.key] and "ON" or "OFF"
                end)
            elseif def.type == "slider" then
                local box = Instance.new("TextBox")
                box.Size = UDim2.new(0, 74, 0, IS_MOBILE and 26 or 20)
                box.Position = UDim2.new(1, -74, 0.5, -(IS_MOBILE and 13 or 10))
                box.BackgroundColor3 = Color3.fromRGB(40, 36, 50)
                box.TextColor3 = Color3.new(1,1,1)
                box.Font = Enum.Font.Code
                box.TextSize = IS_MOBILE and 12 or 13
                box.Text = tostring(CFG[def.key])
                box.Parent = row
                box.FocusLost:Connect(function()
                    local n = tonumber(box.Text)
                    if n then CFG[def.key] = n end
                    box.Text = tostring(CFG[def.key])
                end)
            elseif def.type == "dropdown" then
                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(0, 116, 0, IS_MOBILE and 26 or 20)
                btn.Position = UDim2.new(1, -116, 0.5, -(IS_MOBILE and 13 or 10))
                btn.BackgroundColor3 = Color3.fromRGB(40, 36, 50)
                btn.TextColor3 = Color3.new(1,1,1)
                btn.Font = Enum.Font.Code
                btn.TextSize = IS_MOBILE and 11 or 12
                btn.Text = tostring(CFG[def.key])
                btn.Parent = row
                btn.MouseButton1Click:Connect(function()
                    local opts = def.options
                    local idx = 1
                    for i, o in ipairs(opts) do if o == CFG[def.key] then idx = i end end
                    CFG[def.key] = opts[(idx % #opts) + 1]
                    btn.Text = tostring(CFG[def.key])
                end)
            elseif def.type == "button" then
                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(0, 150, 0, IS_MOBILE and 26 or 20)
                btn.Position = UDim2.new(1, -150, 0.5, -(IS_MOBILE and 13 or 10))
                btn.BackgroundColor3 = Color3.fromRGB(60, 50, 85)
                btn.TextColor3 = Color3.new(1,1,1)
                btn.Font = Enum.Font.Code
                btn.TextSize = IS_MOBILE and 11 or 12
                btn.Text = "Run"
                btn.Parent = row
                btn.MouseButton1Click:Connect(function() if def.action then def.action() end end)
            end
        end
        content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
    end

    local tabs = {"Survivor","Killer","ESP","Movement","World"}
    for _, name in ipairs(tabs) do
        local tb = Instance.new("TextButton")
        tb.Size = UDim2.new(0, IS_MOBILE and 74 or 88, 0, 28)
        tb.BackgroundColor3 = Color3.fromRGB(35, 30, 48)
        tb.Text = name
        tb.TextColor3 = Color3.new(1,1,1)
        tb.Font = Enum.Font.Code
        tb.TextSize = IS_MOBILE and 10 or 12
        tb.Parent = tabBar
        tb.MouseButton1Click:Connect(function() showTab(name) end)
    end
    showTab("Survivor")

    local dragging, dragStart, startPos
    main.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
           or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                         or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    S.gui = sg
    sg.Enabled = true

    if IS_MOBILE then
        local fab = Instance.new("TextButton")
        fab.Name = "VD_Fab"
        fab.Size = UDim2.new(0, 50, 0, 50)
        fab.Position = UDim2.new(0, 10, 0, 80)
        fab.BackgroundColor3 = Color3.fromRGB(28, 24, 38)
        fab.BackgroundTransparency = 0.2
        fab.Text = "VD"
        fab.TextColor3 = Color3.fromRGB(255, 220, 100)
        fab.Font = Enum.Font.Code
        fab.TextSize = 15
        fab.Parent = sg
        fab.MouseButton1Click:Connect(function() main.Visible = not main.Visible end)
    end
end

-- ============================================================
-- [15] MAIN LOOPS
-- ============================================================
RunService.Heartbeat:Connect(function()
    refreshRoles()
    scanWorld()
    applySpeed()
    applyNoclip()
    applyFly()
    applyOrbit()
    applyWorld()
    handleAntiBlind()
    handleAntiStun()
    handleCooldownSpam()
    handleAutoSwing()
    handleCarryHook()
end)

RunService.RenderStepped:Connect(function()
    updateESP()
    handleVeilAimbot()
    handleFlashlightAim()
    updateCooldownHUD()
end)

RunService.Stepped:Connect(function()
    handleSkillCheck()
    handleParry()
    handleDodge()
    handlePallet()
    handleVault()
    handleCrouch()
    handleHeal()
    handleUnhook()
    handleRecover()
    handleTrap()
    handleAutoGen()
    handleAutoEscape()
end)

task.spawn(function()
    while true do
        task.wait(60)
        safe(antiAFK)
    end
end)

UIS.JumpRequest:Connect(function()
    if CFG.infiniteJump then
        local h = getHum(LP)
        if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == CFG.menuKey and S.gui then
        S.gui.Enabled = not S.gui.Enabled
    end
end)

-- ============================================================
-- [16] BOOT
-- ============================================================
buildMenu()
buildCooldownHUD()
notify("VD Superset", "Loaded. "..(IS_MOBILE and "Tap VD button." or "RightShift toggles the menu."))
print("[VD] Superset loaded — "..(IS_MOBILE and "MOBILE mode" or "PC mode").." — "..#MENU.." controls.")
