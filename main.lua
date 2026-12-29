--[[
================================================================================
  BLOX FRUITS HUB — v5.0 (Custom GUI, Potassium Edition, Full)
  ---------------------------------------------------------------------------
  Loader trong Potassium:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/phatsuzai45-cell/phat-hub-fake/main/main.lua?cb=" .. tick()))()
  ---------------------------------------------------------------------------
  GUI tự dựng, không dùng library ngoài.
  Chức năng: Auto Level 1->3000 | Farm | Fast Attack | Chest | Boss | Raid |
             Mastery | Fruit | Fruit Sniper | Teleport 3 Sea | Haki | Ken |
             Buy Haki | ESP Mob/Boss/Chest/Fruit | Remote Spy | Server Hop |
             WalkSpeed/JumpPower | Anti AFK | Save/Load config | Log
================================================================================
]]

--==================== 0. RELOAD GUARD ====================
if getgenv then
    if getgenv().BFHub_Cleanup then
        pcall(getgenv().BFHub_Cleanup)
        task.wait(0.2)
    end
    if getgenv().BFHub and typeof(getgenv().BFHub) == "Instance" then
        pcall(function() getgenv().BFHub:Destroy() end)
    end
    if getgenv().BFHub_LoopStop ~= nil then
        getgenv().BFHub_LoopStop = true
    end
end

--==================== 1. SERVICES ====================
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInput  = game:GetService("UserInputService")
local Tween      = game:GetService("TweenService")
local Replicated = game:GetService("ReplicatedStorage")
local VirtualUser= game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local CoreGui    = game:GetService("CoreGui")
local Http       = game:GetService("HttpService")
local Teleport   = game:GetService("TeleportService")
local plr        = Players.LocalPlayer
local WS         = workspace

--==================== 2. REMOTES ====================
local function waitChild(parent, name, timeout)
    if not parent then return nil end
    local ok, c = pcall(function() return parent:WaitForChild(name, timeout or 15) end)
    if ok then return c end
    return nil
end

local Remotes   = waitChild(Replicated, "Remotes", 15)
local CommF     = waitChild(Remotes, "CommF_", 15)
local Modules   = waitChild(Replicated, "Modules", 15)
local Net       = waitChild(Modules, "Net", 15)
local RE_RegAtk = waitChild(Net, "RE/RegisterAttack", 15)
local RE_RegHit = waitChild(Net, "RE/RegisterHit", 15)

--==================== 3. CONFIG ====================
local CFG = {
    -- Auto Level
    AutoLevel       = false,
    AutoNextIsland  = true,
    AutoStats       = false,
    StatMode        = "Melee",
    -- Farm
    Farm            = false,
    FastAttack      = false,
    FarmRange       = 160,
    FarmDelay       = 0.15,
    UseSkills       = true,
    AutoQuest       = false,
    QuestName       = "TikiQuest",
    QuestId         = 1,
    AutoChest       = false,
    AutoChestRange  = 250,
    -- Boss
    AutoBoss        = false,
    BossName        = "Kaidou",
    BossRange       = 500,
    -- Mastery
    AutoMastery     = false,
    -- Raid
    AutoRaid        = false,
    RaidType        = "Flame",
    RaidChipBuy     = true,
    _raidStarted    = false,
    -- Fruit
    PickFruit       = false,
    PickRange       = 900,
    FruitSniper     = false,
    -- Combat
    AutoHaki        = false,
    AutoObs         = false,
    AutoBuyHaki     = false,
    _hakiBought     = false,
    -- Misc
    AntiAfk         = true,
    WalkSpeed       = 16,
    JumpPower       = 50,
    ESPMob          = false,
    ESPBoss         = false,
    ESPChest        = false,
    ESPFruit        = false,
    Spy             = false,
    -- Data
    Whitelist       = {},
    TP              = {},
    LastHop         = 0,
    LastQuest       = 0,
    LastIsland      = nil,
    _lastSniper     = 0,
    Logs            = {},
}

--==================== 4. DATA TABLES ====================
local ISLAND_TABLE = {
    -- Sea 1
    {sea=1, name="Starter Island",   quest="BanditQuest1",    qid=1, min=1,    max=15,   tp=Vector3.new(0,10,0)},
    {sea=1, name="Jungle",           quest="JungleQuest",     qid=2, min=15,   max=30,   tp=Vector3.new(-1600,36,150)},
    {sea=1, name="Pirate Village",   quest="PirateQuest",     qid=2, min=30,   max=60,   tp=Vector3.new(-1200,10,1500)},
    {sea=1, name="Desert",           quest="DesertQuest",     qid=2, min=60,   max=90,   tp=Vector3.new(1800,10,700)},
    {sea=1, name="Frozen Village",   quest="FrozenQuest",     qid=3, min=90,   max=120,  tp=Vector3.new(-200,10,-1000)},
    {sea=1, name="Marine Fortress",  quest="MarineQuest",     qid=2, min=120,  max=150,  tp=Vector3.new(-2000,10,-700)},
    {sea=1, name="Skylands",         quest="SkyQuest",        qid=2, min=150,  max=225,  tp=Vector3.new(-7894,5547,-380)},
    {sea=1, name="Prison",           quest="PrisonQuest",     qid=3, min=225,  max=300,  tp=Vector3.new(-5000,10,-1500)},
    {sea=1, name="Colosseum",        quest="ColosseumQuest",  qid=1, min=300,  max=375,  tp=Vector3.new(3000,10,-1000)},
    {sea=1, name="Magma Village",    quest="MagmaQuest",      qid=1, min=375,  max=450,  tp=Vector3.new(-4000,10,-3000)},
    {sea=1, name="Underwater City",  quest="FishmanQuest",    qid=1, min=450,  max=625,  tp=Vector3.new(61163,11,1819)},
    -- Sea 2
    {sea=2, name="Kingdom of Rose",  quest="KingdomQuest",    qid=2, min=625,  max=700,  tp=Vector3.new(0,10,0)},
    {sea=2, name="Green Zone",       quest="PirateQuest",     qid=1, min=700,  max=775,  tp=Vector3.new(0,10,0)},
    {sea=2, name="Cafe",             quest="CafeQuest",       qid=3, min=775,  max=875,  tp=Vector3.new(-12471,374,-7551)},
    {sea=2, name="Snow Mountain",    quest="SnowQuest",       qid=3, min=875,  max=1000, tp=Vector3.new(0,10,0)},
    {sea=2, name="Hot and Cold",     quest="FrostQuest",      qid=2, min=1000, max=1100, tp=Vector3.new(0,10,0)},
    {sea=2, name="Graveyard",        quest="GraveQuest",      qid=2, min=1100, max=1200, tp=Vector3.new(0,10,0)},
    {sea=2, name="Cursed Ship",      quest="CursedQuest",     qid=1, min=1200, max=1350, tp=Vector3.new(923,126,32852)},
    -- Sea 3
    {sea=3, name="Port Town",        quest="PortQuest",       qid=2, min=1500, max=1625, tp=Vector3.new(0,10,0)},
    {sea=3, name="Hydra Island",     quest="HydraQuest",      qid=2, min=1625, max=1725, tp=Vector3.new(5643,1013,-340)},
    {sea=3, name="Great Tree",       quest="TreeQuest",       qid=2, min=1725, max=1850, tp=Vector3.new(0,10,0)},
    {sea=3, name="Floating Turtle",  quest="TurtleQuest",     qid=2, min=1850, max=2000, tp=Vector3.new(0,10,0)},
    {sea=3, name="Haunted Castle",   quest="CastleQuest",     qid=2, min=2000, max=2125, tp=Vector3.new(-5097,316,-3142)},
    {sea=3, name="Sea of Treats",    quest="TreatsQuest",     qid=3, min=2125, max=2250, tp=Vector3.new(0,10,0)},
    {sea=3, name="Kingdom of Torment",quest="TormentQuest",   qid=2, min=2250, max=2450, tp=Vector3.new(0,10,0)},
    {sea=3, name="Tiki Outpost",     quest="TikiQuest",       qid=1, min=2450, max=3000, tp=Vector3.new(0,10,0)},
}

