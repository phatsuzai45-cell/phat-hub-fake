--[[
================================================================================
  BLOX FRUITS HUB — v4.0  (Potassium Edition, full)
  ---------------------------------------------------------------------------
  Loader (dán vào Potassium):
      loadstring(game:HttpGet("https://raw.githubusercontent.com/<USER>/<REPO>/main/main.lua?cb=" .. tick()))()
  ---------------------------------------------------------------------------
  Chức năng:
    * Auto Level 1 -> 3000 (tự nhận quest, tự chuyển đảo, tự đánh mob, tự cộng stat)
    * Auto Farm (mob gần nhất), Auto Chest, Auto Fruit pickup
    * Auto Boss (theo tên), Auto Mastery, Auto Raid (đơn giản)
    * Teleport First / Second / Third Sea (nhiều đảo)
    * Auto Haki (Buso), Auto Observation (Ken), Auto Buy Haki
    * WalkSpeed / JumpPower, Anti AFK, ESP Mob / Chest / Fruit / Boss
    * Server Hop, Remote Spy (hook __namecall)
    * Save / Load config, Log panel
  ---------------------------------------------------------------------------
  Ghi chú:
    - Chỗ nào ghi [CFG] có thể phải chỉnh nếu game update (quest id, tọa độ).
    - Mọi remote đều pcall; thiếu remote thì tính năng đó tự tắt, không crash.
================================================================================
]]

--==================== 0. RELOAD GUARD ====================
if getgenv and getgenv().BFHub and typeof(getgenv().BFHub) == "Instance" then
    pcall(function() getgenv().BFHub:Destroy() end)
end
if getgenv and getgenv().BFHub_LoopStop then
    getgenv().BFHub_LoopStop = true
    task.wait(0.2)
end

--==================== 1. LOAD RAYFIELD ====================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
if not Rayfield then
    error("[BFHub] Khong tai duoc Rayfield. Kiem tra ket noi mang.")
end

--==================== 2. SERVICES ====================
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

--==================== 3. REMOTES (chờ sẵn) ====================
local function waitChild(parent, name, timeout)
    if not parent then return nil end
    local ok, child = pcall(function() return parent:WaitForChild(name, timeout or 15) end)
    if ok then return child end
    return nil
end

local Remotes     = waitChild(Replicated, "Remotes", 15)
local CommF       = waitChild(Remotes, "CommF_", 15)
local Modules     = waitChild(Replicated, "Modules", 15)
local Net         = waitChild(Modules, "Net", 15)
local RE_RegisterAttack = waitChild(Net, "RE/RegisterAttack", 15)
local RE_RegisterHit    = waitChild(Net, "RE/RegisterHit", 15)

--==================== 4. CONFIG ====================
local CFG = {
    -- Auto Level
    AutoLevel       = false,
    AutoNextIsland  = true,
    AutoStats       = false,
    StatMode        = "Melee",    -- Melee / Defense / Sword / Gun / Demon Fruit

    -- Farm
    Farm            = false,
    FastAttack      = false,
    FarmRange       = 160,
    FarmDelay       = 0.15,
    UseSkills       = true,       -- Z X C V
    AutoQuest       = false,
    QuestName       = "TikiQuest",
    QuestId         = 1,
    AutoChest       = false,
    AutoChestRange  = 250,

    -- Boss
    AutoBoss        = false,
    BossName        = "",
    BossRange       = 500,

    -- Mastery
    AutoMastery     = false,

    -- Raid
    AutoRaid        = false,
    RaidType        = "Flame",
    RaidChipBuy     = true,

    -- Fruit
    PickFruit       = false,
    PickRange       = 900,

    -- Combat
    AutoHaki        = false,
    AutoObs         = false,
    AutoBuyHaki     = false,

    -- Misc
    AntiAfk         = true,
    WalkSpeed       = 16,
    JumpPower       = 50,
    ESPMob          = false,
    ESPChest        = false,
    ESPFruit        = false,
    ESPBoss         = false,
    Spy             = false,

    -- Data
    Whitelist       = {},
    TP              = {},
    LastHop         = 0,
    LastQuest       = 0,
    LastIsland      = nil,
    Logs            = {},
}

