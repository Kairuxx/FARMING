-- THROW-AN-EGG-INTO-PACE · Rose Glass trainer for Throw An Egg Into Space.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local State = require(player.PlayerScripts:WaitForChild("TossClient"):WaitForChild("State"))
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Trails = require(ReplicatedStorage.Shared.Trails)
local Toss = require(player.PlayerScripts.TossClient:WaitForChild("Toss"))
local SkipReveal = require(player.PlayerScripts.TossClient:WaitForChild("SkipReveal"))
local Quests = require(ReplicatedStorage.Shared.Quests)
local env = (getgenv and getgenv()) or _G
local queueConfigSave = function() end
local flushConfigSave = function() end
local enabled, autoBuyBar, alive = false, false, true
local autoBuyTrail = false
local autoUpgradePen = false
local autoClaimIndex, autoClaimDaily = false, false
local antiAfk = false
local lastRewardCheck = 0
local indexClaimAttempt = -math.huge
local questClaimAttempts = {}
local autoToss = false
local originalAutoPerfect = State.autoPerfect
local lastTossAttempt = 0
local tossStarting = false
local lastTossError
local function callInGameThread(fn, ...)
    local getId = getthreadidentity or getidentity or get_thread_identity
    local setId = setthreadidentity or setidentity or set_thread_identity
    if type(getId) ~= "function" or type(setId) ~= "function" then
        return pcall(fn, ...)
    end
    local got, oldId = pcall(getId)
    if not got then return false, "Cannot read thread identity" end
    local changed, err = pcall(setId, 2)
    if not changed then return false, tostring(err) end
    local result = table.pack(pcall(fn, ...))
    pcall(setId, oldId)
    return table.unpack(result, 1, result.n)
end
if env.__KairuxTrainer and env.__KairuxTrainer.isEnabled then
    enabled = env.__KairuxTrainer.isEnabled()
end
if env.__KairuxPrism then env.__KairuxPrism.cleanup() end
if env.__KairuxTrainer then env.__KairuxTrainer.cleanup() end
local guiParent = player:WaitForChild("PlayerGui")
local old = guiParent:FindFirstChild("KairuxGuiPreview")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "KairuxTrainer"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local themes = {
    {name = "Rose Glass", bg = Color3.fromRGB(27, 13, 23),
        card = Color3.fromRGB(51, 26, 40), accent = Color3.fromRGB(242, 102, 145),
        muted = Color3.fromRGB(183, 149, 165), transparency = 0.12},
    {name = "Midnight", bg = Color3.fromRGB(12, 19, 31),
        card = Color3.fromRGB(23, 35, 52), accent = Color3.fromRGB(77, 181, 235),
        muted = Color3.fromRGB(141, 163, 188), transparency = 0},
    {name = "Neon Purple", bg = Color3.fromRGB(20, 15, 34),
        card = Color3.fromRGB(38, 27, 58), accent = Color3.fromRGB(177, 122, 255),
        muted = Color3.fromRGB(165, 149, 192), transparency = 0.04},
}
local themed = {}
local currentTheme = 1
local function make(class, props, parent)
    local object = Instance.new(class)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end
local function corner(object, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, object)
end
local function color(object, property, role)
    table.insert(themed, {object, property, role})