local BOSS_TABLE = {
    "Kaidou", "Dough King", "rip_indra", "Soul Reaper", "Cursed Captain",
    "Greybeard", "Tiki Bandit", "Stone", "Order", "Longma", "Cake Prince",
}

local RAID_TYPES = {"Flame","Ice","Sand","Dark","Light","Magma","Quake","Buddha","Phoenix","Dough"}

local FRUITS = {
    "Rocket","Spin","Chop","Spring","Bomb","Smoke","Spike","Flame","Falcon",
    "Ice","Sand","Dark","Diamond","Light","Rubber","Barrier","Ghost","Magma",
    "Quake","Buddha","Love","Spider","Sound","Phoenix","Portal","Rumble","Pain",
    "Blizzard","Gravity","Mammoth","T-Rex","Dough","Shadow","Venom","Control",
    "Spirit","Dragon","Leopard","Kitsune","Yeti","Gas","Revive",
}

local TELEPORT_POINTS = {
    {sea=1, name="Starter Island",   pos=Vector3.new(0,10,0)},
    {sea=1, name="Jungle",           pos=Vector3.new(-1600,36,150)},
    {sea=1, name="Pirate Village",   pos=Vector3.new(-1200,10,1500)},
    {sea=1, name="Desert",           pos=Vector3.new(1800,10,700)},
    {sea=1, name="Frozen Village",   pos=Vector3.new(-200,10,-1000)},
    {sea=1, name="Marine Fortress",  pos=Vector3.new(-2000,10,-700)},
    {sea=1, name="Skylands",         pos=Vector3.new(-7894,5547,-380)},
    {sea=1, name="Prison",           pos=Vector3.new(-5000,10,-1500)},
    {sea=1, name="Colosseum",        pos=Vector3.new(3000,10,-1000)},
    {sea=1, name="Magma Village",    pos=Vector3.new(-4000,10,-3000)},
    {sea=1, name="Underwater City",  pos=Vector3.new(61163,11,1819)},
    {sea=2, name="Kingdom of Rose",  pos=Vector3.new(0,10,0)},
    {sea=2, name="Cafe",             pos=Vector3.new(-12471,374,-7551)},
    {sea=2, name="Cursed Ship",      pos=Vector3.new(923,126,32852)},
    {sea=3, name="Port Town",        pos=Vector3.new(0,10,0)},
    {sea=3, name="Hydra Island",     pos=Vector3.new(5643,1013,-340)},
    {sea=3, name="Haunted Castle",   pos=Vector3.new(-5097,316,-3142)},
    {sea=3, name="Tiki Outpost",     pos=Vector3.new(0,10,0)},
}

--==================== 5. HELPERS ====================
local log

local function getChar() return plr.Character end
local function getHRP()
    local c = plr.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end
local function getHum()
    local c = plr.Character
    if not c then return nil end
    return c:FindFirstChildOfClass("Humanoid")
end
local function alive()
    local h = getHum()
    return h and h.Health > 0 or false
end
local function tp(v)
    local r = getHRP()
    if r then pcall(function() r.CFrame = CFrame.new(v) end) end
end
local function touch(part)
    local r = getHRP()
    if not (r and part) then return false end
    if firetouchinterest then
        pcall(firetouchinterest, r, part, 0)
        task.wait(0.05)
        pcall(firetouchinterest, r, part, 1)
        return true
    end
    return false
end

local function wlCount()
    local n = 0
    for _ in pairs(CFG.Whitelist) do n = n + 1 end
    return n
end

local function isMob(m)
    if not m:IsA("Model") then return false end
    if m == getChar() then return false end
    if Players:GetPlayerFromCharacter(m) then return false end
    local h = m:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return false end
    return m:FindFirstChild("HumanoidRootPart") ~= nil
end

local function mobContainers()
    local out = {}
    for _, n in ipairs({"Enemies","Characters","NPCs"}) do
        local f = WS:FindFirstChild(n)
        if f then table.insert(out, f) end
    end
    if #out == 0 then table.insert(out, WS) end
    return out
end

local function nearestMob(range)
    local root = getHRP()
    if not root then return nil end
    local best, bd = nil, range or CFG.FarmRange
    for _, c in ipairs(mobContainers()) do
        for _, m in ipairs(c:GetChildren()) do
            if isMob(m) then
                local r = m:FindFirstChild("HumanoidRootPart")
                local d = (r.Position - root.Position).Magnitude
                if d < bd then best, bd = m, d end
            end
        end
    end
    return best
end

local function isToolOk(t)
    if not t:IsA("Tool") then return false end
    local tip = t.ToolTip
    if tip == "Melee" or tip == "Sword" or tip == "Blox Fruit" then return true end
    for _, f in ipairs(FRUITS) do
        if t.Name == f then return true end
    end
    return false
end

local function equipBestTool()
    local c = getChar()
    if not c then return nil end
    local tool = c:FindFirstChildOfClass("Tool")
    if tool and isToolOk(tool) then return tool end
    local pack = plr:FindFirstChild("Backpack")
    if not pack then return nil end
    local h = getHum()
    for _, t in ipairs(pack:GetChildren()) do
        if isToolOk(t) and h then
            pcall(function() h:EquipTool(t) end)
            return t
        end
    end
    return nil
end

local function fruitFolder()
    for _, n in ipairs({"Fruits","Fruit","SpawnedFruits","FruitSpawn"}) do
        local f = WS:FindFirstChild(n)
        if f then return f end
    end
    return nil
end

local function fruitName(inst)
    local n = inst.Name
    for _, f in ipairs(FRUITS) do
        if n:find(f, 1, true) then return f end
    end
    return n
end

local function pickFruits()
    local folder = fruitFolder()
    local root = getHRP()
    if not (folder and root) then return 0 end
    local picked = 0
    for _, v in ipairs(folder:GetChildren()) do
        local part = v:IsA("BasePart") and v or v:FindFirstChildWhichIsA("BasePart", true)
        if part then
            local name = fruitName(v)
            local allow = (wlCount() == 0) or CFG.Whitelist[name]
            if allow and (part.Position - root.Position).Magnitude <= CFG.PickRange then
                touch(part)
                picked = picked + 1
            end
        end
    end
    return picked
end