--==================== 5. DATA TABLES ====================
-- [CFG] Quest ID có thể thay đổi theo update. Đã căn theo Blox Fruits Update 30.
local ISLAND_TABLE = {
    -- FIRST SEA
    {sea=1, name="Starter Island", quest="BanditQuest1",    qid=1, min=1,    max=15,   tp=Vector3.new(0,10,0)},
    {sea=1, name="Jungle",         quest="JungleQuest",     qid=2, min=15,   max=30,   tp=Vector3.new(-1600,36,150)},
    {sea=1, name="Pirate Village", quest="PirateQuest",     qid=2, min=30,   max=60,   tp=Vector3.new(-1200,10,1500)},
    {sea=1, name="Desert",         quest="DesertQuest",     qid=2, min=60,   max=90,   tp=Vector3.new(1800,10,700)},
    {sea=1, name="Frozen Village", quest="FrozenQuest",     qid=3, min=90,   max=120,  tp=Vector3.new(-200,10,-1000)},
    {sea=1, name="Marine Fortress",quest="MarineQuest",     qid=2, min=120,  max=150,  tp=Vector3.new(-2000,10,-700)},
    {sea=1, name="Skylands",       quest="SkyQuest",        qid=2, min=150,  max=225,  tp=Vector3.new(-7894,5547,-380)},
    {sea=1, name="Prison",         quest="PrisonQuest",     qid=3, min=225,  max=300,  tp=Vector3.new(-5000,10,-1500)},
    {sea=1, name="Colosseum",      quest="ColosseumQuest",  qid=1, min=300,  max=375,  tp=Vector3.new(3000,10,-1000)},
    {sea=1, name="Magma Village",  quest="MagmaQuest",      qid=1, min=375,  max=450,  tp=Vector3.new(-4000,10,-3000)},
    {sea=1, name="Underwater City",quest="FishmanQuest",    qid=1, min=450,  max=625,  tp=Vector3.new(61163,11,1819)},

    -- SECOND SEA
    {sea=2, name="Kingdom of Rose",quest="KingdomQuest",    qid=2, min=625,  max=700,  tp=Vector3.new(0,10,0)},
    {sea=2, name="Green Zone",     quest="PirateQuest",     qid=1, min=700,  max=775,  tp=Vector3.new(0,10,0)},
    {sea=2, name="Cafe",           quest="CafeQuest",       qid=3, min=775,  max=875,  tp=Vector3.new(-12471,374,-7551)},
    {sea=2, name="Snow Mountain",  quest="SnowQuest",       qid=3, min=875,  max=1000, tp=Vector3.new(0,10,0)},
    {sea=2, name="Hot and Cold",   quest="FrostQuest",      qid=2, min=1000, max=1100, tp=Vector3.new(0,10,0)},
    {sea=2, name="Graveyard",      quest="GraveQuest",      qid=2, min=1100, max=1200, tp=Vector3.new(0,10,0)},
    {sea=2, name="Cursed Ship",    quest="CursedQuest",     qid=1, min=1200, max=1350, tp=Vector3.new(923,126,32852)},

    -- THIRD SEA (đủ tới 3000)
    {sea=3, name="Port Town",      quest="PortQuest",       qid=2, min=1500, max=1625, tp=Vector3.new(0,10,0)},
    {sea=3, name="Hydra Island",   quest="HydraQuest",      qid=2, min=1625, max=1725, tp=Vector3.new(5643,1013,-340)},
    {sea=3, name="Great Tree",     quest="TreeQuest",       qid=2, min=1725, max=1850, tp=Vector3.new(0,10,0)},
    {sea=3, name="Floating Turtle",quest="TurtleQuest",     qid=2, min=1850, max=2000, tp=Vector3.new(0,10,0)},
    {sea=3, name="Haunted Castle", quest="CastleQuest",     qid=2, min=2000, max=2125, tp=Vector3.new(-5097,316,-3142)},
    {sea=3, name="Sea of Treats",  quest="TreatsQuest",     qid=3, min=2125, max=2250, tp=Vector3.new(0,10,0)},
    {sea=3, name="Kingdom of Torment",quest="TormentQuest", qid=2, min=2250, max=2450, tp=Vector3.new(0,10,0)},
    {sea=3, name="Tiki Outpost",   quest="TikiQuest",       qid=1, min=2450, max=3000, tp=Vector3.new(0,10,0)},
}

