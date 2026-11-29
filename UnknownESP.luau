-- UnknownESP.luau
-- Unified, lightweight ESP library for all Unknown Hub scripts.
-- Consistent clean BillboardGui tags + Highlight outlines with Roblox 31-Highlight cap protection.

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local UnknownESP = {}
UnknownESP._buckets = {}

local function getGuiParent()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    return CoreGui
end

local function countActiveHighlights()
    local count = 0
    for _, bucket in pairs(UnknownESP._buckets) do
        for _, item in ipairs(bucket) do
            if item and item:IsA("Highlight") and item.Parent then
                count = count + 1
            end
        end
    end
    return count
end

function UnknownESP.Clear(bucketName)
    local bucket = UnknownESP._buckets[bucketName]
    if not bucket then return end
    for _, obj in ipairs(bucket) do
        if obj and obj.Parent then
            pcall(function() obj:Destroy() end)
        end
    end
    table.clear(bucket)
end

function UnknownESP.Add(bucketName, adornee, opts)
    if not adornee or not adornee.Parent then return nil end
    opts = opts or {}

    local bucket = UnknownESP._buckets[bucketName]
    if not bucket then
        bucket = {}
        UnknownESP._buckets[bucketName] = bucket
    end

    local color = opts.Color or Color3.fromRGB(0, 225, 255)
    local labelText = tostring(opts.Text or adornee.Name)

    if opts.ShowDist ~= false then
        local lp = Players.LocalPlayer
        local myChar = lp and lp.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local pos = adornee:IsA("BasePart") and adornee.Position or adornee:GetPivot().Position
        if myRoot and pos then
            local d = math.floor((pos - myRoot.Position).Magnitude)
            labelText = labelText .. " [" .. d .. "m]"
        end
    end

    if opts.SubText and opts.SubText ~= "" then
        labelText = labelText .. " " .. tostring(opts.SubText)
    end

    local bb = Instance.new("BillboardGui")
    bb.Name = "UESP_" .. tostring(bucketName)
    bb.Adornee = adornee
    bb.Size = UDim2.new(0, 220, 0, 28)
    bb.StudsOffset = opts.Offset or Vector3.new(0, 2.6, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = opts.MaxDist or 5000

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = labelText
    lbl.TextColor3 = color
    lbl.TextStrokeColor3 = Color3.fromRGB(10, 12, 16)
    lbl.TextStrokeTransparency = 0.2
    lbl.TextSize = opts.TextSize or 12
    lbl.Parent = bb

    bb.Parent = getGuiParent()
    table.insert(bucket, bb)

    if opts.Highlight and countActiveHighlights() < 26 then
        local targetModel = opts.Model or adornee
        if targetModel and targetModel.Parent then
            local hl = Instance.new("Highlight")
            hl.Name = "UESP_HL_" .. tostring(bucketName)
            hl.Adornee = targetModel
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillColor = color
            hl.FillTransparency = opts.FillTransparency or 0.72
            hl.OutlineColor = color
            hl.OutlineTransparency = opts.OutlineTransparency or 0.1
            hl.Parent = getGuiParent()
            table.insert(bucket, hl)
        end
    end

    return bb
end

return UnknownESP
