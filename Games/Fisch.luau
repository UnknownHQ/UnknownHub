--------------------------------------------------------------------------------
-- UNKNOWN HUB: FISCH
-- PlaceId: 16732694052, 17910972410, 131716211654599 | GameId: 5750914919
--------------------------------------------------------------------------------

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer

--------------------------------------------------------------------------------
-- 1. NATURAL ANTI-AFK (Zero Metamethod Risk)
--------------------------------------------------------------------------------
pcall(function()
    LocalPlayer.Idled:Connect(function()
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.RightControl, false, game)
        task.wait(0.05)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.RightControl, false, game)
    end)
end)

--------------------------------------------------------------------------------
-- 2. LIBRARY INITIALIZATION
--------------------------------------------------------------------------------
local function getValidatedLibrary()
    local localPaths = {
        "UnknownLibrary.luau",
        "UnknownLibrary",
        "scripts/UnknownLibrary.luau",
        "scripts/UnknownLibrary",
        "UnknownHub_repo/UnknownLibrary.luau",
        "UnknownHub_repo/UnknownLibrary"
    }
    for _, path in ipairs(localPaths) do
        if isfile and isfile(path) then
            local success, content = pcall(readfile, path)
            if success and content and #content > 0 then
                local fn = loadstring(content)
                if fn then
                    local runSuccess, loadedLib = pcall(fn)
                    if runSuccess and loadedLib and typeof(loadedLib) == "function" then
                        return loadedLib
                    end
                end
            end
        end
    end

    local url = "https://raw.githubusercontent.com/UnknownHQ/UnknownHub/main/UnknownLibrary.luau"
    local success, response = pcall(function()
        return game:HttpGet(url)
    end)
    if success and response and #response > 0 then
        local fn = loadstring(response)
        if fn then
            local runSuccess, loadedLib = pcall(fn)
            if runSuccess and loadedLib and typeof(loadedLib) == "function" then
                return loadedLib
            end
        end
    end

    error("[Unknown Hub] CRITICAL: Failed to load valid UnknownLibrary.")
end

local function getValidatedESP()
    local localPaths = {
        "UnknownESP.luau",
        "UnknownESP",
        "scripts/UnknownESP.luau",
        "scripts/UnknownESP",
        "UnknownHub_repo/UnknownESP.luau",
        "UnknownHub_repo/UnknownESP"
    }
    for _, path in ipairs(localPaths) do
        if isfile and isfile(path) then
            local success, content = pcall(readfile, path)
            if success and content and #content > 0 then
                local fn = loadstring(content)
                if fn then
                    local runSuccess, loadedESP = pcall(fn)
                    if runSuccess and type(loadedESP) == "table" then
                        return loadedESP
                    end
                end
            end
        end
    end

    local url = "https://raw.githubusercontent.com/UnknownHQ/UnknownHub/main/UnknownESP.luau"
    local success, response = pcall(function()
        return game:HttpGet(url)
    end)
    if success and response and #response > 0 then
        local fn = loadstring(response)
        if fn then
            local runSuccess, loadedESP = pcall(fn)
            if runSuccess and type(loadedESP) == "table" then
                return loadedESP
            end
        end
    end
    return nil
end

local Library = getValidatedLibrary()
local UnknownESP = getValidatedESP()
local Hub = Library({
    title = "Unknown Hub",
    game = "Fisch",
    theme = Color3.fromRGB(95, 165, 215),
    secondaryTheme = Color3.fromRGB(70, 130, 180)
})

--------------------------------------------------------------------------------
-- 3. CONFIGURATION STATE
--------------------------------------------------------------------------------
local currentTargetFish
local currentTargetItem
local currentBestSpot
local safeTeleport

local Config = {
    -- Auto Fishing
    AutoCast = false,
    CastPower = 100,
    AutoShake = false,
    AutoReel = false,
    AutoEquipRod = true,
    DisableCastAnim = true,

    -- Target Auto Farm
    AutoFarmFish = false,
    AutoFarmItem = false,
    AutoFarmSpot = false,
    AutoFarmEvent = false,
    AutoEquipTargetBait = true,

    -- Economy
    AutoSell = false,
    AutoSellInterval = 60,
    KeepRareFish = true,
    KeepMutatedFish = false,
    AutoFavouriteRare = false,
    ShowRodPath = false,

    -- Visuals & Radar
    PlayerESP = false,
    ZoneRadar = false,
    RadarHUD = false,
    ChestESP = false,
    NpcESP = false,
    Fullbright = false,
    RemoveFog = false,

    -- Misc
    FreezeCharacter = false,
    WalkOnWater = false,
    InfiniteOxygen = false,
    Fly = false,
    FlySpeed = 60,
    Noclip = false,
    WalkSpeedEnabled = false,
    WalkSpeed = 16,
    BoatSpeedEnabled = false,
    BoatSpeed = 60,
    FlyBoat = false,
    FlyBoatSpeed = 120,
    JumpPower = 50
}

--------------------------------------------------------------------------------
-- 4. PRECISION FISHING ROD RESOLVER
--------------------------------------------------------------------------------
local function isRodTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if tool.Name:lower():find("rod") then return true end
    local values = tool:FindFirstChild("values")
    if values and (values:FindFirstChild("bobberzone") or values:FindFirstChild("casted")) then
        return true
    end
    return false
end

local function getEquippedRod()
    local char = LocalPlayer.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if isRodTool(item) then
                return item
            end
        end
    end
    return nil
end

local function ensureRodEquipped()
    local rod = getEquippedRod()
    if rod then return rod end

    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end

    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        for _, item in ipairs(bp:GetChildren()) do
            if isRodTool(item) then
                pcall(function()
                    hum:EquipTool(item)
                end)
                task.wait(0.3)
                return getEquippedRod()
            end
        end
    end
    return nil
end

--------------------------------------------------------------------------------
-- 4.5. NATIVE CONTROLLER INJECTORS (SAFE FAST SHAKE & FAST REEL)
--------------------------------------------------------------------------------
pcall(function()
    local LureShakeController = require(ReplicatedStorage.client.legacyControllers.LureShakeController)
    if LureShakeController then
        LureShakeController._OrigStartMinigame = LureShakeController._OrigStartMinigame or LureShakeController.StartMinigame
        local origStartMinigame = LureShakeController._OrigStartMinigame
        LureShakeController.StartMinigame = function(self, config, ...)
            -- Leave server-provided ShakeScale untouched so LureShake/Shake timing matches server expectation
            return origStartMinigame(self, config, ...)
        end
    end
end)

pcall(function()
    local ReelController = require(ReplicatedStorage.client.legacyControllers.ReelController)
    if ReelController then
        ReelController._OrigStartReel = ReelController._OrigStartReel or ReelController.StartReel
        local origStartReel = ReelController._OrigStartReel
        ReelController.StartReel = function(...)
            local args = {...}
            if Config.AutoReel then
                for _, arg in ipairs(args) do
                    if typeof(arg) == "table" and (arg.fish ~= nil or arg.stats ~= nil) then
                        if arg.stats then
                            arg.stats.StartingProgress = math.max(arg.stats.StartingProgress or 20, 92)
                            arg.stats.ProgressSpeed = math.max(arg.stats.ProgressSpeed or 0, 260)
                            arg.stats.Control = math.max(arg.stats.Control or 0, 1.0)
                        end
                        break
                    end
                end
            end
            return origStartReel(...)
        end
    end
end)

pcall(function()
    local StabController = require(ReplicatedStorage.client.legacyControllers.StabController)
    if StabController then
        StabController._OrigStartReel = StabController._OrigStartReel or StabController.StartReel
        local origStartStab = StabController._OrigStartReel
        StabController.StartReel = function(...)
            local args = {...}
            if Config.AutoReel then
                for _, arg in ipairs(args) do
                    if typeof(arg) == "table" and arg.stats then
                        arg.stats.StartingProgress = math.max(arg.stats.StartingProgress or 20, 92)
                        arg.stats.ProgressSpeed = math.max(arg.stats.ProgressSpeed or 0, 260)
                        arg.stats.Control = math.max(arg.stats.Control or 0, 1.0)
                        break
                    end
                end
            end
            return origStartStab(...)
        end
    end
end)

pcall(function()
    local FishingRodClient = require(ReplicatedStorage.client.legacyControllers.FishingRodController.FishingRodClient)
    if FishingRodClient then
        FishingRodClient._OrigPlayAnimation = FishingRodClient._OrigPlayAnimation or FishingRodClient.PlayAnimation
        local origPlayAnim = FishingRodClient._OrigPlayAnimation
        FishingRodClient.PlayAnimation = function(self, animName, ...)
            if Config.DisableCastAnim and type(animName) == "string" then
                local low = string.lower(animName)
                if low == "fling" or low == "cast" then
                    return nil
                end
            end
            return origPlayAnim(self, animName, ...)
        end
    end
end)

--------------------------------------------------------------------------------
-- 4.6. INFINITE OXYGEN & ENVIRONMENTAL IMMUNITY ENGINE
--------------------------------------------------------------------------------
local function applyCharacterImmunity(char)
    if not char then return end
    pcall(function()
        local hum = char:WaitForChild("Humanoid", 5)
        if hum then
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
            hum.BreakJointsOnDeath = false
        end
    end)
end

applyCharacterImmunity(LocalPlayer.Character)
LocalPlayer.CharacterAdded:Connect(applyCharacterImmunity)

-- Override EnvironmentResourceController in client memory (every RenderStepped so bar never flickers)
local function updateEnvironmentResources()
    if not Config.InfiniteOxygen then return end
    pcall(function()
        local erc = require(ReplicatedStorage.client.legacyControllers.EnvironmentResourceController)
        if erc and erc.ResourceData then
            local now = workspace:GetServerTimeNow()
            for _, res in pairs(erc.ResourceData) do
                if res.Name == "Oxygen" or res.Name == "OxygenPeaks" then
                    res.Value = res.Max or 100
                    res.ServerValue = res.Max or 100
                    res.DrainRate = 0
                    res.LastUpdate = now
                elseif res.Name == "Heat" then
                    res.Value = 37
                    res.ServerValue = 37
                    res.DrainRate = 0
                    res.LastUpdate = now
                elseif res.Name == "ToxicFumes" or res.Name == "Decay" then
                    res.Value = 0
                    res.ServerValue = 0
                    res.DrainRate = 0
                    res.LastUpdate = now
                end
            end
        end
    end)
end

pcall(function()
    local erc = require(ReplicatedStorage.client.legacyControllers.EnvironmentResourceController)
    if erc then
        erc._OrigOnValuePacket = erc._OrigOnValuePacket or erc._OnValuePacket
        local origPacket = erc._OrigOnValuePacket
        erc._OnValuePacket = function(key, packet, ...)
            if Config.InfiniteOxygen and typeof(packet) == "table" then
                if key == "Oxygen" or key == "OxygenPeaks" then
                    packet.Value = 100
                    packet.DrainRate = 0
                elseif key == "Heat" then
                    packet.Value = 37
                    packet.DrainRate = 0
                elseif key == "ToxicFumes" or key == "Decay" then
                    packet.Value = 0
                    packet.DrainRate = 0
                end
            end
            return origPacket(key, packet, ...)
        end
    end
end)

pcall(function()
    local erc = require(ReplicatedStorage.client.legacyControllers.EnvironmentResourceController)
    if erc and erc._Tick then
        erc._OrigTick = erc._OrigTick or erc._Tick
        local origTick = erc._OrigTick
        erc._Tick = function(self, ...)
            if Config.InfiniteOxygen then
                updateEnvironmentResources()
            end
            return origTick(self, ...)
        end
    end
end)

RunService.RenderStepped:Connect(function()
    if Config.InfiniteOxygen then
        updateEnvironmentResources()
    end
end)

task.spawn(function()
    while true do
        task.wait(0.2)
        if Config.InfiniteOxygen then
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health < 100 and hum.Health > 0 then
                hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                hum.BreakJointsOnDeath = false
            end
        end
    end
end)

-- Zero hookfunction / hookmetamethod footprint for 100% executor safety

--------------------------------------------------------------------------------
-- 5. HYPER-SPEED AUTOMATION ENGINE (INSTANT REEL & FAST SHAKE)
--------------------------------------------------------------------------------
local lastCastTick = 0
local lastShakeTick = 0
local lastCatchTick = 0
local reelStartTick = 0
local hadActiveReel = false
local instantReelDispatched = false

-- Helper: Retrieve active ReelController or StabController object (only while UI/instance is alive)
local function getActiveReel()
    local ok, rc = pcall(function()
        return require(ReplicatedStorage.client.legacyControllers.ReelController)
    end)
    if ok and rc and rc.ActiveReel then
        local ar = rc.ActiveReel
        if ar.reel and ar.reel.Parent then
            return ar
        end
    end
    local okStab, sc = pcall(function()
        return require(ReplicatedStorage.client.legacyControllers.StabController)
    end)
    if okStab and sc and sc.ActiveReel then
        local ar = sc.ActiveReel
        if ar.reel and ar.reel.Parent then
            return ar
        end
    end
    return nil
end

-- Helper: Check if shake minigame UI is active
local function isShakingActive()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local shakeUI = pg and pg:FindFirstChild("shakeui")
    return (shakeUI and shakeUI.Enabled == true) or false
end

-- Helper: Check if rod is currently in active cast / water / minigame state
local function isRodCurrentlyCasted(rod)
    if not rod then return false end

    -- Check physical bobber
    if rod:FindFirstChild("bobber") ~= nil then
        return true
    end

    -- Check character attributes
    local char = LocalPlayer.Character
    if char then
        if char:GetAttribute("Fishing") == true then return true end
        if char:GetAttribute("Reeling") == true then return true end
        if char:GetAttribute("CastPower") ~= nil then return true end
    end

    -- Check active minigames
    local activeReel = getActiveReel()
    if activeReel and activeReel.active then return true end
    if isShakingActive() then return true end

    -- Check internal rod values
    local values = rod:FindFirstChild("values")
    if values then
        local casted = values:FindFirstChild("casted")
        if casted and casted.Value == true then
            return true
        end

        local state = values:FindFirstChild("state")
        -- States: 4=Casting, 5=Searching, 6=Luring, 7=PreReel, 8=Reeling
        if state and state.Value >= 4 and state.Value <= 8 then
            return true
        end
    end

    return false
end

local currentTargetEvent = nil
local function isRealEventObj(obj)
    if not obj then return false end
    return obj:FindFirstChild("Abundance") ~= nil
        or obj:FindFirstChild("beacon") ~= nil
        or obj:FindFirstChild("radar2") ~= nil
        or obj:FindFirstChild("radar2Circular") ~= nil
        or obj:FindFirstChild("POIHeader") ~= nil
        or obj:FindFirstChild("CorrespondingModel") ~= nil
        or obj:GetAttribute("Abundance") ~= nil
        or obj:GetAttribute("Event") ~= nil
        or obj:GetAttribute("FishName") ~= nil
end

local function getActiveEventsList()
    local list = {}
    local seen = {}
    local lpRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

    local function addObj(obj, labelPrefix)
        if not obj or seen[obj] then return end
        if not (obj:IsA("BasePart") or obj:IsA("Model")) then return end
        seen[obj] = true
        local p = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
        local ab = obj:FindFirstChild("Abundance")
        local abName = (ab and ab:IsA("ValueBase") and tostring(ab.Value)) or obj:GetAttribute("Abundance") or obj:GetAttribute("FishName")
        local raw = obj.Name or "Event"
        local name = (abName and abName ~= "" and abName ~= raw) and (raw .. " [" .. tostring(abName) .. "]") or raw
        if labelPrefix then name = labelPrefix .. " " .. name end
        local dist = lpRoot and math.floor((p - lpRoot.Position).Magnitude) or 0
        table.insert(list, {
            Name = name,
            Display = string.format("%s (%dm)", name, dist),
            Pos = p,
            LookAt = p,
            Obj = obj,
            Dist = dist
        })
    end

    local zones = Workspace:FindFirstChild("zones")
    local fz = zones and zones:FindFirstChild("fishing")
    if fz then
        for _, obj in ipairs(fz:GetChildren()) do
            if isRealEventObj(obj) then
                addObj(obj, nil)
            end
        end
    end

    local world = Workspace:FindFirstChild("world")
    local wev = world and world:FindFirstChild("events")
    if wev then
        for _, obj in ipairs(wev:GetChildren()) do
            addObj(obj, "[World]")
        end
    end

    local act = Workspace:FindFirstChild("active")
    if act then
        for _, obj in ipairs(act:GetChildren()) do
            if not obj:IsA("Folder") and isRealEventObj(obj) then
                addObj(obj, nil)
            end
        end
        for _, subName in ipairs({"bosses", "meteorItems"}) do
            local sub = act:FindFirstChild(subName)
            if sub then
                for _, ch in ipairs(sub:GetChildren()) do
                    addObj(ch, "[Boss]")
                end
            end
        end
    end

    local ep = Workspace:FindFirstChild("EventParts")
    if ep then
        for _, d in ipairs(ep:GetDescendants()) do
            if (d:IsA("BasePart") or d:IsA("Model")) and isRealEventObj(d) then
                addObj(d, "[Event]")
            end
        end
    end

    for _, obj in ipairs(CollectionService:GetTagged("abundance")) do
        addObj(obj, "[Pool]")
    end

    table.sort(list, function(a, b) return a.Dist < b.Dist end)
    if #list == 0 then
        table.insert(list, { Name = "No active events", Display = "No active events", Pos = nil, Obj = nil, Dist = 0 })
    end
    return list
end
local function getActiveFarmTarget()
    if Config.AutoFarmFish and currentTargetFish then
        return currentTargetFish
    elseif Config.AutoFarmItem and currentTargetItem then
        return currentTargetItem
    elseif Config.AutoFarmSpot and currentBestSpot then
        return currentBestSpot
    elseif Config.AutoFarmEvent and currentTargetEvent and currentTargetEvent.Obj and currentTargetEvent.Obj.Parent then
        return currentTargetEvent
    end
    return nil
end

local function findNearestWaterLookAt(originPos)
    local char = LocalPlayer.Character
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = char and { char } or {}
    params.IgnoreWater = false

    local losParams = RaycastParams.new()
    losParams.FilterType = Enum.RaycastFilterType.Exclude
    losParams.FilterDescendantsInstances = char and { char } or {}
    losParams.IgnoreWater = true

    local function isWaterHit(hit)
        if not hit then return false end
        if hit.Material == Enum.Material.Water then return true end
        local inst = hit.Instance
        if inst then
            local n = string.lower(inst.Name)
            if string.find(n, "water") or string.find(n, "ocean") or string.find(n, "sea") or string.find(n, "pond") or string.find(n, "lava") or string.find(n, "brine") then
                return true
            end
        end
        return false
    end

    for _, radius in ipairs({ 14, 22, 32, 44, 60 }) do
        for i = 0, 11 do
            local angle = (i / 12) * math.pi * 2
            local dx = math.cos(angle) * radius
            local dz = math.sin(angle) * radius
            local probeTop = Vector3.new(originPos.X + dx, originPos.Y + 18, originPos.Z + dz)
            local hit = Workspace:Raycast(probeTop, Vector3.new(0, -80, 0), params)
            if isWaterHit(hit) then
                local fromPos = originPos + Vector3.new(0, 3, 0)
                local toPos = hit.Position + Vector3.new(0, 2, 0)
                local dir = toPos - fromPos
                local wall = Workspace:Raycast(fromPos, dir * 0.9, losParams)
                if not wall then
                    return hit.Position
                end
            end
        end
    end
    return nil
end

local function findWaterFishingSpot(originPos)
    local char = LocalPlayer.Character
    local waterParams = RaycastParams.new()
    waterParams.FilterType = Enum.RaycastFilterType.Exclude
    waterParams.FilterDescendantsInstances = char and { char } or {}
    waterParams.IgnoreWater = false

    local solidParams = RaycastParams.new()
    solidParams.FilterType = Enum.RaycastFilterType.Exclude
    solidParams.FilterDescendantsInstances = char and { char } or {}
    solidParams.IgnoreWater = true

    local function isWaterHit(hit)
        if not hit then return false end
        if hit.Material == Enum.Material.Water then return true end
        local inst = hit.Instance
        if inst then
            local n = string.lower(inst.Name)
            if string.find(n, "water") or string.find(n, "ocean") or string.find(n, "sea") or string.find(n, "pond") or string.find(n, "lava") or string.find(n, "brine") then
                return true
            end
        end
        return false
    end

    for _, radius in ipairs({ 14, 24, 36, 52, 70, 90 }) do
        for i = 0, 15 do
            local angle = (i / 16) * math.pi * 2
            local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
            local waterProbe = originPos + dir * radius
            local waterHit = Workspace:Raycast(Vector3.new(waterProbe.X, originPos.Y + 8, waterProbe.Z), Vector3.new(0, -60, 0), waterParams)
            if isWaterHit(waterHit) then
                -- Find dry shore/dock 8-14 studs back from water edge toward originPos
                for _, backDist in ipairs({ 8, 12, 16 }) do
                    local candXZ = waterHit.Position - dir * backDist
                    local shoreHit = Workspace:Raycast(Vector3.new(candXZ.X, waterHit.Position.Y + 12, candXZ.Z), Vector3.new(0, -30, 0), solidParams)
                    if shoreHit and shoreHit.Position.Y >= waterHit.Position.Y - 1.5 then
                        local standPos = shoreHit.Position + Vector3.new(0, 3.2, 0)
                        local losDir = (waterHit.Position + Vector3.new(0, 1.5, 0)) - standPos
                        local wall = Workspace:Raycast(standPos, losDir * 0.88, solidParams)
                        if not wall then
                            return standPos, waterHit.Position
                        end
                    end
                end
            end
        end
    end
    return nil, nil
end

local isCasting = false
local function stopCastAnimation()
    if not Config.DisableCastAnim then return end
    pcall(function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if not animator then return end
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            local n = string.lower(track.Name or (track.Animation and track.Animation.Name) or "")
            if string.find(n, "fling") or string.find(n, "cast") then
                track:Stop(0)
            end
        end
    end)
end

-- 1. Precision Auto Cast (Async Safe, Water-Probed LookAt, Fast Turnaround)
local castStartTick = 0
local function executeCast()
    if isCasting then
        if tick() - castStartTick > 6 then
            isCasting = false
        else
            return
        end
    end
    if not (Config.AutoCast or Config.AutoFarmFish or Config.AutoFarmItem or Config.AutoFarmSpot or Config.AutoFarmEvent) then return end
    local ar = getActiveReel()
    if ar and ar.active then return end
    if isShakingActive() then return end
    if tick() - lastCastTick < 0.9 then return end
    if tick() - lastCatchTick < 0.1 then return end

    local rod = ensureRodEquipped()
    if not rod then return end

    if isRodCurrentlyCasted(rod) then
        if tick() - lastCastTick > 18 then
            pcall(function()
                local net = require(ReplicatedStorage.packages.Net)
                net:RemoteEvent("FishingRod/Reset", -1):FireServer()
                lastCastTick = tick() - 0.5
            end)
        end
        return
    end

    isCasting = true
    castStartTick = tick()
    lastCastTick = tick()
    task.spawn(function()
        pcall(function()
            local values = rod:FindFirstChild("values")
            local state = values and values:FindFirstChild("state")
            -- If rod is still in Equipping state (1), wait briefly for Equipped state
            local waitStart = tick()
            while state and state.Value == 1 and tick() - waitStart < 0.6 do
                task.wait(0.05)
            end

            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local target = getActiveFarmTarget()
            if root and target then
                -- Probe live terrain/water around player so we never cast onto dry stone or walls
                local waterLook = findNearestWaterLookAt(root.Position)
                if not waterLook then
                    local standPos, wPos = findWaterFishingSpot(root.Position)
                    if not standPos and target.Pos then
                        standPos, wPos = findWaterFishingSpot(target.Pos)
                    end
                    if standPos and wPos then
                        root.AssemblyLinearVelocity = Vector3.zero
                        char:PivotTo(CFrame.lookAt(standPos, Vector3.new(wPos.X, standPos.Y, wPos.Z)))
                        waterLook = wPos
                        task.wait(0.08)
                    end
                end
                waterLook = waterLook or target.LookAt
                if waterLook then
                    root.CFrame = CFrame.lookAt(root.Position, Vector3.new(waterLook.X, root.Position.Y, waterLook.Z))
                end
            end

            local castPower = math.clamp(Config.CastPower or 100, 10, 100)
            local net = require(ReplicatedStorage.packages.Net)
            local castRf = net:RemoteFunction("FishingRod/Cast", -1)
            if castRf then
                local ok, res = pcall(function()
                    return castRf:InvokeServer(castPower, true)
                end)
                stopCastAnimation()
                if ok and res ~= false then
                    lastCastTick = tick()
                    task.wait(0.15)
                else
                    lastCastTick = tick() - 0.5
                end
            end
        end)
        isCasting = false
    end)
end