-- [CFG] Tên boss có thể khác model thực tế; script so khớp substring.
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

-- [CFG] Toạ độ teleport thủ công cho tab Teleport.
local TELEPORT_POINTS = {
    -- First Sea
    {sea=1, name="Starter Island",  pos=Vector3.new(0,10,0)},
    {sea=1, name="Jungle",          pos=Vector3.new(-1600,36,150)},
    {sea=1, name="Pirate Village",  pos=Vector3.new(-1200,10,1500)},
    {sea=1, name="Desert",          pos=Vector3.new(1800,10,700)},
    {sea=1, name="Frozen Village",  pos=Vector3.new(-200,10,-1000)},
    {sea=1, name="Marine Fortress", pos=Vector3.new(-2000,10,-700)},
    {sea=1, name="Skylands",        pos=Vector3.new(-7894,5547,-380)},
    {sea=1, name="Prison",          pos=Vector3.new(-5000,10,-1500)},
    {sea=1, name="Colosseum",       pos=Vector3.new(3000,10,-1000)},
    {sea=1, name="Magma Village",   pos=Vector3.new(-4000,10,-3000)},
    {sea=1, name="Underwater City", pos=Vector3.new(61163,11,1819)},
    -- Second Sea
    {sea=2, name="Kingdom of Rose", pos=Vector3.new(0,10,0)},
    {sea=2, name="Cafe",            pos=Vector3.new(-12471,374,-7551)},
    {sea=2, name="Cursed Ship",     pos=Vector3.new(923,126,32852)},
    -- Third Sea
    {sea=3, name="Port Town",       pos=Vector3.new(0,10,0)},
    {sea=3, name="Hydra Island",    pos=Vector3.new(5643,1013,-340)},
    {sea=3, name="Haunted Castle",  pos=Vector3.new(-5097,316,-3142)},
    {sea=3, name="Tiki Outpost",    pos=Vector3.new(0,10,0)},
}

--==================== 6. HELPERS ====================
local log -- forward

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
local function tp(vec3)
    local r = getHRP()
    if r then pcall(function() r.CFrame = CFrame.new(vec3) end) end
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

-- Haki / Obs state toggle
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

--==================== 7. COMBAT ====================
local function attackTarget(target)
    local c = getChar()
    if not c or not target then return end
    local tool = equipBestTool()
    if not tool then return end

    local targetRoot = target:FindFirstChild("HumanoidRootPart")
    if RE_RegisterAttack then
        pcall(function() RE_RegisterAttack:FireServer(0.1) end)
    end
    if RE_RegisterHit and targetRoot then
        pcall(function() RE_RegisterHit:FireServer(targetRoot, {target}) end)
    end
    local leftClick = tool:FindFirstChild("LeftClickRemote")
    if leftClick then
        local root = getHRP()
        local dir
        if targetRoot and root then
            dir = (targetRoot.Position - root.Position).Unit
        elseif root then
            dir = root.CFrame.LookVector
        end
        if dir then
            pcall(function() leftClick:FireServer(dir, 1) end)
        end
    end
    pcall(function() tool:Activate() end)
end

local function pressKey(k)
    pcall(function() VirtualInputManager:SendKeyEvent(true, k, false, game) end)
    task.wait(0.03)
    pcall(function() VirtualInputManager:SendKeyEvent(false, k, false, game) end)
end

local function useSkills()
    pressKey("Z")
    pressKey("X")
    pressKey("C")
    pressKey("V")
end

--==================== 8. ESP ====================
local espObjs = {}
local function clearESP()
    for _, o in ipairs(espObjs) do
        pcall(function() o:Destroy() end)
    end
    espObjs = {}
end