end
local function label(parent, value, x, y, w, h, size, muted)
    local object = make("TextLabel", {
        Text = value, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham,
        TextSize = size or 13, TextColor3 = Color3.fromRGB(242, 238, 250),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
    if muted then color(object, "TextColor3", "muted") end
    return object
end
local window = make("Frame", {
    Size = UDim2.fromOffset(620, 440), Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
corner(window, 16)
color(window, "BackgroundColor3", "bg")
local scale = make("UIScale", {Scale = 1}, window)
local baseScale = 1
local windowTween, navTween, pageTween
local animationGeneration = 0
local isOpen = true
local function fit()
    local camera = workspace.CurrentCamera
    if camera then
        baseScale = math.max(0.1, math.min(1, (camera.ViewportSize.X - 24) / 620,
            (camera.ViewportSize.Y - 24) / 440))
        if windowTween then windowTween:Cancel() end
        scale.Scale = baseScale
    end
end
fit()
local border = make("UIStroke", {Thickness = 1, Transparency = 0.55}, window)
color(border, "Color", "accent")
local top = make("Frame", {Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1,
    Active = true}, window)
local title = label(top, "KAIRUX - THROW AN EGG INTO SPACE", 22, 17, 530, 28, 17)
title.Font = Enum.Font.GothamBlack
title.RichText = true
local close = make("TextButton", {Text = "×", Size = UDim2.fromOffset(32, 32),
    Position = UDim2.new(1, -46, 0, 14), BackgroundTransparency = 1,
    TextColor3 = Color3.new(1, 1, 1), TextSize = 25}, top)
local sidebar = make("Frame", {Position = UDim2.fromOffset(12, 72),
    Size = UDim2.fromOffset(158, 356), BorderSizePixel = 0}, window)
corner(sidebar, 12)
color(sidebar, "BackgroundColor3", "card")
local avatar = make("ImageLabel", {Size = UDim2.fromOffset(32, 32),
    Position = UDim2.fromOffset(24, 308), BackgroundTransparency = 1}, sidebar)
corner(avatar, 16)
task.spawn(function()
    local ok, image = pcall(Players.GetUserThumbnailAsync, Players, player.UserId,
        Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    if ok and avatar.Parent then avatar.Image = image end
end)
local nameEnd = utf8.offset(player.DisplayName, 4) or (#player.DisplayName + 1)
local maskedName = player.DisplayName:sub(1, nameEnd - 1) .. "***"
local username = label(sidebar, maskedName, 0, 308, 158, 32, 11)
username.TextXAlignment = Enum.TextXAlignment.Center
username.TextTruncate = Enum.TextTruncate.AtEnd
local content = make("Frame", {Position = UDim2.fromOffset(188, 74),
    Size = UDim2.fromOffset(410, 352), BackgroundTransparency = 1}, window)
local settingsArea = make("ScrollingFrame", {
    Name = "SettingsContent", Position = UDim2.fromOffset(0, 42),
    Size = UDim2.fromOffset(410, 306), CanvasSize = UDim2.fromOffset(0, 354),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
}, content)
color(settingsArea, "ScrollBarImageColor3", "accent")
local heading = label(content, "Farm", 0, 0, 400, 28, 23)
heading.Font = Enum.Font.GothamBlack
-- Keep internal status updates without displaying a subtitle in the GUI.
local status = {Text = ""}
local themeArea = make("Frame", {Size = UDim2.fromOffset(410, 128),
    Position = UDim2.fromOffset(0, -42),
    BackgroundTransparency = 1, Visible = false}, settingsArea)
label(themeArea, "CHOOSE YOUR LOOK", 0, 42, 400, 18, 10, true)
local themeButtons = {}
local function applyTheme(index)
    currentTheme = index
    local theme = themes[index]
    title.Text = '<font color="#' .. theme.accent:ToHex()
        .. '">KAIRUX</font> - THROW AN EGG INTO SPACE'
    for _, item in ipairs(themed) do
        if item[1].Parent then item[1][item[2]] = theme[item[3]] end
    end
    window.BackgroundTransparency = theme.transparency
    for i, button in ipairs(themeButtons) do
        button.BackgroundColor3 = i == index and theme.accent or theme.card
        button.TextColor3 = i == index and Color3.fromRGB(20, 16, 28) or Color3.new(1, 1, 1)
    end
    queueConfigSave()
end
for i, theme in ipairs(themes) do
    local b = make("TextButton", {Text = theme.name, Font = Enum.Font.GothamBold,
        TextSize = 11, BorderSizePixel = 0,
        Position = UDim2.fromOffset((i - 1) * 137, 68),
        Size = UDim2.fromOffset(130, 34)}, themeArea)
    corner(b, 8)
    themeButtons[i] = b
    b.Activated:Connect(function() applyTheme(i) end)
end
local farmCards = {}
local settingsCards = {}
local shopCards = {}
local toggleAnimations = setmetatable({}, {__mode = "k"})
local toggleSetters = setmetatable({}, {__mode = "k"})
local function animateToggle(button, on, instant)
    local animation = toggleAnimations[button]
    if not animation then
        local stroke = make("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Thickness = 1, Transparency = 0.8,
        }, button)
        color(stroke, "Color", "accent")
        animation = {
            scale = make("UIScale", {Scale = 1}, button),
            stroke = stroke, tweens = {}, generation = 0,
        }
        toggleAnimations[button] = animation
        button.AutoButtonColor = false
    end
    animation.generation += 1
    local generation = animation.generation
    for _, tween in ipairs(animation.tweens) do tween:Cancel() end
    animation.tweens = {}
    local transparency = on and 0 or 0.65
    local glow = on and 0.12 or 0.8
    if instant then
        button.BackgroundTransparency = transparency
        animation.stroke.Transparency = glow
        animation.scale.Scale = 1
        return
    end
    local fill = TweenService:Create(button,
        TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {BackgroundTransparency = transparency})
    local borderTween = TweenService:Create(animation.stroke, TweenInfo.new(0.2),
        {Transparency = glow})
    local press = TweenService:Create(animation.scale, TweenInfo.new(0.07),
        {Scale = 0.94})
    animation.tweens = {fill, borderTween, press}
    press.Completed:Once(function(playback)
        if generation ~= animation.generation or not button.Parent
            or playback ~= Enum.PlaybackState.Completed then return end
        local bounce = TweenService:Create(animation.scale,
            TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {Scale = 1})
        table.insert(animation.tweens, bounce)
        bounce:Play()
    end)
    fill:Play()
    borderTween:Play()
    press:Play()
end
local function trainerToggle(y, title, subtitle, initial, callback, group)
    local card = make("Frame", {Position = UDim2.fromOffset(0, y),
        Size = UDim2.fromOffset(404, 44), BorderSizePixel = 0}, content)
    corner(card, 10)
    color(card, "BackgroundColor3", "card")
    local cardTitle = label(card, title, 14, 10, 250, 23, 13)
    cardTitle.Font = Enum.Font.GothamBlack
    table.insert(group or farmCards, card)
    local b = make("TextButton", {Text = "OFF", Position = UDim2.fromOffset(334, 9),
        Size = UDim2.fromOffset(56, 27), BackgroundTransparency = 0.65,
        TextColor3 = Color3.new(1, 1, 1), TextSize = 10, Font = Enum.Font.GothamBold}, card)
    color(b, "BackgroundColor3", "accent")
    corner(b, 14)
    local on = initial
    local function update(instant)
        b.Text = on and "ON" or "OFF"
        b:SetAttribute("Enabled", on)
        animateToggle(b, on, instant)
    end
    update(true)
    toggleSetters[b] = function(value)
        if on == value then return end
        on = value
        update()
        callback(on)
        queueConfigSave()
    end
    b.Activated:Connect(function()
        toggleSetters[b](not on)
    end)
    return b
end
local lastAttempt = -math.huge
local lastError
local function send(action, value)
    local ok, err = pcall(function() Net.Act:FireServer(action, value) end)
    if not ok then lastError = tostring(err) end
    return ok
end
local function requestTrainingNow()
    if not alive or not enabled or autoToss or not State.data then return false end
    if player:GetAttribute("Benching") == true then return true end
    if player:GetAttribute("Tossing") or State.run or State.hatching then return false end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0
        or not character:FindFirstChild("HumanoidRootPart") then return false end
    lastAttempt = os.clock()
    return send("bench", true)
end
local trainButton, tossButton
trainButton = trainerToggle(42, "Auto Train", "", enabled, function(on)
    if on and autoToss and tossButton then toggleSetters[tossButton](false) end
    enabled = on
    lastAttempt = -math.huge
    lastError = nil
    if on then
        requestTrainingNow()
    else
        send("bench", false)
        status.Text = "off"
    end
end)
tossButton = trainerToggle(96, "Auto Throw", "", false, function(on)
    autoToss = on
    lastTossAttempt = 0
    if on then
        -- Use the game's normal meter and toss flow, not forged results.
        originalAutoPerfect = State.autoPerfect
        State.autoPerfect = true
        if enabled then toggleSetters[trainButton](false) end
        if player:GetAttribute("Benching") == true then send("bench", false) end
    else
        State.autoPerfect = originalAutoPerfect
    end
end)
local lastBuyAttempt = 0
local lastTrailAttempt = 0
local lastPenAttempt = 0
local pendingPurchase
local purchaseBlockedUntil = 0
local function canSpend(data, cost)
    return not pendingPurchase and os.clock() >= purchaseBlockedUntil
        and type(cost) == "number" and cost == cost and cost > 0 and cost < math.huge
        and (tonumber(data.Cash) or 0) >= cost
end
local function purchase(data, kind, id, cost)
    if not canSpend(data, cost) then return false end
    pendingPurchase = {
        kind = kind, id = id, bench = data.Bench, slots = data.Slots, at = os.clock(),
    }
    local sent
    if kind == "bar" then
        sent = send("upgrade", "Bench")
    elseif kind == "pen" then
        sent = send("unlock")
    else
        sent = send("trail", {id = id})
    end
    if not sent then
        pendingPurchase = nil
        purchaseBlockedUntil = os.clock() + 10
    end
    return sent
end
local buyToggle
buyToggle = trainerToggle(42, "Auto Buy Bar", "", false, function(on)
    autoBuyBar = on
    lastBuyAttempt = 0
end, shopCards)
local trailBuyButton = trainerToggle(96, "Auto Buy Trail + Equip", "", false, function(on)
    autoBuyTrail = on
    lastTrailAttempt = 0
end, shopCards)
local penUpgradeButton = trainerToggle(150, "Auto Upgrade Pen", "", false, function(on)
    autoUpgradePen = on
    lastPenAttempt = 0
end, shopCards)
for _, card in ipairs(shopCards) do card.Visible = false end
local footer = {Text = ""}
local speedEnabled, flyEnabled = false, false
local movementSpeed, flySpeed = 16, 40
local speedHumanoid, originalSpeed
local flyHumanoid, flyRoot, originalRotate, originalStand
local flyAttachment, flyVelocity, flyOrientation
local function restoreSpeed()
    if speedHumanoid and speedHumanoid.Parent then speedHumanoid.WalkSpeed = originalSpeed end
    speedHumanoid = nil
end
local function stopFly()
    if flyVelocity then flyVelocity:Destroy() flyVelocity = nil end
    if flyOrientation then flyOrientation:Destroy() flyOrientation = nil end
    if flyAttachment then flyAttachment:Destroy() flyAttachment = nil end
    if flyHumanoid and flyHumanoid.Parent then
        flyHumanoid.AutoRotate = originalRotate
        flyHumanoid.PlatformStand = originalStand
        if flyRoot and flyRoot.Parent then flyRoot.AssemblyLinearVelocity = Vector3.zero end
    end
    flyHumanoid, flyRoot = nil, nil
end
local function movementControl(y, title, subtitle, initialNumber, callback, numberChanged)
    local b = trainerToggle(y, title, subtitle, false, callback, settingsCards)
    -- Leave room between the title and toggle for the numeric value.
    local field = make("TextBox", {
        Text = tostring(initialNumber), ClearTextOnFocus = false,
        Position = UDim2.fromOffset(267, 8), Size = UDim2.fromOffset(55, 29),
        BorderSizePixel = 0, BackgroundTransparency = 0.8,
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
    }, b.Parent)
    corner(field, 7)
    color(field, "BackgroundColor3", "accent")
    local value = initialNumber
    field.FocusLost:Connect(function()
        value = math.clamp(tonumber(field.Text) or value, 0, 60)
        field.Text = tostring(value)
        numberChanged(value)
        queueConfigSave()
    end)
    b.Parent.Visible = false
    return b, field
end
local movementButton, movementField = movementControl(126, "Movement Speed", "0–60 · restores normal speed when off", movementSpeed, function(on)
    speedEnabled = on
    if not on then restoreSpeed() end
end, function(value) movementSpeed = value end)
local flyButton, flyField = movementControl(180, "Fly", "", flySpeed, function(on)
    flyEnabled = on
    if not on then stopFly() end
end, function(value) flySpeed = value end)
local indexRewardButton = trainerToggle(234, "Auto Claim Index Rewards", "", false, function(on)
    autoClaimIndex = on
    indexClaimAttempt = -math.huge
    lastRewardCheck = 0
end, settingsCards)
local dailyQuestButton = trainerToggle(288, "Auto Claim Daily Quests", "", false, function(on)
    autoClaimDaily = on
    lastRewardCheck = 0
end, settingsCards)
local antiAfkButton = trainerToggle(342, "Anti-AFK", "", false, function(on)
    antiAfk = on
end, settingsCards)
-- The initial page is Farm; Settings controls must start hidden.
for _, card in ipairs(settingsCards) do
    card.Visible = false
    card.Parent = settingsArea
    card.Position -= UDim2.fromOffset(0, 42)
end
local petsArea = make("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 42), Size = UDim2.fromOffset(404, 271),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    CanvasSize = UDim2.fromOffset(0, 158), Visible = false,
}, content)
color(petsArea, "ScrollBarImageColor3", "accent")
local autoEquipBest = false
local selectedRarities = {}
local autoDeleteRarities = false
local selectedMutations = {}
local autoDeleteMutations = false
local selectedSizes = {}
local autoDeleteSizes = false
local sizeOpen = false
local sizeList, animateSizeArrow
local layoutPetSelectors
local rarityButtons = {}
local lastSaleAttempt = 0
local saleRequests = {}
local function petButton(text, x, y, width)
    local b = make("TextButton", {
        Text = text, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(width, 31), Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0, BackgroundTransparency = 0.3,
    }, petsArea)
    corner(b, 8)
    color(b, "BackgroundColor3", "accent")
    return b
end
local function styleSelector(button)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.AutoButtonColor = false
    button.BackgroundTransparency = 0.08
    color(button, "BackgroundColor3", "card")
    make("UIPadding", {
        PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 30),
    }, button)
    local outline = make("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Thickness = 1, Transparency = 0.5,
    }, button)
    color(outline, "Color", "accent")
    make("UIGradient", {Rotation = 90,
        Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 175, 185)),
    }, button)
    local arrow = make("Frame", {
        -- Compensate for the button's 30px right text padding.
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 16, 0.5, 0),
        Size = UDim2.fromOffset(14, 10), BackgroundTransparency = 1,
    }, button)
    for i = 1, 2 do
        local line = make("Frame", {
            Size = UDim2.fromOffset(8, 2), Position = UDim2.fromOffset((i - 1) * 5, 4),
            Rotation = i == 1 and 45 or -45, BorderSizePixel = 0,
        }, arrow)
        corner(line, 1)
        color(line, "BackgroundColor3", "accent")
    end
    local hoverTween, arrowTween
    local function hover(active)
        if hoverTween then hoverTween:Cancel() end
        hoverTween = TweenService:Create(outline, TweenInfo.new(0.16),
            {Transparency = active and 0.08 or 0.5})
        hoverTween:Play()
    end
    button.MouseEnter:Connect(function() hover(true) end)
    button.MouseLeave:Connect(function() hover(false) end)
    return function(open)
        if arrowTween then arrowTween:Cancel() end
        arrowTween = TweenService:Create(arrow,
            TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Rotation = open and 180 or 0})
        arrowTween:Play()
    end