local function fruitSniper()
    if not CFG.FruitSniper then return end
    if os.clock() - CFG._lastSniper < 3 then return end
    CFG._lastSniper = os.clock()
    if not CommF then return end
    local ok, res = pcall(function() return CommF:InvokeServer("GetFruits") end)
    if not ok or type(res) ~= "table" then return end
    for _, f in ipairs(res) do
        local fname = type(f) == "table" and (f.Name or f[1]) or f
        if type(fname) == "string" then
            if wlCount() == 0 or CFG.Whitelist[fname] then
                pcall(function() CommF:InvokeServer("BuyFruit", fname) end)
                log("Sniper: mua " .. fname)
            end
        end
    end
end

local function findChest()
    local cs = {WS}
    for _, n in ipairs({"Chests","Items","Treasure"}) do
        local f = WS:FindFirstChild(n)
        if f then table.insert(cs, f) end
    end
    for _, c in ipairs(cs) do
        for _, v in ipairs(c:GetChildren()) do
            if v:IsA("Model") and v.Name:find("Chest", 1, true) then
                local p = v:FindFirstChildWhichIsA("BasePart", true)
                if p then return v, p end
            end
        end
    end
    return nil
end

local function findBoss(name)
    if not name or name == "" then return nil end
    local lower = name:lower()
    for _, c in ipairs(mobContainers()) do
        for _, m in ipairs(c:GetChildren()) do
            if m:IsA("Model") and m.Name:lower():find(lower, 1, true) then
                local h = m:FindFirstChildOfClass("Humanoid")
                local r = m:FindFirstChild("HumanoidRootPart")
                if h and h.Health > 0 and r then return m, r end
            end
        end
    end
    return nil
end

local function invoke(names, ...)
    if not Remotes then return false end
    local args = {...}
    for _, n in ipairs(names) do
        local r = Remotes:FindFirstChild(n)
        if r and r:IsA("RemoteFunction") then
            if pcall(function() r:InvokeServer(table.unpack(args)) end) then return true end
        end
    end
    return false
end

local function fire(names, ...)
    if not Remotes then return false end
    local args = {...}
    for _, n in ipairs(names) do
        local r = Remotes:FindFirstChild(n)
        if r and r:IsA("RemoteEvent") then
            if pcall(function() r:FireServer(table.unpack(args)) end) then return true end
        end
    end
    return false
end

local function startQuest(qname, qid)
    if not CommF then return false end
    return pcall(function()
        CommF:InvokeServer("StartQuest", qname or CFG.QuestName, qid or CFG.QuestId)
    end)
end

local function getLevel()
    local d = plr:FindFirstChild("Data")
    if d then
        local l = d:FindFirstChild("Level")
        if l and l:IsA("ValueBase") then return l.Value end
    end
    return plr:GetAttribute("Level") or 1
end

local function getIslandEntry()
    local lv = getLevel()
    for _, e in ipairs(ISLAND_TABLE) do
        if lv >= e.min and lv < e.max then return e end
    end
    return ISLAND_TABLE[#ISLAND_TABLE]
end

local function tpIsland(e)
    if not e then return end
    pcall(function()
        if CommF then CommF:InvokeServer("requestEntrance", e.tp) end
    end)
    task.wait(0.4)
    tp(e.tp)
end

local function setSpeed()
    local h = getHum()
    if h then
        h.WalkSpeed = CFG.WalkSpeed
        h.JumpPower = CFG.JumpPower
        h.UseJumpPower = true
    end
end

local hakiOn, obsOn = false, false
local function setHaki(w)
    if w ~= hakiOn then
        invoke({"CommF_"}, "Buso")
        hakiOn = w
    end
end
local function setObs(w)
    if w ~= obsOn then
        local ok = invoke({"CommF_"}, "Ken")
        if not ok then fire({"CommE_","CommF_"}, "Ken") end
        obsOn = w
    end
end

--==================== 6. COMBAT ====================
local function attackTarget(target)
    local c = getChar()
    if not c or not target then return end
    local tool = equipBestTool()
    if not tool then return end
    local targetRoot = target:FindFirstChild("HumanoidRootPart")
    if RE_RegAtk then pcall(function() RE_RegAtk:FireServer(0.1) end) end
    if RE_RegHit and targetRoot then pcall(function() RE_RegHit:FireServer(targetRoot, {target}) end) end
    local leftClick = tool:FindFirstChild("LeftClickRemote")
    if leftClick then
        local root = getHRP()
        local dir
        if targetRoot and root then dir = (targetRoot.Position - root.Position).Unit
        elseif root then dir = root.CFrame.LookVector end
        if dir then pcall(function() leftClick:FireServer(dir, 1) end) end
    end
    pcall(function() tool:Activate() end)
end

local function pressKey(k)
    pcall(function() VirtualInputManager:SendKeyEvent(true, k, false, game) end)
    task.wait(0.03)
    pcall(function() VirtualInputManager:SendKeyEvent(false, k, false, game) end)
end

local function useSkills()
    pressKey("Z"); pressKey("X"); pressKey("C"); pressKey("V")
end

--==================== 7. ESP ====================
local espObjs = {}
local function clearESP()
    for _, o in ipairs(espObjs) do pcall(function() o:Destroy() end) end
    espObjs = {}
end

local function addHL(m, fill)
    if m:FindFirstChild("BFHubESP") then return end
    local hl = Instance.new("Highlight")
    hl.Name = "BFHubESP"
    hl.FillColor = fill or Color3.fromRGB(255,70,90)
    hl.OutlineColor = Color3.fromRGB(255,255,255)
    hl.FillTransparency = 0.55
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = m
    table.insert(espObjs, hl)
end

local function refreshESP()
    if not (CFG.ESPMob or CFG.ESPBoss or CFG.ESPChest or CFG.ESPFruit) then
        if #espObjs > 0 then clearESP() end
        return
    end
    if CFG.ESPMob or CFG.ESPBoss then
        for _, c in ipairs(mobContainers()) do
            for _, m in ipairs(c:GetChildren()) do
                if m:IsA("Model") and m ~= getChar() and m:FindFirstChildOfClass("Humanoid") then
                    local isBossLike = false
                    local nm = m.Name:lower()
                    if nm:find("boss") or nm:find("king") or nm:find("kaidou")
                       or nm:find("reaper") or nm:find("greybeard") or nm:find("indra") then
                        isBossLike = true
                    end
                    if CFG.ESPBoss and isBossLike then
                        addHL(m, Color3.fromRGB(255,215,0))
                    elseif CFG.ESPMob then
                        addHL(m, Color3.fromRGB(255,70,90))
                    end
                end
            end
        end
    end
    if CFG.ESPChest then
        local cs = {WS}
        for _, n in ipairs({"Chests","Items"}) do
            local f = WS:FindFirstChild(n)
            if f then table.insert(cs, f) end
        end
        for _, c in ipairs(cs) do
            for _, v in ipairs(c:GetChildren()) do
                if v:IsA("Model") and v.Name:find("Chest",1,true) then
                    addHL(v, Color3.fromRGB(0,255,127))
                end
            end
        end
    end
    if CFG.ESPFruit then
        local f = fruitFolder()
        if f then
            for _, v in ipairs(f:GetChildren()) do
                addHL(v, Color3.fromRGB(255,165,0))
            end
        end
    end
end

--==================== 8. REMOTE SPY ====================
local hookOld
local function installHook()
    if hookOld then return end
    if not hookmetamethod or not newcclosure then return end
    local ok, ret = pcall(function()
        return hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer" or method == "InvokeServer" then
                local line = string.format("[SPY] %s :: %s", self:GetFullName(), method)
                table.insert(CFG.Logs, line)
                if #CFG.Logs > 200 then table.remove(CFG.Logs, 1) end
            end
            return self:__namecall(...)
        end))
    end)
    if ok then hookOld = ret end