local function addHighlight(m, fill)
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
    if not (CFG.ESPMob or CFG.ESPChest or CFG.ESPBoss or CFG.ESPFruit) then
        if #espObjs > 0 then clearESP() end
        return
    end
    if CFG.ESPMob or CFG.ESPBoss then
        for _, c in ipairs(mobContainers()) do
            for _, m in ipairs(c:GetChildren()) do
                if m:IsA("Model") and m ~= getChar() and m:FindFirstChildOfClass("Humanoid") then
                    local fill = Color3.fromRGB(255,70,90)
                    if CFG.ESPBoss then
                        local nm = m.Name:lower()
                        if nm:find("boss") or nm:find("king") or nm:find("kaidou") or nm:find("reaper") then
                            fill = Color3.fromRGB(255,215,0)
                        end
                    end
                    if CFG.ESPMob or (CFG.ESPBoss and fill ~= Color3.fromRGB(255,70,90)) then
                        addHighlight(m, fill)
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
                    addHighlight(v, Color3.fromRGB(0,255,127))
                end
            end
        end
    end
    if CFG.ESPFruit then
        local f = fruitFolder()
        if f then
            for _, v in ipairs(f:GetChildren()) do
                addHighlight(v, Color3.fromRGB(255,165,0))
            end
        end
    end
end

--==================== 9. REMOTE SPY ====================
local hookOld
local function installHook()
    if hookOld then return end
    if not hookmetamethod or not newcclosure then return end
    local ok, ret = pcall(function()
        return hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer" or method == "InvokeServer" then
                table.insert(CFG.Logs, string.format("[SPY] %s :: %s", self:GetFullName(), method))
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

--==================== 10. SERVER HOP ====================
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

--==================== 11. LOG ====================
local logLabelRef
log = function(msg)
    local line = os.date("%H:%M:%S") .. "  " .. tostring(msg)
    table.insert(CFG.Logs, line)
    if #CFG.Logs > 200 then table.remove(CFG.Logs, 1) end
    pcall(function() print("[BFHub] " .. tostring(msg)) end)
end

--==================== 12. MAIN LOOP ====================
getgenv().BFHub_LoopStop = false

task.spawn(function()
    local espClock = 0
    while not getgenv().BFHub_LoopStop do
        local ok, err = pcall(function()
            -- Auto Level (ưu tiên cao nhất)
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
                        local mroot = mob:FindFirstChild("HumanoidRootPart")
                        local root = getHRP()
                        if mroot and root then
                            local d = (root.Position - mroot.Position).Magnitude
                            if d > 15 then
                                tp(mroot.Position + Vector3.new(0, 3, 0))
                            end
                        end
                        attackTarget(mob)
                        if CFG.UseSkills then useSkills() end
                    end
                end
            end

            -- Farm thường
            if CFG.Farm and not CFG.AutoLevel then
                local mob = nearestMob(CFG.FarmRange)
                if mob then
                    attackTarget(mob)
                    if CFG.UseSkills then useSkills() end
                end
            end

            -- Fast Attack (không cần farm)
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
                            tp(part.Position + Vector3.new(0, 4, 0))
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
                    if root then
                        if (root.Position - br.Position).Magnitude > 20 then
                            tp(br.Position + Vector3.new(0, 3, 0))
                        end
                        attackTarget(boss)
                        if CFG.UseSkills then useSkills() end
                    end
                end
            end

            -- Auto Mastery
            if CFG.AutoMastery then
                local mob = nearestMob(120)
                if mob then
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    local root = getHRP()
                    if mr and root then
                        if (root.Position - mr.Position).Magnitude > 20 then
                            tp(mr.Position + Vector3.new(0, 3, 0))
                        end
                    end
                    attackTarget(mob)
                end
            end

            -- Auto Raid (đơn giản)
            if CFG.AutoRaid then
                if not CFG._raidStarted then
                    if CFG.RaidChipBuy then
                        invoke({"CommF_"}, "RaidChip")
                    end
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
                            tp(mr.Position + Vector3.new(0, 3, 0))
                        end
                        attackTarget(mob)
                    end
                end
            else
                CFG._raidStarted = false
            end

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

            -- Buy Haki (1 lần)
            if CFG.AutoBuyHaki and not CFG._hakiBought and CommF then
                CFG._hakiBought = true
                pcall(function() CommF:InvokeServer("BuyHaki", "Buso") end)
                pcall(function() CommF:InvokeServer("BuyHaki", "Geppo") end)
                pcall(function() CommF:InvokeServer("BuyHaki", "Soru") end)
                pcall(function() CommF:InvokeServer("BuyHaki", "Ken") end)
                log("Da mua Haki / Geppo / Soru / Ken (neu co the)")
            end

            -- Pick fruit
            if CFG.PickFruit then pickFruits() end

            -- Speed
            if CFG.WalkSpeed ~= 16 or CFG.JumpPower ~= 50 then setSpeed() end

            -- Anti AFK
            if CFG.AntiAfk then
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new(0, 0))
                end)
            end

            -- ESP update 1s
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
            VirtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end
end)