end
local function updateChoice(button, selected)
    button:SetAttribute("Selected", selected)
    button.BackgroundTransparency = selected and 0.2 or 1
    button.Font = selected and Enum.Font.GothamBold or Enum.Font.GothamMedium
end
local function styleChoice(button)
    button.Position += UDim2.fromOffset(4, 4)
    button.Size = UDim2.fromOffset(180, 30)
    button.TextXAlignment = Enum.TextXAlignment.Left
    button.TextSize = 12
    button.AutoButtonColor = false
    button.TextTruncate = Enum.TextTruncate.AtEnd
    local rounding = button:FindFirstChildOfClass("UICorner")
    if rounding then rounding.CornerRadius = UDim.new(0, 6) end
    make("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)}, button)
    local hoverTween
    local function hover(active)
        if hoverTween then hoverTween:Cancel() end
        local selected = button:GetAttribute("Selected") == true
        hoverTween = TweenService:Create(button, TweenInfo.new(0.14), {
            BackgroundTransparency = selected and (active and 0.1 or 0.2) or (active and 0.82 or 1),
        })
        hoverTween:Play()
    end
    button.MouseEnter:Connect(function() hover(true) end)
    button.MouseLeave:Connect(function() hover(false) end)
    updateChoice(button, false)
end
local function styleChoiceList(list)
    list.ScrollBarThickness = 2
    list.BackgroundTransparency = 0.02
    local stroke = make("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1, Transparency = 0.6,
    }, list)
    color(stroke, "Color", "accent")
    make("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 180, 190)),
    }, list)
end
local equipRow = make("Frame", {
    Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(394, 44),
    BorderSizePixel = 0,
}, petsArea)
corner(equipRow, 8)
color(equipRow, "BackgroundColor3", "card")
local equipTitle = label(equipRow, "Auto Equip Best Pet", 12, 0, 280, 44, 13)
equipTitle.Font = Enum.Font.GothamBlack
local equipBest = petButton("OFF", 334, 9, 56)
equipBest.Size = UDim2.fromOffset(56, 27)
local equipCorner = equipBest:FindFirstChildOfClass("UICorner")
if equipCorner then equipCorner.CornerRadius = UDim.new(0, 14) end
animateToggle(equipBest, false, true)
local petNotice = {Text = ""}
local deleteRow = make("Frame", {Position = UDim2.fromOffset(0, 54),
    Size = UDim2.fromOffset(394, 44), BorderSizePixel = 0}, petsArea)