end

local function removeHook()
    if not hookOld then return end
    if restorefunction then pcall(restorefunction, hookOld) end
    hookOld = nil
end

--==================== 9. SERVER HOP ====================
local function serverHop()
    if os.time() - CFG.LastHop < 8 then return end
    CFG.LastHop = os.time()
    pcall(function()
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
        local res = game:HttpGet(url)
        local data = Http:JSONDecode(res)
        if data and data.data then
            for _, s in ipairs(data.data) do
                if s.playing < s.maxPlayers and s.id ~= game.JobId then
                    Teleport:TeleportToPlaceInstance(game.PlaceId, s.id, plr)
                    return
                end
            end
        end
    end)
end

--==================== 10. LOG ====================
local logLabel
log = function(msg)
    local line = os.date("%H:%M:%S") .. "  " .. tostring(msg)
    table.insert(CFG.Logs, line)
    if #CFG.Logs > 200 then table.remove(CFG.Logs, 1) end
    if logLabel then
        local lines = {}
        local n = #CFG.Logs
        local st = math.max(1, n - 20)
        for i = st, n do table.insert(lines, CFG.Logs[i]) end
        pcall(function() logLabel.Text = table.concat(lines, "\n") end)
    end
    pcall(function() print("[BFHub] " .. tostring(msg)) end)
end

--==================== 11. GUI — CUSTOM ====================
local function mk(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
    if parent then inst.Parent = parent end
    return inst
end

local guiParent = (gethui and gethui()) or CoreGui
local gui
do
    local ok = pcall(function()
        gui = mk("ScreenGui", {
            Name = "BFHub",
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        }, guiParent)
    end)
    if not ok or not gui then
        gui = mk("ScreenGui", {
            Name = "BFHub",
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        }, plr:WaitForChild("PlayerGui"))
    end
end
if getgenv then getgenv().BFHub = gui end

local C_BG      = Color3.fromRGB(16,16,21)
local C_PANEL   = Color3.fromRGB(22,22,28)
local C_ACCENT  = Color3.fromRGB(255,62,92)
local C_TEXT    = Color3.fromRGB(230,231,237)
local C_MUTED   = Color3.fromRGB(140,142,156)
local C_LINE    = Color3.fromRGB(44,45,58)

local win = mk("Frame", {
    Name = "Window",
    Size = UDim2.fromOffset(540, 380),
    Position = UDim2.new(0.5,-270,0.5,-190),
    BackgroundColor3 = C_BG,
    BorderSizePixel = 0,
}, gui)
mk("UICorner", {CornerRadius=UDim.new(0,10)}, win)
mk("UIStroke", {Color=C_LINE,Thickness=1,Transparency=0.2}, win)

-- Title
local title = mk("Frame", {
    Size=UDim2.new(1,0,0,38), BackgroundColor3=C_PANEL, BorderSizePixel=0,
}, win)
mk("UICorner", {CornerRadius=UDim.new(0,10)}, title)
mk("TextLabel", {
    Size=UDim2.new(1,-140,1,0), Position=UDim2.fromOffset(14,0),
    BackgroundTransparency=1, Text="BLOX FRUITS HUB  •  v5.0",
    TextColor3=C_TEXT, Font=Enum.Font.GothamBold, TextSize=14,
    TextXAlignment=Enum.TextXAlignment.Left,
}, title)
mk("Frame", {
    Size=UDim2.new(1,0,0,1), Position=UDim2.new(0,0,1,-1),
    BackgroundColor3=C_LINE, BorderSizePixel=0,
}, title)

local btnMin = mk("TextButton", {
    Size=UDim2.fromOffset(28,28), Position=UDim2.new(1,-70,0.5,-14),
    BackgroundColor3=C_LINE, Text="–", TextColor3=C_TEXT, TextSize=18,
    Font=Enum.Font.GothamBold, AutoButtonColor=false, BorderSizePixel=0,
}, title)
mk("UICorner", {CornerRadius=UDim.new(0,6)}, btnMin)

local btnClose = mk("TextButton", {
    Size=UDim2.fromOffset(28,28), Position=UDim2.new(1,-36,0.5,-14),
    BackgroundColor3=Color3.fromRGB(70,26,34), Text="×",
    TextColor3=Color3.fromRGB(255,140,150), TextSize=18,
    Font=Enum.Font.GothamBold, AutoButtonColor=false, BorderSizePixel=0,
}, title)
mk("UICorner", {CornerRadius=UDim.new(0,6)}, btnClose)

-- Drag
local dragging, dragStart, winStart
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        winStart = win.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInput.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
       or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        win.Position = UDim2.new(winStart.X.Scale, winStart.X.Offset + d.X,
                                 winStart.Y.Scale, winStart.Y.Offset + d.Y)
    end
end)

-- Sidebar (scrolling cho nhiều tab)
local side = mk("ScrollingFrame", {
    Size=UDim2.new(0,128,1,-38), Position=UDim2.fromOffset(0,38),
    BackgroundColor3=C_PANEL, BorderSizePixel=0,
    CanvasSize=UDim2.new(0,0,0,0),
    AutomaticCanvasSize=Enum.AutomaticSize.Y,
    ScrollBarThickness=2, ScrollBarImageColor3=C_LINE,
}, win)
mk("UIListLayout", {
    Padding=UDim.new(0,4), FillDirection=Enum.FillDirection.Vertical,
    SortOrder=Enum.SortOrder.LayoutOrder,
    HorizontalAlignment=Enum.HorizontalAlignment.Center,
}, side)
mk("UIPadding", {
    PaddingTop=UDim.new(0,10), PaddingLeft=UDim.new(0,8), PaddingRight=UDim.new(0,8),
    PaddingBottom=UDim.new(0,10),
}, side)

local content = mk("Frame", {
    Size=UDim2.new(1,-128,1,-38), Position=UDim2.fromOffset(128,38),
    BackgroundColor3=C_BG, BorderSizePixel=0,
}, win)

local pages, tabButtons = {}, {}