--==================== 13. GUI (Rayfield) ====================
local Win = Rayfield:CreateWindow({
    Name = "Blox Fruits Hub v4.0",
    LoadingTitle = "Dang khoi tao...",
    LoadingSubtitle = "Potassium",
    ConfigurationSaving = {Enabled = false},
    KeySystem = false,
})

-- Tab Main
local TabMain = Win:CreateTab("Main", nil)
local infoPara = TabMain:CreateParagraph({Title = "Thong tin", Content = "Dang doc..."})
local function updateInfoPara()
    local h = getHum()
    local hp = h and (math.floor(h.Health) .. "/" .. math.floor(h.MaxHealth)) or "?"
    local lv = getLevel()
    local isl = getIslandEntry()
    local execName = "?"
    if identifyexecutor then
        local ok, n = pcall(identifyexecutor)
        if ok then execName = tostring(n) end
    end
    local txt = string.format(
        "Executor: %s\nLevel: %d\nIsland: %s (quest %s id %d)\nHP: %s",
        execName, lv,
        isl and isl.name or "?", isl and isl.quest or "?", isl and isl.qid or 0,
        hp
    )
    pcall(function() infoPara:Set(txt) end)
end
updateInfoPara()
TabMain:CreateButton({
    Name = "Refresh Info",
    Callback = function() updateInfoPara() end,
})

-- Tab Auto Level
local TabLvl = Win:CreateTab("Auto Level", nil)
TabLvl:CreateToggle({
    Name = "Auto Level 1 -> 3000",
    CurrentValue = false,
    Flag = "AL",
    Callback = function(v) CFG.AutoLevel = v; CFG.LastIsland = nil end,
})
TabLvl:CreateToggle({
    Name = "Auto chuyen dao khi du level",
    CurrentValue = true,
    Flag = "ANI",
    Callback = function(v) CFG.AutoNextIsland = v end,
})
TabLvl:CreateToggle({
    Name = "Auto Stats (cong diem)",
    CurrentValue = false,
    Flag = "AS",
    Callback = function(v) CFG.AutoStats = v end,
})
TabLvl:CreateDropdown({
    Name = "Stat muon cong",
    Options = {"Melee","Defense","Sword","Gun","Demon Fruit"},
    CurrentOption = {"Melee"},
    Flag = "Stat",
    Callback = function(o) CFG.StatMode = type(o) == "table" and o[1] or o end,
})
TabLvl:CreateSlider({
    Name = "Farm Range",
    Range = {60, 400},
    Increment = 10,
    Suffix = " studs",
    CurrentValue = 160,
    Flag = "Range",
    Callback = function(v) CFG.FarmRange = v end,
})
TabLvl:CreateSlider({
    Name = "Farm Delay",
    Range = {0.05, 1},
    Increment = 0.05,
    Suffix = " s",
    CurrentValue = 0.15,
    Flag = "Delay",
    Callback = function(v) CFG.FarmDelay = v end,
})
TabLvl:CreateToggle({
    Name = "Dung skill Z X C V",
    CurrentValue = true,
    Flag = "Skill",
    Callback = function(v) CFG.UseSkills = v end,
})