-- 2. Constant Auto Shake Engine (30ms poll so LureShakeController's native duration gate fires on the exact frame it's ready)
local function processShakeMinigame()
    if not Config.AutoShake then return end
    if not isShakingActive() then return end
    if tick() - lastShakeTick < 0.03 then return end

    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    local shakeUI = playerGui and playerGui:FindFirstChild("shakeui")
    local safezone = shakeUI and shakeUI:FindFirstChild("safezone")
    if not safezone then return end

    pcall(function()
        for _, btn in ipairs(safezone:GetChildren()) do
            if (btn:IsA("ImageButton") or btn:IsA("GuiButton")) and btn.Visible then
                lastShakeTick = tick()
                local conns = getconnections and getconnections(btn.Activated)
                if conns and #conns > 0 then
                    for _, c in ipairs(conns) do
                        c:Fire()
                    end
                elseif firesignal then
                    firesignal(btn.Activated)
                end
                return
            end
        end
    end)
end

-- 3. Instant Start Auto Reel Engine (Skips 2s ready wait & 1.25s cleanup delay)
local function processReelMinigame(activeReel)
    if not Config.AutoReel or not activeReel or activeReel._uhFinished then return end
    if not activeReel.loaded then return end

    local char = LocalPlayer.Character
    local isReeling = char and char:GetAttribute("Reeling") == true
    local readyToFinish = (activeReel.active and activeReel.ready) or (isReeling and (activeReel._preload_tasks or 0) <= 0)
    if not readyToFinish then return end

    activeReel._uhFinished = true
    pcall(function()
        if activeReel.reel then
            activeReel.reel.Enabled = false
        end
        activeReel.perfect = true
        activeReel:EndMinigame(true)
        -- Clear ActiveReel immediately instead of waiting 1.25s cleanup_delay before next cast
        task.defer(function()
            pcall(function()
                if activeReel.Destroy then
                    activeReel:Destroy()
                end
            end)
        end)
    end)
end

-- Master Automation Heartbeat
RunService.Heartbeat:Connect(function()
    pcall(function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum or hum.Health <= 0 then return end

        stopCastAnimation()

        local activeReel = getActiveReel()
        local isShaking = isShakingActive()

        if activeReel then
            hadActiveReel = true
            processReelMinigame(activeReel)
        else
            if hadActiveReel then
                -- Reel just ended / catch complete!
                hadActiveReel = false
                reelStartTick = 0
                instantReelDispatched = false
                lastCatchTick = tick()
            end

            if isShaking then
                processShakeMinigame()
            end
        end
    end)
end)


-- Dedicated Crash-Proof Auto-Cast Worker
task.spawn(function()
    while true do
        task.wait(0.15)
        if Config.AutoCast or Config.AutoFarmFish or Config.AutoFarmItem or Config.AutoFarmSpot or Config.AutoFarmEvent then
            pcall(function()
                if not getActiveReel() and not isShakingActive() then
                    executeCast()
                end
            end)
        end
    end
end)

--------------------------------------------------------------------------------
-- 6. REMOTE AUTO SELL & INVENTORY VALUE ENGINE
--------------------------------------------------------------------------------
local function getAquariumFishIds()
    local aqIds = {}
    pcall(function()
        local DataController = require(ReplicatedStorage.client.legacyControllers.DataController)
        local pRep = DataController and DataController.PlayerDataReplicator
        local fishIndex = pRep and pRep:TryIndex({"PersonalAquarium", "FishIndex"})
        if type(fishIndex) == "table" then
            for k, v in pairs(fishIndex) do
                aqIds[tostring(k)] = true
                if type(v) == "table" then
                    if v.Id then aqIds[tostring(v.Id)] = true end
                    if v.ItemId then aqIds[tostring(v.ItemId)] = true end
                elseif type(v) == "string" then
                    aqIds[v] = true
                end
            end
        end
    end)
    return aqIds
end

local protectedRarities = {
    ["Exotic"] = true, ["Secret"] = true, ["Limited"] = true,
    ["Special"] = true, ["Relic"] = true, ["Mythical"] = true
}

local function shouldKeepFish(item, fishData)
    if not item or not fishData then return false end
    if Config.KeepRareFish and protectedRarities[tostring(fishData.Rarity)] then
        return true
    end
    if Config.KeepMutatedFish and item.sub then
        if item.sub.Mutation or item.sub.Shiny or item.sub.Sparkling then
            return true
        end
    end
    return false
end