local function makePage(name, order)
    local page = mk("ScrollingFrame", {
        Name=name, Size=UDim2.new(1,0,1,0), BackgroundTransparency=1,
        BorderSizePixel=0, CanvasSize=UDim2.new(0,0,0,0),
        AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=3,
        ScrollBarImageColor3=C_ACCENT, Visible=false,
    }, content)
    mk("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, page)
    mk("UIPadding", {
        PaddingTop=UDim.new(0,10), PaddingBottom=UDim.new(0,10),
        PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10),
    }, page)
    pages[name] = page

    local btn = mk("TextButton", {
        Size=UDim2.new(1,-16,0,30), BackgroundColor3=C_LINE, Text=name,
        TextColor3=C_MUTED, Font=Enum.Font.GothamMedium, TextSize=12,
        AutoButtonColor=false, BorderSizePixel=0, LayoutOrder=order,
    }, side)
    mk("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
    tabButtons[name] = btn

    btn.MouseButton1Click:Connect(function()
        for n, p in pairs(pages) do
            p.Visible = (n == name)
            local b = tabButtons[n]
            if b then
                Tween:Create(b, TweenInfo.new(0.12), {
                    BackgroundColor3 = (n == name) and C_ACCENT or C_LINE,
                }):Play()
                b.TextColor3 = (n == name) and Color3.fromRGB(255,255,255) or C_MUTED
            end
        end
    end)
    return page
end

-- Widget order chung
local widgetOrder = 0
local function nextOrder()
    widgetOrder = widgetOrder + 1
    return widgetOrder
end

local function makeSection(page, text)
    return mk("TextLabel", {
        Size=UDim2.new(1,-20,0,22), BackgroundTransparency=1,
        Text=text, TextColor3=C_ACCENT, Font=Enum.Font.GothamBold,
        TextSize=11, TextXAlignment=Enum.TextXAlignment.Left,
        LayoutOrder=nextOrder(),
    }, page)
end

local function makeToggle(page, text, key, onChange)
    local row = mk("Frame", {
        Size=UDim2.new(1,-20,0,28), BackgroundTransparency=1,
        LayoutOrder=nextOrder(),
    }, page)
    mk("TextLabel", {
        Size=UDim2.new(1,-60,1,0), BackgroundTransparency=1,
        Text=text, TextColor3=C_TEXT, Font=Enum.Font.Gotham, TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left,
    }, row)
    local btn = mk("TextButton", {
        Size=UDim2.fromOffset(44,22), Position=UDim2.new(1,-44,0.5,-11),
        BackgroundColor3=C_LINE, Text="", AutoButtonColor=false, BorderSizePixel=0,
    }, row)
    mk("UICorner", {CornerRadius=UDim.new(1,0)}, btn)
    local dot = mk("Frame", {
        Size=UDim2.fromOffset(18,18), Position=UDim2.new(0,2,0.5,-9),
        BackgroundColor3=Color3.fromRGB(220,220,228), BorderSizePixel=0,
    }, btn)
    mk("UICorner", {CornerRadius=UDim.new(1,0)}, dot)

    local function render()
        local on = CFG[key] and true or false
        Tween:Create(btn, TweenInfo.new(0.15), {
            BackgroundColor3 = on and C_ACCENT or C_LINE,
        }):Play()
        Tween:Create(dot, TweenInfo.new(0.15), {
            Position = on and UDim2.new(1,-20,0.5,-9) or UDim2.new(0,2,0.5,-9),
        }):Play()
    end
    btn.MouseButton1Click:Connect(function()
        CFG[key] = not CFG[key]
        render()
        if onChange then pcall(onChange, CFG[key]) end
    end)
    render()
    return row
end

local function makeSlider(page, text, key, min, max, suffix)
    local row = mk("Frame", {
        Size=UDim2.new(1,-20,0,44), BackgroundTransparency=1,
        LayoutOrder=nextOrder(),
    }, page)
    mk("TextLabel", {
        Size=UDim2.new(1,-70,0,18), BackgroundTransparency=1,
        Text=text, TextColor3=C_TEXT, Font=Enum.Font.Gotham, TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left,
    }, row)
    local valueLbl = mk("TextLabel", {
        Size=UDim2.new(0,70,0,18), Position=UDim2.new(1,-70,0,0),
        BackgroundTransparency=1, Text=tostring(CFG[key])..(suffix or ""),
        TextColor3=C_MUTED, Font=Enum.Font.GothamMedium, TextSize=11,
        TextXAlignment=Enum.TextXAlignment.Right,
    }, row)
    local bar = mk("TextButton", {
        Size=UDim2.new(1,0,0,8), Position=UDim2.new(0,0,0,28),
        BackgroundColor3=C_LINE, Text="", AutoButtonColor=false, BorderSizePixel=0,
    }, row)
    mk("UICorner", {CornerRadius=UDim.new(1,0)}, bar)
    local fill = mk("Frame", {
        Size=UDim2.new(0,0,1,0), BackgroundColor3=C_ACCENT, BorderSizePixel=0,
    }, bar)
    mk("UICorner", {CornerRadius=UDim.new(1,0)}, fill)
    local knob = mk("Frame", {
        Size=UDim2.fromOffset(14,14), Position=UDim2.new(0,0,0.5,-7),
        BackgroundColor3=Color3.fromRGB(255,255,255), BorderSizePixel=0,
    }, bar)
    mk("UICorner", {CornerRadius=UDim.new(1,0)}, knob)

    local function setValue(v)
        v = math.clamp(v, min, max)
        v = math.floor(v * 100 + 0.5) / 100
        CFG[key] = v
        local a = (v - min) / (max - min)
        fill.Size = UDim2.new(a, 0, 1, 0)
        knob.Position = UDim2.new(a, 0, 0.5, -7)
        valueLbl.Text = tostring(v) .. (suffix or "")
    end
    local active = false
    local function updateFromInput(input)
        local x = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        setValue(min + (max - min) * x)
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
           or input.UserInputType == Enum.UserInputType.Touch then
            active = true
            updateFromInput(input)
        end
    end)
    UserInput.InputChanged:Connect(function(input)
        if active and (input.UserInputType == Enum.UserInputType.MouseMovement
           or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromInput(input)
        end
    end)
    UserInput.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
           or input.UserInputType == Enum.UserInputType.Touch then
            active = false
        end
    end)
    setValue(CFG[key])
    return row
end