corner(deleteRow, 8)
color(deleteRow, "BackgroundColor3", "card")
local deleteTitle = label(deleteRow, "Auto Delete Pets", 12, 0, 270, 44, 13)
deleteTitle.Font = Enum.Font.GothamBlack
local dropdownOpen = false
local mutationOpen = false
local animateMutationArrow
local dropdown = petButton("Choose rarities", 200, 60, 194)
dropdown.TextXAlignment = Enum.TextXAlignment.Left
local animateRarityArrow = styleSelector(dropdown)
local rarityList = make("ScrollingFrame", {
    Name = "RaritySelection", Position = UDim2.fromOffset(200, 99),
    Size = UDim2.fromOffset(194, 108), BorderSizePixel = 0,
    ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y,
    CanvasSize = UDim2.fromOffset(0, (#(Config.PetRarities or {}) + 1) * 36 + 8),
    Visible = false, ClipsDescendants = true, ZIndex = 20,
}, petsArea)
color(rarityList, "BackgroundColor3", "card")
color(rarityList, "ScrollBarImageColor3", "accent")
corner(rarityList, 8)
styleChoiceList(rarityList)
local allRarities = petButton("All rarities", 0, 0, 184)
allRarities.Parent = rarityList
allRarities.ZIndex = 21
styleChoice(allRarities)
allRarities.Visible = false
local function refreshRarityDropdown()
    local count = 0
    for rarity, b in pairs(rarityButtons) do
        local selected = selectedRarities[rarity] == true
        if selected then count += 1 end
        b.Text = rarity
        updateChoice(b, selected)
        b.Visible = dropdownOpen
    end
    local total = #(Config.PetRarities or {})
    local caption = count == 0 and "Choose rarities"
        or count == total and "All rarities" or (count .. (count == 1 and " rarity selected" or " rarities selected"))
    dropdown.Text = caption
    animateRarityArrow(dropdownOpen)
    allRarities.Text = "All rarities"
    updateChoice(allRarities, count > 0 and count == total)
    allRarities.Visible = dropdownOpen
    rarityList.Visible = dropdownOpen
    if layoutPetSelectors then layoutPetSelectors() end
    autoDeleteRarities = count > 0
    petNotice.Text = (autoDeleteRarities or autoDeleteMutations or autoDeleteSizes)
        and "selected pets auto-sell immediately · irreversible"
        or "nothing selected · auto delete stopped"
    queueConfigSave()
end
dropdown.Activated:Connect(function()
    dropdownOpen = not dropdownOpen
    if dropdownOpen then
        mutationOpen = false
        if animateMutationArrow then animateMutationArrow(false) end
        sizeOpen = false
        if animateSizeArrow then animateSizeArrow(false) end
    end
    refreshRarityDropdown()
end)
allRarities.Activated:Connect(function()
    local allSelected = true
    for _, rarity in ipairs(Config.PetRarities or {}) do
        if not selectedRarities[rarity] then allSelected = false break end
    end
    for _, rarity in ipairs(Config.PetRarities or {}) do selectedRarities[rarity] = not allSelected end
    lastSaleAttempt = 0
    refreshRarityDropdown()
end)
for i, rarity in ipairs(Config.PetRarities or {}) do
    local b = petButton(rarity, 0, i * 36, 184)
    b.Parent = rarityList
    b.ZIndex = 21
    styleChoice(b)
    rarityButtons[rarity] = b
    b.Activated:Connect(function()
        selectedRarities[rarity] = not selectedRarities[rarity]
        b.Text = rarity
        updateChoice(b, selectedRarities[rarity])
        lastSaleAttempt = 0
        refreshRarityDropdown()
    end)
end
refreshRarityDropdown()
local mutationRow = make("Frame", {
    Position = UDim2.fromOffset(0, 108), Size = UDim2.fromOffset(394, 44),
    BorderSizePixel = 0,
}, petsArea)
corner(mutationRow, 8)
color(mutationRow, "BackgroundColor3", "card")
local mutationTitle = label(mutationRow, "Auto Delete Mutation", 12, 0, 190, 44, 12)
mutationTitle.Font = Enum.Font.GothamBlack
local mutationDropdown = petButton("Choose mutations", 200, 114, 194)
mutationDropdown.TextXAlignment = Enum.TextXAlignment.Left
animateMutationArrow = styleSelector(mutationDropdown)
local mutationEntries = {}
for id, def in pairs(Config.Mutations or {}) do
    if tonumber(id) and tonumber(id) > 0 and type(def) == "table" and def.name then
        table.insert(mutationEntries, {id = tonumber(id), name = tostring(def.name)})
    end
end
table.sort(mutationEntries, function(a, b) return a.id < b.id end)
local mutationList = make("ScrollingFrame", {
    Name = "MutationSelection", Position = UDim2.fromOffset(200, 153),
    Size = UDim2.fromOffset(194, 108), BorderSizePixel = 0,
    ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y,
    CanvasSize = UDim2.fromOffset(0, (#mutationEntries + 1) * 36 + 8),
    Visible = false, ClipsDescendants = true, ZIndex = 20,
}, petsArea)
color(mutationList, "BackgroundColor3", "card")
color(mutationList, "ScrollBarImageColor3", "accent")
corner(mutationList, 8)
styleChoiceList(mutationList)
local allMutations = petButton("All mutations", 0, 0, 184)
allMutations.Parent = mutationList
allMutations.ZIndex = 21
styleChoice(allMutations)
local mutationButtons = {}
layoutPetSelectors = function()
    local y = 108
    mutationRow.Position = UDim2.fromOffset(0, y)
    mutationDropdown.Position = UDim2.fromOffset(200, y + 6)
    mutationList.Position = UDim2.fromOffset(200, y + 45)
    mutationList.Visible = mutationOpen
    if sizeList then sizeList.Visible = sizeOpen end
    local bottom = sizeOpen and 319 or mutationOpen and 265 or dropdownOpen and 211 or 210
    petsArea.CanvasSize = UDim2.fromOffset(0, bottom)
end
local function refreshMutationDropdown()
    local count = 0
    for id, button in pairs(mutationButtons) do
        local selected = selectedMutations[id] == true
        if selected then count += 1 end
        button.Text = Config.Mutations[id].name
        updateChoice(button, selected)
    end
    autoDeleteMutations = count > 0
    local caption = count == 0 and "Choose mutations"
        or count == #mutationEntries and "All mutations"
        or (count .. (count == 1 and " mutation selected" or " mutations selected"))
    mutationDropdown.Text = caption
    animateMutationArrow(mutationOpen)
    allMutations.Text = "All mutations"
    updateChoice(allMutations, count > 0 and count == #mutationEntries)
    lastSaleAttempt = 0
    layoutPetSelectors()
    petNotice.Text = (autoDeleteMutations or autoDeleteRarities or autoDeleteSizes)
        and "selected pets auto-sell immediately · irreversible"
        or "nothing selected · auto delete stopped"
    queueConfigSave()
end
mutationDropdown.Activated:Connect(function()
    mutationOpen = not mutationOpen
    if mutationOpen then
        dropdownOpen = false
        sizeOpen = false
        if animateSizeArrow then animateSizeArrow(false) end
        refreshRarityDropdown()
    end
    refreshMutationDropdown()
end)
allMutations.Activated:Connect(function()
    local all = true
    for _, entry in ipairs(mutationEntries) do
        if not selectedMutations[entry.id] then all = false break end
    end
    for _, entry in ipairs(mutationEntries) do selectedMutations[entry.id] = not all end
    refreshMutationDropdown()
end)
for i, entry in ipairs(mutationEntries) do
    local button = petButton(entry.name, 0, i * 36, 184)
    button.Parent = mutationList
    button.ZIndex = 21
    styleChoice(button)
    mutationButtons[entry.id] = button
    button.Activated:Connect(function()
        selectedMutations[entry.id] = not selectedMutations[entry.id]
        refreshMutationDropdown()
    end)
end
refreshMutationDropdown()
local sizeEntries = {}
local refreshSizeDropdown
do
local seenSizes = {}
for _, classes in ipairs({Config.WeightClasses or {}, Config.GiantClasses or {}}) do
    for _, class in ipairs(classes) do
        local key = class.name == "" and "Normal" or class.name
        if type(key) == "string" and not seenSizes[key] then
            seenSizes[key] = true
            table.insert(sizeEntries, {key = key, min = tonumber(class.min) or 0})
        end
    end
end
table.sort(sizeEntries, function(a, b) return a.min < b.min end)
local sizeRow = make("Frame", {
    Position = UDim2.fromOffset(0, 162), Size = UDim2.fromOffset(394, 44),
    BorderSizePixel = 0,
}, petsArea)
corner(sizeRow, 8)
color(sizeRow, "BackgroundColor3", "card")
local sizeTitle = label(sizeRow, "Auto Delete Size", 12, 0, 190, 44, 13)
sizeTitle.Font = Enum.Font.GothamBlack
local sizeDropdown = petButton("Choose sizes", 200, 168, 194)
sizeDropdown.TextXAlignment = Enum.TextXAlignment.Left
animateSizeArrow = styleSelector(sizeDropdown)
sizeList = make("ScrollingFrame", {
    Name = "SizeSelection", Position = UDim2.fromOffset(200, 207),
    Size = UDim2.fromOffset(194, 108), BorderSizePixel = 0,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    CanvasSize = UDim2.fromOffset(0, (#sizeEntries + 1) * 36 + 8),
    Visible = false, ClipsDescendants = true, ZIndex = 20,
}, petsArea)
color(sizeList, "BackgroundColor3", "card")
color(sizeList, "ScrollBarImageColor3", "accent")
corner(sizeList, 8)
styleChoiceList(sizeList)
local allSizes = petButton("All sizes", 0, 0, 184)
allSizes.Parent = sizeList
allSizes.ZIndex = 21
styleChoice(allSizes)
local sizeButtons = {}
refreshSizeDropdown = function()
    local count = 0
    for key, button in pairs(sizeButtons) do
        local selected = selectedSizes[key] == true
        if selected then count += 1 end
        updateChoice(button, selected)
    end
    autoDeleteSizes = count > 0
    sizeDropdown.Text = count == 0 and "Choose sizes"
        or count == #sizeEntries and "All sizes"
        or (count .. (count == 1 and " size selected" or " sizes selected"))
    updateChoice(allSizes, count > 0 and count == #sizeEntries)
    animateSizeArrow(sizeOpen)
    layoutPetSelectors()
    lastSaleAttempt = 0
    queueConfigSave()
end
sizeDropdown.Activated:Connect(function()
    sizeOpen = not sizeOpen
    if sizeOpen then
        dropdownOpen, mutationOpen = false, false
        animateRarityArrow(false)
        animateMutationArrow(false)
        refreshRarityDropdown()
        refreshMutationDropdown()
    end
    refreshSizeDropdown()
end)
allSizes.Activated:Connect(function()
    local all = true
    for _, entry in ipairs(sizeEntries) do
        if not selectedSizes[entry.key] then all = false break end
    end
    for _, entry in ipairs(sizeEntries) do selectedSizes[entry.key] = not all end
    refreshSizeDropdown()
end)
for i, entry in ipairs(sizeEntries) do
    local button = petButton(entry.key, 0, i * 36, 184)
    button.Parent = sizeList
    button.ZIndex = 21
    styleChoice(button)
    sizeButtons[entry.key] = button
    button.Activated:Connect(function()
        selectedSizes[entry.key] = not selectedSizes[entry.key]
        refreshSizeDropdown()
    end)
end
refreshSizeDropdown()
end
local function eligiblePet(it)
    if type(it) ~= "table" or it.t ~= "pet" or not it.id then return false end
    if it.f == 1 or it.f == true or it.locked or it.Locked or it.favorite or it.equipped then return false end
    -- Mutated pets require their mutation to be explicitly selected;
    -- rarity selection alone still preserves all mutation variants.
    local mutation = tonumber(it.m) or 0
    if mutation ~= 0 and not selectedMutations[mutation] then return false end
    if type(Config.boughtPet) ~= "function" then return false end
    local ok, bought = pcall(Config.boughtPet, it)
    if not ok or bought then return false end
    if mutation ~= 0 then return selectedMutations[mutation] == true end
    local got, def = pcall(Config.petDef, it.e, it.k)
    if got and def and selectedRarities[def.rarity] == true then return true end
    local weight = tonumber(it.w) or 1
    if weight <= 0 then weight = 1 end
    local classified, class = pcall(Config.weightClass, weight)
    local key = classified and class and (class.name == "" and "Normal" or class.name)
    return key and selectedSizes[key] == true or false
end
local function matchingPets()
    local ids = {}
    for _, it in pairs((State.data or {}).Bag or {}) do
        if eligiblePet(it) and #ids < 50
            and os.clock() - (saleRequests[tostring(it.id)] or -math.huge) >= 10 then
            table.insert(ids, it.id)
        end
    end
    return ids
end
local lastEquip, lastBagSignature = 0, nil
local function setAutoEquipBest(on)
    autoEquipBest = on
    equipBest.Text = autoEquipBest and "ON" or "OFF"
    animateToggle(equipBest, autoEquipBest)
    lastBagSignature, lastEquip = nil, 0
    queueConfigSave()
end
equipBest.Activated:Connect(function()
    setAutoEquipBest(not autoEquipBest)
end)
local function drawSidebarIcon(button, name)
    local icon = make("Frame", {
        Name = name .. "Icon", Position = UDim2.fromOffset(12, 8),
        Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1,
    }, button)
    local function shape(x, y, w, h, rotation, radius)
        local part = make("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            Rotation = rotation or 0, BorderSizePixel = 0,
        }, icon)
        corner(part, radius or 2)
        color(part, "BackgroundColor3", "accent")
        return part
    end
    local function outline(x, y, w, h, radius)
        local part = shape(x, y, w, h, 0, radius)
        part.BackgroundTransparency = 1
        local stroke = make("UIStroke", {
            Thickness = 1.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, part)
        color(stroke, "Color", "accent")
    end
    if name == "Farm" then
        shape(9, 6, 2, 13)
        shape(2, 5, 8, 5, 30, 5)
        shape(10, 2, 8, 5, -30, 5)
        shape(4, 17, 12, 2)
    elseif name == "Pets" then
        shape(5, 10, 11, 8, 0, 5)
        shape(1, 6, 4, 5, -25, 4)
        shape(5, 1, 4, 6, -10, 4)
        shape(11, 1, 4, 6, 10, 4)
        shape(16, 6, 4, 5, 25, 4)
    elseif name == "Shop" then
        outline(6, 1, 8, 8, 4)
        outline(3, 6, 14, 13, 3)
    elseif name == "Settings" then
        for i = 0, 7 do
            local angle = i * math.pi / 4
            local spoke = shape(10 + math.cos(angle) * 8,
                10 + math.sin(angle) * 8, 5, 3, i * 45, 1)
            spoke.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        outline(4, 4, 12, 12, 6)
        outline(8, 8, 4, 4, 2)
    end
end
local tabNames = {"Farm", "Pets", "Shop", "Settings"}
local tabButtons = {}
local navHighlight = make("Frame", {
    Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(142, 37),
    BorderSizePixel = 0, BackgroundTransparency = 0.75,
}, sidebar)
corner(navHighlight, 8)
color(navHighlight, "BackgroundColor3", "accent")
for i, name in ipairs(tabNames) do
    local b = make("TextButton", {Text = name, TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0, BackgroundTransparency = 1,
        Position = UDim2.fromOffset(8, 8 + (i - 1) * 45), Size = UDim2.fromOffset(142, 37)}, sidebar)
    corner(b, 8)
    color(b, "BackgroundColor3", "accent")
    drawSidebarIcon(b, name)
    -- Use a label for padding so the icon keeps its own fixed position.
    b.Text = ""
    local tabLabel = label(b, name, 40, 0, 96, 37, 14)
    tabLabel.Font = Enum.Font.GothamBlack
    tabButtons[i] = b
    b.Activated:Connect(function()
        if navTween then navTween:Cancel() end
        navTween = TweenService:Create(navHighlight,
            TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            {Position = b.Position})
        navTween:Play()
        if pageTween then pageTween:Cancel() end
        content.Position = UDim2.fromOffset(198, 74)
        pageTween = TweenService:Create(content,
            TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            {Position = UDim2.fromOffset(188, 74)})
        pageTween:Play()
        heading.Text = name
        themeArea.Visible = name == "Settings"
        settingsArea.Visible = name == "Settings"
        petsArea.Visible = name == "Pets"
        for _, card in ipairs(farmCards) do card.Visible = name == "Farm" end
        for _, card in ipairs(shopCards) do card.Visible = name == "Shop" end
        for _, card in ipairs(settingsCards) do card.Visible = name == "Settings" end
    end)
end
for i, b in ipairs(themeButtons) do
    b.Activated:Connect(function()
        footer.Text = themes[i].name .. " · change themes in Settings"
    end)
end
applyTheme(1)
local reopen = make("ImageButton", {
    Name = "KairuxLogoButton", BorderSizePixel = 0,
    Size = UDim2.fromOffset(128, 72), Position = UDim2.new(0, 20, 0.5, -36),
    Visible = false, ScaleType = Enum.ScaleType.Fit, AutoButtonColor = false,
}, gui)
corner(reopen, 12)
color(reopen, "BackgroundColor3", "bg")
reopen.BackgroundColor3 = themes[currentTheme].bg
local logoBorder = make("UIStroke", {
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1.5, Transparency = 0.25,
}, reopen)
color(logoBorder, "Color", "accent")
logoBorder.Color = themes[currentTheme].accent
local logoScale = make("UIScale", {Scale = 1}, reopen)
local logoDragging = false
local logoDraggedAt = -math.huge
local logoFallback = label(reopen, "KAIRUX", 0, 0, 128, 72, 18)
logoFallback.Font = Enum.Font.GothamBlack
logoFallback.TextXAlignment = Enum.TextXAlignment.Center
task.spawn(function()
    local asset = getcustomasset or getsynasset
    if type(asset) ~= "function" or type(writefile) ~= "function" then
        warn("[KAIRUX TRAINER] Logo requires custom-asset and file support.")
        return
    end
    local ok, image = pcall(function()
        local path = "KairuxReopenLogo.png"
        if type(isfile) ~= "function" or not isfile(path) then
            local bytes = game:HttpGet(
                "https://tr.rbxcdn.com/180DAY-27abc9b5312dd3548cb4789b22d71b0e/768/432/Image/Png/noFilter")
            assert(bytes:sub(1, 8) == "\137PNG\r\n\26\n", "Logo download was not PNG")
            writefile(path, bytes)
        end
        return asset(path)
    end)
    if ok and alive and reopen.Parent then
        reopen.Image = image
        logoFallback.Visible = false
        pcall(function() game:GetService("ContentProvider"):PreloadAsync({reopen}) end)
    elseif not ok then
        warn("[KAIRUX TRAINER] Logo: " .. tostring(image))
    end
end)
local function setWindowOpen(open)
    animationGeneration += 1
    local generation = animationGeneration
    isOpen = open
    if windowTween then windowTween:Cancel() end
    if open then
        reopen.Visible = false
        window.Visible = true
        scale.Scale = baseScale * 0.86
        windowTween = TweenService:Create(scale,
            TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {Scale = baseScale})
    else
        windowTween = TweenService:Create(scale,
            TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {Scale = baseScale * 0.86})
        windowTween.Completed:Once(function(playback)
            if generation == animationGeneration and not isOpen
                and playback == Enum.PlaybackState.Completed then
                window.Visible = false
                reopen.Visible = true
                logoScale.Scale = 0.8
                TweenService:Create(logoScale,
                    TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    {Scale = 1}):Play()
            end
        end)
    end
    windowTween:Play()
end
reopen.Activated:Connect(function()
    if not logoDragging and os.clock() - logoDraggedAt > 0.3 then
        setWindowOpen(true)
    end
end)
setWindowOpen(true)
local connections = {}
table.insert(connections, player.Idled:Connect(function()
    if not alive or not antiAfk then return end
    local ok, err = pcall(function()
        local virtualUser = game:GetService("VirtualUser")
        virtualUser:CaptureController()
        virtualUser:ClickButton2(Vector2.new(0, 0))
    end)
    if not ok then
        warn("[KAIRUX TRAINER] Anti-AFK input unavailable: " .. tostring(err))
    end
end))
local HttpService = game:GetService("HttpService")
do
local logoPositionFile = "KairuxLogoPosition_" .. tostring(player.UserId) .. ".json"
local function logoBounds()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)
    local topLeft, bottomRight = game:GetService("GuiService"):GetGuiInset()
    return Vector2.new(math.max(1, viewport.X - topLeft.X - bottomRight.X),
        math.max(1, viewport.Y - topLeft.Y - bottomRight.Y))
end
local function clampLogoPosition()
    local bounds = logoBounds()
    local x = reopen.Position.X.Scale * bounds.X + reopen.Position.X.Offset
    local y = reopen.Position.Y.Scale * bounds.Y + reopen.Position.Y.Offset
    x = math.clamp(x, 0, math.max(0, bounds.X - reopen.Size.X.Offset))
    y = math.clamp(y, 0, math.max(0, bounds.Y - reopen.Size.Y.Offset))
    reopen.Position = UDim2.fromScale(x / bounds.X, y / bounds.Y)
end
if type(readfile) == "function" then
    local ok, saved = pcall(function()
        return HttpService:JSONDecode(readfile(logoPositionFile))
    end)
    if ok and type(saved) == "table" and type(saved.x) == "number"
        and type(saved.y) == "number" and saved.x == saved.x and saved.y == saved.y
        and saved.x >= 0 and saved.x <= 1 and saved.y >= 0 and saved.y <= 1 then
        reopen.Position = UDim2.fromScale(saved.x, saved.y)
    end
end
clampLogoPosition()
local function saveLogoPosition()
    clampLogoPosition()
    if type(writefile) ~= "function" then
        warn("[KAIRUX TRAINER] Logo position cannot save: writefile unavailable.")
        return
    end
    local ok, err = pcall(function()
        writefile(logoPositionFile, HttpService:JSONEncode({
            x = reopen.Position.X.Scale, y = reopen.Position.Y.Scale,
        }))
    end)
    if not ok then warn("[KAIRUX TRAINER] Logo position save failed: " .. tostring(err)) end
end
local logoDragInput, logoDragStart, logoDragOrigin, logoMoved
table.insert(connections, reopen.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
    logoDragInput, logoDragStart = input, input.Position
    logoDragOrigin = reopen.Position
    logoMoved = false
end))
table.insert(connections, Input.InputChanged:Connect(function(input)
    if not logoDragInput then return end
    if input ~= logoDragInput and not (logoDragInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement) then return end
    local delta = input.Position - logoDragStart
    if not logoMoved and delta.Magnitude < 5 then return end
    logoMoved, logoDragging = true, true
    logoDraggedAt = os.clock()
    reopen.Position = logoDragOrigin + UDim2.fromOffset(delta.X, delta.Y)
    clampLogoPosition()
end))
table.insert(connections, Input.InputEnded:Connect(function(input)
    if input ~= logoDragInput then return end
    if logoMoved then
        logoDraggedAt = os.clock()
        saveLogoPosition()
    end
    logoDragInput = nil
    logoDragging = false
end))
local logoCamera = workspace.CurrentCamera
if logoCamera then
    table.insert(connections, logoCamera:GetPropertyChangedSignal("ViewportSize"):Connect(clampLogoPosition))
end
end
table.insert(connections, RunService.PreSimulation:Connect(function()
    if not alive then return end
    local character = player.Character
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root then
        restoreSpeed()
        stopFly()
        return
    end
    if speedEnabled then
        if speedHumanoid ~= hum then
            restoreSpeed()
            speedHumanoid, originalSpeed = hum, hum.WalkSpeed
        end
        hum.WalkSpeed = movementSpeed
    end
    if flyEnabled then
        if flyRoot ~= root then
            stopFly()
            flyHumanoid, flyRoot = hum, root
            originalRotate, originalStand = hum.AutoRotate, hum.PlatformStand
            flyAttachment = Instance.new("Attachment")
            flyAttachment.Parent = root
            flyVelocity = Instance.new("LinearVelocity")
            flyVelocity.Attachment0 = flyAttachment
            flyVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
            flyVelocity.MaxForce = math.huge
            flyVelocity.VectorVelocity = Vector3.zero
            flyVelocity.Parent = root
            flyOrientation = Instance.new("AlignOrientation")
            flyOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
            flyOrientation.Attachment0 = flyAttachment
            flyOrientation.MaxTorque = math.huge
            flyOrientation.Responsiveness = 25
            flyOrientation.CFrame = root.CFrame.Rotation
            flyOrientation.Parent = root
        end
        hum.AutoRotate = false
        hum.PlatformStand = true
        local camera = workspace.CurrentCamera
        local direction = Vector3.zero
        if camera and not Input:GetFocusedTextBox() then
            local function down(key) return Input:IsKeyDown(key) and 1 or 0 end
            direction = camera.CFrame.LookVector * (down(Enum.KeyCode.W) - down(Enum.KeyCode.S))
                + camera.CFrame.RightVector * (down(Enum.KeyCode.D) - down(Enum.KeyCode.A))
                + Vector3.yAxis * (down(Enum.KeyCode.Space) - down(Enum.KeyCode.LeftControl))
        end
        flyVelocity.VectorVelocity = direction.Magnitude > 0 and direction.Unit * flySpeed or Vector3.zero
        if camera then
            local forward = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
            if forward.Magnitude > 0.01 then
                flyOrientation.CFrame = CFrame.lookAt(Vector3.zero, forward)
            end
        end
    end
end))
local dragPosition, dragOrigin, touch
table.insert(connections, top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragPosition, dragOrigin, touch = input.Position, window.Position, input
    end
end))
table.insert(connections, Input.InputChanged:Connect(function(input)
    if dragPosition and (input.UserInputType == Enum.UserInputType.MouseMovement or input == touch) then
        local delta = input.Position - dragPosition
        window.Position = dragOrigin + UDim2.fromOffset(delta.X, delta.Y)
    end
end))
table.insert(connections, Input.InputEnded:Connect(function(input)
    if input == touch then dragPosition = nil end
end))
local camera = workspace.CurrentCamera
if camera then table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)) end
gui.Destroying:Connect(function()
    flushConfigSave()
    alive = false
    if autoToss then State.autoPerfect = originalAutoPerfect end
    autoToss = false
    if windowTween then windowTween:Cancel() end
    if navTween then navTween:Cancel() end
    if pageTween then pageTween:Cancel() end
    speedEnabled, flyEnabled = false, false
    restoreSpeed()
    stopFly()
    if enabled then send("bench", false) end
    enabled = false
    for _, connection in ipairs(connections) do connection:Disconnect() end
    if env.__KairuxTrainer and env.__KairuxTrainer.gui == gui then
        env.__KairuxTrainer = nil
    end
end)
close.Activated:Connect(function() setWindowOpen(false) end)
env.__KairuxTrainer = {
    gui = gui,
    isEnabled = function() return enabled end,
    tossStatus = function()
        return {enabled = autoToss, starting = tossStarting, error = lastTossError,
            tosses = State.data and State.data.Tosses, state = State.run and State.run.state}
    end,
    cleanup = function() gui:Destroy() end,
}
local clicked = setmetatable({}, {__mode = "k"})
local function acceptBoost()
    local hud = guiParent:FindFirstChild("CurlHud")
    local lift = hud and hud:FindFirstChild("Lift")
    local button = lift and lift:FindFirstChild("Button")
    if not button or not button:IsA("GuiButton") or clicked[button] then return end
    local node = button
    while node and node ~= guiParent do
        if node:IsA("GuiObject") and not node.Visible then return end
        if node:IsA("ScreenGui") and not node.Enabled then return end
        node = node.Parent
    end
    if node ~= guiParent then return end
    local fired = false
    if type(firesignal) == "function" then
        fired = pcall(firesignal, button.MouseButton1Down)
    elseif type(getconnections) == "function" then
        for _, listener in ipairs(getconnections(button.MouseButton1Down)) do
            if listener.Enabled ~= false then
                if type(listener.Fire) == "function" then
                    fired = pcall(listener.Fire, listener) or fired
                elseif type(listener.Function) == "function" then
                    fired = pcall(listener.Function) or fired
                end
            end
        end
    end
    if fired then
        clicked[button] = true
    end
end
local luckClicks = setmetatable({}, {__mode = "k"})
local function acceptLuckPresents()
    -- These are the free in-flight ×2 luck presents, not paid offers.
    local screen = guiParent:FindFirstChild("TossPresents")
    if not screen or not screen.Enabled then return end
    for _, present in ipairs(screen:GetChildren()) do
        if present:IsA("GuiObject") and present.Visible and present.Name:match("^Present%d+$") then
            local button = present:FindFirstChild("Button")
            if button and button:IsA("GuiButton") and button.Visible and not luckClicks[button] then
                local fired = false
                if type(firesignal) == "function" then
                    fired = pcall(firesignal, button.MouseButton1Down)
                elseif type(getconnections) == "function" then
                    for _, listener in ipairs(getconnections(button.MouseButton1Down)) do
                        if listener.Enabled ~= false then
                            if type(listener.Fire) == "function" then
                                fired = pcall(listener.Fire, listener) or fired
                            elseif type(listener.Function) == "function" then
                                fired = pcall(listener.Function) or fired
                            end
                        end
                    end
                end
                if fired then luckClicks[button] = true end
            end
        end
    end
end
local function claimEarnedRewards()
    local data = State.data
    if type(data) ~= "table" then return end
    if autoClaimIndex and os.clock() - indexClaimAttempt >= 10
        and Config.indexWaiting(data) > 0 then
        indexClaimAttempt = os.clock()
        send("indexClaim", "all")
    end
    local daily = data.DailyQuest
    if autoClaimDaily and type(daily) == "table" and daily.V == Quests.V
        and type(daily.Ids) == "table" and workspace:GetServerTimeNow() < Quests.endsAt(daily) then
        for i, id in ipairs(daily.Ids) do
            local key = tostring(daily.On) .. "/" .. tostring(i) .. "/" .. tostring(id)
            if Quests.canClaim(daily, i)
                and os.clock() - (questClaimAttempts[key] or -math.huge) >= 10 then
                questClaimAttempts[key] = os.clock()
                send("dailyQuest", {cmd = "claim", i = i, on = daily.On, id = id})
            end
        end
    end
end
task.spawn(function()
    while alive do
        local ok, err = pcall(function()
            local data = State.data or {}
            if (autoClaimIndex or autoClaimDaily) and os.clock() - lastRewardCheck >= 3 then
                lastRewardCheck = os.clock()
                local claimed, claimError = callInGameThread(claimEarnedRewards)
                if not claimed then warn("[KAIRUX TRAINER] Rewards: " .. tostring(claimError)) end
            end
            local bar = Config.Benches[tonumber(data.Bench) or 0]
            if enabled then
                if player:GetAttribute("Benching") == true then
                    status.Text = "training · " .. (bar and bar.name or "current bar")
                    callInGameThread(acceptBoost)
                elseif os.clock() - lastAttempt >= 1 then
                    status.Text = "starting · if idle, walk onto your training pad"
                    requestTrainingNow()
                end
            end
            if autoToss then
                State.autoPerfect = true
                -- Uses the same action as "tap to skip". The game's method
                -- only succeeds after landing and the normal skip delay.
                callInGameThread(SkipReveal.skip, false)
                callInGameThread(acceptLuckPresents)
                if not tossStarting and os.clock() - lastTossAttempt >= 2 and player:GetAttribute("Benching") ~= true
                    and Toss.canStart() then
                    lastTossAttempt = os.clock()
                    tossStarting = true
                    task.spawn(function()
                        if not alive or not autoToss then tossStarting = false return end
                        local started, result = callInGameThread(Toss.begin)
                        tossStarting = false
                        if not started then
                            local message = tostring(result)
                            if lastTossError ~= message then
                                warn("[KAIRUX TRAINER] Auto Throw: " .. message)
                            end
                            lastTossError = message
                        else
                            lastTossError = nil
                        end
                    end)
                end
            end
            if pendingPurchase then
                local confirmed = pendingPurchase.kind == "bar"
                    and data.Bench ~= pendingPurchase.bench
                    or pendingPurchase.kind == "trail" and Trails.owns(data, pendingPurchase.id)
                    or pendingPurchase.kind == "pen" and data.Slots ~= pendingPurchase.slots
                if confirmed then
                    pendingPurchase = nil
                    -- Allow the separate cash update to arrive before buying again.
                    purchaseBlockedUntil = os.clock() + 2
                elseif os.clock() - pendingPurchase.at >= 12 then
                    pendingPurchase = nil
                    purchaseBlockedUntil = os.clock() + 30
                end
            end
            if autoBuyBar then
                -- Bench is the upgrade count; benchTier is the displayed bar index.
                local tier = Config.benchTier(data)
                local nextBar = Config.Benches[tier + 1]
                local cost = nextBar and Config.Upgrades.Bench.cost(tonumber(data.Bench) or 0, data)
                if nextBar and not Config.barLocked(data, tier + 1)
                    and canSpend(data, cost) and os.clock() - lastBuyAttempt >= 4 then
                    lastBuyAttempt = os.clock()
                    purchase(data, "bar", tier + 1, cost)
                end
            end
            if autoBuyTrail and os.clock() - lastTrailAttempt >= 4 then
                lastTrailAttempt = os.clock()
                local currentMultiplier = Trails.mult(data)
                local bestOwned
                for id, owned in pairs(data.Trails or {}) do
                    local trail = Trails.byId[id]
                    if owned == true and trail and trail.mult > currentMultiplier
                        and (not bestOwned or trail.mult > bestOwned.mult) then
                        bestOwned = trail
                    end
                end
                local nextTrail = Trails.nextToBuy(data)
                if nextTrail and nextTrail.mult > currentMultiplier
                    and (not bestOwned or nextTrail.mult > bestOwned.mult)
                    and canSpend(data, nextTrail.cost) then
                    -- This is the game's normal cash purchase/equip action.
                    -- Never include the Robux purchase flag.
                    purchase(data, "trail", nextTrail.id, nextTrail.cost)
                elseif bestOwned then
                    send("trail", {id = bestOwned.id})
                end
            end
            if autoUpgradePen and player:GetAttribute("Benching") ~= true
                and os.clock() - lastPenAttempt >= 4 then
                local slots = tonumber(data.Slots) or Config.START_SLOTS
                -- Stop at the cash cap: further unlocks may prompt Robux.
                if slots < Config.CASH_SLOTS and slots < Config.SLOTS then
                    local cost = Config.slotCost(slots + 1)
                    if canSpend(data, cost) then
                        lastPenAttempt = os.clock()
                        purchase(data, "pen", slots + 1, cost)
                    end
                end
            end
            if lastError then status.Text = "request failed: " .. lastError end
            local saleSent = false
            if (autoDeleteRarities or autoDeleteMutations or autoDeleteSizes) and os.clock() - lastSaleAttempt >= 2 then
                lastSaleAttempt = os.clock()
                local ids = matchingPets()
                if #ids > 0 and send("sellMany", {ids = ids}) then
                    saleSent = true
                    for _, id in ipairs(ids) do saleRequests[tostring(id)] = os.clock() end
                    petNotice.Text = "auto-sale requested: " .. #ids .. " matching bag pets"
                end
                local present = {}
                for _, it in pairs(data.Bag or {}) do
                    if type(it) == "table" and it.id then present[tostring(it.id)] = true end
                end
                for id in pairs(saleRequests) do
                    if not present[id] then saleRequests[id] = nil end
                end
            end
            if autoEquipBest and not saleSent and os.clock() - lastEquip >= 5 then
                local ids = {}
                for _, it in pairs(data.Bag or {}) do
                    if type(it) == "table" and it.t == "pet" then
                        table.insert(ids, tostring(it.id))
                    end
                end
                table.sort(ids)
                local signature = table.concat(ids, ",")
                if signature ~= lastBagSignature then
                    lastEquip = os.clock()
                    if send("equipBest") then lastBagSignature = signature end
                end
            end
        end)
        if not ok then
            status.Text = "error: " .. tostring(err)
            warn("[KAIRUX TRAINER] " .. tostring(err))
        end
        task.wait(0.2)
    end
end)
local configFile = "KairuxConfig_" .. tostring(player.UserId) .. ".json"
local loadingConfig = false
local configBlocked = false
local saveGeneration = 0
local function configNotice(message)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "KAIRUX Config", Text = message, Duration = 4,
        })
    end)