task.spawn(function()
    while true do
        task.wait(3)
        if Config.AutoFavouriteRare then
            pcall(function()
                local DataController = require(ReplicatedStorage.client.legacyControllers.DataController)
                local fishing = require(ReplicatedStorage.shared.modules.fishing)
                local fishLib = require(ReplicatedStorage.shared.modules.library.fish)
                local Net = require(ReplicatedStorage.packages.Net)
                local favEv = Net and Net:RemoteEvent("Backpack/Favourite")
                local inv = DataController and DataController.InventoryReplicator and DataController.InventoryReplicator:TryIndex({"Inventory"})
                if favEv and type(inv) == "table" and fishLib then
                    for id, item in pairs(inv) do
                        if type(item) == "table" and item.name and fishLib[item.name] then
                            local fav = item.sub and (item.sub.Favourite or item.sub.Favourited or item.sub.favourite)
                            if not fav then
                                local rar = tostring(fishLib[item.name].Rarity or "")
                                local isRare = (rar == "Exotic" or rar == "Secret" or rar == "Limited" or rar == "Special")
                                local isHighVal = false
                                if not isRare and fishing then
                                    local ok, v = pcall(function() return fishing:SellFish(LocalPlayer, item, true) end)
                                    if ok and type(v) == "number" and v >= 50000 then
                                        isHighVal = true
                                    end
                                end
                                if isRare or isHighVal then
                                    favEv:FireServer(id, true)
                                    task.wait(0.08)
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

local function getInventorySellValue()
    local total = 0
    local computed = false
    pcall(function()
        local DataController = require(ReplicatedStorage.client.legacyControllers.DataController)
        local fishing = require(ReplicatedStorage.shared.modules.fishing)
        local fishLib = require(ReplicatedStorage.shared.modules.library.fish)
        local invRep = DataController and DataController.InventoryReplicator
        local inv = invRep and invRep:TryIndex({"Inventory"})
        local aqIds = getAquariumFishIds()
        if type(inv) == "table" and fishing and fishLib then
            for id, item in pairs(inv) do
                if type(item) == "table" and item.name and fishLib[item.name] and not aqIds[tostring(id)] and not shouldKeepFish(item, fishLib[item.name]) then
                    local fav = item.sub and (item.sub.Favourite or item.sub.Favourited or item.sub.favourite)
                    if not fav then
                        local ok, unitVal = pcall(function()
                            return fishing:SellFish(LocalPlayer, item, true)
                        end)
                        if ok and type(unitVal) == "number" and unitVal > 0 then
                            local stack = (item.sub and tonumber(item.sub.Stack)) or 1
                            total = total + (unitVal * stack)
                        end
                    end
                end
            end
            computed = true
        end
    end)
    if computed then
        return math.floor(total)
    end
    local val = 0
    pcall(function()
        local events = ReplicatedStorage:FindFirstChild("events")
        local preview = events and events:FindFirstChild("PreviewSellAll")
        if preview and preview:IsA("RemoteFunction") then
            local res = preview:InvokeServer(false)
            if type(res) == "number" then
                val = res
            end
        end
    end)
    return val
end

local function formatComma(n)
    return tostring(math.floor(tonumber(n) or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function updateBackpackValueLabel()
    pcall(function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local bp = pg and pg:FindFirstChild("backpack")
        local inv = bp and bp:FindFirstChild("inventory")
        local topbar = inv and inv:FindFirstChild("Topbar")
        local lbl = topbar and topbar:FindFirstChild("Label")
        if lbl and lbl:IsA("TextLabel") then
            local baseText = (lbl.Text or ""):gsub("%s*|%s*[%d,]+%s*C%$$", "")
            local val = getInventorySellValue()
            lbl.Text = baseText .. " | " .. formatComma(val) .. " C$"
        end
    end)
end

task.spawn(function()
    while true do
        task.wait(2.5)
        pcall(function()
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            local bp = pg and pg:FindFirstChild("backpack")
            if bp and bp.Enabled then
                updateBackpackValueLabel()
            end
        end)
    end
end)

local function executeAutoSell()
    local sold = false
    pcall(function()
        local events = ReplicatedStorage:FindFirstChild("events")
        if not events then return end

        local function tryInvoke(remote, ...)
            if not remote then return false end
            local args = { ... }
            if remote:IsA("RemoteFunction") then
                local ok, res = pcall(function() return remote:InvokeServer(table.unpack(args)) end)
                return ok and res ~= false and res ~= nil
            elseif remote:IsA("RemoteEvent") then
                remote:FireServer(table.unpack(args))
                return true
            end
            return false
        end

        -- 1. Bulk sell via Sell Anywhere or SellAll (note: game filter may skip high-rarity fish)
        if tryInvoke(events:FindFirstChild("selleverything")) then
            sold = true
        elseif tryInvoke(events:FindFirstChild("SellAll") or events:FindFirstChild("sell_all")) then
            sold = true
        end

        -- 2. Sell remaining expensive/high-rarity non-favourited, non-aquarium fish individually via events.Sell
        local sellSingle = events:FindFirstChild("Sell")
        local DataController = require(ReplicatedStorage.client.legacyControllers.DataController)
        local fishLib = require(ReplicatedStorage.shared.modules.library.fish)
        local inv = DataController and DataController.InventoryReplicator and DataController.InventoryReplicator:TryIndex({"Inventory"})
        local aqIds = getAquariumFishIds()

        local toSell = {}
        if type(inv) == "table" and fishLib then
            for id, item in pairs(inv) do
                if type(item) == "table" and item.name and fishLib[item.name] and not aqIds[tostring(id)] and not shouldKeepFish(item, fishLib[item.name]) then
                    local fav = item.sub and (item.sub.Favourite or item.sub.Favourited or item.sub.favourite)
                    if not fav then
                        table.insert(toSell, { id = id, item = item })
                    end
                end
            end
        end

        if #toSell > 0 and sellSingle then
            local hrp = getHRP()
            local prevCF = hrp and hrp.CFrame
            local blinked = false
            local firstOk = tryInvoke(sellSingle, toSell[1].id)
            if not firstOk and hrp then
                local merchant = Workspace:FindFirstChild("world")
                    and Workspace.world:FindFirstChild("npcs")
                    and Workspace.world.npcs:FindFirstChild("Merchants")
                    and Workspace.world.npcs.Merchants:FindFirstChild("Marc Merchant")
                local targetCF = (merchant and merchant:GetPivot() * CFrame.new(0, 0, 3)) or CFrame.new(466, 151, 224)
                hrp.CFrame = targetCF
                task.wait(0.15)
                blinked = true
                if tryInvoke(sellSingle, toSell[1].id) then
                    sold = true
                end
            elseif firstOk then
                sold = true
            end

            for i = 2, #toSell do
                if tryInvoke(sellSingle, toSell[i].id) then
                    sold = true
                end
                if i % 8 == 0 then task.wait(0.05) end
            end

            if blinked and prevCF and hrp and hrp.Parent then
                task.wait(0.05)
                hrp.CFrame = prevCF
            end
        end
    end)
    return sold
end

local function executeSellHeldFish()
    local sold, msg = false, "Hold a fish first"
    pcall(function()
        local events = ReplicatedStorage:FindFirstChild("events")
        local sellSingle = events and events:FindFirstChild("Sell")
        local InventoryController = require(ReplicatedStorage.client.legacyControllers.InventoryController)
        local fishLib = require(ReplicatedStorage.shared.modules.library.fish)

        local heldId = InventoryController and InventoryController.EquippedItemId
        local heldItem = InventoryController and InventoryController.EquippedItem
        if not heldId and LocalPlayer.Character then
            local tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
            local link = tool and tool:FindFirstChild("link")
            if link and link:IsA("StringValue") then
                heldId = link.Value
            end
        end

        if not heldId then
            msg = "Hold a fish first"
            return
        end
        if heldItem and heldItem.name and fishLib and not fishLib[heldItem.name] then
            msg = "Held item is not a fish"
            return
        end
        if not sellSingle then
            msg = "Sell remote unavailable"
            return
        end

        local function trySell()
            if sellSingle:IsA("RemoteFunction") then
                local ok, res = pcall(function() return sellSingle:InvokeServer(heldId) end)
                return ok and res ~= false and res ~= nil
            elseif sellSingle:IsA("RemoteEvent") then
                sellSingle:FireServer(heldId)
                return true
            end
            return false
        end

        if trySell() then
            sold = true
            msg = "Sold " .. tostring(heldItem and heldItem.name or "held fish")
            return
        end

        local hrp = getHRP()
        if hrp then
            local prevCF = hrp.CFrame
            local merchant = Workspace:FindFirstChild("world")
                and Workspace.world:FindFirstChild("npcs")
                and Workspace.world.npcs:FindFirstChild("Merchants")
                and Workspace.world.npcs.Merchants:FindFirstChild("Marc Merchant")
            local targetCF = (merchant and merchant:GetPivot() * CFrame.new(0, 0, 3)) or CFrame.new(466, 151, 224)
            hrp.CFrame = targetCF
            task.wait(0.15)
            if trySell() then
                sold = true
                msg = "Sold " .. tostring(heldItem and heldItem.name or "held fish")
            else
                msg = "Could not sell held fish"
            end
            task.wait(0.05)
            if hrp and hrp.Parent then
                hrp.CFrame = prevCF
            end
        end
    end)
    return sold, msg
end

task.spawn(function()
    while true do
        task.wait(Config.AutoSellInterval or 60)
        if Config.AutoSell then
            executeAutoSell()
        end
    end
end)

--------------------------------------------------------------------------------
-- 7. MOVEMENT & ENVIRONMENT UTILITY
--------------------------------------------------------------------------------
local waterPlatform = nil

local function toggleWaterWalk(enable)
    pcall(function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if enable then
            if hum then
                hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
                if hum:GetState() == Enum.HumanoidStateType.Swimming then
                    hum:ChangeState(Enum.HumanoidStateType.Running)
                end
            end
            if not waterPlatform then
                waterPlatform = Instance.new("Part")
                waterPlatform.Name = "UnknownWaterPlatform"
                waterPlatform.Size = Vector3.new(3.5, 0.6, 3.5)
                waterPlatform.Anchored = true
                waterPlatform.CanCollide = true
                waterPlatform.CanQuery = false
                waterPlatform.CanTouch = false
                waterPlatform.Transparency = 1
                waterPlatform.Parent = Workspace
            end
        else
            if hum then
                hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
            end
            if waterPlatform then
                waterPlatform:Destroy()
                waterPlatform = nil
            end
        end
    end)
end

local savedLighting = {
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    GlobalShadows = Lighting.GlobalShadows,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart
}
local savedAtmospheres = {}

local frozenPos = nil
local freezeBP = nil
local freezeBG = nil

local function setFreezeCharacter(enable)
    pcall(function()
        if freezeBP then pcall(function() freezeBP:Destroy() end); freezeBP = nil end
        if freezeBG then pcall(function() freezeBG:Destroy() end); freezeBG = nil end
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        root.Anchored = false
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if enable then
            frozenPos = root.CFrame
            freezeBP = Instance.new("BodyPosition")
            freezeBP.Name = "UHFreezeBP"
            freezeBP.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            freezeBP.P = 5e4
            freezeBP.D = 1e3
            freezeBP.Position = root.Position
            freezeBP.Parent = root

            freezeBG = Instance.new("BodyGyro")
            freezeBG.Name = "UHFreezeBG"
            freezeBG.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
            freezeBG.P = 5e4
            freezeBG.D = 1e3
            freezeBG.CFrame = root.CFrame
            freezeBG.Parent = root
        else
            frozenPos = nil
        end
    end)
end

RunService.Heartbeat:Connect(function()
    if Config.FreezeCharacter and frozenPos then
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then
            if root.Anchored then root.Anchored = false end
            if (root.Position - frozenPos.Position).Magnitude > 1.5 then
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = frozenPos
            end
        end
    end
end)

LocalPlayer.CharacterAdded:Connect(function(char)
    if Config.FreezeCharacter then
        local root = char:WaitForChild("HumanoidRootPart", 5)
        if root then
            task.wait(0.2)
            setFreezeCharacter(true)
        end
    end
end)

local function setFullbright(enable)
    pcall(function()
        if enable then
            savedLighting.Brightness = Lighting.Brightness
            savedLighting.ClockTime = Lighting.ClockTime
            savedLighting.GlobalShadows = Lighting.GlobalShadows
            savedLighting.OutdoorAmbient = Lighting.OutdoorAmbient
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.GlobalShadows = false
            Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        else
            Lighting.Brightness = savedLighting.Brightness
            Lighting.ClockTime = savedLighting.ClockTime
            Lighting.GlobalShadows = savedLighting.GlobalShadows
            Lighting.OutdoorAmbient = savedLighting.OutdoorAmbient
        end
    end)
end

local function setRemoveFog(enable)
    pcall(function()
        if enable then
            savedLighting.FogEnd = Lighting.FogEnd
            savedLighting.FogStart = Lighting.FogStart
            Lighting.FogStart = 100000
            Lighting.FogEnd = 100000
            for _, inst in ipairs(Lighting:GetChildren()) do
                if inst:IsA("Atmosphere") then
                    if savedAtmospheres[inst] == nil then
                        savedAtmospheres[inst] = inst.Density
                    end
                    inst.Density = 0
                end
            end
        else
            Lighting.FogStart = savedLighting.FogStart
            Lighting.FogEnd = savedLighting.FogEnd
            for inst, dens in pairs(savedAtmospheres) do
                if inst and inst.Parent then
                    inst.Density = dens
                end
            end
            table.clear(savedAtmospheres)
        end
    end)
end

RunService.RenderStepped:Connect(function()
    pcall(function()
        if Config.WalkOnWater and waterPlatform then
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
                if hum:GetState() == Enum.HumanoidStateType.Swimming then
                    hum:ChangeState(Enum.HumanoidStateType.Running)
                end
            end
            if root then
                local wp = RaycastParams.new()
                wp.FilterType = Enum.RaycastFilterType.Exclude
                wp.FilterDescendantsInstances = { char, waterPlatform, Workspace:FindFirstChild("zones") }
                wp.IgnoreWater = false
                local waterY = nil
                local hit = Workspace:Raycast(root.Position + Vector3.new(0, 18, 0), Vector3.new(0, -45, 0), wp)
                if hit and hit.Material == Enum.Material.Water then
                    waterY = hit.Position.Y
                else
                    local seaHit = Workspace:Raycast(Vector3.new(root.Position.X, 136, root.Position.Z), Vector3.new(0, -20, 0), wp)
                    if seaHit and seaHit.Material == Enum.Material.Water then
                        waterY = seaHit.Position.Y
                    end
                end
                if waterY then
                    waterPlatform.Position = Vector3.new(root.Position.X, waterY + 0.9, root.Position.Z)
                else
                    waterPlatform.Position = Vector3.new(root.Position.X, -500, root.Position.Z)
                end
                local tool = char:FindFirstChildOfClass("Tool")
                local bobber = tool and tool:FindFirstChild("bobber")
                if bobber and bobber:IsA("BasePart") and not bobber:FindFirstChild("UHNoCol") then
                    local nc = Instance.new("NoCollisionConstraint")
                    nc.Name = "UHNoCol"
                    nc.Part0 = waterPlatform
                    nc.Part1 = bobber
                    nc.Parent = bobber
                end
            end
        end

        if Config.Fullbright then
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.GlobalShadows = false
            Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        end

        if Config.RemoveFog then
            Lighting.FogStart = 100000
            Lighting.FogEnd = 100000
        end

        if Config.InfiniteOxygen then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("Oxygen") then
                char.Oxygen.Value = 100
            end
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            if pg then
                local lo = pg:FindFirstChild("LowOxygen")
                if lo and lo.Enabled then
                    lo.Enabled = false
                end
            end
        end
    end)
end)

--------------------------------------------------------------------------------
-- 8.5. VISUALS, SPECIAL FISH ZONE RADAR & ESP ENGINE (gethui(), Zero Detection)
--------------------------------------------------------------------------------
local function getGuiRoot()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    return CoreGui
end

local genericFishingZones = {
    ["ocean"] = true, ["deep ocean"] = true, ["pond"] = true, ["river"] = true,
    ["moosewood"] = true, ["roslit"] = true, ["sunstone"] = true, ["snowcap"] = true,
    ["terrapin"] = true, ["mushgrove"] = true
}

local radarGuiNames = { ["radar1"] = true, ["radar1Circular"] = true, ["radar2"] = true, ["radar2Circular"] = true }

local function setNativeFishRadar(enable)
    pcall(function()
        local function toggleIn(obj)
            if not obj then return end
            for _, ch in ipairs(obj:GetChildren()) do
                if radarGuiNames[ch.Name] and (ch:IsA("BillboardGui") or ch:IsA("SurfaceGui")) then
                    ch.Enabled = enable
                end
            end
        end

        for _, obj in ipairs(CollectionService:GetTagged("abundance")) do
            toggleIn(obj)
        end
        local zones = Workspace:FindFirstChild("zones")
        local fZones = zones and zones:FindFirstChild("fishing")
        if fZones then
            for _, obj in ipairs(fZones:GetChildren()) do
                toggleIn(obj)
            end
        end
        local act = Workspace:FindFirstChild("active")
        if act then
            for _, obj in ipairs(act:GetChildren()) do
                toggleIn(obj)
            end
        end
    end)
end

local function collectAllFishingZones()
    local found = {}
    local seen = {}
    local lpRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

    local function scanContainer(container)
        if not container then return end
        for _, obj in ipairs(container:GetChildren()) do
            if (obj:IsA("BasePart") or obj:IsA("Model")) and not seen[obj] then
                seen[obj] = true
                local rawName = obj.Name or "Zone"
                local abundance = obj:GetAttribute("Abundance") or (obj:FindFirstChild("Abundance") and obj.Abundance.Value)
                local fishName = obj:GetAttribute("FishName")
                local pos = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
                local dist = lpRoot and math.floor((pos - lpRoot.Position).Magnitude) or 0
                local tag = fishName or abundance
                local label = tag and (rawName .. " - " .. tostring(tag)) or rawName
                table.insert(found, {
                    Obj = obj,
                    Name = label,
                    Pos = pos,
                    Dist = dist
                })
            end
        end
    end

    local zones = Workspace:FindFirstChild("zones")
    scanContainer(zones and zones:FindFirstChild("fishing"))
    scanContainer(Workspace:FindFirstChild("active"))
    table.sort(found, function(a, b) return a.Dist < b.Dist end)
    return found
end

local radarGui = nil
local radarRows = nil

local function setRadarHUD(enable)
    if not enable then
        if radarGui then
            pcall(function() radarGui:Destroy() end)
            radarGui = nil
            radarRows = nil
        end
        return
    end
    if radarGui and radarGui.Parent then return end

    radarGui = Instance.new("ScreenGui")
    radarGui.Name = "UHFishRadarHUD"
    radarGui.ResetOnSpawn = false
    radarGui.IgnoreGuiInset = true
    radarGui.Parent = getGuiRoot()

    local frame = Instance.new("Frame")
    frame.Name = "Panel"
    frame.Size = UDim2.new(0, 260, 0, 220)
    frame.Position = UDim2.new(1, -276, 0, 90)
    frame.BackgroundColor3 = Color3.fromRGB(13, 16, 23)
    frame.BackgroundTransparency = 0.14
    frame.BorderSizePixel = 0
    frame.Parent = radarGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = frame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(70, 195, 220)
    stroke.Thickness = 1.2
    stroke.Transparency = 0.35
    stroke.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -16, 0, 28)
    title.Position = UDim2.new(0, 10, 0, 4)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.Text = "Fish Radar"
    title.TextColor3 = Color3.fromRGB(235, 244, 255)
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = frame

    radarRows = Instance.new("ScrollingFrame")
    radarRows.Size = UDim2.new(1, -16, 1, -38)
    radarRows.Position = UDim2.new(0, 8, 0, 32)
    radarRows.BackgroundTransparency = 1
    radarRows.BorderSizePixel = 0
    radarRows.ScrollBarThickness = 3
    radarRows.AutomaticCanvasSize = Enum.AutomaticSize.Y
    radarRows.Parent = frame

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.Parent = radarRows
end

local function updateRadarHUD(zonesList)
    if not Config.RadarHUD then return end
    if not radarRows or not radarRows.Parent then
        setRadarHUD(true)
    end
    if not radarRows then return end

    for _, ch in ipairs(radarRows:GetChildren()) do
        if ch:IsA("Frame") or ch:IsA("TextLabel") then
            ch:Destroy()
        end
    end

    if #zonesList == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 24)
        empty.BackgroundTransparency = 1
        empty.Font = Enum.Font.Gotham
        empty.Text = "No active fish zones"
        empty.TextColor3 = Color3.fromRGB(150, 165, 185)
        empty.TextSize = 11
        empty.Parent = radarRows
        return
    end

    for i = 1, math.min(10, #zonesList) do
        local z = zonesList[i]
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 24)
        row.BackgroundColor3 = Color3.fromRGB(22, 27, 38)
        row.BackgroundTransparency = 0.25
        row.BorderSizePixel = 0
        row.Parent = radarRows
        local rc = Instance.new("UICorner")
        rc.CornerRadius = UDim.new(0, 6)
        rc.Parent = row

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -50, 1, 0)
        lbl.Position = UDim2.new(0, 8, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamMedium
        lbl.Text = string.format("%s (%dm)", z.Name, z.Dist)
        lbl.TextColor3 = Color3.fromRGB(220, 234, 250)
        lbl.TextSize = 11
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row

        local tpBtn = Instance.new("TextButton")
        tpBtn.Size = UDim2.new(0, 38, 0, 18)
        tpBtn.Position = UDim2.new(1, -42, 0.5, -9)
        tpBtn.BackgroundColor3 = Color3.fromRGB(50, 155, 180)
        tpBtn.BorderSizePixel = 0
        tpBtn.Font = Enum.Font.GothamBold
        tpBtn.Text = "TP"
        tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        tpBtn.TextSize = 10
        tpBtn.Parent = row
        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 5)
        bc.Parent = tpBtn
        tpBtn.MouseButton1Click:Connect(function()
            if z.Pos then
                safeTeleport(z.Pos + Vector3.new(0, 5, 0))
            end
        end)
    end
end

local function refreshAllVisuals()
    setNativeFishRadar(Config.ZoneRadar == true)
    if Config.RadarHUD then
        updateRadarHUD(collectAllFishingZones())
    end

    if not UnknownESP then return end

    UnknownESP.Clear("Players")
    if Config.PlayerESP then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local adornee = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChildWhichIsA("BasePart") or p.Character
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                local piv = p.Character:GetPivot().Position
                if adornee and (piv.Magnitude > 25 or p.Character:FindFirstChild("HumanoidRootPart")) then
                    UnknownESP.Add("Players", adornee, {
                        Text = p.Name,
                        Color = Color3.fromRGB(85, 200, 255),
                        Health = hum and hum.Health or nil,
                        MaxHealth = hum and hum.MaxHealth or nil,
                        Highlight = true,
                        Model = p.Character,
                        MaxDist = 15000
                    })
                end
            end
        end
    end

    UnknownESP.Clear("Chests")
    if Config.ChestESP then
        local containers = { Workspace:FindFirstChild("active"), Workspace:FindFirstChild("world"), Workspace }
        local seenChest = {}
        for _, c in ipairs(containers) do
            if c then
                for _, obj in ipairs(c:GetChildren()) do
                    if (obj:IsA("Model") or obj:IsA("BasePart")) and not seenChest[obj] then
                        local low = string.lower(obj.Name)
                        if string.find(low, "chest", 1, true) or string.find(low, "meteor", 1, true) or string.find(low, "sunken", 1, true) then
                            seenChest[obj] = true
                            local ad = obj:IsA("BasePart") and obj or (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart"))
                            if ad then
                                UnknownESP.Add("Chests", ad, {
                                    Text = obj.Name,
                                    Color = Color3.fromRGB(115, 240, 175),
                                    Highlight = true,
                                    Model = obj,
                                    MaxDist = 15000
                                })
                            end
                        end
                    end
                end
            end
        end
    end

    UnknownESP.Clear("NPCs")
    if Config.NpcESP then
        local w = Workspace:FindFirstChild("world")
        local npcs = w and w:FindFirstChild("npcs")
        if npcs then
            for _, obj in ipairs(npcs:GetDescendants()) do
                if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
                    local ad = obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart")
                    if ad then
                        UnknownESP.Add("NPCs", ad, {
                            Text = obj.Name,
                            Color = Color3.fromRGB(255, 210, 105),
                            MaxDist = 2500
                        })
                    end
                end
            end
        end
    end
end

-- Movement Engine: Fly, Noclip & WalkSpeed
local UserInputService = game:GetService("UserInputService")
local flyBV = nil
local flyBG = nil

local function stopFly()
    if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = false end
end

local boatFlyBV = nil
local boatFlyBG = nil
local savedBoatConstraints = {}
local function stopBoatFly()
    if boatFlyBV then pcall(function() boatFlyBV:Destroy() end); boatFlyBV = nil end
    if boatFlyBG then pcall(function() boatFlyBG:Destroy() end); boatFlyBG = nil end
    for inst, wasEnabled in pairs(savedBoatConstraints) do
        pcall(function()
            if inst and inst.Parent then inst.Enabled = wasEnabled end
        end)
    end
    table.clear(savedBoatConstraints)
end

local function getOwnedBoat()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum and hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
        local m = hum.SeatPart:FindFirstAncestorOfClass("Model")
        if m then return m end
    end
    local boats = Workspace:FindFirstChild("active") and Workspace.active:FindFirstChild("boats")
    if boats then
        local mine = boats:FindFirstChild(LocalPlayer.Name)
        if mine then return mine end
        for _, b in ipairs(boats:GetChildren()) do
            if b:GetAttribute("Owner") == LocalPlayer.Name or (b:FindFirstChild("Owner") and tostring(b.Owner.Value) == LocalPlayer.Name) then
                return b
            end
        end
    end
    return nil
end

local function setNoclip(enable)
    local char = LocalPlayer.Character
    if not char then return end
    if not enable then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and (p.Name == "HumanoidRootPart" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso") then
                p.CanCollide = true
            end
        end
    end
end

RunService.Stepped:Connect(function()
    if Config.Noclip then
        local char = LocalPlayer.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    p.CanCollide = false
                end
            end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if Config.WalkSpeedEnabled and hum then
        hum.WalkSpeed = Config.WalkSpeed or 16
    end
    if Config.BoatSpeedEnabled then
        pcall(function()
            local bp = require(ReplicatedStorage.client.legacyControllers.BoatController.BoatPhysics)
            if bp and bp.currentBoatData then
                if not bp.currentBoatData._uhOrigMaxSpeed then
                    bp.currentBoatData._uhOrigMaxSpeed = bp.currentBoatData.MaxSpeed
                end
                bp.currentBoatData.MaxSpeed = Config.BoatSpeed or 60
            end
            local boats = Workspace:FindFirstChild("active") and Workspace.active:FindFirstChild("boats")
            local boat = (boats and boats:FindFirstChild(LocalPlayer.Name))
                or (hum and hum.SeatPart and hum.SeatPart:FindFirstAncestorOfClass("Model"))
            if boat then
                local seat = boat:FindFirstChildWhichIsA("VehicleSeat", true)
                if seat then
                    if not seat:GetAttribute("UHOrigMaxSpeed") then
                        seat:SetAttribute("UHOrigMaxSpeed", seat.MaxSpeed)
                    end
                    seat.MaxSpeed = Config.BoatSpeed or 60
                end
            end
        end)
    end
    if Config.Fly and root and hum then
        if not flyBV or flyBV.Parent ~= root then
            stopFly()
            flyBV = Instance.new("BodyVelocity")
            flyBV.MaxForce = Vector3.new(9e4, 9e4, 9e4)
            flyBV.Velocity = Vector3.zero
            flyBV.Parent = root
            flyBG = Instance.new("BodyGyro")
            flyBG.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
            flyBG.P = 9e4
            flyBG.Parent = root
        end
        hum.PlatformStand = true
        local cam = Workspace.CurrentCamera
        local move = Vector3.zero
        if cam then
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0, 1, 0) end
            flyBG.CFrame = cam.CFrame
        end
        flyBV.Velocity = (move.Magnitude > 0 and move.Unit or Vector3.zero) * (Config.FlySpeed or 60)
    elseif flyBV then
        stopFly()
    end

    local boatSeat = hum and hum.SeatPart
    if Config.FlyBoat and boatSeat and boatSeat:IsA("VehicleSeat") then
        local boat = boatSeat:FindFirstAncestorOfClass("Model")
        local base = boat and (boat:FindFirstChild("Base") or boat.PrimaryPart or boatSeat)
        if base then
            for _, cname in ipairs({"PlaneConstraint", "FlightMotor", "MoveResist", "Motor", "Align", "Steer", "SimpleSteer"}) do
                local c = boat:FindFirstChild(cname, true)
                if c and (c:IsA("Constraint") or c:IsA("PlaneConstraint") or c:IsA("LinearVelocity") or c:IsA("AngularVelocity") or c:IsA("AlignOrientation")) then
                    if savedBoatConstraints[c] == nil then
                        savedBoatConstraints[c] = c.Enabled
                    end
                    if c.Enabled then c.Enabled = false end
                end
            end
            if not boatFlyBV or boatFlyBV.Parent ~= base then
                if boatFlyBV then pcall(function() boatFlyBV:Destroy() end) end
                if boatFlyBG then pcall(function() boatFlyBG:Destroy() end) end
                boatFlyBV = Instance.new("BodyVelocity")
                boatFlyBV.Name = "UH_BoatFlyBV"
                boatFlyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
                boatFlyBV.Velocity = Vector3.zero
                boatFlyBV.Parent = base
                boatFlyBG = Instance.new("BodyGyro")
                boatFlyBG.Name = "UH_BoatFlyBG"
                boatFlyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
                boatFlyBG.P = 9e4
                boatFlyBG.Parent = base
            end
            local cam = Workspace.CurrentCamera
            local bmove = Vector3.zero
            if cam then
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then bmove = bmove + cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then bmove = bmove - cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then bmove = bmove - cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then bmove = bmove + cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                    bmove = bmove + Vector3.new(0, 1, 0)
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
                    bmove = bmove - Vector3.new(0, 1, 0)
                end
                boatFlyBG.CFrame = cam.CFrame
            end
            boatFlyBV.Velocity = (bmove.Magnitude > 0 and bmove.Unit or Vector3.zero) * (Config.FlyBoatSpeed or 120)
        end
    elseif boatFlyBV then
        stopBoatFly()
    end
end)

task.spawn(function()
    while true do
        task.wait(1.5)
        if Config.PlayerESP or Config.ZoneRadar or Config.RadarHUD or Config.ChestESP or Config.NpcESP then
            pcall(refreshAllVisuals)
        end
    end
end)

--------------------------------------------------------------------------------
-- 8. SHOP REGISTRIES & REMOTE PURCHASING ENGINE
--------------------------------------------------------------------------------
local function formatPrice(num)
    local formatted = tostring(num):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return formatted .. " C$"
end

local RodRegistry = {
    { Name = "Flimsy Rod", Price = 0, Pos = Vector3.new(471, 148, 229) },
    { Name = "Training Rod", Price = 300, Pos = Vector3.new(457, 148, 230) },
    { Name = "Plastic Rod", Price = 750, Pos = Vector3.new(454, 148, 229) },
    { Name = "Pool Noodle Rod", Price = 1000, Pos = Vector3.new(465, 148, 230) },
    { Name = "Carbon Rod", Price = 2000, Pos = Vector3.new(454, 150, 225) },
    { Name = "Decayed Rod", Price = 2000, Pos = Vector3.new(-2624, -274, -2444) },
    { Name = "Stone Rod", Price = 2000, Pos = Vector3.new(5942, 327, 338) },
    { Name = "Long Rod", Price = 3000, Pos = Vector3.new(485, 171, 145) },
    { Name = "Fast Rod", Price = 4000, Pos = Vector3.new(447, 148, 220) },
    { Name = "Lucky Rod", Price = 4500, Pos = Vector3.new(446, 148, 222) },
    { Name = "Steady Rod", Price = 7000, Pos = Vector3.new(-1480, 135, 680) },
    { Name = "Firefly Rod", Price = 9500, Pos = Vector3.new(2697, 164, -757) },
    { Name = "Fortune Rod", Price = 11000, Pos = Vector3.new(-1460, 149, 701) },
    { Name = "Frog Rod", Price = 12000, Pos = Vector3.new(2697, 164, -757) },
    { Name = "Rapid Rod", Price = 12000, Pos = Vector3.new(-1460, 149, 701) },
    { Name = "Magnet Rod", Price = 15000, Pos = Vector3.new(57, 149, 1939) },
    { Name = "Wildflower Rod", Price = 40000, Pos = Vector3.new(57, 149, 1939) },
    { Name = "Nocturnal Rod", Price = 15000, Pos = Vector3.new(-46, -718, 1403) },
    { Name = "Reinforced Rod", Price = 20000, Pos = Vector3.new(-947, -567, -1319) },
    { Name = "Merchant Rod", Price = 20000, Pos = Vector3.new(466, 151, 224) },
    { Name = "Arctic Rod", Price = 25000, Pos = Vector3.new(19902, 323, 5292) },
    { Name = "Coral Rod", Price = 30000, Pos = Vector3.new(2493, -1033, 843) },
    { Name = "Avalanche Rod", Price = 35000, Pos = Vector3.new(21606, 478, 3996) },
    { Name = "Crystalized Rod", Price = 35000, Pos = Vector3.new(19902, 323, 5292) },
    { Name = "Artisan Rod", Price = 40000, Pos = Vector3.new(-1460, 149, 701) },
    { Name = "Boreal Rod", Price = 42000, Pos = Vector3.new(21606, 478, 3996) },
    { Name = "Carrot Rod", Price = 45000, Pos = Vector3.new(3709, -1081, -1095) },
    { Name = "Midas Rod", Price = 55000, Pos = Vector3.new(466, 151, 224) },
    { Name = "Ice Warpers Rod", Price = 65000, Pos = Vector3.new(21606, 478, 3996) },
    { Name = "Aurora Rod", Price = 70000, Pos = Vector3.new(-1788, -119, -3385) },
    { Name = "Brine-Infused Rod", Price = 75000, Pos = Vector3.new(-1788, -119, -3385) },
    { Name = "Champions Rod", Price = 90000, Pos = Vector3.new(466, 151, 224) },
    { Name = "Mythical Rod", Price = 90000, Pos = Vector3.new(466, 151, 224) },
    { Name = "Kings Rod", Price = 100000, Pos = Vector3.new(1300, -805, -250) },
    { Name = "Trident Rod", Price = 150000, Pos = Vector3.new(-1482, -214, -2219) },
    { Name = "Volcanic Rod", Price = 150000, Pos = Vector3.new(-2645, -2277, 817) },
    { Name = "Fallen Rod", Price = 175000, Pos = Vector3.new(3692, -1092, 950) },
    { Name = "Free Spirit Rod", Price = 200000, Pos = Vector3.new(-478, -808, -139) },
    { Name = "Poseidon Rod", Price = 450000, Pos = Vector3.new(-4026, -539, 899) },
    { Name = "Depthseeker Rod", Price = 40000, Pos = Vector3.new(-4006, -694, 1012) },
    { Name = "Tempest Rod", Price = 100000, Pos = Vector3.new(-4006, -694, 1012) },
    { Name = "Kraken Rod", Price = 950000, Pos = Vector3.new(-4006, -694, 1012) },
    { Name = "Zeus Rod", Price = 500000, Pos = Vector3.new(-4308, -621, 2716) },
    { Name = "Heaven's Rod", Price = 800000, Pos = Vector3.new(19983, 1169, 5523) },
    { Name = "Rod Of The Depths", Price = 750000, Pos = Vector3.new(999, -749, 1307) },
    { Name = "Rod Of The Zenith", Price = 700000, Pos = Vector3.new(-12933, -11005, 108) },
    { Name = "Moonlit Rod", Price = 150000, Pos = Vector3.new(-2921, -971, 6038) }
}

local TotemRegistry = {
    { Name = "Enchant Relic", Price = 11000, Pos = Vector3.new(-947, -567, -1319) },
    { Name = "Clearcast Totem", Price = 1000, Pos = Vector3.new(701, 250, 304) },
    { Name = "Sundial Totem", Price = 2000, Pos = Vector3.new(-1145, 135, -1075) },
    { Name = "Windset Totem", Price = 2000, Pos = Vector3.new(2840, 178, 2700) },
    { Name = "Tempest Totem", Price = 2000, Pos = Vector3.new(-190, 155, 1960) },
    { Name = "Smokescreen Totem", Price = 2000, Pos = Vector3.new(2697, 164, -757) },
    { Name = "Meteor Totem", Price = 75000, Pos = Vector3.new(-1685, 338, 439) },
    { Name = "Avalanche Totem", Price = 150000, Pos = Vector3.new(21606, 478, 3996) },
    { Name = "Blizzard Totem", Price = 150000, Pos = Vector3.new(21606, 478, 3996) },
    { Name = "Poseidon Wrath Totem", Price = 150000, Pos = Vector3.new(-4026, -539, 899) },
    { Name = "Zeus Storm Totem", Price = 150000, Pos = Vector3.new(-4308, -621, 2716) },
    { Name = "Eclipse Totem", Price = 200000, Pos = Vector3.new(-46, -718, 1403) },
    { Name = "Aurora Totem", Price = 500000, Pos = Vector3.new(-1788, -119, -3385) },
    { Name = "Blue Moon Totem", Price = 1200000, Pos = Vector3.new(2716, 117, 2538) },
    { Name = "Dripstone Collapse Totem", Price = 7500000, Pos = Vector3.new(-1482, -214, -2219) }
}

local GearRegistry = {
    { Name = "Basic Oxygen Tank", Price = 1000, Pos = Vector3.new(369, 132, 249) },
    { Name = "Basic Diving Gear", Price = 3000, Pos = Vector3.new(369, 132, 249) },
    { Name = "Beginner Oxygen Tank", Price = 3500, Pos = Vector3.new(369, 132, 249) },
    { Name = "Flippers", Price = 9000, Pos = Vector3.new(369, 132, 249) },
    { Name = "Intermediate Oxygen Tank", Price = 10000, Pos = Vector3.new(-1642, -182, -2843) },
    { Name = "Advanced Diving Gear", Price = 15000, Pos = Vector3.new(-1642, -182, -2843) },
    { Name = "Advanced Oxygen Tank", Price = 25000, Pos = Vector3.new(-1642, -182, -2843) },
    { Name = "Super Flippers", Price = 30000, Pos = Vector3.new(-1642, -182, -2843) },
    { Name = "Winter Cloak", Price = 7500, Pos = Vector3.new(21606, 478, 3996) },
    { Name = "Glimmerfin Suit Lvl 1", Price = 7500, Pos = Vector3.new(369, 132, 249) },
    { Name = "Glimmerfin Suit Lvl 2", Price = 7500, Pos = Vector3.new(369, 132, 249) },
    { Name = "Glimmerfin Suit Lvl 3", Price = 7500, Pos = Vector3.new(369, 132, 249) },
    { Name = "Dunehaven Wraps", Price = 40000, Pos = Vector3.new(-6544, 240, -1833) },
    { Name = "Scoria Armor", Price = 75000, Pos = Vector3.new(-5219, 391, -1520) },
    { Name = "Gas Mask", Price = 75000, Pos = Vector3.new(-1642, -182, -2843) }
}

local UtilityRegistry = {
    { Name = "Crab Cage", Price = 45, Pos = Vector3.new(475, 150, 230) },
    { Name = "GPS", Price = 100, Pos = Vector3.new(517, 149, 284) },
    { Name = "Glider", Price = 900, Pos = Vector3.new(-1460, 149, 701) },
    { Name = "Reinforced Crab Cage", Price = 1000, Pos = Vector3.new(-947, -567, -1319) },
    { Name = "Coral Crab Cage", Price = 1500, Pos = Vector3.new(-4006, -694, 1012) },
    { Name = "Relic Crab Cage", Price = 2000, Pos = Vector3.new(-947, -567, -1319) },
    { Name = "Pickaxe", Price = 5000, Pos = Vector3.new(-1460, 149, 701) },
    { Name = "Fish Radar", Price = 8000, Pos = Vector3.new(365, 134, 274) },
    { Name = "Advanced Glider", Price = 10000, Pos = Vector3.new(-1460, 149, 701) },
    { Name = "Golden Crab Cage", Price = 25000, Pos = Vector3.new(-46, -718, 1403) },
    { Name = "Tidebreaker", Price = 40000, Pos = Vector3.new(-1482, -214, -2219) },
    { Name = "Magic Mirror", Price = 50000, Pos = Vector3.new(-947, -567, -1319) },
    { Name = "Traveler's Whistle", Price = 25000, Pos = Vector3.new(466, 151, 224) }
}

local BaitRegistry = {
    { Name = "Krill", Price = 50, Pos = Vector3.new(380, 135, 230) },
    { Name = "Bait Crate", Price = 120, Pos = Vector3.new(470, 148, 230) },
    { Name = "Quality Bait Crate", Price = 350, Pos = Vector3.new(380, 135, 230) },
    { Name = "Coral Bait Crate", Price = 600, Pos = Vector3.new(-3550, 135, 450) },
    { Name = "Volcanic Bait Crate", Price = 1200, Pos = Vector3.new(-1900, 165, 300) },
    { Name = "Deep Bait Crate", Price = 1500, Pos = Vector3.new(-1650, -230, -2850) },
    { Name = "Magma Bait Crate", Price = 2000, Pos = Vector3.new(-1900, 165, 300) },
    { Name = "Obsidian-Bone", Price = 7500, Pos = Vector3.new(-1480, 135, 680) },
    { Name = "Whale Bait", Price = 25000, Pos = Vector3.new(380, 135, 230) },
    { Name = "Golden Shrimp Bait", Price = 50000, Pos = Vector3.new(-1650, -230, -2850) }
}

local BoatRegistry = {
    { Name = "Rowboat", Price = 400 },
    { Name = "Surfboard", Price = 1500 },
    { Name = "Giant Box of Chocolate", Price = 3500 },
    { Name = "Quack Cruiser", Price = 5000 },
    { Name = "Titan", Price = 5000 },
    { Name = "Bass Boat", Price = 6000 },
    { Name = "Hovercraft", Price = 7000 },
    { Name = "Speedboat", Price = 15000 },
    { Name = "Fishing Boat", Price = 20000 },
    { Name = "Pontoon", Price = 20000 },
    { Name = "Luxury Speedboat", Price = 20000 },
    { Name = "Pirate Ship", Price = 20000 },
    { Name = "Aquarium Boat", Price = 20000 },
    { Name = "Archaeological Boat", Price = 20000 },
    { Name = "Jetski", Price = 50000 },
    { Name = "Small Utility Boat", Price = 50000 },
    { Name = "The Pearl", Price = 50000 },
    { Name = "Medium Utility Boat", Price = 250000 },
    { Name = "Crew-ser", Price = 250000 },
    { Name = "Large Utility Boat", Price = 500000 },
    { Name = "Windsurfer Boast", Price = 1000000 },
    { Name = "Huge Utility Boat", Price = 1500000 },
    { Name = "Submarine", Price = 1500000 },
    { Name = "Cursed Rider", Price = 2000000 },
    { Name = "Airboat", Price = 5000000 }
}

-- Merge all live rods from ReplicatedStorage.shared.modules.library.rods & sort all shop registries by Price
local function findRandomRodOnMap()
    local w = Workspace:FindFirstChild("world")
    local containers = { w and w:FindFirstChild("interactables"), Workspace:FindFirstChild("active") }
    for _, c in ipairs(containers) do
        if c then
            for _, obj in ipairs(c:GetDescendants()) do
                local n = string.lower(obj.Name or "")
                if n == "random rod" then
                    local pos = obj:IsA("BasePart") and obj.Position or (obj:IsA("Model") and obj:GetPivot().Position)
                    if pos then
                        return true, pos, obj.Name
                    end
                end
            end
        end
    end
    return false, nil, nil
end

pcall(function()
    local rodsMod = ReplicatedStorage:FindFirstChild("shared")
        and ReplicatedStorage.shared:FindFirstChild("modules")
        and ReplicatedStorage.shared.modules:FindFirstChild("library")
        and ReplicatedStorage.shared.modules.library:FindFirstChild("rods")
    if not rodsMod then return end
    local ok, rodLib = pcall(require, rodsMod)
    if not ok or type(rodLib) ~= "table" then return end

    local existingByName = {}
    for _, entry in ipairs(RodRegistry) do
        existingByName[entry.Name] = entry
    end

    local zp = Workspace:FindFirstChild("zones") and Workspace.zones:FindFirstChild("player")
    local zpList = {}
    if zp then
        for _, zPart in ipairs(zp:GetChildren()) do
            if zPart:IsA("BasePart") and #zPart.Name >= 5 and zPart.Name ~= "Ocean" then
                table.insert(zpList, zPart)
            end
        end
        table.sort(zpList, function(a, b) return #a.Name > #b.Name end)
    end
    local merged = {}
    for name, r in pairs(rodLib) do
        if type(r) == "table" and not r.AdminOnly then
            local p = tonumber(r.Price)
            local isRandom = (tostring(name) == "Random Rod")
            local hasPrice = (p ~= nil and p < math.huge)
            local hasReq = (r.LevelRequirement or r.BestiaryRequirement or r.CrewRatingRequirement or r.Requirements or r.Hint)
            if (not r.Unpurchasable and hasPrice) or isRandom or (not r.Unpurchasable and hasReq) then
                local fromToSpawn = {
                    ["Moosewood"] = "Moosewood", ["Roslit"] = "Roslit", ["Roslit Volcano"] = "Roslit",
                    ["Sunstone"] = "Sunstone", ["Terrapin"] = "Terrapin", ["Snowcap"] = "Snowcap",
                    ["Ancient Isle"] = "AncientIsle", ["Forsaken Shores"] = "Forsaken Shores",
                    ["Desolate Deep"] = "DesolateDeep", ["The Depths"] = "The Depths",
                    ["Vertigo"] = "Vertigo", ["Atlantis"] = "Atlantis",
                    ["Glacial Grotto"] = "GlacialGrotto", ["Volcanic Vents"] = "Volcanic Vents",
                    ["Scoria Reach"] = "Scoria Reach", ["Keepers Altar"] = "Keepers Altar",
                    ["Abyssal Zenith"] = "Abyssal Zenith", ["Calm Zone"] = "Calm Zone",
                    ["Castaway Cliffs"] = "Castaway Cliffs", ["Challenger's Deep"] = "Challengers Deep",
                    ["Cryogenic Canal"] = "CryogenicCanal", ["Crystal Cove"] = "CrystalCove",
                    ["Cultist Lair"] = "Cult Main", ["Frigid Cavern"] = "FrigidCavern",
                    ["Living Garden"] = "Living Garden", ["Lost Jungle"] = "Lost Jungle",
                    ["Luminescent Cavern"] = "LuminescentCavern", ["Overgrowth Caves"] = "OvergrowthCaves",
                    ["Tidefall"] = "Tidefall"
                }
                local fromStr = tostring(r.From or "")
                local hintStr = r.Hint and tostring(r.Hint) or ""
                local hintLow = string.lower(hintStr)
                local hintZone = nil
                local hintPos = nil
                for _, zPart in ipairs(zpList) do
                    if string.find(hintLow, string.lower(zPart.Name), 1, true) then
                        hintZone = zPart.Name
                        hintPos = zPart.Position
                        break
                    end
                end

                local sf = fromToSpawn[hintZone or fromStr]
                if hintZone and hintZone ~= fromStr and not fromToSpawn[hintZone] then
                    sf = nil
                end
                local prev = existingByName[tostring(name)]
                local pos = hintPos or (prev and prev.Pos) or nil
                if not pos and zp and fromStr ~= "" then
                    local zPart = zp:FindFirstChild(fromStr)
                    if zPart and zPart:IsA("BasePart") then
                        pos = zPart.Position
                    end
                end

                local reqs = {}
                if r.LevelRequirement then table.insert(reqs, "Level " .. tostring(r.LevelRequirement)) end
                if r.BestiaryRequirement then
                    local bz = type(r.BestiaryRequirement) == "table" and (r.BestiaryRequirement.Zone or r.BestiaryRequirement.Area or "Zone") or tostring(r.BestiaryRequirement)
                    table.insert(reqs, "Bestiary: " .. tostring(bz))
                end
                if r.CrewRatingRequirement then table.insert(reqs, "Crew Rating: " .. tostring(r.CrewRatingRequirement)) end
                if r.LocalCurrency then table.insert(reqs, "Currency: " .. tostring(r.LocalCurrency)) end
                if r.DisturbanceContributionQuest then table.insert(reqs, "Event/Quest Task") end
                if type(r.Requirements) == "table" and #r.Requirements > 0 then
                    table.insert(reqs, "Tasks: " .. tostring(#r.Requirements))
                elseif type(r.Requirements) == "string" and r.Requirements ~= "" then
                    table.insert(reqs, r.Requirements)
                end

                table.insert(merged, {
                    Name = tostring(name),
                    Price = hasPrice and p or 999999999,
                    DisplayPrice = hasPrice and p or nil,
                    Pos = pos,
                    SpawnFolder = sf,
                    HintZone = hintZone,
                    MinDist = tonumber(r.MinDistanceToPurchase) or 0,
                    LevelReq = tonumber(r.LevelRequirement) or 0,
                    From = tostring(hintZone or r.From or "Unknown"),
                    ReqText = (#reqs > 0) and table.concat(reqs, " | ") or "None",
                    Hint = r.Hint and tostring(r.Hint) or "",
                    IsRandom = isRandom
                })
            end
        end
    end

    if #merged > 0 then
        RodRegistry = merged
    end
end)

local function sortByPrice(reg)
    table.sort(reg, function(a, b)
        local pa = tonumber(a.Price) or 0
        local pb = tonumber(b.Price) or 0
        if pa == pb then
            return tostring(a.Name) < tostring(b.Name)
        end
        return pa < pb
    end)
end

sortByPrice(RodRegistry)
sortByPrice(TotemRegistry)
sortByPrice(GearRegistry)
sortByPrice(UtilityRegistry)
sortByPrice(BaitRegistry)
sortByPrice(BoatRegistry)

local PathfindingService = game:GetService("PathfindingService")
local activePathAnchor = nil
local activePathFolder = nil
local activePathConn = nil
local activePathLabel = nil
local activePathTarget = nil

local function clearWaypointPath()
    if activePathConn then
        pcall(function() activePathConn:Disconnect() end)
        activePathConn = nil
    end
    if activePathFolder then
        pcall(function() activePathFolder:Destroy() end)
        activePathFolder = nil
    end
    if activePathAnchor then
        pcall(function() activePathAnchor:Destroy() end)
        activePathAnchor = nil
    end
    activePathLabel = nil
    activePathTarget = nil
end

local function snapPointToGround(pt, char, baseY)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = { char, activePathFolder, Workspace:FindFirstChild("zones") }
    rp.IgnoreWater = false
    rp.RespectCanCollide = true
    local refY = baseY or pt.Y
    -- Cast from just above head height (+5) so cave ceilings are never hit
    local origin = Vector3.new(pt.X, refY + 5, pt.Z)
    local hit = Workspace:Raycast(origin, Vector3.new(0, -45, 0), rp)
    if hit then
        return hit.Position + Vector3.new(0, 0.5, 0)
    end
    return Vector3.new(pt.X, refY - 2.2, pt.Z)
end

local isBuildingPath = false
local function rebuildGroundPathSegments(startPos, endPos, char)
    if isBuildingPath or not activePathFolder or not activePathFolder.Parent then return end
    isBuildingPath = true

    local pts = {}
    local delta = endPos - startPos
    local totalDist = delta.Magnitude
    local usedPath = false

    if totalDist <= 220 then
        local path = PathfindingService:CreatePath({
            AgentRadius = 2.5,
            AgentHeight = 5,
            AgentCanJump = true,
            AgentCanClimb = true,
            WaypointSpacing = 12
        })
        local ok = pcall(function()
            path:ComputeAsync(startPos, endPos)
        end)
        if ok and path.Status == Enum.PathStatus.Success then
            usedPath = true
            for _, wp in ipairs(path:GetWaypoints()) do
                table.insert(pts, snapPointToGround(wp.Position, char, wp.Position.Y))
            end
        end
    end

    if not usedPath then
        local xzDelta = Vector3.new(delta.X, 0, delta.Z)
        local xzDist = xzDelta.Magnitude
        local maxDraw = math.min(xzDist, 500)
        local step = 16
        local dir = xzDist > 0.1 and xzDelta.Unit or Vector3.new(0, 0, 1)
        local curY = startPos.Y
        for d = 0, maxDraw, step do
            local p = snapPointToGround(startPos + dir * d, char, curY)
            curY = p.Y + 2.2
            table.insert(pts, p)
        end
        if maxDraw >= xzDist - 2 then
            table.insert(pts, snapPointToGround(endPos, char, endPos.Y))
        end
    end

    if not activePathFolder or not activePathFolder.Parent then
        isBuildingPath = false
        return
    end
    for _, ch in ipairs(activePathFolder:GetChildren()) do
        ch:Destroy()
    end

    if #pts >= 2 then
        local holder = Instance.new("Part")
        holder.Name = "UHPathHolder"
        holder.Anchored = true
        holder.CanCollide = false
        holder.CanQuery = false
        holder.CanTouch = false
        holder.Transparency = 1
        holder.Size = Vector3.new(1, 1, 1)
        holder.Position = Vector3.zero
        holder.Parent = activePathFolder

        local atts = {}
        for _, p in ipairs(pts) do
            local att = Instance.new("Attachment")
            att.WorldPosition = p
            att.Parent = holder
            table.insert(atts, att)
        end

        for i = 1, #atts - 1 do
            local beam = Instance.new("Beam")
            beam.Name = "UHPathBeam"
            beam.Attachment0 = atts[i]
            beam.Attachment1 = atts[i + 1]
            beam.FaceCamera = true
            beam.LightEmission = 1
            beam.Width0 = 2.0
            beam.Width1 = 2.0
            beam.Texture = "rbxassetid://446111271"
            beam.TextureMode = Enum.TextureMode.Wrap
            beam.TextureLength = 6
            beam.TextureSpeed = 3.0
            beam.Color = ColorSequence.new(Color3.fromRGB(70, 225, 255), Color3.fromRGB(115, 255, 195))
            beam.Transparency = NumberSequence.new(0.1)
            beam.Parent = holder
        end
    end
    isBuildingPath = false
end

local function setWaypointPath(targetPos, label)
    clearWaypointPath()
    if not targetPos then return end
    activePathLabel = tostring(label or "Target")
    activePathTarget = targetPos

    local folder = Instance.new("Folder")
    folder.Name = "UHGroundPath"
    folder.Parent = Workspace
    activePathFolder = folder

    local anchor = Instance.new("Part")
    anchor.Name = "UHPathAnchor"
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(1, 1, 1)
    anchor.Position = targetPos
    anchor.Parent = Workspace
    activePathAnchor = anchor

    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 230, 0, 36)
    bb.StudsOffset = Vector3.new(0, 3.5, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 30000
    bb.Adornee = anchor
    bb.Parent = getGuiRoot()

    local pill = Instance.new("Frame")
    pill.AnchorPoint = Vector2.new(0.5, 0.5)
    pill.Position = UDim2.new(0.5, 0, 0.5, 0)
    pill.AutomaticSize = Enum.AutomaticSize.X
    pill.Size = UDim2.new(0, 0, 0, 24)
    pill.BackgroundColor3 = Color3.fromRGB(13, 16, 23)
    pill.BackgroundTransparency = 0.15
    pill.BorderSizePixel = 0
    pill.Parent = bb
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 7); pc.Parent = pill
    local ps = Instance.new("UIStroke"); ps.Color = Color3.fromRGB(70, 210, 240); ps.Thickness = 1.4; ps.Parent = pill
    local pp = Instance.new("UIPadding"); pp.PaddingLeft = UDim2.new(0, 8); pp.PaddingRight = UDim2.new(0, 8); pp.Parent = pill

    local lbl = Instance.new("TextLabel")
    lbl.AutomaticSize = Enum.AutomaticSize.X
    lbl.Size = UDim2.new(0, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextColor3 = Color3.fromRGB(235, 245, 255)
    lbl.TextSize = 11
    lbl.Text = activePathLabel
    lbl.Parent = pill

    anchor.Destroying:Connect(function()
        pcall(function() bb:Destroy() end)
    end)

    local lastBuild = 0
    activePathConn = RunService.RenderStepped:Connect(function()
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root or not anchor.Parent then return end
        local dist = math.floor((anchor.Position - root.Position).Magnitude)
        lbl.Text = (dist > 220) and string.format("%s (%dm - Use Teleport)", activePathLabel, dist) or string.format("%s (%dm)", activePathLabel, dist)
        if dist <= 14 then
            Hub.Notify("Path", "Arrived at " .. activePathLabel .. "!", 2)
            clearWaypointPath()
            return
        end
        if tick() - lastBuild >= 0.65 then
            lastBuild = tick()
            task.spawn(rebuildGroundPathSegments, root.Position, anchor.Position, char)
        end
    end)
end

local function resolveRodTargetPos(rod, mapPos)
    local w = Workspace:FindFirstChild("world")
    local inter = w and w:FindFirstChild("interactables")
    local liveRod = inter and inter:FindFirstChild(rod.Name)
    if liveRod then
        return (liveRod:IsA("BasePart") and liveRod.Position or liveRod:GetPivot().Position) + Vector3.new(0, 2, 3), true
    end
    if mapPos then
        return mapPos, false
    end
    if rod.SpawnFolder and w and w:FindFirstChild("spawns") then
        local f = w.spawns:FindFirstChild(rod.SpawnFolder)
        local sp = f and f:FindFirstChildWhichIsA("BasePart", true)
        if sp then
            return sp.Position + Vector3.new(0, 3.5, 0), false
        end
    end
    if rod.IsRandom then
        return Vector3.new(223, 139, 16), false
    end
    return rod.Pos, false
end

local rodTaskGui = nil
local function showRodTasksHUD(rod)
    if not rod then return end
    if rodTaskGui then
        pcall(function() rodTaskGui:Destroy() end)
        rodTaskGui = nil
    end

    rodTaskGui = Instance.new("ScreenGui")
    rodTaskGui.Name = "UHRodTasksHUD"
    rodTaskGui.ResetOnSpawn = false
    rodTaskGui.IgnoreGuiInset = true
    rodTaskGui.Parent = getGuiRoot()

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 340, 0, 245)
    frame.Position = UDim2.new(0.5, -170, 0.5, -122)
    frame.BackgroundColor3 = Color3.fromRGB(13, 16, 23)
    frame.BackgroundTransparency = 0.08
    frame.BorderSizePixel = 0
    frame.Active = false
    frame.Draggable = false
    frame.Parent = rodTaskGui

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 10)
    c.Parent = frame
    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(195, 155, 85)
    s.Thickness = 1.4
    s.Parent = frame

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 24, 0, 24)
    closeBtn.Position = UDim2.new(1, -30, 0, 6)
    closeBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 58)
    closeBtn.BorderSizePixel = 0
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(235, 240, 250)
    closeBtn.TextSize = 11
    closeBtn.Parent = frame
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = closeBtn
    closeBtn.MouseButton1Click:Connect(function()
        if rodTaskGui then rodTaskGui:Destroy(); rodTaskGui = nil end
    end)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -44, 0, 26)
    title.Position = UDim2.new(0, 12, 0, 6)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.Text = rod.Name .. "  (" .. (rod.DisplayPrice and (formatComma(rod.DisplayPrice) .. " C$") or "Quest/Special") .. ")"
    title.TextColor3 = Color3.fromRGB(245, 225, 165)
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = frame

    local statusLine = "Location: " .. tostring(rod.From or "Unknown")
    local mapFound, mapPos, mapName = false, nil, nil
    if rod.IsRandom then
        mapFound, mapPos, mapName = findRandomRodOnMap()
        statusLine = statusLine .. "\nMap Status: " .. (mapFound and ("APPEARED (" .. tostring(mapName) .. ")") or "Not currently spawned on map")
    end

    local curLevel, curCash = 0, 0
    pcall(function()
        local ls = LocalPlayer:FindFirstChild("leaderstats")
        if ls and ls:FindFirstChild("Level") then curLevel = tonumber(ls.Level.Value) or 0 end
        local cc = require(ReplicatedStorage.client.legacyControllers.CurrencyController)
        if cc and cc.Get then curCash = tonumber(cc:Get()) or 0 end
    end)

    local steps = {}
    local stepNum = 1
    if rod.ReqText and rod.ReqText ~= "None" then
        for part in string.gmatch(rod.ReqText, "[^|]+") do
            local clean = part:match("^%s*(.-)%s*$")
            if clean and clean ~= "" then
                local reqLv = tonumber(clean:match("^Level%s+(%d+)$"))
                local tag = ""
                if reqLv then
                    tag = (curLevel >= reqLv) and "[DONE] " or string.format("[Lv.%d/%d] ", curLevel, reqLv)
                end
                table.insert(steps, tostring(stepNum) .. ". " .. tag .. clean)
                stepNum = stepNum + 1
            end
        end
    end
    table.insert(steps, tostring(stepNum) .. ". Go to: " .. tostring(rod.From or "Location"))
    stepNum = stepNum + 1
    if rod.Hint and rod.Hint ~= "" then
        table.insert(steps, tostring(stepNum) .. ". " .. rod.Hint)
        stepNum = stepNum + 1
    end
    if rod.DisplayPrice then
        local priceTag = (curCash >= rod.DisplayPrice) and "[DONE] " or "[Need " .. formatComma(rod.DisplayPrice - curCash) .. " C$] "
        table.insert(steps, tostring(stepNum) .. ". " .. priceTag .. "Buy for " .. formatComma(rod.DisplayPrice) .. " C$")
    end

    local body = Instance.new("TextLabel")
    body.Size = UDim2.new(1, -24, 0, 158)
    body.Position = UDim2.new(0, 12, 0, 36)
    body.BackgroundTransparency = 1
    body.Font = Enum.Font.Gotham
    body.TextWrapped = true
    body.TextYAlignment = Enum.TextYAlignment.Top
    body.TextXAlignment = Enum.TextXAlignment.Left
    body.TextColor3 = Color3.fromRGB(215, 225, 240)
    body.TextSize = 11
    body.Text = statusLine .. "\nSteps:\n" .. table.concat(steps, "\n")
    body.Parent = frame

    local resolvedPos, isLiveObj = resolveRodTargetPos(rod, mapPos)
    if resolvedPos then
        local lpRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local distStr = lpRoot and (tostring(math.floor((resolvedPos - lpRoot.Position).Magnitude)) .. "m") or "?"
        body.Text = body.Text .. string.format("\nTarget: (%d, %d, %d) • %s", math.floor(resolvedPos.X), math.floor(resolvedPos.Y), math.floor(resolvedPos.Z), distStr)

        local pathToggleOn = (activePathAnchor ~= nil)
        local pathBtn = Instance.new("TextButton")
        pathBtn.Size = UDim2.new(0.48, -14, 0, 28)
        pathBtn.Position = UDim2.new(0, 12, 1, -38)
        pathBtn.BackgroundColor3 = pathToggleOn and Color3.fromRGB(55, 165, 115) or Color3.fromRGB(45, 52, 68)
        pathBtn.BorderSizePixel = 0
        pathBtn.Font = Enum.Font.GothamBold
        pathBtn.Text = pathToggleOn and "Show Path: ON" or "Show Path: OFF"
        pathBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        pathBtn.TextSize = 12
        pathBtn.ZIndex = 10
        pathBtn.Active = true
        pathBtn.Parent = frame
        local pbc = Instance.new("UICorner"); pbc.CornerRadius = UDim.new(0, 6); pbc.Parent = pathBtn
        pathBtn.Activated:Connect(function()
            pathToggleOn = not pathToggleOn
            Config.ShowRodPath = pathToggleOn
            if not pathToggleOn then
                clearWaypointPath()
                pathBtn.Text = "Show Path: OFF"
                pathBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
            else
                local rp = resolveRodTargetPos(rod, mapPos)
                if rp then
                    setWaypointPath(rp, rod.Name .. " (" .. tostring(rod.From or "Target") .. ")")
                    pathBtn.Text = "Show Path: ON"
                    pathBtn.BackgroundColor3 = Color3.fromRGB(55, 165, 115)
                end
            end
        end)

        local tpBtn = Instance.new("TextButton")
        tpBtn.Size = UDim2.new(0.52, -14, 0, 28)
        tpBtn.Position = UDim2.new(0.48, 2, 1, -38)
        tpBtn.BackgroundColor3 = Color3.fromRGB(50, 145, 175)
        tpBtn.BorderSizePixel = 0
        tpBtn.Font = Enum.Font.GothamBold
        tpBtn.Text = "Teleport to Location"
        tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        tpBtn.TextSize = 12
        tpBtn.Parent = frame
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = tpBtn
        tpBtn.MouseButton1Click:Connect(function()
            local rp, liveFound = resolveRodTargetPos(rod, mapPos)
            if liveFound or rod.IsRandom then
                safeTeleport(rp, nil, { InteractableName = rod.Name })
            else
                safeTeleport(rp, nil, { InteractableName = rod.Name, SpawnFolder = rod.SpawnFolder, ZoneName = rod.HintZone or rod.From })
            end
        end)
    end
end

local function isStorePrompt(p)
    if not p or not p.Enabled then return false end
    local act = string.lower(p.ActionText or "")
    if string.find(act, "collect") or string.find(act, "open") or string.find(act, "retrieve") or string.find(act, "harvest") or string.find(act, "take") or string.find(act, "inspect") or string.find(act, "talk") or string.find(act, "speak") or string.find(act, "read") then
        return false
    end
    if p:FindFirstAncestor("active") or p:FindFirstAncestor("Active") then
        return false
    end
    local obj = string.lower(p.ObjectText ~= "" and p.ObjectText or (p.Parent and p.Parent.Name or ""))
    if string.find(act, "buy") or string.find(act, "view") or string.find(act, "purchase") or string.find(act, "c%$") or string.find(obj, "c%$") then
        return true
    end
    return false
end

local function purchaseItemAtLocation(targetPos, modelName, itemType)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root then
        Hub.Notify("Shop", "Character root not found.", 2)
        return false
    end

    -- UNEQUIP ROD/TOOLS BEFORE BUYING (Fisch prompt silently drops if a fishing rod is held!)
    if hum then
        hum:UnequipTools()
        task.wait(0.15)
    end

    Hub.Notify("Shop", "Purchasing " .. modelName .. "...", 2)
    local originalCFrame = root.CFrame
    local cleanTarget = string.lower(modelName):gsub("[%s%p]+", "")

    local function getPromptPos(p)
        local par = p.Parent
        if not par then return nil end
        if par:IsA("BasePart") then return par.Position end
        if par:IsA("Attachment") then return par.WorldPosition end
        if par:IsA("Model") then return par:GetPivot().Position end
        return nil
    end

    local function findPrompt(maxDist, centerPos)
        local exactMatch = nil
        local bestPartial = nil
        local bestDist = math.huge

        local function consider(p, nameHint)
            if not isStorePrompt(p) then return end
            local pPos = getPromptPos(p)
            if not pPos then return end
            if maxDist and centerPos and (pPos - centerPos).Magnitude > maxDist then return end

            local obj = p.ObjectText ~= "" and p.ObjectText or (p.Parent and p.Parent.Name or "")
            local cleanObj = string.lower(obj):gsub("[%s%p]+", "")
            local cleanHint = nameHint and string.lower(nameHint):gsub("[%s%p]+", "") or ""
            local dist = centerPos and (pPos - centerPos).Magnitude or 0

            if cleanObj == cleanTarget or cleanHint == cleanTarget then
                if not exactMatch or dist < bestDist then
                    exactMatch = p
                    bestDist = dist
                end
                return
            end

            -- Only allow target inside object name (never short decor name inside target!)
            if (#cleanObj >= 4 and string.find(cleanObj, cleanTarget, 1, true)) or (#cleanHint >= 4 and string.find(cleanHint, cleanTarget, 1, true)) then
                if not bestPartial then
                    bestPartial = p
                end
            end
        end

        local interactables = Workspace:FindFirstChild("world") and Workspace.world:FindFirstChild("interactables")
        if interactables then
            for _, m in ipairs(interactables:GetChildren()) do
                for _, p in ipairs(m:GetDescendants()) do
                    if p:IsA("ProximityPrompt") then
                        consider(p, m.Name)
                    end
                end
                local direct = m:FindFirstChildOfClass("ProximityPrompt")
                if direct then
                    consider(direct, m.Name)
                end
            end
        end
        if exactMatch then return exactMatch end

        for _, p in ipairs(Workspace:GetDescendants()) do
            if p:IsA("ProximityPrompt") then
                consider(p, p.Parent and p.Parent.Name or "")
            end
        end
        return exactMatch or bestPartial
    end

    -- Step 1: Only skip teleporting if an exact/local match is already within 180 studs of targetPos
    local prompt = targetPos and findPrompt(180, targetPos) or findPrompt(nil, nil)

    -- Step 2: Stream targetPos and search around it first
    if not prompt and targetPos then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.Anchored = true
        root.CFrame = CFrame.new(targetPos + Vector3.new(0, 4, 0))

        pcall(function()
            Workspace:RequestStreamAroundAsync(targetPos, 5)
        end)

        local start = tick()
        while tick() - start < 4.5 do
            prompt = findPrompt(250, targetPos)
            if prompt then break end
            task.wait(0.2)
        end

        if not prompt then
            prompt = findPrompt(450, targetPos)
        end
    end

    if not prompt then
        root.Anchored = false
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = originalCFrame
        Hub.Notify("Shop", "Could not locate " .. modelName .. " store.", 3)
        return false
    end

    -- Step 3: Place player safely in front of prompt (ground-snapped, never inside decor/walls)
    local promptPos = getPromptPos(prompt) or targetPos
    local standPos = promptPos + Vector3.new(0, 2.5, 3.5)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = { char }
    local floorHit = Workspace:Raycast(promptPos + Vector3.new(0, 6, 3.5), Vector3.new(0, -16, 0), rayParams)
    if floorHit then
        standPos = floorHit.Position + Vector3.new(0, 3.2, 0)
    end

    root.Anchored = false
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = CFrame.lookAt(standPos, Vector3.new(promptPos.X, standPos.Y, promptPos.Z))
    task.wait(0.35)

    pcall(function()
        fireproximityprompt(prompt)
    end)
    pcall(function()
        if prompt.InputHoldBegin and prompt.InputHoldEnd then
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration or 0.1)
            prompt:InputHoldEnd()
        end
    end)
    
    local pg = LocalPlayer:WaitForChild("PlayerGui")
    local over = pg:FindFirstChild("over")
    local startWait = tick()
    local confirmed = false

    while tick() - startWait < 3.5 do
        if over then
            local promptFrame = over:FindFirstChild("prompt")
            if promptFrame and promptFrame:FindFirstChild("confirm") and promptFrame.confirm.Visible then
                local info = promptFrame:FindFirstChild("info")
                local infoTxt = info and string.lower(info.Text) or ""
                if string.find(infoTxt, "insufficient") then
                    Hub.Notify("Shop", "Not enough C$", 3)
                    pcall(function()
                        local conns = getconnections and (getconnections(promptFrame.confirm.Activated) or getconnections(promptFrame.confirm.MouseButton1Click))
                        if conns then for _, c in ipairs(conns) do c:Fire() end end
                    end)
                    break
                end
                task.wait(0.15)
                local btn = promptFrame.confirm
                pcall(function()
                    local conns = getconnections and (getconnections(btn.Activated) or getconnections(btn.MouseButton1Click))
                    if conns and #conns > 0 then
                        for _, c in ipairs(conns) do c:Fire() end
                    end
                    if firesignal then
                        pcall(function() firesignal(btn.Activated) end)
                        pcall(function() firesignal(btn.MouseButton1Click) end)
                    end
                end)
                confirmed = true
                break
            end
        end

        local pc = pg:FindFirstChild("PromptConfirmation")
        if pc and pc:FindFirstChild("Frame") and pc.Frame.Visible then
            local options = pc.Frame:FindFirstChild("Options")
            if options then
                for _, b in ipairs(options:GetChildren()) do
                    if b:IsA("GuiButton") then
                        local lbl = b:FindFirstChildWhichIsA("TextLabel")
                        local txt = lbl and string.lower(lbl.Text) or string.lower(b.Name)
                        if string.find(txt, "buy") or string.find(txt, "yes") or string.find(txt, "confirm") or string.find(txt, "2") then
                            task.wait(0.12)
                            local conns = getconnections(b.MouseButton1Click)
                            if #conns > 0 then
                                for _, c in ipairs(conns) do c:Fire() end
                            else
                                conns = getconnections(b.Activated)
                                if #conns > 0 then for _, c in ipairs(conns) do c:Fire() end
                                elseif firesignal then firesignal(b.MouseButton1Click) end
                            end
                            confirmed = true
                            break
                        end
                    end
                end
                if confirmed then break end
            end
        end
        task.wait(0.1)
    end
    
    task.wait(0.3)
    root.AssemblyLinearVelocity = Vector3.zero
    root.CFrame = originalCFrame
    if confirmed then
        Hub.Notify("Shop", "Bought " .. modelName, 3)
        return true
    else
        Hub.Notify("Shop", "Failed to buy " .. modelName, 3)
        return false
    end
end

local function purchaseRemote(modelName, itemType, fallbackPos, qty, meta)
    local events = ReplicatedStorage:FindFirstChild("events")
    if modelName == "Aurora Totem" then
        local ok, res, msg = pcall(function()
            local net = require(ReplicatedStorage.packages.Net)
            return net:RemoteFunction("AuroraTotem/Purchase"):InvokeServer()
        end)
        if ok and res then
            Hub.Notify("Shop", "Purchased Aurora Totem!", 3)
            return true
        end
        Hub.Notify("Shop", tostring(msg or "Failed to purchase Aurora Totem."), 3)
        return false
    end

    if meta then
        local curCash, curLevel = 0, 0
        pcall(function()
            local cc = require(ReplicatedStorage.client.legacyControllers.CurrencyController)
            if cc and cc.Get then curCash = tonumber(cc:Get()) or 0 end
            local ls = LocalPlayer:FindFirstChild("leaderstats")
            if ls and ls:FindFirstChild("Level") then curLevel = tonumber(ls.Level.Value) or 0 end
        end)
        if meta.DisplayPrice and curCash < meta.DisplayPrice then
            Hub.Notify("Shop", "Need " .. formatComma(meta.DisplayPrice - curCash) .. " more C$", 3)
            return false
        end
        if meta.LevelReq and meta.LevelReq > 0 and curLevel < meta.LevelReq then
            Hub.Notify("Shop", "Requires Lv." .. tostring(meta.LevelReq), 3)
            return false
        end
    end

    if modelName == "Random Rod" then
        local found, mapPos = findRandomRodOnMap()
        if found and mapPos then
            safeTeleport(mapPos + Vector3.new(0, 2, 0))
            task.wait(0.4)
        else
            Hub.Notify("Shop", "Random Rod is not spawned (check Daily Shopkeeper, Lv.100)", 4)
            return false
        end
    end

    -- Rods with MinDistanceToPurchase require your character to be within range of the pedestal
    if meta and meta.MinDist and meta.MinDist > 0 and fallbackPos then
        local hrp = getHRP()
        local w = Workspace:FindFirstChild("world")
        local inter = w and w:FindFirstChild("interactables")
        local liveObj = inter and inter:FindFirstChild(modelName)
        local objPos = liveObj and (liveObj:IsA("BasePart") and liveObj.Position or liveObj:GetPivot().Position) or fallbackPos
        if not hrp or (hrp.Position - objPos).Magnitude > meta.MinDist then
            return purchaseItemAtLocation(objPos, modelName, itemType)
        end
    end

    local purchaseEv = events and events:FindFirstChild("purchase")
    if purchaseEv then
        local ok = pcall(function()
            purchaseEv:FireServer(modelName, itemType or "item", nil, qty or 1)
        end)
        if ok then
            Hub.Notify("Shop", "Bought " .. modelName, 2)
            return true
        end
    end

    if fallbackPos then
        return purchaseItemAtLocation(fallbackPos, modelName, itemType)
    end
    Hub.Notify("Shop", "Cannot buy " .. modelName, 3)
    return false
end

local function purchaseBoat(boatName)
    local net = ReplicatedStorage:FindFirstChild("packages") and ReplicatedStorage.packages:FindFirstChild("Net")
    local rf = net and net:FindFirstChild("RF/Boats/Purchase")
    if rf then
        local success, res = pcall(function()
            return rf:InvokeServer(boatName)
        end)
        if success and res == true then
            Hub.Notify("Shop", "Purchased " .. boatName .. "!", 3)
            return true
        else
            Hub.Notify("Shop", "Not enough C$ or owned", 3)
            return false
        end
    end
    Hub.Notify("Shop", "Boat remote not available.", 3)
    return false
end

--------------------------------------------------------------------------------
-- 9. WORLD TELEPORTS REGISTRY
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- TARGET FARM REGISTRIES (Fish, Items & Best Farming Spots)
--------------------------------------------------------------------------------
local TargetFishRegistry = {
    { Name = "Colossal Squid", Zone = "The Depths", Pos = Vector3.new(990, -710, 1215), LookAt = Vector3.new(990, -710, 1280), Bait = "Squid", Rod = "Magma Rod" },
    { Name = "Megalodon", Zone = "Ancient Isle Shore", Pos = Vector3.new(6066, 195, 320), LookAt = Vector3.new(6120, 195, 320), Bait = "Fish Head", Rod = "Destiny Rod" },
    { Name = "Whispering Eel", Zone = "Vertigo Abyss", Pos = Vector3.new(-110, -512, 1060), LookAt = Vector3.new(-110, -512, 1140), Bait = "Truffle Worm", Rod = "Nocturnal Rod" },
    { Name = "Phantom Ray", Zone = "The Depths Cave", Pos = Vector3.new(990, -710, 1215), LookAt = Vector3.new(990, -710, 1280), Bait = "Super Flakes", Rod = "Mythical Rod" },
    { Name = "Magma Fish", Zone = "Roslit Volcano", Pos = Vector3.new(-1968, 170, 263), LookAt = Vector3.new(-1968, 170, 290), Bait = "Instant Catch", Rod = "Magma Rod" },
    { Name = "Obsidian Salmon", Zone = "Roslit Volcano", Pos = Vector3.new(-1968, 170, 263), LookAt = Vector3.new(-1968, 170, 290), Bait = "Maggot", Rod = "Magma Rod" },
    { Name = "Sunken Golden Fish", Zone = "Sunstone Docks", Pos = Vector3.new(-946, 133, -1117), LookAt = Vector3.new(-980, 133, -1180), Bait = "Rapid Catch", Rod = "Midas Rod" },
    { Name = "Voidfin Mahi", Zone = "Vertigo Entrance", Pos = Vector3.new(-110, -512, 1060), LookAt = Vector3.new(-110, -512, 1140), Bait = "Weird Algae", Rod = "Nocturnal Rod" },
    { Name = "Abyssal Shark", Zone = "Forsaken Shores Dock", Pos = Vector3.new(-2840, 261, 1580), LookAt = Vector3.new(-2840, 261, 1650), Bait = "Fish Head", Rod = "Carbon Rod" },
    { Name = "Golden Seahorse", Zone = "Moosewood Docks", Pos = Vector3.new(382, 134, 240), LookAt = Vector3.new(382, 134, 320), Bait = "Seaweed", Rod = "Steady Rod" },
    { Name = "Glacier Salmon", Zone = "Snowcap Lake", Pos = Vector3.new(2620, 142, 2400), LookAt = Vector3.new(2620, 142, 2460), Bait = "Shrimp", Rod = "Fast Rod" },
    { Name = "Alligator", Zone = "Mushgrove Swamp Pier", Pos = Vector3.new(2661, 134, -749), LookAt = Vector3.new(2661, 134, -810), Bait = "Fish Head", Rod = "Kings Rod" },
    { Name = "Barracuda", Zone = "Grand Reef Shore", Pos = Vector3.new(-3618, 142, 502), LookAt = Vector3.new(-3680, 142, 502), Bait = "Shrimp", Rod = "Rapid Rod" },
    { Name = "Anglerfish", Zone = "The Depths Floor", Pos = Vector3.new(990, -710, 1215), LookAt = Vector3.new(990, -710, 1280), Bait = "Glowworm", Rod = "Nocturnal Rod" },
    { Name = "Ancient Serpent", Zone = "Atlantis Temple", Pos = Vector3.new(-4278, -599, 1776), LookAt = Vector3.new(-4278, -599, 1840), Bait = "Truffle Worm", Rod = "Destiny Rod" },
    { Name = "Whale Shark", Zone = "Ocean Open Sea", Pos = Vector3.new(1000, 135, -1250), LookAt = Vector3.new(1000, 135, -1320), Bait = "Fish Head", Rod = "Trident Rod" }
}

local TargetItemRegistry = {
    { Name = "Bait Crate", Pos = Vector3.new(382, 134, 240), LookAt = Vector3.new(382, 134, 320), Spot = "Moosewood Docks Pier", RecommendedBait = "Magnet" },
    { Name = "Quality Bait Crate", Pos = Vector3.new(2620, 142, 2400), LookAt = Vector3.new(2620, 142, 2460), Spot = "Snowcap Lake Shore", RecommendedBait = "Magnet" },
    { Name = "Carbon Crate", Pos = Vector3.new(-1480, 133, 715), LookAt = Vector3.new(-1540, 133, 715), Spot = "Roslit Bay Pier", RecommendedBait = "Magnet" },
    { Name = "Volcanic Geode", Pos = Vector3.new(-1968, 170, 263), LookAt = Vector3.new(-1968, 170, 290), Spot = "Roslit Volcano Ledge", RecommendedBait = "Magnet" },
    { Name = "Encrusted Geode", Pos = Vector3.new(990, -710, 1215), LookAt = Vector3.new(990, -710, 1280), Spot = "The Depths Trench", RecommendedBait = "Magnet" },
    { Name = "Strange Relic", Pos = Vector3.new(6066, 195, 320), LookAt = Vector3.new(6120, 195, 320), Spot = "Ancient Isle Shore", RecommendedBait = "Super Flakes" },
    { Name = "Sunken Treasure Chest", Pos = Vector3.new(-946, 133, -1117), LookAt = Vector3.new(-980, 133, -1180), Spot = "Sunstone Docks", RecommendedBait = "Magnet" },
    { Name = "Prehistoric Fossil", Pos = Vector3.new(2661, 134, -749), LookAt = Vector3.new(2661, 134, -810), Spot = "Mushgrove Swamp Pier", RecommendedBait = "Magnet" }
}

local BestSpotsRegistry = {
    { Name = "Moosewood Docks Pier", Pos = Vector3.new(382, 134, 240), LookAt = Vector3.new(382, 134, 320), Description = "Fastest Starter Bite Rate & 100% Safe" },
    { Name = "Sunstone Docks Pier", Pos = Vector3.new(-946, 133, -1117), LookAt = Vector3.new(-980, 133, -1180), Description = "Daylight Golden Variants & Sunken Chests" },
    { Name = "Roslit Volcano Ledge", Pos = Vector3.new(-1968, 170, 263), LookAt = Vector3.new(-1968, 170, 290), Description = "Top C$ Magma Fish (Safe Upper Ledge)" },
    { Name = "The Depths Trench", Pos = Vector3.new(990, -710, 1215), LookAt = Vector3.new(990, -710, 1280), Description = "Colossal Squid & Abyssal Legendaries" },
    { Name = "Vertigo Abyss Ledge", Pos = Vector3.new(-110, -512, 1060), LookAt = Vector3.new(-110, -512, 1140), Description = "Max Catch XP & Relics" },
    { Name = "Ancient Isle Shore", Pos = Vector3.new(6066, 195, 320), LookAt = Vector3.new(6120, 195, 320), Description = "Megalodon Apex Hotspot" },
    { Name = "Snowcap Lake Shore", Pos = Vector3.new(2620, 142, 2400), LookAt = Vector3.new(2620, 142, 2460), Description = "Glacial Catches & High Crates" },
    { Name = "Brine Pool Cave", Pos = Vector3.new(-1790, -143, -3400), LookAt = Vector3.new(-1790, -143, -3460), Description = "Alchemical Catches" },
    { Name = "Grand Reef Coral Ledge", Pos = Vector3.new(-3618, 142, 502), LookAt = Vector3.new(-3680, 142, 502), Description = "Tropical Exotics & Whale Shark" },
    { Name = "Mushgrove Swamp Pier", Pos = Vector3.new(2661, 134, -749), LookAt = Vector3.new(2661, 134, -810), Description = "Ancient Swamp Biome" },
    { Name = "Forsaken Shores Pirate Dock", Pos = Vector3.new(-2840, 261, 1580), LookAt = Vector3.new(-2840, 261, 1650), Description = "Abyssal Shark Hotspot" },
    { Name = "Atlantis Temple Basin", Pos = Vector3.new(-4278, -599, 1776), LookAt = Vector3.new(-4278, -599, 1840), Description = "Ancient Serpent & Mythic Catches" }
}

local currentTargetFish = TargetFishRegistry[1]
local currentTargetItem = TargetItemRegistry[1]
local currentBestSpot = BestSpotsRegistry[1]

local function equipBaitRemote(baitName)
    pcall(function()
        local net = ReplicatedStorage:FindFirstChild("packages") and ReplicatedStorage.packages:FindFirstChild("Net")
        if net and baitName then
            local re = net:FindFirstChild("RE/Bait/Equip") or net:FindFirstChild("RF/Bait/Equip")
            if re and re:IsA("RemoteEvent") then
                re:FireServer(baitName)
            elseif re and re:IsA("RemoteFunction") then
                re:InvokeServer(baitName)
            end
        end
    end)
end

-- Autonomous Target Farm Anchor & Position Guardian (Water-Oriented & Anti-Void)
task.spawn(function()
    while true do
        task.wait(1)
        pcall(function()
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root then return end

            local target = getActiveFarmTarget()
            if target and target.Pos then
                local dist = (root.Position - target.Pos).Magnitude
                if dist > 95 or root.Position.Y < target.Pos.Y - 25 then
                    safeTeleport(target.Pos, target.LookAt, { WaterEdge = true, ZoneName = target.Zone })
                end
            end
        end)
    end
end)
local IslandRegistry = {
    { Name = "Moosewood", SpawnFolder = "Moosewood", Pos = Vector3.new(497, 157, 234), LookAt = Vector3.new(382, 134, 240) },
    { Name = "Roslit Bay", SpawnFolder = "Roslit", Pos = Vector3.new(-1460, 135, 701), LookAt = Vector3.new(-1480, 133, 715) },
    { Name = "Sunstone Island", SpawnFolder = "Sunstone", Pos = Vector3.new(-1060, 136, -1148), LookAt = Vector3.new(-946, 133, -1117) },
    { Name = "Terrapin Island", SpawnFolder = "Terrapin", Pos = Vector3.new(57, 202, 1939), LookAt = Vector3.new(57, 202, 2000) },
    { Name = "Snowcap Island", SpawnFolder = "Snowcap", Pos = Vector3.new(2620, 146, 2400), LookAt = Vector3.new(2620, 146, 2460) },
    { Name = "Mushgrove Swamp", Pos = Vector3.new(2661, 134, -749), LookAt = Vector3.new(2519, 159, -892) },
    { Name = "Ancient Isle", SpawnFolder = "AncientIsle", Pos = Vector3.new(6066, 199, 320), LookAt = Vector3.new(5950, 199, 400) },
    { Name = "Forsaken Shores", SpawnFolder = "Forsaken Shores", Pos = Vector3.new(-2840, 261, 1580), LookAt = Vector3.new(-2840, 261, 1650) },
    { Name = "Brine Pool", Pos = Vector3.new(-1788, -142, -3385), LookAt = Vector3.new(-1790, -142, -3460) },
    { Name = "Desolate Deep", SpawnFolder = "DesolateDeep", Pos = Vector3.new(-1667, -217, -2839), LookAt = Vector3.new(-1642, -217, -2890) },
    { Name = "The Depths", SpawnFolder = "The Depths", Pos = Vector3.new(962, -710, 1291), LookAt = Vector3.new(990, -710, 1280) },
    { Name = "Vertigo (Ledge & Angler)", SpawnFolder = "Vertigo", Pos = Vector3.new(-79, -482, 1040), LookAt = Vector3.new(-110, -482, 1140) },
    { Name = "Atlantis (Poseidon Temple)", SpawnFolder = "Atlantis", Pos = Vector3.new(-4278, -606, 1776), LookAt = Vector3.new(-4278, -606, 1840) },
    { Name = "Zeus's Sanctuary", Pos = Vector3.new(-4308, -617, 2716), LookAt = Vector3.new(-4308, -617, 2780) },
    { Name = "Cursed Isle (Scarecrow Town)", Pos = Vector3.new(1903, 179, 1278), LookAt = Vector3.new(1903, 179, 1340) },
    { Name = "Glacial Grotto", SpawnFolder = "GlacialGrotto", Pos = Vector3.new(19903, 1157, 5510), LookAt = Vector3.new(19983, 1157, 5580) },
    { Name = "Boreal Pines (Ground Level)", Pos = Vector3.new(21606, 250, 3996), LookAt = Vector3.new(21606, 250, 4050) },
    { Name = "Volcanic Vents (Safe Ledge)", SpawnFolder = "Volcanic Vents", Pos = Vector3.new(-3377, -2263, 3822), LookAt = Vector3.new(-3377, -2263, 3880) },
    { Name = "The Arch", Pos = Vector3.new(1000, 135, -1250), LookAt = Vector3.new(1000, 135, -1320) },
    { Name = "Statue of Sovereign (Pedestal)", Pos = Vector3.new(-33, 236, -1135), LookAt = Vector3.new(-33, 236, -1200) },
    { Name = "Scoria Reach (True Island)", SpawnFolder = "Scoria Reach", Pos = Vector3.new(-5219, 165, -1520), LookAt = Vector3.new(-5219, 165, -1580) },
    { Name = "Keepers Altar", SpawnFolder = "Keepers Altar", Pos = Vector3.new(1298, -807, -308), LookAt = Vector3.new(1300, -807, -350) },
    { Name = "Grand Reef (Coral Island)", Pos = Vector3.new(-3618, 142, 502), LookAt = Vector3.new(-3680, 142, 502) }
}

local NpcRegistry = {
    { Name = "Appraiser (Moosewood)", Pos = Vector3.new(452, 150, 206) },
    { Name = "Axel (Sunstone)", Pos = Vector3.new(-971, 199, -1068) },
    { Name = "Boneyard Bernie (Sunstone)", Pos = Vector3.new(-1016, 223, -967) },
    { Name = "Chloe (Sunstone)", Pos = Vector3.new(-920, 204, -1050) },
    { Name = "Construction Lead (Sunstone)", Pos = Vector3.new(-945, 218, -970) },
    { Name = "Construction Worker (Sunstone)", Pos = Vector3.new(-933, 241, -975) },
    { Name = "Crazy Cat Lady (Depths)", Pos = Vector3.new(2025, -648, 2460) },
    { Name = "Daily Shopkeeper (Moosewood)", Pos = Vector3.new(223, 139, 16) },
    { Name = "Daisy (Moosewood)", Pos = Vector3.new(561, 167, 208) },
    { Name = "Disco Dan (Sunstone)", Pos = Vector3.new(-1063, 204, -937) },
    { Name = "Dr. Anton (Depths)", Pos = Vector3.new(2045, -648, 2465) },
    { Name = "Draven (Depths)", Pos = Vector3.new(1985, -648, 2435) },
    { Name = "Furnisher (Sunstone)", Pos = Vector3.new(-981, 223, -1002) },
    { Name = "Ghoulish Goblin (Moosewood)", Pos = Vector3.new(537, 175, 139) },
    { Name = "Henry (Moosewood)", Pos = Vector3.new(483, 152, 236) },
    { Name = "Hollow (Depths)", Pos = Vector3.new(2005, -648, 2445) },
    { Name = "Inn Keeper (Moosewood)", Pos = Vector3.new(487, 150, 231) },
    { Name = "Inn Keeper (Sunstone)", Pos = Vector3.new(-905, 131, -1105) },
    { Name = "Joseph (Sunstone)", Pos = Vector3.new(-925, 184, -1057) },
    { Name = "Ken Carson (Depths)", Pos = Vector3.new(1970, -648, 2420) },
    { Name = "Kenith (Sunstone)", Pos = Vector3.new(-1144, 134, -1078) },
    { Name = "Keystone (Sunstone)", Pos = Vector3.new(-938, 223, -983) },
    { Name = "Lucas (Moosewood)", Pos = Vector3.new(449, 181, 180) },
    { Name = "Marc Merchant (Moosewood)", Pos = Vector3.new(466, 151, 224) },
    { Name = "Marlon Friend (Moosewood Shipwright)", Pos = Vector3.new(358, 132, 199) },
    { Name = "Max Merchant (Sunstone)", Pos = Vector3.new(-930, 131, -1105) },
    { Name = "Merlin (Sunstone)", Pos = Vector3.new(-950, 222, -991) },
    { Name = "Moosewood Angler", Pos = Vector3.new(480, 150, 302) },
    { Name = "Mysterious Songstress (Depths)", Pos = Vector3.new(2010, -648, 2450) },
    { Name = "Oddie (Sunstone)", Pos = Vector3.new(-938, 199, -923) },
    { Name = "Phineas (Moosewood)", Pos = Vector3.new(469, 150, 277) },
    { Name = "Quiet Synph (Moosewood)", Pos = Vector3.new(566, 152, 353) },
    { Name = "Rhea (Sunstone)", Pos = Vector3.new(-1039, 203, -1116) },
    { Name = "Silver Scalper (Depths)", Pos = Vector3.new(2035, -648, 2470) },
    { Name = "Spirit of Darkness", Pos = Vector3.new(2092, 151, 1031) },
    { Name = "Spirit of Light", Pos = Vector3.new(20096, 1226, 5395) },
    { Name = "Sunstone Angler", Pos = Vector3.new(-887, 133, -1119) },
    { Name = "Sunstone Shipwright", Pos = Vector3.new(-946, 131, -1117) },
    { Name = "The Evil Guide (Depths)", Pos = Vector3.new(1960, -648, 2410) },
    { Name = "Thomas (Sunstone)", Pos = Vector3.new(-953, 199, -924) },
    { Name = "Todd (Moosewood)", Pos = Vector3.new(495, 158, 221) },
    { Name = "Totem Carver (Sunstone)", Pos = Vector3.new(-1027, 204, -936) },
    { Name = "Tryce (Depths)", Pos = Vector3.new(2030, -648, 2481) }
}

local PoiRegistry = {
    { Name = "Appraiser Stand (Moosewood)", Pos = Vector3.new(452, 150, 206) },
    { Name = "Brine Pool Altar", Pos = Vector3.new(-1810, -143, -3405) },
    { Name = "Deep Gate (Vertigo)", Pos = Vector3.new(-110, -515, 1060) },
    { Name = "Keepers Altar (Enchanting)", Pos = Vector3.new(1300, -805, -250) },
    { Name = "Merlin's Cliff (Sunstone)", Pos = Vector3.new(-950, 222, -991) },
    { Name = "Moosewood Docks", Pos = Vector3.new(358, 132, 199) },
    { Name = "Moosewood Lighthouse", Pos = Vector3.new(480, 175, 300) },
    { Name = "Rod Crafting Table", Pos = Vector3.new(-3138, -731, 1852) },
    { Name = "Roslit Volcano Crater", Pos = Vector3.new(-1968, 170, 263) },
    { Name = "Snowcap Peak", Pos = Vector3.new(2650, 182, 2550) },
    { Name = "Sunstone Docks", Pos = Vector3.new(-935, 132, -1108) },
    { Name = "Vertigo Waterfall", Pos = Vector3.new(-140, -510, 1090) }
}

local function refreshLiveTeleports()
    -- Merge all live Workspace.zones.player areas
    local areaSeen = {}
    for _, item in ipairs(IslandRegistry) do
        areaSeen[string.lower(item.Name)] = true
    end
    local zp = Workspace:FindFirstChild("zones") and Workspace.zones:FindFirstChild("player")
    if zp then
        for _, z in ipairs(zp:GetChildren()) do
            if z:IsA("BasePart") and not areaSeen[string.lower(z.Name)] then
                areaSeen[string.lower(z.Name)] = true
                table.insert(IslandRegistry, { Name = z.Name, Pos = z.Position, ZoneName = z.Name })
            end
        end
    end
    table.sort(IslandRegistry, function(a, b) return a.Name < b.Name end)

    -- Load SimpleFetchQuests NPC metadata
    local questMap = {}
    pcall(function()
        local sfqMod = ReplicatedStorage:FindFirstChild("shared")
            and ReplicatedStorage.shared:FindFirstChild("modules")
            and ReplicatedStorage.shared.modules:FindFirstChild("SimpleFetchQuests")
        if sfqMod then
            local ok, sfq = pcall(require, sfqMod)
            if ok and type(sfq) == "table" then
                for id, q in pairs(sfq) do
                    if type(q) == "table" then
                        local npcName = tostring(id)
                        local qTitle = (q.Title and q.Title ~= "") and tostring(q.Title) or "Quest"
                        local qLoc = (q.Location and q.Location ~= "") and tostring(q.Location) or nil
                        questMap[string.lower(npcName)] = { Name = npcName, Title = qTitle, Loc = qLoc }
                    end
                end
            end
        end
    end)

    local function inferNpcTag(rawName)
        local low = string.lower(rawName)
        if questMap[low] then
            return "[Quest: " .. questMap[low].Title .. "]"
        elseif string.find(low, "merchant", 1, true) then
            return "[Shop]"
        elseif string.find(low, "shipwright", 1, true) or string.find(low, "marlon", 1, true) then
            return "[Boats]"
        elseif string.find(low, "angler", 1, true) then
            return "[Angler]"
        elseif string.find(low, "appraiser", 1, true) then
            return "[Appraise]"
        elseif string.find(low, "inn keeper", 1, true) then
            return "[Spawn]"
        end
        return nil
    end

    -- Merge all live interactive NPCs (Humanoid OR ProximityPrompt) + SimpleFetchQuests NPCs
    local npcSeen = {}
    for _, item in ipairs(NpcRegistry) do
        local clean = string.lower((item.Name:gsub("%s*%b()", "")):gsub("%s*%[.-%]", ""))
        npcSeen[clean] = true
        if not item.Tag then
            item.Tag = inferNpcTag(item.Name:gsub("%s*%b()", ""))
        end
    end
    local w = Workspace:FindFirstChild("world")
    local npcsFolder = w and w:FindFirstChild("npcs")
    if npcsFolder then
        for _, obj in ipairs(npcsFolder:GetDescendants()) do
            if obj:IsA("Model") and (obj:FindFirstChildOfClass("Humanoid") or obj:FindFirstChildWhichIsA("ProximityPrompt", true)) then
                local clean = string.lower(obj.Name)
                if not npcSeen[clean] then
                    npcSeen[clean] = true
                    table.insert(NpcRegistry, { Name = obj.Name, Pos = obj:GetPivot().Position, Tag = inferNpcTag(obj.Name) })
                end
            end
        end
    end

    table.sort(NpcRegistry, function(a, b) return a.Name < b.Name end)

    -- Merge notable live interactables into PoiRegistry
    local poiSeen = {}
    for _, item in ipairs(PoiRegistry) do
        poiSeen[string.lower(item.Name)] = true
    end
    local inter = w and w:FindFirstChild("interactables")
    if inter then
        for _, obj in ipairs(inter:GetChildren()) do
            if (obj:IsA("Model") or obj:IsA("BasePart")) and not poiSeen[string.lower(obj.Name)] then
                local low = string.lower(obj.Name)
                if string.find(low, "totem", 1, true) or string.find(low, "altar", 1, true) or string.find(low, "anvil", 1, true) or string.find(low, "craft", 1, true) or string.find(low, "random rod", 1, true) then
                    poiSeen[low] = true
                    local p = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
                    table.insert(PoiRegistry, { Name = obj.Name, Pos = p })
                end
            end
        end
    end
    table.sort(PoiRegistry, function(a, b) return a.Name < b.Name end)
end

pcall(refreshLiveTeleports)

local function teleportBoatTo(targetPos)
    if not targetPos then return end
    task.spawn(function()
        local ok, err = pcall(function()
            local boat = getOwnedBoat()
            if not boat then
                Hub.Notify("Boat", "Spawn or sit in a boat first", 2)
                return
            end
            if Workspace.StreamingEnabled then
                pcall(function() LocalPlayer:RequestStreamAroundAsync(targetPos) end)
            end
            pcall(function()
                local bp = require(ReplicatedStorage.client.legacyControllers.BoatController.BoatPhysics)
                if bp then
                    bp.currentSpeed = 0
                    bp._springVelocity = 0
                    bp.currentVerticalSpeed = 0
                    bp.currentBoost = 0
                    if bp.currentBoat and bp.currentBoat.Motor then
                        bp.currentBoat.Motor.LineVelocity = 0
                    end
                end
            end)
            local savedAnchor = {}
            for _, p in ipairs(boat:GetDescendants()) do
                if p:IsA("BasePart") then
                    savedAnchor[p] = p.Anchored
                    p.Anchored = true
                    p.AssemblyLinearVelocity = Vector3.zero
                    p.AssemblyAngularVelocity = Vector3.zero
                end
            end
            boat:PivotTo(CFrame.new(targetPos + Vector3.new(0, 3, 0)))
            task.wait(0.08)
            for p, wasAnchored in pairs(savedAnchor) do
                if p and p.Parent then
                    p.AssemblyLinearVelocity = Vector3.zero
                    p.AssemblyAngularVelocity = Vector3.zero
                    p.Anchored = wasAnchored
                end
            end
            Hub.Notify("Boat", "Boat teleported", 2)
        end)
        if not ok then
            Hub.Notify("Boat", tostring(err), 2)
        end
    end)
end
local teleportBoatToPos = teleportBoatTo

local isTeleporting = false
safeTeleport = function(pos, lookAt, opts)
    if not pos or isTeleporting then return end
    local preChar = LocalPlayer.Character
    local preHum = preChar and preChar:FindFirstChildOfClass("Humanoid")
    if preHum and preHum.SeatPart and preHum.SeatPart:IsA("VehicleSeat") then
        teleportBoatTo(pos)
        return
    end
    isTeleporting = true
    task.spawn(function()
        pcall(function()
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root then return end

            -- Clear zipline / non-boat seat cleanly
            pcall(function() ReplicatedStorage.events.exitzipline:Fire() end)
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.SeatPart then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                task.wait()
            end

            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            root.Anchored = true

            -- Move into the target chunk first so StreamingEnabled streams local ground & spawns
            char:PivotTo(CFrame.new(pos + Vector3.new(0, 5, 0)))

            if Workspace.StreamingEnabled then
                pcall(function()
                    LocalPlayer:RequestStreamAroundAsync(pos)
                end)
            end

            local rayParams = RaycastParams.new()
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            rayParams.FilterDescendantsInstances = { char, Workspace:FindFirstChild("zones") }
            rayParams.IgnoreWater = true
            rayParams.RespectCanCollide = true

            -- Wait up to 1.5s for floor geometry to stream in under pos
            local streamStart = tick()
            while tick() - streamStart < 1.5 do
                if Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), rayParams) then
                    break
                end
                task.wait(0.1)
            end

            local finalPos = pos
            local w = Workspace:FindFirstChild("world")

            local usedOfficialSpawn = false
            -- Resolve live spawn part if SpawnFolder is provided (after streaming!)
            if opts and opts.SpawnFolder and w and w:FindFirstChild("spawns") then
                local folder = w.spawns:FindFirstChild(opts.SpawnFolder)
                local sp = folder and folder:FindFirstChildWhichIsA("BasePart", true)
                if sp then
                    finalPos = sp.Position + Vector3.new(0, 3.5, 0)
                    usedOfficialSpawn = true
                end
            end

            -- Resolve live rod/item pedestal if InteractableName is provided (after streaming!)
            if opts and opts.InteractableName and w and w:FindFirstChild("interactables") then
                local interObj = w.interactables:FindFirstChild(opts.InteractableName, true)
                if interObj then
                    local ip = interObj:IsA("BasePart") and interObj.Position or interObj:GetPivot().Position
                    finalPos = ip + Vector3.new(0, 2.5, 3)
                    usedOfficialSpawn = true
                end
            end

            -- Resolve closest live NPC position if NpcName is provided (wait briefly for NPCs to stream in)
            if opts and opts.NpcName and w and w:FindFirstChild("npcs") then
                local rawTarget = string.lower((opts.NpcName:gsub("%s*%b()", "")):gsub("%s*%[.-%]", "")):match("^%s*(.-)%s*$") or ""
                local cleanNpc = rawTarget:gsub("[%s%p]+", "")
                local bestPos, bestDist = nil, 650
                local bestExact = false
                local npcWait = tick()
                while not bestPos and tick() - npcWait < 0.9 do
                    for _, item in ipairs(w.npcs:GetDescendants()) do
                        if item:IsA("Model") and (item:FindFirstChildOfClass("Humanoid") or item:FindFirstChildWhichIsA("ProximityPrompt", true)) then
                            local rawItem = string.lower(item.Name):match("^%s*(.-)%s*$") or ""
                            local cn = rawItem:gsub("[%s%p]+", "")
                            local isExact = (rawItem == rawTarget) or (cleanNpc ~= "" and cn == cleanNpc)
                            local isFuzzy = (not isExact) and (#cn >= 4 and #cleanNpc >= 4) and (string.find(cn, cleanNpc, 1, true) or string.find(cleanNpc, cn, 1, true))
                            if isExact or (not bestExact and isFuzzy) then
                                local npcPos = item:GetPivot().Position
                                local d = (npcPos - pos).Magnitude
                                if (isExact and not bestExact) or (isExact == bestExact and d < bestDist) then
                                    bestExact = isExact
                                    bestDist = d
                                    bestPos = npcPos
                                end
                            end
                        end
                    end
                    if not bestPos then task.wait(0.12) end
                end
                if bestPos then
                    finalPos = bestPos + Vector3.new(0, 0, 3.5)
                    usedOfficialSpawn = true
                else
                    Hub.Notify("Teleport", "NPC not spawned nearby", 2)
                end
            end

            -- If teleporting to a player, re-read their live HumanoidRootPart (or follow their replicated zone.Value if WorldPivot was stale)
            if opts and opts.TargetPlayer then
                local tpChar = opts.TargetPlayer.Character or Workspace:FindFirstChild(opts.TargetPlayer.Name)
                local waitT = tick()
                while tpChar and not tpChar:FindFirstChild("HumanoidRootPart") and tick() - waitT < 1.0 do
                    task.wait(0.08)
                end
                local liveRoot = tpChar and tpChar:FindFirstChild("HumanoidRootPart")
                if not liveRoot and tpChar then
                    local zObj = tpChar:FindFirstChild("zone")
                    local zPart = zObj and zObj:IsA("ObjectValue") and zObj.Value
                    if zPart and zPart:IsA("BasePart") and (zPart.Position - finalPos).Magnitude > 120 then
                        char:PivotTo(CFrame.new(zPart.Position + Vector3.new(0, 5, 0)))
                        if Workspace.StreamingEnabled then
                            pcall(function() Workspace:RequestStreamAroundAsync(zPart.Position, 5) end)
                        end
                        local waitZ = tick()
                        while not tpChar:FindFirstChild("HumanoidRootPart") and tick() - waitZ < 1.0 do
                            task.wait(0.08)
                        end
                        liveRoot = tpChar:FindFirstChild("HumanoidRootPart")
                        if not liveRoot then
                            finalPos = zPart.Position + Vector3.new(0, 5, 0)
                        end
                    end
                end
                if liveRoot then
                    finalPos = liveRoot.Position + Vector3.new(0, 2, 0)
                    usedOfficialSpawn = true
                elseif tpChar then
                    local piv = tpChar:GetPivot().Position
                    if piv.Magnitude > 25 then
                        finalPos = piv + Vector3.new(0, 3, 0)
                    end
                    usedOfficialSpawn = true
                end
            end

            -- Snap cleanly to dry solid ground (rejects kill zones, lava, brine, acid, ceilings, and submerged water)
            if not usedOfficialSpawn then
                local waterParams = RaycastParams.new()
                waterParams.FilterType = Enum.RaycastFilterType.Exclude
                waterParams.FilterDescendantsInstances = { char, Workspace:FindFirstChild("zones") }
                waterParams.IgnoreWater = false

                local function isHazardPart(inst)
                    if not inst then return true end
                    local low = string.lower(inst.Name)
                    if low == "ocean" or string.find(low, "lava", 1, true) or string.find(low, "kill", 1, true)
                        or string.find(low, "acid", 1, true) or string.find(low, "brine", 1, true)
                        or string.find(low, "poison", 1, true) or string.find(low, "toxic", 1, true)
                        or string.find(low, "hazard", 1, true) or string.find(low, "void", 1, true) then
                        return true
                    end
                    if inst:GetAttribute("Kill") or inst:GetAttribute("Damage") then
                        return true
                    end
                    return false
                end

                local ovParams = OverlapParams.new()
                ovParams.FilterType = Enum.RaycastFilterType.Exclude
                ovParams.FilterDescendantsInstances = { char, Workspace:FindFirstChild("zones") }

                local function isGoodLanding(pt)
                    local ceil = Workspace:Raycast(pt + Vector3.new(0, 4, 0), Vector3.new(0, 55, 0), rayParams)
                    local startY = ceil and 20 or 250
                    local distY = ceil and -80 or -500
                    local gHit = Workspace:Raycast(pt + Vector3.new(0, startY, 0), Vector3.new(0, distY, 0), rayParams)
                    if not gHit or not gHit.Instance or isHazardPart(gHit.Instance) then return nil end
                    local stand = gHit.Position + Vector3.new(0, 3.5, 0)
                    -- Reject if inside a solid object/wall or under low ceiling
                    if Workspace:Raycast(stand, Vector3.new(0, 6, 0), rayParams) then return nil end
                    local inside = Workspace:GetPartBoundsInBox(CFrame.new(stand + Vector3.new(0, 1, 0)), Vector3.new(2.5, 4, 2.5), ovParams)
                    for _, b in ipairs(inside) do
                        if b.CanCollide and not b:IsDescendantOf(char) then
                            return nil
                        end
                    end
                    -- Reject if submerged under Terrain water
                    local wHit = Workspace:Raycast(stand + Vector3.new(0, 60, 0), Vector3.new(0, -65, 0), waterParams)
                    if wHit and wHit.Material == Enum.Material.Water and wHit.Position.Y > stand.Y - 1.5 then
                        return nil
                    end
                    return stand
                end

                local landed = isGoodLanding(finalPos)
                if not landed then
                    for _, r in ipairs({10, 20, 35, 55, 80}) do
                        for a = 0, 315, 45 do
                            local rad = math.rad(a)
                            local cand = isGoodLanding(finalPos + Vector3.new(math.cos(rad) * r, 0, math.sin(rad) * r))
                            if cand then
                                landed = cand
                                break
                            end
                        end
                        if landed then break end
                    end
                end
                finalPos = landed or (finalPos + Vector3.new(0, 3.5, 0))
            end

            -- For AutoFarm spots, snap to nearest shoreline/dock facing open water
            if opts and opts.WaterEdge then
                local standPos, wPos = findWaterFishingSpot(finalPos)
                if standPos and wPos then
                    finalPos = standPos
                    lookAt = wPos
                end
            end

            local targetCFrame
            if lookAt then
                targetCFrame = CFrame.lookAt(finalPos, Vector3.new(lookAt.X, finalPos.Y, lookAt.Z))
            else
                targetCFrame = CFrame.new(finalPos)
            end

            char:PivotTo(targetCFrame)
            task.wait(0.15)

            if root and root.Parent then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                root.Anchored = false
            end

            Hub.Notify("Teleport", "Arrived", 2)
        end)
        isTeleporting = false
    end)
end

--------------------------------------------------------------------------------
-- 10. USER INTERFACE TABS & CONTROLS (Sleek Dark Slate Oceanic UI)
--------------------------------------------------------------------------------
local btnStyle = { style = "dark" }

local farmTab = Hub.CreateTab("Fishing", {
    Icon = "🎣",
    Size = 18,
    Color = Color3.fromRGB(95, 165, 215),
    ActiveColor = Color3.fromRGB(130, 195, 240)
})

Hub.CreateSection(farmTab, "Automation")

Hub.CreateToggle(farmTab, "Auto Cast", Config.AutoCast, function(val)
    Config.AutoCast = val
    Hub.Notify("Auto Cast", val and "Enabled" or "Disabled", 2)
end)

Hub.CreateSlider(farmTab, "Cast Power", 10, 100, Config.CastPower, "%", function(val)
    Config.CastPower = val
end)

Hub.CreateToggle(farmTab, "Auto Shake", Config.AutoShake, function(val)
    Config.AutoShake = val
    Hub.Notify("Auto Shake", val and "Enabled" or "Disabled", 2)
end)

Hub.CreateToggle(farmTab, "Instant Reel", Config.AutoReel, function(val)
    Config.AutoReel = val
end)

-- Section: Sales
Hub.CreateSection(farmTab, "Sales")

Hub.CreateButton(farmTab, "Sell All Fish", function()
    task.spawn(function()
        local ok = executeAutoSell()
        Hub.Notify("Sales", ok and "Sold fish" or "Nothing to sell", 2)
        updateBackpackValueLabel()
    end)
end, btnStyle)

Hub.CreateButton(farmTab, "Sell Held Fish", function()
    task.spawn(function()
        local _, msg = executeSellHeldFish()
        Hub.Notify("Sales", msg, 2)
        updateBackpackValueLabel()
    end)
end, btnStyle)

Hub.CreateToggle(farmTab, "Auto Sell", Config.AutoSell, function(val)
    Config.AutoSell = val
end)

Hub.CreateToggle(farmTab, "Keep Rare Fish", Config.KeepRareFish, function(val)
    Config.KeepRareFish = val
end)

Hub.CreateToggle(farmTab, "Keep Mutated Fish", Config.KeepMutatedFish, function(val)
    Config.KeepMutatedFish = val
end)

Hub.CreateToggle(farmTab, "Auto Favourite Rare", Config.AutoFavouriteRare, function(val)
    Config.AutoFavouriteRare = val
end)

Hub.CreateSlider(farmTab, "Auto Sell Interval", 15, 300, Config.AutoSellInterval, "s", function(val)
    Config.AutoSellInterval = val
end)

-- Section: Target Fish Farm
Hub.CreateSection(farmTab, "Target Fish Farm")

local fishOptions = {}
for _, f in ipairs(TargetFishRegistry) do
    table.insert(fishOptions, f.Name .. " (" .. f.Zone .. ")")
end

Hub.CreateDropdown(farmTab, "Target Fish", fishOptions, fishOptions[1], function(val)
    local name = val:match("^(.-)%s*%(") or val
    for _, f in ipairs(TargetFishRegistry) do
        if f.Name == name then
            currentTargetFish = f
            if Config.AutoFarmFish then
                safeTeleport(f.Pos, f.LookAt, { WaterEdge = true, ZoneName = f.Zone })
                if Config.AutoEquipTargetBait and f.Bait then
                    equipBaitRemote(f.Bait)
                end
            end
            break
        end
    end
end)

Hub.CreateToggle(farmTab, "Auto Farm Fish", Config.AutoFarmFish, function(val)
    Config.AutoFarmFish = val
    if val then
        Config.AutoFarmItem = false
        Config.AutoFarmSpot = false
        Config.AutoCast = true
        Config.AutoShake = true
        Config.AutoReel = true
        if currentTargetFish then
            safeTeleport(currentTargetFish.Pos, currentTargetFish.LookAt, { WaterEdge = true, ZoneName = currentTargetFish.Zone })
            if Config.AutoEquipTargetBait and currentTargetFish.Bait then
                equipBaitRemote(currentTargetFish.Bait)
            end
            Hub.Notify("Target Fish", "Farming " .. currentTargetFish.Name .. " (" .. currentTargetFish.Zone .. ")", 3)
        end
    else
        Config.AutoCast = false
        Config.AutoShake = false
        Config.AutoReel = false
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum:UnequipTools() end
        Hub.Notify("Target Fish", "Auto Farm Fish Disabled", 2)
    end
end)

Hub.CreateToggle(farmTab, "Auto Equip Bait", Config.AutoEquipTargetBait, function(val)
    Config.AutoEquipTargetBait = val
    if val and currentTargetFish and currentTargetFish.Bait then
        equipBaitRemote(currentTargetFish.Bait)
    end
end)

Hub.CreateButton(farmTab, "Go to Fish", function()
    if currentTargetFish then
        safeTeleport(currentTargetFish.Pos, currentTargetFish.LookAt, { WaterEdge = true, ZoneName = currentTargetFish.Zone })
        if Config.AutoEquipTargetBait and currentTargetFish.Bait then
            equipBaitRemote(currentTargetFish.Bait)
        end
    end
end, btnStyle)

-- Section: Target Item Farm
Hub.CreateSection(farmTab, "Target Item Farm")

local itemOptions = {}
for _, itm in ipairs(TargetItemRegistry) do
    table.insert(itemOptions, itm.Name .. " (" .. itm.Spot .. ")")
end

Hub.CreateDropdown(farmTab, "Target Item", itemOptions, itemOptions[1], function(val)
    local name = val:match("^(.-)%s*%(") or val
    for _, itm in ipairs(TargetItemRegistry) do
        if itm.Name == name then
            currentTargetItem = itm
            if Config.AutoFarmItem then
                safeTeleport(itm.Pos, itm.LookAt, { WaterEdge = true })
                if itm.RecommendedBait then
                    equipBaitRemote(itm.RecommendedBait)
                end
            end
            break
        end
    end
end)

Hub.CreateToggle(farmTab, "Auto Farm Items", Config.AutoFarmItem, function(val)
    Config.AutoFarmItem = val
    if val then
        Config.AutoFarmFish = false
        Config.AutoFarmSpot = false
        Config.AutoCast = true
        Config.AutoShake = true
        Config.AutoReel = true
        if currentTargetItem then
            safeTeleport(currentTargetItem.Pos, currentTargetItem.LookAt, { WaterEdge = true })
            if currentTargetItem.RecommendedBait then
                equipBaitRemote(currentTargetItem.RecommendedBait)
            end
            Hub.Notify("Target Item", "Farming " .. currentTargetItem.Name .. " at " .. currentTargetItem.Spot, 3)
        end
    else
        Config.AutoCast = false
        Config.AutoShake = false
        Config.AutoReel = false
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum:UnequipTools() end
        Hub.Notify("Target Item", "Auto Farm Items Disabled", 2)
    end
end)

Hub.CreateButton(farmTab, "Go to Item", function()
    if currentTargetItem then
        safeTeleport(currentTargetItem.Pos, currentTargetItem.LookAt, { WaterEdge = true })
        if currentTargetItem.RecommendedBait then
            equipBaitRemote(currentTargetItem.RecommendedBait)
        end
    end
end, btnStyle)

-- Section: Best Farming Spots
Hub.CreateSection(farmTab, "Best Spots")

local bestSpotOptions = {}
for _, sp in ipairs(BestSpotsRegistry) do
    table.insert(bestSpotOptions, sp.Name)
end

Hub.CreateDropdown(farmTab, "Best Spot", bestSpotOptions, bestSpotOptions[1], function(val)
    for _, sp in ipairs(BestSpotsRegistry) do
        if sp.Name == val then
            currentBestSpot = sp
            if Config.AutoFarmSpot then
                safeTeleport(sp.Pos, sp.LookAt, { WaterEdge = true })
            end
            break
        end
    end
end)

Hub.CreateButton(farmTab, "Go to Spot", function()
    if currentBestSpot then
        safeTeleport(currentBestSpot.Pos, currentBestSpot.LookAt, { WaterEdge = true })
    end
end, btnStyle)

Hub.CreateToggle(farmTab, "Auto Farm Spot", Config.AutoFarmSpot, function(val)
    Config.AutoFarmSpot = val
    if val then
        Config.AutoFarmFish = false
        Config.AutoFarmItem = false
        Config.AutoCast = true
        Config.AutoShake = true
        Config.AutoReel = true
        if currentBestSpot then
            safeTeleport(currentBestSpot.Pos, currentBestSpot.LookAt, { WaterEdge = true })
            Hub.Notify("Spot Farm", "Farming at " .. currentBestSpot.Name, 3)
        end
    else
        Config.AutoCast = false
        Config.AutoShake = false
        Config.AutoReel = false
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum:UnequipTools() end
        Hub.Notify("Spot Farm", "Auto Farm Spot Disabled", 2)
    end
end)

-- Section: Active Events
Hub.CreateSection(farmTab, "Events")
local eventList = getActiveEventsList()
currentTargetEvent = eventList[1]
local eventOptions = {}
for _, ev in ipairs(eventList) do table.insert(eventOptions, ev.Display) end

local eventDropdown = Hub.CreateDropdown(farmTab, "Event", eventOptions, eventOptions[1], function(val)
    for _, ev in ipairs(eventList) do
        if ev.Display == val then
            currentTargetEvent = ev
            break
        end
    end
end)

Hub.CreateButton(farmTab, "Refresh Events", function()
    eventList = getActiveEventsList()
    currentTargetEvent = eventList[1]
    local opts = {}
    for _, ev in ipairs(eventList) do table.insert(opts, ev.Display) end
    if eventDropdown and eventDropdown.Refresh then eventDropdown:Refresh(opts) end
    Hub.Notify("Events", "Found " .. tostring(#opts) .. " active zones/events", 2)
end, btnStyle)

Hub.CreateButton(farmTab, "Go to Event", function()
    if currentTargetEvent and currentTargetEvent.Pos then
        safeTeleport(currentTargetEvent.Pos, currentTargetEvent.LookAt, { WaterEdge = true })
    else
        Hub.Notify("Events", "No active event selected", 2)
    end
end, btnStyle)

Hub.CreateToggle(farmTab, "Auto Farm Event", Config.AutoFarmEvent, function(val)
    Config.AutoFarmEvent = val
    if val then
        Config.AutoFarmFish = false
        Config.AutoFarmItem = false
        Config.AutoFarmSpot = false
        Config.AutoCast = true
        Config.AutoShake = true
        Config.AutoReel = true
        if currentTargetEvent and currentTargetEvent.Pos then
            safeTeleport(currentTargetEvent.Pos, currentTargetEvent.LookAt, { WaterEdge = true })
            Hub.Notify("Events", "Farming " .. currentTargetEvent.Name, 3)
        else
            Hub.Notify("Events", "Select an active event first", 2)
        end
    else
        Config.AutoCast = false
        Config.AutoShake = false
        Config.AutoReel = false
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum:UnequipTools() end
        Hub.Notify("Events", "Stopped", 2)
    end
end)

local shopTab = Hub.CreateTab("Shop", {
    Icon = "🛒",
    Size = 18,
    Color = Color3.fromRGB(195, 155, 85),
    ActiveColor = Color3.fromRGB(225, 185, 115)
})

-- Section: Fishing Rods
Hub.CreateSection(shopTab, "Rods")
local selectedRod = RodRegistry[1]
local function formatRodOption(item)
    local pStr = item.DisplayPrice and formatPrice(item.DisplayPrice) or "Task/Special"
    if item.IsRandom then
        local found = findRandomRodOnMap()
        return item.Name .. " | " .. pStr .. (found and " [ON MAP]" or " [Not on Map]")
    end
    return item.Name .. " | " .. pStr
end
local rodOptions = {}
for _, item in ipairs(RodRegistry) do
    table.insert(rodOptions, formatRodOption(item))
end
local rodDropdown = Hub.CreateDropdown(shopTab, "Rod", rodOptions, rodOptions[1], function(val)
    local name = val:match("^(.-)%s*|") or val
    for _, item in ipairs(RodRegistry) do
        if item.Name == name then
            selectedRod = item
            break
        end
    end
end)
Hub.CreateToggle(shopTab, "Show Path to Rod", Config.ShowRodPath, function(val)
    Config.ShowRodPath = val
    if not val then
        clearWaypointPath()
    elseif selectedRod then
        local _, mp = false, nil
        if selectedRod.IsRandom then
            _, mp = findRandomRodOnMap()
        end
        local rp = resolveRodTargetPos(selectedRod, mp)
        if rp then
            setWaypointPath(rp, selectedRod.Name .. " (" .. tostring(selectedRod.From or "Target") .. ")")
        end
    end
end)
Hub.CreateButton(shopTab, "Rod Info", function()
    if selectedRod then
        showRodTasksHUD(selectedRod)
        if selectedRod.IsRandom and rodDropdown and rodDropdown.Refresh then
            local refreshed = {}
            for _, item in ipairs(RodRegistry) do
                table.insert(refreshed, formatRodOption(item))
            end
            rodDropdown:Refresh(refreshed)
        end
    end
end, btnStyle)
Hub.CreateButton(shopTab, "Buy Rod", function()
    if selectedRod then
        local ok = purchaseRemote(selectedRod.Name, "rod", selectedRod.Pos, 1, selectedRod)
        if not ok and (selectedRod.ReqText ~= "None" or selectedRod.Hint ~= "") then
            showRodTasksHUD(selectedRod)
        end
    end
end, btnStyle)

-- Section: Totems & Relics
Hub.CreateSection(shopTab, "Totems")
local selectedTotem = TotemRegistry[1]
local totemOptions = {}
for _, item in ipairs(TotemRegistry) do
    table.insert(totemOptions, item.Name .. " | " .. formatPrice(item.Price))
end
Hub.CreateDropdown(shopTab, "Totem", totemOptions, totemOptions[1], function(val)
    local name = val:match("^(.-)%s*|") or val
    for _, item in ipairs(TotemRegistry) do
        if item.Name == name then
            selectedTotem = item
            break
        end
    end
end)
Hub.CreateButton(shopTab, "Buy Totem", function()
    if selectedTotem then
        purchaseRemote(selectedTotem.Name, "item", selectedTotem.Pos, 1)
    end
end, btnStyle)

-- Section: Diving & Gear
Hub.CreateSection(shopTab, "Gear")
local selectedGear = GearRegistry[1]
local gearOptions = {}
for _, item in ipairs(GearRegistry) do
    table.insert(gearOptions, item.Name .. " | " .. formatPrice(item.Price))
end
Hub.CreateDropdown(shopTab, "Gear", gearOptions, gearOptions[1], function(val)
    local name = val:match("^(.-)%s*|") or val
    for _, item in ipairs(GearRegistry) do
        if item.Name == name then
            selectedGear = item
            break
        end
    end
end)
Hub.CreateButton(shopTab, "Buy Gear", function()
    if selectedGear then
        purchaseRemote(selectedGear.Name, "item", selectedGear.Pos, 1)
    end
end, btnStyle)

-- Section: Utility & Tools
Hub.CreateSection(shopTab, "Tools")
local selectedUtility = UtilityRegistry[1]
local utilityOptions = {}
for _, item in ipairs(UtilityRegistry) do
    table.insert(utilityOptions, item.Name .. " | " .. formatPrice(item.Price))
end
Hub.CreateDropdown(shopTab, "Tool", utilityOptions, utilityOptions[1], function(val)
    local name = val:match("^(.-)%s*|") or val
    for _, item in ipairs(UtilityRegistry) do
        if item.Name == name then
            selectedUtility = item
            break
        end
    end
end)
Hub.CreateButton(shopTab, "Buy Tool", function()
    if selectedUtility then
        purchaseRemote(selectedUtility.Name, "item", selectedUtility.Pos, 1)
    end
end, btnStyle)

-- Section: Bait & Crates
Hub.CreateSection(shopTab, "Bait")
local selectedBait = BaitRegistry[1]
local baitOptions = {}
for _, item in ipairs(BaitRegistry) do
    table.insert(baitOptions, item.Name .. " | " .. formatPrice(item.Price))
end
Hub.CreateDropdown(shopTab, "Bait", baitOptions, baitOptions[1], function(val)
    local name = val:match("^(.-)%s*|") or val
    for _, item in ipairs(BaitRegistry) do
        if item.Name == name then
            selectedBait = item
            break
        end
    end
end)
Hub.CreateButton(shopTab, "Buy Bait", function()
    if selectedBait then
        purchaseRemote(selectedBait.Name, "bait", selectedBait.Pos, 1)
    end
end, btnStyle)

-- Section: Boats
Hub.CreateSection(shopTab, "Boats")
local selectedBoat = BoatRegistry[1]
local boatOptions = {}
for _, item in ipairs(BoatRegistry) do
    table.insert(boatOptions, item.Name .. " | " .. formatPrice(item.Price))
end
Hub.CreateDropdown(shopTab, "Boat", boatOptions, boatOptions[1], function(val)
    local name = val:match("^(.-)%s*|") or val
    for _, item in ipairs(BoatRegistry) do
        if item.Name == name then
            selectedBoat = item
            break
        end
    end
end)
Hub.CreateButton(shopTab, "Buy Boat", function()
    if selectedBoat then
        purchaseBoat(selectedBoat.Name)
    end
end, btnStyle)

local openWorldMap
local tpTab = Hub.CreateTab("Teleports", {
    Icon = "📍",
    Size = 18,
    Color = Color3.fromRGB(150, 145, 210),
    ActiveColor = Color3.fromRGB(180, 175, 235)
})

Hub.CreateSection(tpTab, "Quick Actions")
Hub.CreateButton(tpTab, "Open 3D World Map", function()
    openWorldMap()
end, btnStyle)

local function tpToSpawnedBoat()
    local boat = getOwnedBoat()
    if not boat then
        Hub.Notify("Boat", "No spawned boat found", 2)
        return
    end
    local bp = boat:FindFirstChild("Base") or boat:FindFirstChildWhichIsA("VehicleSeat", true) or boat:FindFirstChildWhichIsA("BasePart")
    local p = bp and bp.Position or boat:GetPivot().Position
    if p.Y < -400 or (not bp and p.Magnitude < 10) then
        Hub.Notify("Boat", "Boat is despawned / in void — respawn it", 3)
        return
    end
    safeTeleport(p + Vector3.new(0, 6, 0), p)
end

Hub.CreateButton(tpTab, "Teleport to Spawned Boat", tpToSpawnedBoat, btnStyle)

-- Section: Teleport to Player
Hub.CreateSection(tpTab, "Players")
local function getOtherPlayers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            table.insert(list, p.Name)
        end
    end
    table.sort(list)
    if #list == 0 then
        table.insert(list, "No other players")
    end
    return list
end
local playerOptions = getOtherPlayers()
local selectedPlayerName = playerOptions[1]
local playerDropdown = Hub.CreateDropdown(tpTab, "Player", playerOptions, playerOptions[1], function(val)
    selectedPlayerName = val
end)
Players.PlayerAdded:Connect(function()
    task.defer(function()
        if playerDropdown and playerDropdown.Refresh then
            playerDropdown:Refresh(getOtherPlayers())
        end
    end)
end)
Players.PlayerRemoving:Connect(function()
    task.defer(function()
        if playerDropdown and playerDropdown.Refresh then
            playerDropdown:Refresh(getOtherPlayers())
        end
    end)
end)
Hub.CreateButton(tpTab, "Refresh Players", function()
    local opts = getOtherPlayers()
    selectedPlayerName = opts[1]
    if playerDropdown and playerDropdown.Refresh then
        playerDropdown:Refresh(opts)
    end
end, btnStyle)
Hub.CreateButton(tpTab, "Teleport to Player", function()
    local pick = selectedPlayerName or (playerDropdown and playerDropdown.Value)
    if not pick or pick == "No other players" then
        local opts = getOtherPlayers()
        pick = opts[1]
    end
    local target = pick and Players:FindFirstChild(pick)
    if not target and pick then
        local low = string.lower(tostring(pick))
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and (string.lower(p.Name) == low or string.lower(p.DisplayName) == low) then
                target = p
                break
            end
        end
    end
    local loadingBoxPos = Vector3.new(434, -209, 11661)
    local tChar = target and (target.Character or Workspace:FindFirstChild(target.Name))
    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tPos = (tRoot and tRoot.Position) or (tChar and tChar:GetPivot().Position)
    local inLoadingBox = tPos and ((tPos - loadingBoxPos).Magnitude < 250)
    if inLoadingBox and tChar then
        local zObj = tChar:FindFirstChild("zone")
        local zPart = zObj and zObj:IsA("ObjectValue") and zObj.Value
        if zPart and zPart:IsA("BasePart") and (zPart.Position - loadingBoxPos).Magnitude > 300 then
            tPos = zPart.Position
            inLoadingBox = false
        end
    end
    if inLoadingBox or (target and target:GetAttribute("ExitedFromBox") == false) then
        Hub.Notify("Teleport", "Player is in loading screen", 2)
    elseif tPos and (tRoot or tPos.Magnitude > 25) then
        safeTeleport(tPos + Vector3.new(0, 2, 0), nil, { TargetPlayer = target })
    else
        Hub.Notify("Teleport", "Player not loaded yet", 2)
    end
end, btnStyle)

-- Interactive Top-Down World Map (80% Screen, TL/BR Resize, Island Silhouettes, Hover Tooltips, Layer Filters)
local worldMapGui = nil
local worldMapCleanup = nil
openWorldMap = function()
    if worldMapCleanup then
        pcall(worldMapCleanup)
        worldMapCleanup = nil
    end
    if worldMapGui then
        pcall(function() worldMapGui:Destroy() end)
        worldMapGui = nil
    end

    local cam = Workspace.CurrentCamera
    if not cam then return end

    local savedCamType = cam.CameraType
    local savedCamCF = cam.CFrame
    local savedCamFOV = cam.FieldOfView
    local savedFogStart = Lighting.FogStart
    local savedFogEnd = Lighting.FogEnd
    local savedAtmos = {}
    for _, inst in ipairs(Lighting:GetDescendants()) do
        if inst:IsA("Atmosphere") then
            savedAtmos[inst] = inst.Density
            inst.Density = 0
        end
    end
    Lighting.FogStart = 1000000
    Lighting.FogEnd = 1000000

    local lpRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local panX = lpRoot and lpRoot.Position.X or 0
    local panZ = lpRoot and lpRoot.Position.Z or 0
    local zoomY = 1400
    local tpBoatMode = false
    local showLayers = { Islands = true, Events = true, Fish = true, Players = true }

    worldMapGui = Instance.new("ScreenGui")
    worldMapGui.Name = "UHWorldMap"
    worldMapGui.ResetOnSpawn = false
    worldMapGui.IgnoreGuiInset = true
    worldMapGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    worldMapGui.Parent = getGuiRoot()

    local pinLayer = Instance.new("Frame")
    pinLayer.Name = "PinLayer"
    pinLayer.Size = UDim2.new(1, 0, 1, 0)
    pinLayer.BackgroundTransparency = 1
    pinLayer.ZIndex = 1
    pinLayer.Parent = worldMapGui

    -- Top Floating Control Pill
    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(0, 860, 0, 44)
    topBar.Position = UDim2.new(0.5, -430, 0, 14)
    topBar.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
    topBar.BackgroundTransparency = 0.12
    topBar.BorderSizePixel = 0
    topBar.ZIndex = 10
    topBar.Parent = worldMapGui
    local tbc = Instance.new("UICorner"); tbc.CornerRadius = UDim.new(0, 12); tbc.Parent = topBar
    local tbs = Instance.new("UIStroke"); tbs.Color = Color3.fromRGB(80, 175, 235); tbs.Thickness = 1.4; tbs.Parent = topBar

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(0, 130, 1, 0)
    titleLbl.Position = UDim2.new(0, 14, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.Text = "3D WORLD MAP"
    titleLbl.TextColor3 = Color3.fromRGB(125, 225, 255)
    titleLbl.TextSize = 13
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.ZIndex = 11
    titleLbl.Parent = topBar

    local coordLbl = Instance.new("TextLabel")
    coordLbl.Size = UDim2.new(0, 155, 1, 0)
    coordLbl.Position = UDim2.new(0, 144, 0, 0)
    coordLbl.BackgroundTransparency = 1
    coordLbl.Font = Enum.Font.Code
    coordLbl.Text = "X: 0  Z: 0"
    coordLbl.TextColor3 = Color3.fromRGB(185, 210, 235)
    coordLbl.TextSize = 11
    coordLbl.TextXAlignment = Enum.TextXAlignment.Left
    coordLbl.ZIndex = 11
    coordLbl.Parent = topBar

    local function makeTopBtn(txt, xPos, w, col, onClick)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, w, 0, 28)
        b.Position = UDim2.new(0, xPos, 0, 8)
        b.BackgroundColor3 = col
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamSemibold
        b.Text = txt
        b.TextColor3 = Color3.fromRGB(240, 246, 255)
        b.TextSize = 11
        b.ZIndex = 11
        b.Parent = topBar
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = b
        b.MouseButton1Click:Connect(function() onClick(b) end)
        return b
    end

    local layerSpecs = {
        { Key = "Islands", Color = Color3.fromRGB(45, 115, 78) },
        { Key = "Events",  Color = Color3.fromRGB(155, 58, 58) },
        { Key = "Fish",    Color = Color3.fromRGB(45, 105, 165) },
        { Key = "Players", Color = Color3.fromRGB(125, 105, 45) },
    }
    local lx = 305
    for _, spec in ipairs(layerSpecs) do
        makeTopBtn(spec.Key, lx, 62, spec.Color, function(btn)
            showLayers[spec.Key] = not showLayers[spec.Key]
            btn.BackgroundColor3 = showLayers[spec.Key] and spec.Color or Color3.fromRGB(32, 38, 48)
            btn.TextTransparency = showLayers[spec.Key] and 0 or 0.45
        end)
        lx = lx + 67
    end

    makeTopBtn("TP: Player", 578, 84, Color3.fromRGB(34, 95, 145), function(btn)
        tpBoatMode = not tpBoatMode
        btn.Text = tpBoatMode and "TP: Boat" or "TP: Player"
        btn.BackgroundColor3 = tpBoatMode and Color3.fromRGB(42, 130, 125) or Color3.fromRGB(34, 95, 145)
    end)

    makeTopBtn("Center", 668, 58, Color3.fromRGB(35, 46, 64), function()
        local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if r then panX, panZ = r.Position.X, r.Position.Z end
        zoomY = 1400
    end)

    makeTopBtn("-", 732, 26, Color3.fromRGB(35, 46, 64), function()
        zoomY = math.clamp(zoomY * 1.3, 180, 9000)
    end)
    makeTopBtn("+", 762, 26, Color3.fromRGB(35, 46, 64), function()
        zoomY = math.clamp(zoomY * 0.75, 180, 9000)
    end)

    local closeBtn = makeTopBtn("Close", 796, 54, Color3.fromRGB(145, 48, 54), function()
        if worldMapCleanup then worldMapCleanup() end
    end)
    closeBtn.Font = Enum.Font.GothamBold

    -- Left Compact Active Events Drawer
    local evPanel = Instance.new("Frame")
    evPanel.Size = UDim2.new(0, 245, 0, 320)
    evPanel.Position = UDim2.new(0, 14, 0, 70)
    evPanel.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
    evPanel.BackgroundTransparency = 0.14
    evPanel.BorderSizePixel = 0
    evPanel.ZIndex = 10
    evPanel.Parent = worldMapGui
    local epc = Instance.new("UICorner"); epc.CornerRadius = UDim.new(0, 10); epc.Parent = evPanel
    local eps = Instance.new("UIStroke"); eps.Color = Color3.fromRGB(255, 110, 95); eps.Thickness = 1.2; eps.Parent = evPanel

    local evTitle = Instance.new("TextLabel")
    evTitle.Size = UDim2.new(1, -76, 0, 30)
    evTitle.Position = UDim2.new(0, 12, 0, 2)
    evTitle.BackgroundTransparency = 1
    evTitle.Font = Enum.Font.GothamBold
    evTitle.Text = "ACTIVE EVENTS"
    evTitle.TextColor3 = Color3.fromRGB(255, 145, 130)
    evTitle.TextSize = 12
    evTitle.TextXAlignment = Enum.TextXAlignment.Left
    evTitle.ZIndex = 11
    evTitle.Parent = evPanel

    local evRefreshBtn = Instance.new("TextButton")
    evRefreshBtn.Size = UDim2.new(0, 58, 0, 22)
    evRefreshBtn.Position = UDim2.new(1, -66, 0, 6)
    evRefreshBtn.BackgroundColor3 = Color3.fromRGB(35, 45, 62)
    evRefreshBtn.BorderSizePixel = 0
    evRefreshBtn.Font = Enum.Font.GothamSemibold
    evRefreshBtn.Text = "Refresh"
    evRefreshBtn.TextColor3 = Color3.fromRGB(220, 235, 255)
    evRefreshBtn.TextSize = 10
    evRefreshBtn.ZIndex = 11
    evRefreshBtn.Parent = evPanel
    local erc = Instance.new("UICorner"); erc.CornerRadius = UDim.new(0, 6); erc.Parent = evRefreshBtn

    local evScroll = Instance.new("ScrollingFrame")
    evScroll.Size = UDim2.new(1, -14, 1, -40)
    evScroll.Position = UDim2.new(0, 7, 0, 34)
    evScroll.BackgroundTransparency = 1
    evScroll.BorderSizePixel = 0
    evScroll.ScrollBarThickness = 3
    evScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    evScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    evScroll.ZIndex = 11
    evScroll.Parent = evPanel
    local evListLayout = Instance.new("UIListLayout")
    evListLayout.Padding = UDim.new(0, 5)
    evListLayout.Parent = evScroll

    -- Bottom Hint Pill
    local hintLbl = Instance.new("TextLabel")
    hintLbl.Size = UDim2.new(0, 520, 0, 26)
    hintLbl.Position = UDim2.new(0.5, -260, 1, -36)
    hintLbl.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
    hintLbl.BackgroundTransparency = 0.2
    hintLbl.BorderSizePixel = 0
    hintLbl.Font = Enum.Font.Gotham
    hintLbl.Text = "Left-Click World: Teleport  |  Right-Drag: Pan  |  Scroll: Zoom  |  Hover Pins: Info"
    hintLbl.TextColor3 = Color3.fromRGB(200, 220, 240)
    hintLbl.TextSize = 11
    hintLbl.ZIndex = 10
    hintLbl.Parent = worldMapGui
    local hlc = Instance.new("UICorner"); hlc.CornerRadius = UDim.new(0, 8); hlc.Parent = hintLbl

    -- Fisch Radar-Style Hover Tooltip
    local tooltip = Instance.new("Frame")
    tooltip.Visible = false
    tooltip.AutomaticSize = Enum.AutomaticSize.XY
    tooltip.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
    tooltip.BackgroundTransparency = 0.08
    tooltip.BorderSizePixel = 0
    tooltip.ZIndex = 30
    tooltip.Parent = worldMapGui
    local ttc = Instance.new("UICorner"); ttc.CornerRadius = UDim.new(0, 7); ttc.Parent = tooltip
    local tts = Instance.new("UIStroke"); tts.Color = Color3.fromRGB(95, 200, 255); tts.Thickness = 1.4; tts.Parent = tooltip
    local ttp = Instance.new("UIPadding")
    ttp.PaddingLeft = UDim.new(0, 10); ttp.PaddingRight = UDim.new(0, 10)
    ttp.PaddingTop = UDim.new(0, 6); ttp.PaddingBottom = UDim.new(0, 6)
    ttp.Parent = tooltip
    local ttl = Instance.new("TextLabel")
    ttl.AutomaticSize = Enum.AutomaticSize.XY
    ttl.BackgroundTransparency = 1
    ttl.Font = Enum.Font.GothamBold
    ttl.TextColor3 = Color3.fromRGB(235, 248, 255)
    ttl.TextSize = 12
    ttl.TextXAlignment = Enum.TextXAlignment.Left
    ttl.ZIndex = 31
    ttl.Parent = tooltip

    local function teleportTargetTo(pos)
        if not pos then return end
        if tpBoatMode then
            teleportBoatTo(pos)
        else
            safeTeleport(pos, pos, { WaterEdge = true })
        end
    end

    -- Build static + dynamic pin specs
    local pinPool = {}
    local function getPin(idx)
        if not pinPool[idx] then
            local b = Instance.new("TextButton")
            b.BorderSizePixel = 0
            b.Text = ""
            b.AutoButtonColor = false
            b.ZIndex = 4
            b.Parent = pinLayer
            local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = b
            local s = Instance.new("UIStroke"); s.Thickness = 1.5; s.Color = Color3.fromRGB(255, 255, 255); s.Parent = b
            pinPool[idx] = { Btn = b, Stroke = s, Data = nil }
            b.MouseEnter:Connect(function()
                local d = pinPool[idx].Data
                if not d then return end
                ttl.Text = d.Tip
                tts.Color = d.Color
                tooltip.Position = UDim2.new(0, b.Position.X.Offset + 16, 0, math.max(64, b.Position.Y.Offset - 18))
                tooltip.Visible = true
            end)
            b.MouseLeave:Connect(function()
                tooltip.Visible = false
            end)
            b.MouseButton1Click:Connect(function()
                local d = pinPool[idx].Data
                if d and d.Pos then
                    teleportTargetTo(d.Pos)
                end
            end)
        end
        return pinPool[idx]
    end

    local cachedIslands = {}
    local zp = Workspace:FindFirstChild("zones") and Workspace.zones:FindFirstChild("player")
    if zp then
        local seenIsl = {}
        for _, p in ipairs(zp:GetChildren()) do
            if p:IsA("BasePart") and not seenIsl[p.Name] then
                seenIsl[p.Name] = true
                table.insert(cachedIslands, { Name = p.Name, Pos = p.Position })
            end
        end
    end

    local cachedEvents = {}
    local function refreshEventDrawer()
        for _, ch in ipairs(evScroll:GetChildren()) do
            if not ch:IsA("UIListLayout") then ch:Destroy() end
        end
        cachedEvents = getActiveEventsList()
        for _, ev in ipairs(cachedEvents) do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 32)
            row.BackgroundColor3 = Color3.fromRGB(20, 27, 40)
            row.BorderSizePixel = 0
            row.ZIndex = 12
            row.Parent = evScroll
            local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 6); rc.Parent = row

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -56, 1, 0)
            lbl.Position = UDim2.new(0, 8, 0, 0)
            lbl.BackgroundTransparency = 1
            lbl.Font = Enum.Font.GothamSemibold
            lbl.Text = ev.Display
            lbl.TextColor3 = ev.Pos and Color3.fromRGB(245, 225, 220) or Color3.fromRGB(140, 150, 170)
            lbl.TextSize = 11
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.ZIndex = 13
            lbl.Parent = row

            if ev.Pos then
                local tpBtn = Instance.new("TextButton")
                tpBtn.Size = UDim2.new(0, 44, 0, 22)
                tpBtn.Position = UDim2.new(1, -48, 0, 5)
                tpBtn.BackgroundColor3 = Color3.fromRGB(175, 62, 62)
                tpBtn.BorderSizePixel = 0
                tpBtn.Font = Enum.Font.GothamBold
                tpBtn.Text = "TP"
                tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                tpBtn.TextSize = 10
                tpBtn.ZIndex = 13
                tpBtn.Parent = row
                local tpc = Instance.new("UICorner"); tpc.CornerRadius = UDim.new(0, 5); tpc.Parent = tpBtn
                tpBtn.MouseButton1Click:Connect(function()
                    teleportTargetTo(ev.Pos)
                end)
            end
        end
    end
    evRefreshBtn.MouseButton1Click:Connect(refreshEventDrawer)
    refreshEventDrawer()

    local function raycastAtMouse(mx, my)
        local ray = cam:ViewportPointToRay(mx, my)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        if LocalPlayer.Character then params.FilterDescendantsInstances = { LocalPlayer.Character } end
        local hit = Workspace:Raycast(ray.Origin, ray.Direction * 15000, params)
        if hit then
            return hit.Position + Vector3.new(0, 4, 0)
        end
        if math.abs(ray.Direction.Y) > 0.001 then
            local t = (135 - ray.Origin.Y) / ray.Direction.Y
            if t > 0 then
                return ray.Origin + ray.Direction * t
            end
        end
        return nil
    end

    local panning = false
    local lastMouse = Vector2.zero
    local conns = {}

    table.insert(conns, UserInputService.InputBegan:Connect(function(inp, gp)
        if gp then return end
        if inp.KeyCode == Enum.KeyCode.Escape then
            if worldMapCleanup then worldMapCleanup() end
            return
        end
        if inp.UserInputType == Enum.UserInputType.MouseButton2 or inp.UserInputType == Enum.UserInputType.MouseButton3 then
            panning = true
            lastMouse = UserInputService:GetMouseLocation()
        elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
            local pos = raycastAtMouse(inp.Position.X, inp.Position.Y)
            if pos then
                teleportTargetTo(pos)
            end
        end
    end))

    table.insert(conns, UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton2 or inp.UserInputType == Enum.UserInputType.MouseButton3 then
            panning = false
        end
    end))

    table.insert(conns, UserInputService.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseWheel then
            zoomY = math.clamp(zoomY * (inp.Position.Z > 0 and 0.85 or 1.18), 180, 9000)
        elseif panning and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local cur = UserInputService:GetMouseLocation()
            local delta = cur - lastMouse
            lastMouse = cur
            local scale = zoomY / 750
            panX = panX - delta.X * scale
            panZ = panZ - delta.Y * scale
        end
    end))

    local lastEvScan = 0
    table.insert(conns, RunService.RenderStepped:Connect(function()
        cam.CameraType = Enum.CameraType.Scriptable
        cam.FieldOfView = 70
        local target = Vector3.new(panX, 130, panZ)
        cam.CFrame = CFrame.lookAt(target + Vector3.new(0, zoomY, 0), target, Vector3.new(0, 0, -1))

        local mPos = UserInputService:GetMouseLocation()
        local wHit = raycastAtMouse(mPos.X, mPos.Y)
        if wHit then
            coordLbl.Text = string.format("X:%d Z:%d", math.floor(wHit.X), math.floor(wHit.Z))
        end

        if tick() - lastEvScan > 4 then
            lastEvScan = tick()
            cachedEvents = getActiveEventsList()
        end

        local items = {}
        if showLayers.Islands then
            for _, isl in ipairs(cachedIslands) do
                table.insert(items, { Pos = isl.Pos, Color = Color3.fromRGB(70, 220, 145), Size = 9, Tip = "[ISLAND] " .. isl.Name })
            end
        end
        if showLayers.Fish then
            local fz = Workspace:FindFirstChild("zones") and Workspace.zones:FindFirstChild("fishing")
            if fz then
                for _, z in ipairs(fz:GetChildren()) do
                    if z:IsA("BasePart") and not isRealEventObj(z) then
                        table.insert(items, { Pos = z.Position, Color = Color3.fromRGB(90, 180, 255), Size = 8, Tip = "[ZONE] " .. z.Name })
                    end
                end
            end
        end
        if showLayers.Events then
            for _, ev in ipairs(cachedEvents) do
                if ev.Pos then
                    table.insert(items, { Pos = ev.Pos, Color = Color3.fromRGB(255, 85, 85), Size = 13, Tip = "[EVENT] " .. ev.Display })
                end
            end
        end
        if showLayers.Players then
            for _, plr in ipairs(Players:GetPlayers()) do
                local pr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if pr then
                    local isMe = (plr == LocalPlayer)
                    table.insert(items, {
                        Pos = pr.Position,
                        Color = isMe and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(255, 220, 80),
                        Size = isMe and 12 or 9,
                        Tip = isMe and "[YOU]" or ("[PLAYER] " .. plr.Name)
                    })
                end
            end
        end

        for i, it in ipairs(items) do
            local sp, onScreen = cam:WorldToViewportPoint(it.Pos)
            local p = getPin(i)
            if onScreen and sp.Z > 0 then
                p.Data = it
                p.Btn.Visible = true
                p.Btn.Size = UDim2.new(0, it.Size, 0, it.Size)
                p.Btn.Position = UDim2.new(0, sp.X - it.Size / 2, 0, sp.Y - it.Size / 2)
                p.Btn.BackgroundColor3 = it.Color
            else
                p.Btn.Visible = false
            end
        end
        for i = #items + 1, #pinPool do
            pinPool[i].Btn.Visible = false
        end
    end))

    worldMapCleanup = function()
        for _, c in ipairs(conns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(conns)
        cam.CameraType = savedCamType
        cam.CFrame = savedCamCF
        cam.FieldOfView = savedCamFOV
        Lighting.FogStart = savedFogStart
        Lighting.FogEnd = savedFogEnd
        for inst, dens in pairs(savedAtmos) do
            if inst and inst.Parent then inst.Density = dens end
        end
        if worldMapGui then
            pcall(function() worldMapGui:Destroy() end)
            worldMapGui = nil
        end
        worldMapCleanup = nil
    end
end
-- Section: Teleport to Event
Hub.CreateSection(tpTab, "Events")
local tpEventList = getActiveEventsList()
local tpSelectedEvent = tpEventList[1]
local tpEventOpts = {}
for _, ev in ipairs(tpEventList) do table.insert(tpEventOpts, ev.Display) end

local tpEventDropdown = Hub.CreateDropdown(tpTab, "Event", tpEventOpts, tpEventOpts[1], function(val)
    for _, ev in ipairs(tpEventList) do
        if ev.Display == val then
            tpSelectedEvent = ev
            break
        end
    end
end)

Hub.CreateButton(tpTab, "Refresh Events", function()
    tpEventList = getActiveEventsList()
    tpSelectedEvent = tpEventList[1]
    local opts = {}
    for _, ev in ipairs(tpEventList) do table.insert(opts, ev.Display) end
    if tpEventDropdown and tpEventDropdown.Refresh then tpEventDropdown:Refresh(opts) end
    Hub.Notify("Events", "Found " .. tostring(#opts) .. " active events", 2)
end, btnStyle)

Hub.CreateButton(tpTab, "Teleport to Event", function()
    if tpSelectedEvent and tpSelectedEvent.Pos then
        safeTeleport(tpSelectedEvent.Pos, tpSelectedEvent.LookAt, { WaterEdge = true })
    else
        Hub.Notify("Events", "No active event selected", 2)
    end
end, btnStyle)

Hub.CreateButton(tpTab, "Teleport Boat to Event", function()
    if tpSelectedEvent and tpSelectedEvent.Pos then
        teleportBoatTo(tpSelectedEvent.Pos)
    else
        Hub.Notify("Events", "No active event selected", 2)
    end
end, btnStyle)

-- Section: Combined Locations & Areas (Tagged)
Hub.CreateSection(tpTab, "Locations & Areas")
local CombinedTpRegistry = {}
local function buildCombinedTeleports()
    table.clear(CombinedTpRegistry)
    local seenLabel = {}

    for _, item in ipairs(IslandRegistry) do
        local clean = (item.Name:gsub("%s*%b()", ""))
        local lbl = "[LOCATION] " .. clean
        if not seenLabel[lbl] then
            seenLabel[lbl] = true
            table.insert(CombinedTpRegistry, {
                Label = lbl,
                Pos = item.Pos,
                LookAt = item.LookAt,
                SpawnFolder = item.SpawnFolder,
                ZoneName = clean
            })
        end
    end

    for _, item in ipairs(PoiRegistry) do
        local clean = (item.Name:gsub("%s*%b()", ""))
        local lbl = "[SPOT] " .. clean
        if not seenLabel[lbl] then
            seenLabel[lbl] = true
            table.insert(CombinedTpRegistry, {
                Label = lbl,
                Pos = item.Pos,
                LookAt = item.LookAt
            })
        end
    end

    for _, sp in ipairs(BestSpotsRegistry) do
        local clean = (sp.Name:gsub("%s*%b()", ""))
        local lbl = "[FISH AREA] " .. clean
        if not seenLabel[lbl] then
            seenLabel[lbl] = true
            table.insert(CombinedTpRegistry, {
                Label = lbl,
                Pos = sp.Pos,
                LookAt = sp.LookAt,
                WaterEdge = true
            })
        end
    end

    local fZones = Workspace:FindFirstChild("zones") and Workspace.zones:FindFirstChild("fishing")
    if fZones then
        for _, z in ipairs(fZones:GetChildren()) do
            if z:IsA("BasePart") then
                local lbl = "[FISH AREA] " .. z.Name
                if not seenLabel[lbl] then
                    seenLabel[lbl] = true
                    table.insert(CombinedTpRegistry, {
                        Label = lbl,
                        Pos = z.Position,
                        WaterEdge = true
                    })
                end
            end
        end
    end

    for _, obj in ipairs(CollectionService:GetTagged("abundance")) do
        local ab = obj:FindFirstChild("Abundance")
        local abName = (ab and ab.Value and tostring(ab.Value)) or obj:GetAttribute("Abundance")
        local p = obj:IsA("BasePart") and obj.Position or (obj:IsA("Model") and obj:GetPivot().Position)
        if p then
            local lbl = abName and ("[FISH AREA] " .. tostring(abName) .. " - " .. obj.Name) or ("[FISH AREA] " .. obj.Name)
            if not seenLabel[lbl] then
                seenLabel[lbl] = true
                table.insert(CombinedTpRegistry, {
                    Label = lbl,
                    Pos = p,
                    WaterEdge = true
                })
            end
        end
    end

    table.sort(CombinedTpRegistry, function(a, b) return a.Label < b.Label end)
end
buildCombinedTeleports()

local selectedCombinedTp = CombinedTpRegistry[1]
local combinedOptions = {}
for _, item in ipairs(CombinedTpRegistry) do
    table.insert(combinedOptions, item.Label)
end
local combinedDropdown = Hub.CreateDropdown(tpTab, "Destination", combinedOptions, combinedOptions[1], function(val)
    for _, item in ipairs(CombinedTpRegistry) do
        if item.Label == val then
            selectedCombinedTp = item
            break
        end
    end
end)
Hub.CreateButton(tpTab, "Teleport", function()
    if selectedCombinedTp then
        safeTeleport(selectedCombinedTp.Pos, selectedCombinedTp.LookAt, { SpawnFolder = selectedCombinedTp.SpawnFolder, ZoneName = selectedCombinedTp.ZoneName, WaterEdge = selectedCombinedTp.WaterEdge })
    end
end, btnStyle)
Hub.CreateButton(tpTab, "Refresh Teleports", function()
    pcall(refreshLiveTeleports)
    buildCombinedTeleports()
    local newOpts = {}
    for _, item in ipairs(CombinedTpRegistry) do table.insert(newOpts, item.Label) end
    if combinedDropdown and combinedDropdown.Refresh then combinedDropdown:Refresh(newOpts) end
    local newNpcOpts = {}
    for _, item in ipairs(NpcRegistry) do table.insert(newNpcOpts, formatNpcOption(item)) end
    if npcDropdown and npcDropdown.Refresh then npcDropdown:Refresh(newNpcOpts) end
    Hub.Notify("Teleports", "Refreshed " .. tostring(#newOpts) .. " areas & " .. tostring(#newNpcOpts) .. " NPCs", 2)
end, btnStyle)

task.spawn(function()
    local lastCount = #CombinedTpRegistry
    local lastNpcCount = #NpcRegistry
    while true do
        task.wait(5)
        pcall(function()
            pcall(refreshLiveTeleports)
            buildCombinedTeleports()
            if #CombinedTpRegistry ~= lastCount then
                lastCount = #CombinedTpRegistry
                local newOpts = {}
                for _, item in ipairs(CombinedTpRegistry) do table.insert(newOpts, item.Label) end
                if combinedDropdown and combinedDropdown.Refresh then combinedDropdown:Refresh(newOpts) end
            end
            if #NpcRegistry ~= lastNpcCount then
                lastNpcCount = #NpcRegistry
                local newNpcOpts = {}
                for _, item in ipairs(NpcRegistry) do table.insert(newNpcOpts, formatNpcOption(item)) end
                if npcDropdown and npcDropdown.Refresh then npcDropdown:Refresh(newNpcOpts) end
            end
        end)
    end
end)

-- Section: All NPCs
Hub.CreateSection(tpTab, "NPCs")
local function formatNpcOption(item)
    local clean = (item.Name:gsub("%s*%b()", ""))
    if item.Tag and item.Tag ~= "" then
        return clean .. " " .. item.Tag
    end
    return clean
end
local selectedNpc = NpcRegistry[1]
local npcOptions = {}
for _, item in ipairs(NpcRegistry) do
    table.insert(npcOptions, formatNpcOption(item))
end
local npcDropdown = Hub.CreateDropdown(tpTab, "NPC", npcOptions, npcOptions[1], function(val)
    for _, item in ipairs(NpcRegistry) do
        if formatNpcOption(item) == val then
            selectedNpc = item
            break
        end
    end
end)
Hub.CreateButton(tpTab, "Teleport to NPC", function()
    if selectedNpc then
        safeTeleport(selectedNpc.Pos, nil, { NpcName = selectedNpc.Name, ZoneName = selectedNpc.ZoneName })
    end
end, btnStyle)

-- Section: Coordinates & Treasure Map
Hub.CreateSection(tpTab, "Coordinates & Map")

local xyzInput = ""
Hub.CreateTextBox(tpTab, "XYZ", "X, Y, Z", function(val)
    xyzInput = tostring(val or "")
end)

Hub.CreateButton(tpTab, "Teleport to XYZ", function()
    local nums = {}
    for n in string.gmatch(xyzInput, "[-%d%.]+") do
        local v = tonumber(n)
        if v then table.insert(nums, v) end
    end
    if #nums >= 3 then
        safeTeleport(Vector3.new(nums[1], nums[2], nums[3]))
    else
        Hub.Notify("Teleport", "Enter valid X, Y, Z", 2)
    end
end, btnStyle)



Hub.CreateButton(tpTab, "Teleport Boat to XYZ", function()
    local nums = {}
    for n in string.gmatch(xyzInput, "[-%d%.]+") do
        local v = tonumber(n)
        if v then table.insert(nums, v) end
    end
    if #nums >= 3 then
        teleportBoatToPos(Vector3.new(nums[1], nums[2], nums[3]))
    else
        Hub.Notify("Boat", "Enter valid X, Y, Z", 2)
    end
end, btnStyle)

Hub.CreateButton(tpTab, "Copy Current XYZ", function()
    local root = getHRP()
    if root then
        local str = string.format("%d, %d, %d", math.floor(root.Position.X), math.floor(root.Position.Y), math.floor(root.Position.Z))
        if setclipboard then pcall(setclipboard, str) end
        Hub.Notify("GPS", str, 4)
    end
end, btnStyle)

Hub.CreateButton(tpTab, "Teleport to Held Treasure Map", function()
    local foundPos = nil
    local repaired = true
    pcall(function()
        local InventoryController = require(ReplicatedStorage.client.legacyControllers.InventoryController)
        local item = InventoryController and InventoryController.EquippedItem
        if not item and LocalPlayer.Character then
            local tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
            local link = tool and tool:FindFirstChild("link")
            if link and link:IsA("StringValue") then
                local DataController = require(ReplicatedStorage.client.legacyControllers.DataController)
                item = DataController and DataController.InventoryReplicator and DataController.InventoryReplicator:TryIndex({"Inventory", link.Value})
            end
        end
        if item and item.sub and item.sub.x and item.sub.y and item.sub.z then
            foundPos = Vector3.new(tonumber(item.sub.x), tonumber(item.sub.y), tonumber(item.sub.z))
            repaired = (item.sub.Repaired ~= false)
        end
    end)
    if foundPos then
        if not repaired then
            Hub.Notify("Treasure Map", string.format("Going to (%d, %d, %d) [Unrepaired]", math.floor(foundPos.X), math.floor(foundPos.Y), math.floor(foundPos.Z)), 3)
        end
        safeTeleport(foundPos + Vector3.new(0, 3, 0))
    else
        Hub.Notify("Treasure Map", "Hold a Treasure Map first", 2)
    end
end, btnStyle)

-- Visuals Tab
local visualsTab = Hub.CreateTab("Visuals", {
    Icon = "👁️",
    Size = 18,
    Color = Color3.fromRGB(120, 175, 255),
    ActiveColor = Color3.fromRGB(150, 200, 255)
})

Hub.CreateSection(visualsTab, "Radar")

Hub.CreateToggle(visualsTab, "Fish Radar", Config.ZoneRadar, function(val)
    Config.ZoneRadar = val
    pcall(refreshAllVisuals)
end)

Hub.CreateToggle(visualsTab, "Radar HUD", Config.RadarHUD, function(val)
    Config.RadarHUD = val
    setRadarHUD(val)
    if val then
        pcall(refreshAllVisuals)
    end
end)

Hub.CreateSection(visualsTab, "ESP")

Hub.CreateToggle(visualsTab, "Player ESP", Config.PlayerESP, function(val)
    Config.PlayerESP = val
    pcall(refreshAllVisuals)
end)

Hub.CreateToggle(visualsTab, "Chest ESP", Config.ChestESP, function(val)
    Config.ChestESP = val
    pcall(refreshAllVisuals)
end)

Hub.CreateToggle(visualsTab, "NPC ESP", Config.NpcESP, function(val)
    Config.NpcESP = val
    pcall(refreshAllVisuals)
end)

Hub.CreateSection(visualsTab, "World")

Hub.CreateToggle(visualsTab, "Fullbright", Config.Fullbright, function(val)
    Config.Fullbright = val
    setFullbright(val)
end)

Hub.CreateToggle(visualsTab, "Remove Fog", Config.RemoveFog, function(val)
    Config.RemoveFog = val
    setRemoveFog(val)
end)

-- Client-Side Safety Audit & Feature Guard
local FeatureDetected = {}
local SafetyStatusText = "Status: Checking..."

local function runSafetyAudit()
    table.clear(FeatureDetected)
    local issues = {}
    local hasGethui = pcall(function() return gethui and gethui() end)
    if not hasGethui then
        table.insert(issues, "No gethui()")
    end

    -- Scan LocalPlayer.PlayerScripts & Character for unexpected anti-cheat watchers
    pcall(function()
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        if ps then
            for _, s in ipairs(ps:GetChildren()) do
                local low = string.lower(s.Name)
                if string.find(low, "anticheat", 1, true) or string.find(low, "exploit", 1, true) then
                    FeatureDetected["Fly"] = true
                    FeatureDetected["Noclip"] = true
                    FeatureDetected["WalkSpeed"] = true
                    table.insert(issues, "Client watcher: " .. s.Name)
                end
            end
        end
    end)

    if #issues == 0 then
        SafetyStatusText = "Status: Safe (gethui active, 0 client flags)"
    else
        SafetyStatusText = "Status: Warning (" .. table.concat(issues, ", ") .. ")"
    end
    return SafetyStatusText
end

runSafetyAudit()

local function guardFeature(featureKey, toggleRef, val)
    if val and FeatureDetected[featureKey] then
        Config[featureKey] = false
        if toggleRef and toggleRef.Set then
            pcall(function() toggleRef:Set(false) end)
        end
        Hub.Notify("Safety", "This feature is unavailable, Reason: Detected", 4)
        return false
    end
    return true
end

-- Misc Tab (Pre-latest, right before Settings)
local miscTab = Hub.CreateTab("Misc", {
    Icon = "⚙️",
    Size = 18,
    Color = Color3.fromRGB(85, 180, 145),
    ActiveColor = Color3.fromRGB(115, 210, 175)
})

local function hopServer()
    Hub.Notify("Server", "Finding server...", 2)
    task.spawn(function()
        local ok, body = pcall(function()
            return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
        end)
        if not ok or not body then
            Hub.Notify("Server", "Failed to fetch server list", 3)
            return
        end
        local dOk, data = pcall(function() return HttpService:JSONDecode(body) end)
        local candidates = {}
        if dOk and data and type(data.data) == "table" then
            for _, srv in ipairs(data.data) do
                if srv.id and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 999) then
                    table.insert(candidates, srv.id)
                end
            end
        end
        if #candidates > 0 then
            local pick = candidates[math.random(1, #candidates)]
            TeleportService:TeleportToPlaceInstance(game.PlaceId, pick, LocalPlayer)
        else
            Hub.Notify("Server", "No available server found", 3)
        end
    end)
end

Hub.CreateSection(miscTab, "Server")

Hub.CreateButton(miscTab, "Hop Server", function()
    hopServer()
end, btnStyle)

Hub.CreateSection(miscTab, "Safety")

Hub.CreateButton(miscTab, "Check Safety Status", function()
    local st = runSafetyAudit()
    Hub.Notify("Safety", st, 4)
end, btnStyle)

Hub.CreateSection(miscTab, "Player")

Hub.CreateToggle(miscTab, "Freeze Character", Config.FreezeCharacter, function(val)
    Config.FreezeCharacter = val
    setFreezeCharacter(val)
end)

Hub.CreateToggle(miscTab, "Walk on Water", Config.WalkOnWater, function(val)
    Config.WalkOnWater = val
    toggleWaterWalk(val)
end)

Hub.CreateToggle(miscTab, "Infinite Oxygen", Config.InfiniteOxygen, function(val)
    Config.InfiniteOxygen = val
end)

Hub.CreateSection(miscTab, "Movement")

local flyToggle
flyToggle = Hub.CreateToggle(miscTab, "Fly", Config.Fly, function(val)
    if not guardFeature("Fly", flyToggle, val) then return end
    Config.Fly = val
    if not val then stopFly() end
end)

Hub.CreateSlider(miscTab, "Fly Speed", 20, 200, Config.FlySpeed, function(val)
    Config.FlySpeed = val
end)

local noclipToggle
noclipToggle = Hub.CreateToggle(miscTab, "Noclip", Config.Noclip, function(val)
    if not guardFeature("Noclip", noclipToggle, val) then return end
    Config.Noclip = val
    setNoclip(val)
end)

local wsToggle
wsToggle = Hub.CreateToggle(miscTab, "WalkSpeed", Config.WalkSpeedEnabled, function(val)
    if not guardFeature("WalkSpeed", wsToggle, val) then return end
    Config.WalkSpeedEnabled = val
    if not val then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 16 end
    end
end)

Hub.CreateSlider(miscTab, "WalkSpeed", 16, 120, Config.WalkSpeed, function(val)
    Config.WalkSpeed = val
end)

Hub.CreateSection(miscTab, "Boat")

Hub.CreateToggle(miscTab, "Boat Speed", Config.BoatSpeedEnabled, function(val)
    Config.BoatSpeedEnabled = val
    if not val then
        pcall(function()
            local bp = require(ReplicatedStorage.client.legacyControllers.BoatController.BoatPhysics)
            if bp and bp.currentBoatData and bp.currentBoatData._uhOrigMaxSpeed then
                bp.currentBoatData.MaxSpeed = bp.currentBoatData._uhOrigMaxSpeed
            end
            local boats = Workspace:FindFirstChild("active") and Workspace.active:FindFirstChild("boats")
            local boat = boats and boats:FindFirstChild(LocalPlayer.Name)
            local seat = boat and boat:FindFirstChildWhichIsA("VehicleSeat", true)
            if seat and seat:GetAttribute("UHOrigMaxSpeed") then
                seat.MaxSpeed = seat:GetAttribute("UHOrigMaxSpeed")
            end
        end)
    end
end)

Hub.CreateSlider(miscTab, "Boat Speed Value", 25, 300, Config.BoatSpeed, function(val)
    Config.BoatSpeed = val
end)

Hub.CreateToggle(miscTab, "Fly Boat (WASD + E/Q)", Config.FlyBoat, function(val)
    Config.FlyBoat = val
    if not val then stopBoatFly() end
end)

Hub.CreateSlider(miscTab, "Fly Boat Speed", 30, 400, Config.FlyBoatSpeed, function(val)
    Config.FlyBoatSpeed = val
end)

Hub.CreateButton(miscTab, "Teleport to Spawned Boat", tpToSpawnedBoat, btnStyle)

Hub.Notify("Fisch", "Loaded | " .. SafetyStatusText, 4)