local function makeButton(page, text, cb)
    local btn = mk("TextButton", {
        Size=UDim2.new(1,-20,0,28), BackgroundColor3=C_LINE, Text=text,
        TextColor3=C_TEXT, Font=Enum.Font.GothamMedium, TextSize=12,
        AutoButtonColor=false, BorderSizePixel=0, LayoutOrder=nextOrder(),
    }, page)
    mk("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
    btn.MouseButton1Click:Connect(function()
        local ok, err = pcall(cb)
        if not ok and log then log("Loi: " .. tostring(err)) end
    end)
    return btn
end

local function makeTextBox(page, text, placeholder, cb)
    local box = mk("TextBox", {
        Size=UDim2.new(1,-20,0,28), BackgroundColor3=C_PANEL,
        Text=text or "", PlaceholderText=placeholder or "",
        PlaceholderColor3=C_MUTED, TextColor3=C_TEXT, Font=Enum.Font.Gotham,
        TextSize=12, ClearTextOnFocus=false, BorderSizePixel=0,
        LayoutOrder=nextOrder(),
    }, page)
    mk("UICorner", {CornerRadius=UDim.new(0,6)}, box)
    mk("UIStroke", {Color=C_LINE,Thickness=1}, box)
    box.FocusLost:Connect(function()
        local ok, err = pcall(cb, box.Text)
        if not ok and log then log("Loi: " .. tostring(err)) end
    end)
    return box
end

local function makeDropdown(page, text, options, key, cb)
    local row = mk("Frame", {
        Size=UDim2.new(1,-20,0,28), BackgroundTransparency=1,
        LayoutOrder=nextOrder(),
    }, page)
    mk("TextLabel", {
        Size=UDim2.new(1,-130,1,0), BackgroundTransparency=1,
        Text=text, TextColor3=C_TEXT, Font=Enum.Font.Gotham, TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left,
    }, row)
    local btn = mk("TextButton", {
        Size=UDim2.fromOffset(126,22), Position=UDim2.new(1,-126,0.5,-11),
        BackgroundColor3=C_PANEL, Text=CFG[key] or options[1], TextColor3=C_TEXT,
        Font=Enum.Font.GothamMedium, TextSize=11, AutoButtonColor=false,
        BorderSizePixel=0,
    }, row)
    mk("UICorner", {CornerRadius=UDim.new(0,4)}, btn)
    mk("UIStroke", {Color=C_LINE, Thickness=1}, btn)

    btn.MouseButton1Click:Connect(function()
        local idx = 1
        for i, v in ipairs(options) do
            if v == CFG[key] then idx = i break end
        end
        idx = (idx % #options) + 1
        CFG[key] = options[idx]
        btn.Text = CFG[key]
        if cb then pcall(cb, CFG[key]) end
    end)
    return row
end

local function makeParagraph(page, titleText)
    local lbl = mk("TextLabel", {
        Size=UDim2.new(1,-20,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1, Text="...", TextColor3=C_TEXT,
        Font=Enum.Font.Code, TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=Enum.TextYAlignment.Top,
        TextWrapped=true, LayoutOrder=nextOrder(),
    }, page)
    return lbl
end

--==================== 12. PAGES ====================
local pageMain   = makePage("Main", 1)
local pageLvl    = makePage("Auto Level", 2)
local pageFarm   = makePage("Farm", 3)
local pageBoss   = makePage("Boss", 4)
local pageRaid   = makePage("Raid", 5)
local pageMaster = makePage("Mastery", 6)
local pageFruit  = makePage("Fruit", 7)
local pageCombat = makePage("Combat", 8)
local pageTP     = makePage("Teleport", 9)
local pageMisc   = makePage("Misc", 10)
local pageLog    = makePage("Log", 11)

-- MAIN
makeSection(pageMain, "THONG TIN")
local infoMain = makeParagraph(pageMain)
task.spawn(function()
    while not getgenv().BFHub_LoopStop do
        task.wait(1)
        local h = getHum()
        local hp = h and (math.floor(h.Health).."/"..math.floor(h.MaxHealth)) or "?"
        local lv = getLevel()
        local isl = getIslandEntry()
        local execName = "?"
        if identifyexecutor then
            local ok, n = pcall(identifyexecutor)
            if ok then execName = tostring(n) end
        end
        pcall(function()
            infoMain.Text = string.format(
                "Executor: %s\nLevel: %d\nIsland: %s (quest %s id %d)\nHP: %s",
                execName, lv,
                isl and isl.name or "?", isl and isl.quest or "?", isl and isl.qid or 0,
                hp
            )
        end)
    end
end)
makeSection(pageMain, "HOTKEY")
mk("TextLabel", {
    Size=UDim2.new(1,-20,0,20), BackgroundTransparency=1,
    Text="RightCtrl = an/hien GUI  |  RightAlt = Server Hop",
    TextColor3=C_MUTED, Font=Enum.Font.Gotham, TextSize=11,
    TextXAlignment=Enum.TextXAlignment.Left, LayoutOrder=nextOrder(),
}, pageMain)

-- AUTO LEVEL
makeSection(pageLvl, "AUTO FARM LEVEL 1 -> 3000")
makeToggle(pageLvl, "Auto Level Farm", "AutoLevel", function(v)
    if v then CFG.LastIsland = nil end
end)
makeToggle(pageLvl, "Auto chuyen dao khi du level", "AutoNextIsland")
makeToggle(pageLvl, "Auto Stats (cong diem tu dong)", "AutoStats")
makeDropdown(pageLvl, "Stat muon cong", {"Melee","Defense","Sword","Gun","Demon Fruit"}, "StatMode")
makeSlider(pageLvl, "Farm Range", "FarmRange", 60, 400, " studs")
makeSlider(pageLvl, "Farm Delay", "FarmDelay", 0.05, 1, " s")
makeToggle(pageLvl, "Dung skill Z X C V", "UseSkills")

-- FARM
makeSection(pageFarm, "AUTO FARM")
makeToggle(pageFarm, "Auto Farm (mob gan nhat)", "Farm")
makeToggle(pageFarm, "Fast Attack (bat tool lien tuc)", "FastAttack")
makeToggle(pageFarm, "Mo chest tu dong", "AutoChest")
makeSlider(pageFarm, "Chest Range", "AutoChestRange", 100, 800, " studs")
makeSection(pageFarm, "QUEST")
makeToggle(pageFarm, "Auto Quest", "AutoQuest")
makeTextBox(pageFarm, "TikiQuest", "Ten quest (TikiQuest / BanditQuest1 ...)", function(v)
    CFG.QuestName = v
    log("Quest name -> " .. v)
end)
makeTextBox(pageFarm, "1", "Quest ID (1 / 2 / 3)", function(v)
    local n = tonumber(v)
    if n then CFG.QuestId = n; log("Quest ID -> " .. n) end
end)

-- BOSS
makeSection(pageBoss, "AUTO FARM BOSS")
makeToggle(pageBoss, "Auto Boss", "AutoBoss")
makeDropdown(pageBoss, "Boss", BOSS_TABLE, "BossName")
makeSlider(pageBoss, "Boss Range", "BossRange", 100, 1500, " studs")

-- RAID
makeSection(pageRaid, "AUTO RAID")
makeToggle(pageRaid, "Auto Raid", "AutoRaid", function(v) CFG._raidStarted = false end)
makeDropdown(pageRaid, "Raid Type", RAID_TYPES, "RaidType")
makeToggle(pageRaid, "Auto Buy Chip", "RaidChipBuy")

-- MASTERY
makeSection(pageMaster, "AUTO MASTERY")
makeToggle(pageMaster, "Auto Mastery", "AutoMastery")
mk("TextLabel", {
    Size=UDim2.new(1,-20,0,20), BackgroundTransparency=1,
    Text="Tu dong danh mob gan de tang mastery tool hien tai",
    TextColor3=C_MUTED, Font=Enum.Font.Gotham, TextSize=11,
    TextXAlignment=Enum.TextXAlignment.Left, LayoutOrder=nextOrder(),
}, pageMaster)

-- FRUIT
makeSection(pageFruit, "AUTO FRUIT")
makeToggle(pageFruit, "Auto Pickup Fruit", "PickFruit")
makeSlider(pageFruit, "Pick Range", "PickRange", 100, 2000, " studs")
makeToggle(pageFruit, "Auto Fruit Sniper (Shop)", "FruitSniper")
makeSection(pageFruit, "WHITELIST (trong = lay tat ca)")

local wlLbl
local wlList = mk("ScrollingFrame", {
    Size=UDim2.new(1,-20,0,150), BackgroundColor3=C_PANEL,
    BorderSizePixel=0, CanvasSize=UDim2.new(0,0,0,0),
    AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=3,
    LayoutOrder=nextOrder(),
}, pageFruit)
mk("UICorner", {CornerRadius=UDim.new(0,6)}, wlList)
mk("UIListLayout", {Padding=UDim.new(0,2), SortOrder=Enum.SortOrder.LayoutOrder}, wlList)
mk("UIPadding", {PaddingTop=UDim.new(0,6), PaddingLeft=UDim.new(0,6), PaddingRight=UDim.new(0,6)}, wlList)

for i, name in ipairs(FRUITS) do
    local item = mk("TextButton", {
        Size=UDim2.new(1,-12,0,22),
        BackgroundColor3=CFG.Whitelist[name] and C_ACCENT or C_PANEL,
        Text=name,
        TextColor3=CFG.Whitelist[name] and Color3.fromRGB(255,255,255) or C_MUTED,
        Font=Enum.Font.Gotham, TextSize=11,
        TextXAlignment=Enum.TextXAlignment.Left,
        AutoButtonColor=false, BorderSizePixel=0, LayoutOrder=i,
    }, wlList)
    mk("UICorner", {CornerRadius=UDim.new(0,4)}, item)
    item.MouseButton1Click:Connect(function()
        CFG.Whitelist[name] = (not CFG.Whitelist[name]) or nil
        local on = CFG.Whitelist[name]
        item.BackgroundColor3 = on and C_ACCENT or C_PANEL
        item.TextColor3 = on and Color3.fromRGB(255,255,255) or C_MUTED
        if wlLbl then wlLbl.Text = "Dang chon: " .. wlCount() .. " loai" end
    end)
end
wlLbl = mk("TextLabel", {
    Size=UDim2.new(1,-20,0,18), BackgroundTransparency=1,
    Text="Dang chon: " .. wlCount() .. " loai", TextColor3=C_MUTED,
    Font=Enum.Font.Gotham, TextSize=11,
    TextXAlignment=Enum.TextXAlignment.Left, LayoutOrder=nextOrder(),
}, pageFruit)
makeButton(pageFruit, "Xoa whitelist", function()
    CFG.Whitelist = {}
    for _, item in ipairs(wlList:GetChildren()) do
        if item:IsA("TextButton") then
            item.BackgroundColor3 = C_PANEL
            item.TextColor3 = C_MUTED
        end
    end
    if wlLbl then wlLbl.Text = "Dang chon: 0 loai" end
    log("Whitelist da xoa")
end)

-- COMBAT
makeSection(pageCombat, "COMBAT")
makeToggle(pageCombat, "Auto Haki (Buso)", "AutoHaki")
makeToggle(pageCombat, "Auto Observation (Ken)", "AutoObs")
makeToggle(pageCombat, "Auto Buy Haki (Buso/Geppo/Soru/Ken)", "AutoBuyHaki", function(v)
    if v then CFG._hakiBought = false end
end)
makeSection(pageCombat, "THONG TIN")
local combatInfo = makeParagraph(pageCombat)
task.spawn(function()
    while not getgenv().BFHub_LoopStop do
        task.wait(0.5)
        local h = getHum()
        local txt = h and (math.floor(h.Health).."/"..math.floor(h.MaxHealth)) or "n/a"
        pcall(function()
            combatInfo.Text = "HP: " .. txt .. " | Lv: " .. tostring(getLevel())
        end)
    end
end)

-- TELEPORT
makeSection(pageTP, "TELEPORT DAO")
local tpBySea = {[1]={}, [2]={}, [3]={}}
for _, e in ipairs(TELEPORT_POINTS) do
    table.insert(tpBySea[e.sea], e)
end
for sea = 1, 3 do
    if #tpBySea[sea] > 0 then
        makeSection(pageTP, "SEA " .. sea)
        for _, e in ipairs(tpBySea[sea]) do
            makeButton(pageTP, "→ " .. e.name, function()
                if CommF then pcall(function() CommF:InvokeServer("requestEntrance", e.pos) end) end
                task.wait(0.3)
                tp(e.pos)
                log("TP -> " .. e.name)
            end)
        end
    end
end

-- MISC
makeSection(pageMisc, "ANTI / SPEED")
makeToggle(pageMisc, "Anti AFK", "AntiAfk")
makeSlider(pageMisc, "WalkSpeed", "WalkSpeed", 16, 200, "")
makeSlider(pageMisc, "JumpPower", "JumpPower", 50, 300, "")
makeSection(pageMisc, "ESP")
makeToggle(pageMisc, "ESP Mob", "ESPMob")
makeToggle(pageMisc, "ESP Boss", "ESPBoss")
makeToggle(pageMisc, "ESP Chest", "ESPChest")
makeToggle(pageMisc, "ESP Fruit", "ESPFruit")
makeSection(pageMisc, "SPY / HOP")
makeToggle(pageMisc, "Remote Spy (hook __namecall)", "Spy", function(v)
    if v then installHook() else removeHook() end
end)
makeButton(pageMisc, "Server Hop", function()
    serverHop()
    log("Dang hop server...")
end)
makeSection(pageMisc, "CONFIG")
makeButton(pageMisc, "Luu cau hinh", function()
    if not writefile then log("Executor khong ho tro writefile"); return end
    pcall(function()
        if makefolder then makefolder("BFHub") end
        writefile("BFHub/cfg.json", Http:JSONEncode({
            WalkSpeed=CFG.WalkSpeed, JumpPower=CFG.JumpPower,
            FarmRange=CFG.FarmRange, FarmDelay=CFG.FarmDelay,
            StatMode=CFG.StatMode, BossName=CFG.BossName,
            RaidType=CFG.RaidType, PickRange=CFG.PickRange,
            QuestName=CFG.QuestName, QuestId=CFG.QuestId,
            Whitelist=CFG.Whitelist,
        }))
    end)
    log("Da luu config")
end)
makeButton(pageMisc, "Load cau hinh", function()
    if not readfile then return end
    local ok, raw = pcall(readfile, "BFHub/cfg.json")
    if not ok or not raw then log("Khong co file config"); return end
    local ok2, data = pcall(function() return Http:JSONDecode(raw) end)
    if ok2 and type(data) == "table" then
        for k, v in pairs(data) do
            if CFG[k] ~= nil and type(CFG[k]) == type(v) then CFG[k] = v end
        end
        for _, item in ipairs(wlList:GetChildren()) do
            if item:IsA("TextButton") then
                local on = CFG.Whitelist[item.Text]
                item.BackgroundColor3 = on and C_ACCENT or C_PANEL
                item.TextColor3 = on and Color3.fromRGB(255,255,255) or C_MUTED
            end
        end
        if wlLbl then wlLbl.Text = "Dang chon: " .. wlCount() .. " loai" end
        log("Da load config")
    end
end)

-- LOG
logLabel = mk("TextLabel", {
    Size=UDim2.new(1,-20,0,0), AutomaticSize=Enum.AutomaticSize.Y,
    BackgroundTransparency=1, Text="", TextColor3=C_TEXT,
    Font=Enum.Font.Code, TextSize=11,
    TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=Enum.TextYAlignment.Top,
    TextWrapped=true, LayoutOrder=nextOrder(),
}, pageLog)

--==================== 13. MAIN LOOP ====================
getgenv().BFHub_LoopStop = false

task.spawn(function()
    local espClock = 0
    while not getgenv().BFHub_LoopStop do
        local ok, err = pcall(function()
            -- Auto Level
            if CFG.AutoLevel then
                local entry = getIslandEntry()
                if entry then
                    if CFG.AutoNextIsland and entry ~= CFG.LastIsland then
                        CFG.LastIsland = entry
                        tpIsland(entry)
                        CFG.QuestName = entry.quest
                        CFG.QuestId = entry.qid
                        log("AutoLevel -> " .. entry.name .. " (lv " .. getLevel() .. ")")
                        task.wait(1.2)
                    end
                    if os.clock() - CFG.LastQuest > 5 then
                        CFG.LastQuest = os.clock()
                        startQuest(entry.quest, entry.qid)
                    end
                    local mob = nearestMob(CFG.FarmRange)
                    if mob then
                        local mr = mob:FindFirstChild("HumanoidRootPart")
                        local root = getHRP()
                        if mr and root and (root.Position - mr.Position).Magnitude > 15 then
                            tp(mr.Position + Vector3.new(0,3,0))
                        end
                        attackTarget(mob)
                        if CFG.UseSkills then useSkills() end
                    end
                end
            end

            -- Farm thuong
            if CFG.Farm and not CFG.AutoLevel then
                local mob = nearestMob(CFG.FarmRange)
                if mob then
                    attackTarget(mob)
                    if CFG.UseSkills then useSkills() end
                end
            end

            -- Fast Attack
            if CFG.FastAttack then
                local mob = nearestMob(CFG.FarmRange)
                if mob then attackTarget(mob) end
            end

            -- Auto Quest
            if CFG.AutoQuest and not CFG.AutoLevel then
                if os.clock() - CFG.LastQuest > 5 then
                    CFG.LastQuest = os.clock()
                    startQuest(CFG.QuestName, CFG.QuestId)
                end
            end

            -- Auto Chest
            if CFG.AutoChest then
                local _, part = findChest()
                if part then
                    local r = getHRP()
                    if r then
                        if (part.Position - r.Position).Magnitude > CFG.AutoChestRange then
                            tp(part.Position + Vector3.new(0,4,0))
                        end
                        touch(part)
                    end
                end
            end

            -- Auto Boss
            if CFG.AutoBoss and CFG.BossName ~= "" then
                local boss, br = findBoss(CFG.BossName)
                if boss and br then
                    local root = getHRP()
                    if root and (root.Position - br.Position).Magnitude > 20 then
                        tp(br.Position + Vector3.new(0,3,0))
                    end
                    attackTarget(boss)
                    if CFG.UseSkills then useSkills() end
                end
            end

            -- Auto Mastery
            if CFG.AutoMastery then
                local mob = nearestMob(120)
                if mob then
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    local root = getHRP()
                    if mr and root and (root.Position - mr.Position).Magnitude > 20 then
                        tp(mr.Position + Vector3.new(0,3,0))
                    end
                    attackTarget(mob)
                end
            end

            -- Auto Raid
            if CFG.AutoRaid then
                if not CFG._raidStarted then
                    if CFG.RaidChipBuy then invoke({"CommF_"}, "RaidChip") end
                    invoke({"CommF_"}, "RaidsNpc", "Select")
                    task.wait(0.4)
                    invoke({"CommF_"}, "RaidsNpc", "Start", CFG.RaidType)
                    CFG._raidStarted = true
                    log("Raid: bat dau " .. CFG.RaidType)
                    task.wait(2)
                else
                    local mob = nearestMob(200)
                    if mob then
                        local mr = mob:FindFirstChild("HumanoidRootPart")
                        local root = getHRP()
                        if mr and root and (root.Position - mr.Position).Magnitude > 15 then
                            tp(mr.Position + Vector3.new(0,3,0))
                        end
                        attackTarget(mob)
                    end
                end
            else
                CFG._raidStarted = false
            end

            -- Fruit
            if CFG.PickFruit then pickFruits() end
            if CFG.FruitSniper then fruitSniper() end

            -- Auto Stats
            if CFG.AutoStats then
                local d = plr:FindFirstChild("Data")
                if d then
                    local p = d:FindFirstChild("Points")
                    if p and p.Value > 0 and CommF then
                        pcall(function() CommF:InvokeServer("AddPoint", CFG.StatMode, 1) end)
                    end
                end
            end

            -- Haki / Obs
            setHaki(CFG.AutoHaki)
            setObs(CFG.AutoObs)

            -- Auto Buy Haki (1 lan)
            if CFG.AutoBuyHaki and not CFG._hakiBought and CommF then
                CFG._hakiBought = true
                pcall(function() CommF:InvokeServer("BuyHaki", "Buso") end)
                pcall(function() CommF:InvokeServer("BuyHaki", "Geppo") end)
                pcall(function() CommF:InvokeServer("BuyHaki", "Soru") end)
                pcall(function() CommF:InvokeServer("BuyHaki", "Ken") end)
                log("Da mua Haki / Geppo / Soru / Ken (neu co the)")
            end

            -- Speed
            if CFG.WalkSpeed ~= 16 or CFG.JumpPower ~= 50 then setSpeed() end

            -- Anti AFK
            if CFG.AntiAfk then
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new(0,0))
                end)
            end

            -- ESP
            espClock = espClock + CFG.FarmDelay
            if espClock >= 1 then
                espClock = 0
                refreshESP()
            end
        end)
        if not ok then log("loop err: " .. tostring(err)) end
        task.wait(CFG.FarmDelay)
    end
end)

plr.Idled:Connect(function()
    if CFG.AntiAfk then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0,0))
        end)
    end
