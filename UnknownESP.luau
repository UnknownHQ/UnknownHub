-- UnknownESP.luau
-- Unified, sleek dark-glass ESP library for all Unknown Hub scripts.
-- Features: Dark-glass pill tags, glowing accent dot, distance badge, optional HP bar,
-- subtle tint + crisp AlwaysOnTop Highlight outline with 26-Highlight cap protection.

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")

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

function UnknownESP.ClearAll()
    for name in pairs(UnknownESP._buckets) do
        UnknownESP.Clear(name)
    end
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
    local titleText = tostring(opts.Text or adornee.Name)
    local distText = ""

    if opts.ShowDist ~= false then
        local lp = Players.LocalPlayer
        local myChar = lp and lp.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local pos = adornee:IsA("BasePart") and adornee.Position or adornee:GetPivot().Position
        if myRoot and pos then
            local d = math.floor((pos - myRoot.Position).Magnitude)
            distText = string.format("%dm", d)
        end
    end

    local hasHp = (type(opts.Health) == "number" and type(opts.MaxHealth) == "number" and opts.MaxHealth > 0)
    local pillH = hasHp and 26 or 22

    local bb = Instance.new("BillboardGui")
    bb.Name = "UESP_" .. tostring(bucketName)
    bb.Adornee = adornee
    bb.Size = UDim2.new(0, 210, 0, pillH + 6)
    bb.StudsOffset = opts.Offset or Vector3.new(0, 2.8, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = opts.MaxDist or 5000

    local pill = Instance.new("Frame")
    pill.Name = "Pill"
    pill.AnchorPoint = Vector2.new(0.5, 0.5)
    pill.Position = UDim2.new(0.5, 0, 0.5, 0)
    pill.AutomaticSize = Enum.AutomaticSize.X
    pill.Size = UDim2.new(0, 0, 0, pillH)
    pill.BackgroundColor3 = Color3.fromRGB(13, 16, 23)
    pill.BackgroundTransparency = 0.18
    pill.BorderSizePixel = 0
    pill.Parent = bb

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = pill

    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = 1.2
    stroke.Transparency = 0.28
    stroke.Parent = pill

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.Parent = pill

    local row = Instance.new("Frame")
    row.AutomaticSize = Enum.AutomaticSize.X
    row.Size = UDim2.new(0, 0, 1, hasHp and -4 or 0)
    row.BackgroundTransparency = 1
    row.Parent = pill

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 6)
    layout.Parent = row

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 6, 0, 6)
    dot.BackgroundColor3 = color
    dot.BorderSizePixel = 0
    dot.LayoutOrder = 1
    dot.Parent = row
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = dot

    local lbl = Instance.new("TextLabel")
    lbl.AutomaticSize = Enum.AutomaticSize.X
    lbl.Size = UDim2.new(0, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = titleText
    lbl.TextColor3 = Color3.fromRGB(242, 246, 255)
    lbl.TextSize = opts.TextSize or 11
    lbl.LayoutOrder = 2
    lbl.Parent = row

    if opts.SubText and opts.SubText ~= "" then
        local sub = Instance.new("TextLabel")
        sub.AutomaticSize = Enum.AutomaticSize.X
        sub.Size = UDim2.new(0, 0, 1, 0)
        sub.BackgroundTransparency = 1
        sub.Font = Enum.Font.GothamSemibold
        sub.Text = tostring(opts.SubText)
        sub.TextColor3 = color
        sub.TextSize = (opts.TextSize or 11) - 1
        sub.LayoutOrder = 3
        sub.Parent = row
    end

    if distText ~= "" then
        local distLbl = Instance.new("TextLabel")
        distLbl.AutomaticSize = Enum.AutomaticSize.X
        distLbl.Size = UDim2.new(0, 0, 1, 0)
        distLbl.BackgroundTransparency = 1
        distLbl.Font = Enum.Font.GothamMedium
        distLbl.Text = distText
        distLbl.TextColor3 = Color3.fromRGB(165, 178, 198)
        distLbl.TextSize = (opts.TextSize or 11) - 1
        distLbl.LayoutOrder = 4
        distLbl.Parent = row
    end

    if hasHp then
        local pct = math.clamp(opts.Health / opts.MaxHealth, 0, 1)
        local barBg = Instance.new("Frame")
        barBg.Size = UDim2.new(1, 0, 0, 3)
        barBg.Position = UDim2.new(0, 0, 1, -4)
        barBg.BackgroundColor3 = Color3.fromRGB(28, 33, 44)
        barBg.BorderSizePixel = 0
        barBg.Parent = pill
        local bgC = Instance.new("UICorner")
        bgC.CornerRadius = UDim.new(1, 0)
        bgC.Parent = barBg

        local barFill = Instance.new("Frame")
        barFill.Size = UDim2.new(pct, 0, 1, 0)
        barFill.BackgroundColor3 = pct > 0.5 and Color3.fromRGB(70, 235, 130) or (pct > 0.25 and Color3.fromRGB(255, 195, 60) or Color3.fromRGB(255, 70, 70))
        barFill.BorderSizePixel = 0
        barFill.Parent = barBg
        local fC = Instance.new("UICorner")
        fC.CornerRadius = UDim.new(1, 0)
        fC.Parent = barFill
    end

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
            hl.FillTransparency = opts.FillTransparency or 0.80
            hl.OutlineColor = color
            hl.OutlineTransparency = opts.OutlineTransparency or 0.05
            hl.Parent = getGuiParent()
            table.insert(bucket, hl)
        end
    end

    return bb
end

return UnknownESP