end
local function snapshotConfig()
    return {
        version = 1, theme = currentTheme,
        autoTrain = enabled, autoThrow = autoToss,
        autoBuyBar = autoBuyBar, autoBuyTrail = autoBuyTrail,
        autoUpgradePen = autoUpgradePen,
        autoEquipBest = autoEquipBest,
        movementEnabled = speedEnabled, movementSpeed = movementSpeed,
        flyEnabled = flyEnabled, flySpeed = flySpeed,
        autoClaimIndex = autoClaimIndex, autoClaimDaily = autoClaimDaily,
        antiAfk = antiAfk,
        deleteRarities = selectedRarities,
        deleteMutations = selectedMutations,
        deleteSizes = selectedSizes,
    }
end
local function saveConfig(manual)
    if type(writefile) ~= "function" then
        if manual then configNotice("File storage is unavailable; config was not saved.") end
        return false
    end
    local ok, err = pcall(function()
        writefile(configFile, HttpService:JSONEncode(snapshotConfig()))
    end)
    if ok then
        if manual then configNotice("Settings saved for this account.") end
    else
        warn("[KAIRUX CONFIG] Save failed: " .. tostring(err))
        if manual then configNotice("Could not save settings. Check file permissions.") end
    end
    return ok
end
local function applyConfig(saved)
    loadingConfig = true
    local ok, err = pcall(function()
        movementSpeed = math.clamp(tonumber(saved.movementSpeed) or 16, 0, 60)
        flySpeed = math.clamp(tonumber(saved.flySpeed) or 40, 0, 60)
        movementField.Text, flyField.Text = tostring(movementSpeed), tostring(flySpeed)
        local theme = math.floor(tonumber(saved.theme) or 1)
        applyTheme(themes[theme] and theme or 1)
        local controls = {
            {movementButton, saved.movementEnabled}, {flyButton, saved.flyEnabled},
            {buyToggle, saved.autoBuyBar}, {trailBuyButton, saved.autoBuyTrail},
            {penUpgradeButton, saved.autoUpgradePen},
            {indexRewardButton, saved.autoClaimIndex}, {dailyQuestButton, saved.autoClaimDaily},
            {antiAfkButton, saved.antiAfk},
            {trainButton, saved.autoTrain},
            {tossButton, saved.autoThrow == true or (saved.autoThrow == nil and saved.autoToss == true)},
        }
        for _, control in ipairs(controls) do toggleSetters[control[1]](control[2] == true) end
        setAutoEquipBest(saved.autoEquipBest == true)
        table.clear(selectedRarities)
        table.clear(selectedMutations)
        table.clear(selectedSizes)
        local rarities = type(saved.deleteRarities) == "table" and saved.deleteRarities or {}
        local mutations = type(saved.deleteMutations) == "table" and saved.deleteMutations or {}
        local sizes = type(saved.deleteSizes) == "table" and saved.deleteSizes or {}
        for _, rarity in ipairs(Config.PetRarities or {}) do
            selectedRarities[rarity] = rarities[rarity] == true
        end
        for _, entry in ipairs(mutationEntries) do
            selectedMutations[entry.id] = mutations[tostring(entry.id)] == true
                or mutations[entry.id] == true
        end
        for _, entry in ipairs(sizeEntries) do selectedSizes[entry.key] = sizes[entry.key] == true end
        refreshRarityDropdown()
        refreshMutationDropdown()
        refreshSizeDropdown()
    end)
    loadingConfig = false
    if not ok then warn("[KAIRUX CONFIG] Restore failed: " .. tostring(err)) end
    return ok