-- Tab Farm
local TabFarm = Win:CreateTab("Farm", nil)
TabFarm:CreateToggle({Name="Auto Farm (mob gan nhat)", CurrentValue=false, Callback=function(v) CFG.Farm=v end})
TabFarm:CreateToggle({Name="Fast Attack", CurrentValue=false, Callback=function(v) CFG.FastAttack=v end})
TabFarm:CreateToggle({Name="Auto Chest", CurrentValue=false, Callback=function(v) CFG.AutoChest=v end})
TabFarm:CreateSlider({Name="Chest Range", Range={100,800}, CurrentValue=250, Callback=function(v) CFG.AutoChestRange=v end})
TabFarm:CreateToggle({Name="Auto Quest", CurrentValue=false, Callback=function(v) CFG.AutoQuest=v end})
TabFarm:CreateInput({Name="Quest Name", PlaceholderText="TikiQuest", CurrentValue="TikiQuest", Callback=function(v) CFG.QuestName=v end})
TabFarm:CreateInput({Name="Quest ID", PlaceholderText="1", CurrentValue="1", Callback=function(v) local n=tonumber(v); if n then CFG.QuestId=n end end})

-- Tab Boss
local TabBoss = Win:CreateTab("Boss", nil)
TabBoss:CreateToggle({Name="Auto Boss", CurrentValue=false, Callback=function(v) CFG.AutoBoss=v end})
TabBoss:CreateDropdown({
    Name = "Boss",
    Options = BOSS_TABLE,
    CurrentOption = {},
    MultipleOptions = false,
    Flag = "BossSel",
    Callback = function(o) CFG.BossName = type(o) == "table" and o[1] or o end,
})
TabBoss:CreateSlider({Name="Boss Range", Range={100,1500}, CurrentValue=500, Callback=function(v) CFG.BossRange=v end})

-- Tab Raid / Mastery
local TabRaid = Win:CreateTab("Raid / Mastery", nil)
TabRaid:CreateToggle({Name="Auto Raid", CurrentValue=false, Callback=function(v) CFG.AutoRaid=v; CFG._raidStarted=false end})
TabRaid:CreateDropdown({Name="Raid Type", Options=RAID_TYPES, CurrentOption={"Flame"}, Callback=function(o) CFG.RaidType=type(o)=="table" and o[1] or o end})
TabRaid:CreateToggle({Name="Auto Buy Chip", CurrentValue=true, Callback=function(v) CFG.RaidChipBuy=v end})
TabRaid:CreateToggle({Name="Auto Mastery", CurrentValue=false, Callback=function(v) CFG.AutoMastery=v end})

-- Tab Fruit / Combat
local TabFruit = Win:CreateTab("Fruit / Combat", nil)
TabFruit:CreateToggle({Name="Auto Pickup Fruit", CurrentValue=false, Callback=function(v) CFG.PickFruit=v end})
TabFruit:CreateSlider({Name="Pick Range", Range={100,2000}, CurrentValue=900, Callback=function(v) CFG.PickRange=v end})
TabFruit:CreateToggle({Name="Auto Haki (Buso)", CurrentValue=false, Callback=function(v) CFG.AutoHaki=v end})
TabFruit:CreateToggle({Name="Auto Observation (Ken)", CurrentValue=false, Callback=function(v) CFG.AutoObs=v end})
TabFruit:CreateToggle({Name="Auto Buy Haki (1 lan)", CurrentValue=false, Callback=function(v) CFG.AutoBuyHaki=v; CFG._hakiBought=false end})

-- Tab Teleport
local TabTP = Win:CreateTab("Teleport", nil)
for _, e in ipairs(TELEPORT_POINTS) do
    TabTP:CreateButton({
        Name = string.format("[Sea %d] %s", e.sea, e.name),
        Callback = function()
            if CommF then pcall(function() CommF:InvokeServer("requestEntrance", e.pos) end) end
            task.wait(0.3)
            tp(e.pos)
            log("TP -> " .. e.name)
        end,
    })
end
TabTP:CreateButton({
    Name = "TP ve Starter (Sea 1)",
    Callback = function()
        if CommF then pcall(function() CommF:InvokeServer("requestEntrance", Vector3.new(0,10,0)) end) end
        task.wait(0.3)
        tp(Vector3.new(0,10,0))
    end,
})