end)

--==================== 14. HOTKEY / CLEANUP ====================
btnMin.MouseButton1Click:Connect(function()
    win.Visible = false
    if not gui:FindFirstChild("Reopen") then
        local re = mk("TextButton", {
            Name="Reopen", Size=UDim2.fromOffset(140,30),
            Position=UDim2.new(0,12,0,12), BackgroundColor3=C_ACCENT,
            Text="BLOX FRUITS HUB", TextColor3=Color3.fromRGB(255,255,255),
            Font=Enum.Font.GothamBold, TextSize=11,
            AutoButtonColor=false, BorderSizePixel=0,
        }, gui)
        mk("UICorner", {CornerRadius=UDim.new(0,6)}, re)
        re.MouseButton1Click:Connect(function()
            re:Destroy()
            win.Visible = true
        end)
    end
end)

btnClose.MouseButton1Click:Connect(function() gui.Enabled = false end)

UserInput.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        gui.Enabled = not gui.Enabled
    elseif input.KeyCode == Enum.KeyCode.RightAlt then
        serverHop()
        log("Server hop triggered")
    end
end)

getgenv().BFHub_Cleanup = function()
    CFG.AutoLevel = false
    CFG.Farm = false
    CFG.FastAttack = false
    CFG.AutoBoss = false
    CFG.AutoMastery = false
    CFG.AutoRaid = false
    CFG.AutoStats = false
    getgenv().BFHub_LoopStop = true
    pcall(removeHook)
    pcall(clearESP)
    pcall(function() gui:Destroy() end)
    log("Da dong hub")
end

if gethui and syn and syn.protect_gui then
    pcall(function() syn.protect_gui(gui) end)
end

log("Hub v5.0 da load. RightCtrl an/hien, RightAlt hop.")
log("Chuc nang: Auto Level 1->3000, Farm, Boss, Raid, Mastery, Fruit, TP, ESP.")