end
local function loadConfig(manual)
    if type(readfile) ~= "function" then
        if manual then configNotice("File storage is unavailable.") end
        return false
    end
    if type(isfile) == "function" then
        local checked, exists = pcall(isfile, configFile)
        if checked and not exists then
            if manual then configNotice("No saved settings yet. Click Save Config first.") end
            return false
        end
    end
    local ok, saved = pcall(function()
        return HttpService:JSONDecode(readfile(configFile))
    end)
    if not ok or type(saved) ~= "table" or saved.version ~= 1 then
        configBlocked = true
        if manual then configNotice("Saved config could not be read; it was left untouched.") end
        return false
    end
    if not applyConfig(saved) then
        configBlocked = true
        configNotice("Some settings could not load; auto-save paused.")
        return false
    end
    configBlocked = false
    if manual then configNotice("Settings and pet-deletion selections restored.") end
    return true
end
loadConfig(false)
-- Start saved training immediately; the main loop handles character/data
-- readiness and respawns without an extra fixed startup delay.
if enabled then requestTrainingNow() end
flushConfigSave = function()
    if not loadingConfig and not configBlocked then saveConfig(false) end
end
queueConfigSave = function()
    if loadingConfig or configBlocked or not alive then return end
    saveGeneration += 1
    local generation = saveGeneration
    task.delay(0.6, function()
        if alive and not loadingConfig and not configBlocked and generation == saveGeneration then
            saveConfig(false)
        end
    end)
end
flushConfigSave()
print("[KAIRUX TRAINER] ready; all toggles and deletion filters auto-save per account")