-- Tab Misc
local TabMisc = Win:CreateTab("Misc", nil)
TabMisc:CreateToggle({Name="Anti AFK", CurrentValue=true, Callback=function(v) CFG.AntiAfk=v end})
TabMisc:CreateSlider({Name="WalkSpeed", Range={16,200}, Increment=1, CurrentValue=16, Callback=function(v) CFG.WalkSpeed=v end})
TabMisc:CreateSlider({Name="JumpPower", Range={50,300}, Increment=1, CurrentValue=50, Callback=function(v) CFG.JumpPower=v end})
TabMisc:CreateToggle({Name="ESP Mob", CurrentValue=false, Callback=function(v) CFG.ESPMob=v end})
TabMisc:CreateToggle({Name="ESP Boss", CurrentValue=false, Callback=function(v) CFG.ESPBoss=v end})
TabMisc:CreateToggle({Name="ESP Chest", CurrentValue=false, Callback=function(v) CFG.ESPChest=v end})
TabMisc:CreateToggle({Name="ESP Fruit", CurrentValue=false, Callback=function(v) CFG.ESPFruit=v end})
TabMisc:CreateToggle({Name="Remote Spy", CurrentValue=false, Callback=function(v) CFG.Spy=v; if v then installHook() else removeHook() end end})
TabMisc:CreateButton({Name="Server Hop", Callback=function() serverHop(); log("Dang hop server...") end})
TabMisc:CreateButton({
    Name = "Luu config",
    Callback = function()
        if not writefile then log("Executor khong ho tro writefile"); return end
        pcall(function()
            if makefolder then makefolder("BFHub") end
            local data = {
                WalkSpeed = CFG.WalkSpeed, JumpPower = CFG.JumpPower,
                FarmRange = CFG.FarmRange, FarmDelay = CFG.FarmDelay,
                StatMode = CFG.StatMode, BossName = CFG.BossName,
                RaidType = CFG.RaidType, PickRange = CFG.PickRange,
                QuestName = CFG.QuestName, QuestId = CFG.QuestId,
                Whitelist = CFG.Whitelist, TP = CFG.TP,
            }
            writefile("BFHub/cfg.json", Http:JSONEncode(data))
        end)
        log("Da luu config")
    end,
})
TabMisc:CreateButton({
    Name = "Load config",
    Callback = function()
        if not readfile then return end
        local ok, raw = pcall(readfile, "BFHub/cfg.json")
        if not ok or not raw then log("Khong co file config"); return end
        local ok2, data = pcall(function() return Http:JSONDecode(raw) end)
        if ok2 and type(data) == "table" then
            for k, v in pairs(data) do
                if CFG[k] ~= nil and type(CFG[k]) == type(v) then CFG[k] = v end
            end
            log("Da load config")
        end
    end,
})

-- Tab Log
local TabLog = Win:CreateTab("Log", nil)
logLabelRef = TabLog:CreateParagraph({Title = "Log", Content = "(chua co)"})

task.spawn(function()
    while not getgenv().BFHub_LoopStop do
        task.wait(0.5)
        pcall(function()
            local n = #CFG.Logs
            if n == 0 then
                logLabelRef:Set("(chua co)")
            else
                local startIdx = math.max(1, n - 20)
                local lines = {}
                for i = startIdx, n do table.insert(lines, CFG.Logs[i]) end
                logLabelRef:Set(table.concat(lines, "\n"))
            end
            updateInfoPara()
        end)
    end
end)

--==================== 14. CLEANUP ====================
getgenv().BFHub_Cleanup = function()
    CFG.AutoLevel = false
    CFG.Farm = false
    CFG.FastAttack = false
    CFG.AutoBoss = false
    CFG.AutoMastery = false
    CFG.AutoRaid = false
    CFG.AutoStats = false
    getgenv().BFHub_LoopStop = true
    removeHook()
    clearESP()
    pcall(function() if Win and Win.Destroy then Win:Destroy() end end)
    pcall(function() if getgenv().BFHub then getgenv().BFHub:Destroy() end end)
    log("Da dong hub")
end

log("Hub v4.0 da load. Dung BFHub_Cleanup() de dong hoan toan.")
log("Chuc nang: Auto Level 1->3000, Farm, Boss, Raid, Mastery, Fruit, TP, ESP, Spy, Hop.")
