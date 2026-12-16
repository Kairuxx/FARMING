-- KAIRUX MM2 UI with live coin collection. Other sample controls remain visual-only.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.__KairuxMM2Preview then env.__KairuxMM2Preview.cleanup() end

local gui = Instance.new("ScreenGui")
gui.Name = "KairuxMM2Sample"
gui.ResetOnSpawn = false
gui.DisplayOrder = 80
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local connections = {}
local alive = true
local collectEnabled = false
local tweenSpeed = 20
local walkEnabled, walkSpeed = false, 16
local flyEnabled = false
local autoClose = false
local antiFling = false
local autoReset = false
local coinsCollected = 0
local totalCoinsCollected = 0
local totalExpGain = 0
local addCoinsCollected = function() end
local refreshOverview = function() end
local seasonStats = {}
local updateSeasonStats
local espRoles = {Innocent = false, Murderer = false, Sheriff = false}
local espSetters = {}
local espHighlights = {}
local refreshEsp = function() end
local roundClient
local subscribeGui
local showSubscribePopup = function() end
local hideSubscribePopup = function() end
local function formatNumber(value)
    local text = tostring(math.floor((tonumber(value) or 0) + 0.5))
    local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return formatted
end
local flyBody
local activeCoinTween
local collectorMessage = "off"
local releaseCollectorPose = function() end
local applyWalk = function() end
local stopFly = function() end
local disarmReset = function() end
local queueConfigSave = function() end
local flushConfigSave = function() end
local function cancelCoinTween()
    if activeCoinTween then activeCoinTween:Cancel() activeCoinTween = nil end
end
local function create(class, properties, parent)
    local object = Instance.new(class)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end
local function round(object, radius)
    create("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, object)
end
local themes = {
    {name = "Rose Glass", background = Color3.fromRGB(30, 14, 25),
        card = Color3.fromRGB(54, 27, 42), accent = Color3.fromRGB(242, 102, 151)},
}
local colored = {}
local function themed(object, property, role)
    table.insert(colored, {object, property, role})
end
local function text(parent, value, x, y, width, height, size, bold)
    return create("TextLabel", {
        Text = value, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(249, 240, 246), TextSize = size or 13,
        Font = bold and Enum.Font.GothamBlack or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end
local window = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(620, 430), BackgroundTransparency = 0.12,
    BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
round(window, 16)
themed(window, "BackgroundColor3", "background")
local outline = create("UIStroke", {Thickness = 1, Transparency = 0.45}, window)
themed(outline, "Color", "accent")
local windowScale = create("UIScale", {Scale = 1}, window)
local function targetScale()
    local camera = workspace.CurrentCamera
    if not camera then return 1 end
    return math.max(0.1, math.min(1, (camera.ViewportSize.X - 24) / 620,
        (camera.ViewportSize.Y - 24) / 430))
end
local header = create("Frame", {Size = UDim2.new(1, 0, 0, 62),
    BackgroundTransparency = 1, Active = true}, window)
local headerLogo = create("ImageLabel", {
    Name = "HeaderLogo", Position = UDim2.fromOffset(18, 11),
    Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Fit,
}, header)
round(headerLogo, 9)
local title = text(header, "KAIRUX - MURDER MYSTERY 2", 70, 16, 490, 28, 17, true)
task.spawn(function()
    -- Embedded thumbnail: no external URL or Downloads-folder dependency.
    local encoded = [[/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAwICQoJBwwKCQoNDAwOER0TERAQESMZGxUdKiUsKyklKCguNEI4LjE/MigoOk46P0RHSktKLTdRV1FIVkJJSkf/2wBDAQwNDREPESITEyJHMCgwR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0f/wAARCABAAEADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwCd3CjLFQABycVX+2iRitshlI6nGFH41mgy3cuXDTEdFHAH19Kvx2jMoE7/ACj/AJZx/Ko/xoPsNiQXADYeRXf+5EucVIJJW/5ZhB/tYz+QpURY12xqFHoBilpCFBPfB/Cjcfb8qSigB24+35Uqk7h06+lMpy/eH1oAYkaRqEjUKuOgp1RXaGSBkXfuYAJsODu7Afjiug1jQIIYrQu0On29uglvr0EjcQMbEBPc5P5delM5q+JjRklLqYmDRU0Uen6osV4I20zSROsNq45uL2UnAPP8P/189KmbTQuqazAZZmt9PRBGRtDSSuqlV6Y6n9RRYyWNpvdWKVLW7/YtlBePb3UGoeVDB5st4ZAsOQOQO9ZVzpoGpaLpkDzC5uV866Jckqh6LjoCAG5/2aLAsdTk9Exlpbm6ukgV0QucZY4FRkbJdhKkg4+U5FaGj2llrl/rVpaxS2yWk6pb3aMzAY4YcnBOQT9GrMuJrfULmJbG2Fvp1s/7pmXEty4P33J5xnOB37+lFh08V7SfLFf8At6fLaW+oJeajKsVraASsT/E/RFA7nOTgf3aWTxBZ6tpt9Y+J45o47iXzrMJEzMEzwvyjhhjn2as820P2r7Sy7pcAAtzt47DtUkjOsbGNd7gfKucZNA6uFVWTlJ+nkWn8TX3nQvbafaRWFvIohtHjHnCMYHBJwp4pzeJ284ypor4e6FzJuu4xvIXao/DCn8K5zSLKW3uLufVdNS/a5AQgygBVLAuRzkNgYGKS1sZR4iuNQvNPQwS+bsiiZP3W4EKQDwdufzFUcrw8ekH/mbNxrV9e6XJaarape7p/tMTLcBfKO7cI2H8Sjp9D7CrLeLXfUhcSaLb21xIhQ3kcnnyIvsABz6ZIFc8tgx8SQX0mmILCAoFtlkQllRcDd2JJGT65NP1awOra1DP9ijtLSONVZV2guRkkkL65x9KNA+rxbtyNfM3YtbvbR7RdFsvsmnWhz9lkcb7onqWYZA65781Wa5kutTnnNj9jilYOEEwkwx+90A4PX65pQABgDAHQCnL94fWpud1PDQpy5o7iHr+AopSpPY9BSbT6H8qR0BRRtb0P5UbT6H8qAEooO/osZP14FRPHIw/eO+P7kQx+tABNcxQ8M2W7KvJqjc3M78P+4U9Ez8x+tW1tpQMRItup6kDc5/GpILOKJwwQs+fvNyaY0f/2Q==]]
    local function decodeBase64(source)
        local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local output, buffer, bits = {}, 0, 0
        for i = 1, #source do
            local char = source:sub(i, i)
            local index = alphabet:find(char, 1, true)
            if index then
                buffer = buffer * 64 + index - 1
                bits += 6
                if bits >= 8 then
                    bits -= 8
                    table.insert(output, string.char(math.floor(buffer / 2 ^ bits) % 256))
                    buffer %= 2 ^ bits
                end
            end
        end
        return table.concat(output)
    end
    local asset = getcustomasset or getsynasset
    if type(writefile) ~= "function" or type(asset) ~= "function" then
        warn("[KAIRUX MM2] Header logo requires executor file/custom-asset support.")
        return
    end
    local ok, image = pcall(function()
        local path = "KairuxMM2HeaderLogo.jpg"
        writefile(path, decodeBase64(encoded))
        return asset(path)
    end)
    if ok and headerLogo.Parent then
        headerLogo.Image = image
        pcall(function() game:GetService("ContentProvider"):PreloadAsync({headerLogo}) end)
    elseif not ok then
        warn("[KAIRUX MM2] Header logo: " .. tostring(image))
    end
end)
local close = create("TextButton", {
    Text = "×", Font = Enum.Font.Gotham, TextSize = 30,
    TextColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1,
    Position = UDim2.new(1, -45, 0, 12), Size = UDim2.fromOffset(32, 34),
}, header)
local sidebar = create("Frame", {
    Position = UDim2.fromOffset(12, 68), Size = UDim2.fromOffset(158, 350),
    BorderSizePixel = 0, BackgroundTransparency = 0.2,
}, window)
round(sidebar, 12)
themed(sidebar, "BackgroundColor3", "card")
local avatar = create("ImageLabel", {
    Position = UDim2.fromOffset(24, 302), Size = UDim2.fromOffset(32, 32),
    BackgroundTransparency = 1,
}, sidebar)
round(avatar, 16)
task.spawn(function()
    local ok, image = pcall(Players.GetUserThumbnailAsync, Players, player.UserId,
        Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    if ok and avatar.Parent then avatar.Image = image end
end)
local nameEnd = utf8.offset(player.DisplayName, 4) or (#player.DisplayName + 1)
local account = text(sidebar, player.DisplayName:sub(1, nameEnd - 1) .. "***",
    0, 302, 158, 32, 11)
account.TextXAlignment = Enum.TextXAlignment.Center
local content = create("Frame", {
    Position = UDim2.fromOffset(188, 72), Size = UDim2.fromOffset(410, 334),
    BackgroundTransparency = 1,
}, window)
local heading = text(content, "Overview", 0, 0, 400, 28, 23, true)
local pages = {}
local tabs = {"Overview", "Farm", "Player", "Shop", "Settings"}
for _, name in ipairs(tabs) do
    pages[name] = create("Frame", {
        Position = UDim2.fromOffset(0, 42), Size = UDim2.fromOffset(404, 280),
        BackgroundTransparency = 1, Visible = name == "Overview",
    }, content)
end
local function card(parent, y, height)
    local frame = create("Frame", {
        Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(404, height or 44),
        BorderSizePixel = 0,
    }, parent)
    round(frame, 10)
    themed(frame, "BackgroundColor3", "card")
    return frame
end
local toggleSetters = {}
do
    -- Profile player card
    local profileCard = create("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(404, 42),
        BorderSizePixel = 0, BackgroundTransparency = 0.2, Name = "ProfileCard",
    }, pages.Overview)
    round(profileCard, 10)
    themed(profileCard, "BackgroundColor3", "card")
    local profileAvatar = create("ImageLabel", {
        Name = "ProfileAvatar",
        Position = UDim2.fromOffset(9, 5), Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = Color3.fromRGB(242, 102, 151), BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
    }, profileCard)
    round(profileAvatar, 16)
    task.spawn(function()
        local ok, image = pcall(Players.GetUserThumbnailAsync, Players, player.UserId,
            Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        if ok and profileAvatar.Parent then
            profileAvatar.Image = image
            profileAvatar.BackgroundTransparency = 1
        end
    end)
    local displayLabel = text(profileCard, "********", 50, 2, 226, 20, 12, true)
    displayLabel.TextTruncate = Enum.TextTruncate.AtEnd
    local handleLabel = text(profileCard, "@********", 50, 21, 226, 16, 10, false)
    handleLabel.TextColor3 = Color3.fromRGB(226, 190, 212)
    handleLabel.TextTruncate = Enum.TextTruncate.AtEnd
    local levelLabel = text(profileCard, "", 280, 0, 76, 42, 12, true)
    levelLabel.TextXAlignment = Enum.TextXAlignment.Right
    local eye = create("TextButton", {
        Name = "ToggleUsername", Text = "", BorderSizePixel = 0,
        Position = UDim2.fromOffset(364, 4), Size = UDim2.fromOffset(34, 34),
        BackgroundTransparency = 0.82,
    }, profileCard)
    round(eye, 10)
    themed(eye, "BackgroundColor3", "accent")
    -- Draw the icon locally so it also renders without an emoji font.
    local function eyePart(width, height, color, rotation)
        local part = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(width, height), BorderSizePixel = 0,
            BackgroundColor3 = color, Rotation = rotation or 0,
        }, eye)
        round(part, height / 2)
        return part
    end
    local light = Color3.fromRGB(255, 232, 243)
    local dark = Color3.fromRGB(78, 38, 58)
    eyePart(20, 12, light)
    eyePart(16, 8, dark)
    eyePart(6, 6, light)
    local slash = eyePart(24, 2, themes[1].accent, 45)
    eye.Activated:Connect(function()
        slash.Visible = not slash.Visible
        displayLabel.Text = slash.Visible and "********" or player.DisplayName
        handleLabel.Text = slash.Visible and "@********" or "@" .. player.Name
    end)
    local function refreshProfile()
        local level = tonumber(player:GetAttribute("Level"))
        levelLabel.Text = level and ("Level " .. tostring(math.floor(level + 0.5))) or ""
    end
    refreshProfile()
    table.insert(connections, player:GetAttributeChangedSignal("Level"):Connect(refreshProfile))

    -- Coin totals card, logo on the left and totals on the right
    local overviewCard = card(pages.Overview, 47, 138)
    overviewCard.Name = "CoinStatsCard"
    create("ImageLabel", {
        Name = "CoinLogo",
        Position = UDim2.fromOffset(16, 21), Size = UDim2.fromOffset(96, 96),
        BackgroundTransparency = 1, Image = "rbxassetid://3150319038",
        ScaleType = Enum.ScaleType.Fit,
    }, overviewCard)
    local function statRow(y, label)
        local frame = create("Frame", {
            Position = UDim2.fromOffset(128, y), Size = UDim2.fromOffset(260, 36),
            BorderSizePixel = 0, BackgroundTransparency = 0.72,
        }, overviewCard)
        round(frame, 8)
        themed(frame, "BackgroundColor3", "accent")
        text(frame, label, 12, 0, 170, 36, 11, true)
        local value = text(frame, "0", 166, 0, 82, 36, 12, true)
        value.TextXAlignment = Enum.TextXAlignment.Right
        return value
    end
    local coinValue = statRow(12, "Coins Collected")
    local expValue = statRow(51, "Total EXP Gain")
    local totalValue = statRow(90, "Total Coin Collected")
    refreshOverview = function()
        coinValue.Text = formatNumber(coinsCollected)
        expValue.Text = formatNumber(totalExpGain)
        totalValue.Text = formatNumber(totalCoinsCollected)
    end
    refreshOverview()

    -- Season role stats (red, blue, green), read from the game's profile data
    local roleDefs = {
        {key = "Eliminations", role = "Murderer", action = "Eliminations", color = Color3.fromRGB(255, 68, 68)},
        {key = "Victories", role = "Sheriff", action = "Victories", color = Color3.fromRGB(70, 150, 255)},
        {key = "Survivals", role = "Innocent", action = "Survivals", color = Color3.fromRGB(64, 220, 104)},
    }
    local roleAmounts = {}
    for index, def in ipairs(roleDefs) do
        local roleCard = create("Frame", {
            Name = def.role .. "Card",
            Position = UDim2.fromOffset((index - 1) * 138, 190), Size = UDim2.fromOffset(128, 84),
            BorderSizePixel = 0, BackgroundTransparency = 0.1,
        }, pages.Overview)
        round(roleCard, 10)
        themed(roleCard, "BackgroundColor3", "card")
        create("UIStroke", {Color = def.color, Thickness = 1, Transparency = 0.55}, roleCard)
        local roleLabel = text(roleCard, def.role, 0, 6, 128, 20, 13, true)
        roleLabel.TextColor3 = def.color
        roleLabel.TextXAlignment = Enum.TextXAlignment.Center
        local actionLabel = text(roleCard, def.action, 0, 24, 128, 14, 10, true)
        actionLabel.TextXAlignment = Enum.TextXAlignment.Center
        local amount = text(roleCard, "—", 0, 40, 128, 38, 25, true)
        amount.TextXAlignment = Enum.TextXAlignment.Center
        roleAmounts[def.key] = amount
    end
    updateSeasonStats = function(stats)
        if not alive or type(stats) ~= "table" then return end
        local changed = false
        for key, label in pairs(roleAmounts) do
            local value = tonumber(stats[key])
            if value and value >= 0 and value < math.huge and value % 1 == 0
                and seasonStats[key] ~= value then
                seasonStats[key] = value
                label.Text = formatNumber(value)
                changed = true
            end
        end
        if changed then queueConfigSave() end
    end

    -- The profile module can retain its join-time snapshot across rounds.
    -- Start after config restore and serialize requests, including retries.
    task.defer(function()
        if not alive then return end
        local nextRead = 0
        local function requestRefresh()
            nextRead = math.min(nextRead, os.clock() + 2)
        end
        for _, attribute in ipairs({"XP", "Alive"}) do
            table.insert(connections, player:GetAttributeChangedSignal(attribute):Connect(requestRefresh))
        end
        for _, panel in ipairs({window, pages.Overview}) do
            table.insert(connections, panel:GetPropertyChangedSignal("Visible"):Connect(function()
                if window.Visible and pages.Overview.Visible then requestRefresh() end
            end))
        end
        while alive do
            if os.clock() >= nextRead then
                nextRead = os.clock() + 60
                local ok, profile = pcall(function()
                    return game:GetService("ReplicatedStorage").Remotes.Inventory.GetProfileData:InvokeServer()
                end)
                if not alive then return end
                if ok and type(profile) == "table" and type(profile.Season1Stats) == "table"
                    and (profile.userId == nil or tonumber(profile.userId) == player.UserId) then
                    updateSeasonStats(profile.Season1Stats)
                else
                    nextRead = math.min(nextRead, os.clock() + 15)
                end
                task.wait(5)
            else
                task.wait(1)
            end
        end
    end)
end
local function sampleSwitch(parent, y, name, onChanged)
    local row = card(parent, y)
    text(row, name, 14, 0, 280, 44, 13, true)
    local button = create("TextButton", {
        Position = UDim2.fromOffset(334, 9), Size = UDim2.fromOffset(56, 27),
        Text = "OFF", TextSize = 10, Font = Enum.Font.GothamBold,
        TextColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        BackgroundTransparency = 0.65, AutoButtonColor = false,
    }, row)
    round(button, 14)
    themed(button, "BackgroundColor3", "accent")
    local scale = create("UIScale", {Scale = 1}, button)
    local on, tween, bounce = false, nil, nil
    local function set(value, animate)
        value = value == true
        if on == value and not animate then return end
        on = value
        button.Text = on and "ON" or "OFF"
        if tween then tween:Cancel() end
        if bounce then bounce:Cancel() end
        if animate then
            scale.Scale = 0.92
            tween = TweenService:Create(button, TweenInfo.new(0.2),
                {BackgroundTransparency = on and 0 or 0.65})
            bounce = TweenService:Create(scale,
                TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
            tween:Play()
            bounce:Play()
        else
            scale.Scale = 1
            button.BackgroundTransparency = on and 0 or 0.65
        end
        if onChanged then onChanged(on) end
    end
    button.Activated:Connect(function() set(not on, true) end)
    toggleSetters[button] = set
    return button
end
local collectButton = sampleSwitch(pages.Farm, 0, "Auto Collect Coins", function(on)
    collectEnabled = on
    collectorMessage = on and "starting" or "off"
    if not on then
        cancelCoinTween()
        releaseCollectorPose(true)
    end
    queueConfigSave()
end)
local speedCard = card(pages.Farm, 54)
text(speedCard, "Tween Speed", 14, 0, 250, 44, 13, true)
local speedInput = create("TextBox", {
    Name = "TweenSpeed", Text = "20", ClearTextOnFocus = false,
    Position = UDim2.fromOffset(302, 8), Size = UDim2.fromOffset(88, 28),
    Font = Enum.Font.GothamBold, TextSize = 13,
    TextColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, BackgroundTransparency = 0.5,
}, speedCard)
round(speedInput, 8)
themed(speedInput, "BackgroundColor3", "accent")
speedInput.FocusLost:Connect(function()
    local value = tonumber(speedInput.Text)
    if value and value == value then tweenSpeed = math.clamp(value, 1, 50) end
    speedInput.Text = tostring(tweenSpeed)
    cancelCoinTween()
    queueConfigSave()
end)
local autoResetButton = sampleSwitch(pages.Farm, 108, "Auto Reset if Bag Full", function(on)
    autoReset = on
    disarmReset()
    queueConfigSave()
end)
local walkButton = sampleSwitch(pages.Player, 0, "Movement Speed", function(on)
    walkEnabled = on
    applyWalk()
    queueConfigSave()
end)
local walkCard = card(pages.Player, 54)
text(walkCard, "Speed (0-60)", 14, 0, 250, 44, 13, true)
local walkInput = create("TextBox", {
    Name = "WalkSpeed", Text = "16", ClearTextOnFocus = false,
    Position = UDim2.fromOffset(302, 8), Size = UDim2.fromOffset(88, 28),
    Font = Enum.Font.GothamBold, TextSize = 13,
    TextColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, BackgroundTransparency = 0.5,
}, walkCard)
round(walkInput, 8)
themed(walkInput, "BackgroundColor3", "accent")
walkInput.FocusLost:Connect(function()
    local value = tonumber(walkInput.Text)
    if value and value == value then walkSpeed = math.clamp(math.floor(value + 0.5), 0, 60) end
    walkInput.Text = tostring(walkSpeed)
    applyWalk()
    queueConfigSave()
end)
local function applyTheme(index)
    local theme = themes[index]
    for _, entry in ipairs(colored) do
        if entry[1].Parent then entry[1][entry[2]] = theme[entry[3]] end
    end
end
local flyButton = sampleSwitch(pages.Player, 108, "Fly", function(on)
    flyEnabled = on
    if not on then stopFly() end
    queueConfigSave()
end)
text(pages.Player, "Fly uses WASD, Space to rise, Shift to sink.", 0, 156, 400, 20, 11, false)
do
    local espCard = card(pages.Player, 180, 86)
    text(espCard, "ESP", 14, 6, 80, 22, 12, true)
    local function espButton(x, label, role, color)
        local button = create("TextButton", {
            Position = UDim2.fromOffset(x, 34), Size = UDim2.fromOffset(116, 40),
            Text = label, Font = Enum.Font.GothamBold, TextSize = 11,
            TextColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
            BackgroundColor3 = color, BackgroundTransparency = 0.72,
            AutoButtonColor = false,
        }, espCard)
        round(button, 8)
        local tween
        local function set(value, animate)
            value = value == true
            if espRoles[role] == value and not animate then
                button.Text = value and (label .. " ON") or label
                button.BackgroundTransparency = value and 0.05 or 0.72
                return
            end
            espRoles[role] = value
            button.Text = value and (label .. " ON") or label
            if tween then tween:Cancel() end
            if animate then
                tween = TweenService:Create(button, TweenInfo.new(0.2),
                    {BackgroundTransparency = value and 0.05 or 0.72})
                tween:Play()
            else
                button.BackgroundTransparency = value and 0.05 or 0.72
            end
            refreshEsp()
            queueConfigSave()
        end
        button.Activated:Connect(function() set(not espRoles[role], true) end)
        espSetters[role] = set
    end
    espButton(14, "Innocent", "Innocent", Color3.fromRGB(64, 200, 96))
    espButton(144, "Murderer", "Murderer", Color3.fromRGB(235, 68, 68))
    espButton(274, "Sheriff", "Sheriff", Color3.fromRGB(68, 136, 240))
end
local autoCloseButton = sampleSwitch(pages.Settings, 0, "Auto Close GUI", function(on)
    autoClose = on
    queueConfigSave()
end)
local antiFlingButton = sampleSwitch(pages.Settings, 54, "Anti Fling", function(on)
    antiFling = on
    queueConfigSave()
end)
antiFlingButton.Name = "AntiFling"
local highlight = create("Frame", {
    Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(142, 37),
    BorderSizePixel = 0, BackgroundTransparency = 0.65,
}, sidebar)
round(highlight, 9)
themed(highlight, "BackgroundColor3", "accent")
local navTween, pageTween
for i, name in ipairs(tabs) do
    local button = create("TextButton", {
        Name = name .. "Tab", Text = name, Font = Enum.Font.GothamBlack,
        TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(8, 8 + (i - 1) * 45),
        Size = UDim2.fromOffset(142, 37), BackgroundTransparency = 1,
    }, sidebar)
    create("UIPadding", {PaddingLeft = UDim.new(0, 14)}, button)
    button.Activated:Connect(function()
        heading.Text = name
        for key, page in pairs(pages) do page.Visible = key == name end
        if navTween then navTween:Cancel() end
        if pageTween then pageTween:Cancel() end
        navTween = TweenService:Create(highlight,
            TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            {Position = button.Position})
        content.Position = UDim2.fromOffset(198, 72)
        pageTween = TweenService:Create(content,
            TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            {Position = UDim2.fromOffset(188, 72)})
        navTween:Play()
        pageTween:Play()
    end)
end
local reopen = create("ImageButton", {
    Name = "OpenKAIRUX", Image = headerLogo.Image, ScaleType = Enum.ScaleType.Fit,
    Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0, 20, 0.5, -27),
    BorderSizePixel = 0, Visible = false, AutoButtonColor = false,
}, gui)
round(reopen, 16)
themed(reopen, "BackgroundColor3", "accent")
table.insert(connections, headerLogo:GetPropertyChangedSignal("Image"):Connect(function()
    reopen.Image = headerLogo.Image
end))
local logoDraggedAt = -math.huge
local logoDragging = false
local clampFloatingLogo
do
    local HttpService = game:GetService("HttpService")
    local file = "KairuxMM2LogoPosition_" .. tostring(player.UserId) .. ".json"
    local function bounds()
        local camera = workspace.CurrentCamera
        local size = camera and camera.ViewportSize or Vector2.new(800, 600)
        local topLeft, bottomRight = game:GetService("GuiService"):GetGuiInset()
        return Vector2.new(math.max(1, size.X - topLeft.X - bottomRight.X),
            math.max(1, size.Y - topLeft.Y - bottomRight.Y))
    end
    clampFloatingLogo = function()
        local size = bounds()
        local x = reopen.Position.X.Scale * size.X + reopen.Position.X.Offset
        local y = reopen.Position.Y.Scale * size.Y + reopen.Position.Y.Offset
        x = math.clamp(x, 0, math.max(0, size.X - 54))
        y = math.clamp(y, 0, math.max(0, size.Y - 54))
        reopen.Position = UDim2.fromScale(x / size.X, y / size.Y)
    end
    if type(readfile) == "function" then
        local ok, saved = pcall(function() return HttpService:JSONDecode(readfile(file)) end)
        if ok and type(saved) == "table" and type(saved.x) == "number"
            and type(saved.y) == "number" and saved.x >= 0 and saved.x <= 1
            and saved.y >= 0 and saved.y <= 1 then
            reopen.Position = UDim2.fromScale(saved.x, saved.y)
        end
    end
    clampFloatingLogo()
    local start, origin, pressed, moved
    table.insert(connections, reopen.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            pressed, start, origin, moved = input, input.Position, reopen.Position, false
        end
    end))
    table.insert(connections, Input.InputChanged:Connect(function(input)
        if not pressed then return end
        if input ~= pressed and not (pressed.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then return end
        local delta = input.Position - start
        if not moved and delta.Magnitude < 5 then return end
        moved, logoDragging, logoDraggedAt = true, true, os.clock()
        reopen.Position = origin + UDim2.fromOffset(delta.X, delta.Y)
        clampFloatingLogo()
    end))
    table.insert(connections, Input.InputEnded:Connect(function(input)
        if input ~= pressed then return end
        if moved then
            logoDraggedAt = os.clock()
            clampFloatingLogo()
            local ok, err = pcall(function()
                assert(type(writefile) == "function", "writefile unavailable")
                writefile(file, HttpService:JSONEncode({
                    x = reopen.Position.X.Scale, y = reopen.Position.Y.Scale,
                }))
            end)
            if not ok then warn("[KAIRUX MM2] Logo position save failed: " .. tostring(err)) end
        end
        pressed, logoDragging = nil, false
    end))
end
local open, animation, generation = true, nil, 0
local function show(value)
    generation += 1
    local current = generation
    open = value
    if animation then animation:Cancel() end
    if value then
        reopen.Visible = false
        window.Visible = true
        windowScale.Scale = targetScale() * 0.85
    else
        hideSubscribePopup()
    end
    animation = TweenService:Create(windowScale,
        TweenInfo.new(value and 0.32 or 0.17,
            value and Enum.EasingStyle.Back or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Scale = targetScale() * (value and 1 or 0.85)})
    animation.Completed:Once(function(playback)
        if current == generation and not open and playback == Enum.PlaybackState.Completed then
            window.Visible = false
            reopen.Visible = true
        end
    end)
    animation:Play()
end
close.Activated:Connect(function() show(false) end)
do
    local panel = card(pages.Shop, 0, 226)
    text(panel, "Buy Crate", 16, 8, 370, 30, 16, true)
    local function button(name, caption, x, y, width)
        local b = create("TextButton", {
            Name = name, Text = caption, Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(width, 36), BorderSizePixel = 0,
            TextColor3 = Color3.new(1, 1, 1), TextSize = 13, Font = Enum.Font.GothamBold,
        }, panel)
        round(b, 8)
        themed(b, "BackgroundColor3", "accent")
        return b
    end
    local counts = {Gun = 3, Knife = 5, Mystery = 2}
    local categories, numbers = {}, {}
    local choices = {Gun = 1, Knife = 1, Mystery = 1}
    local category, number, busy = "Gun", 1, false
    local autoBuy, runId, waitingBalance = false, 0, nil
    local buy = button("BuyCrate", "", 16, 140, 372)
    local hint = "Buy once, or enable Auto Buy to repeat with coins only."
    local status = text(panel, hint, 16, 180, 372, 40, 12)
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Center
    local function selectBox(kind, index)
        if busy then return end
        category, number = kind, index
        choices[kind] = index
        for key, b in pairs(categories) do
            b.BackgroundTransparency = key == kind and 0.15 or 0.76
        end
        for i, b in ipairs(numbers) do
            b.Visible = i <= counts[kind]
            local step = 380 / counts[kind]
            b.Position = UDim2.fromOffset(16 + (i - 1) * step, 92)
            b.Size = UDim2.fromOffset(step - 8, 36)
            b.BackgroundTransparency = i == index and 0.15 or 0.76
        end
        buy.Text = (autoBuy and "Auto Buy " or "Buy ") .. kind .. " Box #" .. index .. "  •  1,000 coins"
        status.Text = autoBuy and "Auto Buy: " .. kind .. " Box #" .. index or hint
    end
    for i, kind in ipairs({"Gun", "Knife", "Mystery"}) do
        local b = button(kind .. "Boxes", kind, 16 + (i - 1) * 126, 44, 120)
        categories[kind] = b
        b.Activated:Connect(function() selectBox(kind, choices[kind]) end)
    end
    for i = 1, 5 do
        local b = button("Box" .. i, "#" .. i, 16 + (i - 1) * 76, 92, 68)
        numbers[i] = b
        b.Activated:Connect(function() selectBox(category, i) end)
    end
    selectBox(category, number)
    local function readAmount(label)
        local digits = label.Text:gsub(",", "")
        return digits:match("^%d+$") and tonumber(digits)
    end
    local function buyCrate(automatic, id)
        local pg = player.PlayerGui
        local shop = pg.CrossPlatform.Shop
        local expected = category .. " Box #" .. number
        local function stillBuying()
            if automatic then return alive and autoBuy and id == runId end
            return alive and open and pages.Shop.Visible
        end
        local function activeLayout()
            for _, layout in ipairs(shop:GetChildren()) do
                if layout:IsA("GuiObject") and layout.Visible and layout:FindFirstChild("Items", true) then
                    return layout
                end
            end
        end
        if not stillBuying() then return "Purchase canceled." end
        local openedHere = not activeLayout()
        if openedHere then firesignal(pg.MainGUI.Game.Dock.Shop.Activated) end
        local deadline = os.clock() + 5
        local selected
        repeat
            task.wait(0.1)
            if not stillBuying() then return "Purchase canceled." end
            local layout = activeLayout()
            local items = layout and layout:FindFirstChild("Items", true)
            local box = items and items:FindFirstChild(category .. "Box" .. number, true)
            local action = box and box:FindFirstChild("ActionButton", true)
            local preview = items and items.Parent:FindFirstChild("ViewContents")
            if action and action:IsA("GuiButton") and preview then
                if not selected then
                    selected = layout
                    firesignal(action.Activated)
                    task.wait(0.3)
                end
                if not stillBuying() or selected ~= activeLayout() then return "Purchase canceled." end
                local details = preview.Container
                if preview.Visible and details.BoxFrame.ItemFrame.ItemName.TextLabel.Text == expected then
                    local balance = layout.Title.Coins.Container.Amount
                    local before = readAmount(balance)
                    if not before then return "Coin balance unavailable." end
                    if before < 1000 then
                        if openedHere then firesignal(layout.Title.Close.MouseButton1Click) end
                        return "Not enough coins. Balance: " .. formatNumber(before) .. " / 1,000.", "waiting", balance
                    end
                    -- Options share a name and can change order. Match the coin icon and exact price.
                    local options = details.BuyFrame.PurchaseOptions
                    local purchase
                    for _, option in ipairs(options:GetChildren()) do
                        if option:IsA("GuiObject") and option.Visible and option:FindFirstChild("Buy")
                            and option.Container.Icon.Image == "rbxassetid://3150319038" then
                            if readAmount(option.Container.PriceFrame.PriceLabel) ~= 1000 then
                                return "Coin price changed. Check the MM2 shop."
                            end
                            purchase = option.Buy
                        end
                    end
                    if purchase and purchase.Visible and purchase.Active and purchase:IsA("GuiButton") then
                        status.Text = "Waiting for MM2 to confirm..."
                        -- Submit exactly once. Never retry a purchase on a delayed response.
                        firesignal(purchase.Activated)
                        local timeout = os.clock() + 8
                        repeat
                            task.wait(0.2)
                            if not alive then return end
                            if readAmount(balance) == before - 1000 then
                                if openedHere and layout.Visible and preview.Visible and stillBuying()
                                    and details.BoxFrame.ItemFrame.ItemName.TextLabel.Text == expected then
                                    firesignal(layout.Title.Close.MouseButton1Click)
                                end
                                return "Purchased " .. expected .. " for 1,000 coins.", "purchased", balance
                            end
                        until os.clock() >= timeout
                        return "Purchase unconfirmed. Check your balance before buying again."
                    end
                end
            end
        until os.clock() >= deadline
        return "Coin purchase unavailable for " .. expected .. "."
    end
    local autoButton
    local function purchase(automatic)
        if busy then return end
        local id = runId
        busy = true
        status.Text = "Checking crate and coin balance..."
        task.defer(function()
            local ok, message, result, balance = pcall(buyCrate, automatic, id)
            if not alive then return end
            if not ok then warn("[KAIRUX MM2] Shop: " .. tostring(message)) end
            if automatic and id ~= runId then
                if not autoBuy then status.Text = ok and message or "Check your balance before buying again." end
            else
                if not ok or not result then
                    toggleSetters[autoButton](false, true)
                elseif autoBuy then
                    waitingBalance = balance
                end
                status.Text = ok and message or "Shop error. Check your balance before trying again."
            end
            task.wait(0.6)
            busy = false
        end)
    end
    autoButton = sampleSwitch(pages.Shop, 234, "Auto Buy", function(on)
        runId += 1
        autoBuy, waitingBalance = on, nil
        buy.Active = not on
        buy.AutoButtonColor = not on
        buy.BackgroundTransparency = on and 0.45 or 0
        buy.Text = (on and "Auto Buy " or "Buy ") .. category .. " Box #" .. number .. "  •  1,000 coins"
        if not on then
            status.Text = busy and "Auto Buy off. Checking pending purchase..." or hint
            return
        end
        local id = runId
        task.defer(function()
            while alive and autoBuy and id == runId do
                if not busy then
                    local amount = waitingBalance and waitingBalance.Parent and readAmount(waitingBalance)
                    if amount and amount < 1000 then
                        status.Text = "Auto Buy waiting: " .. formatNumber(amount) .. " / 1,000 coins."
                    else
                        purchase(true)
                    end
                end
                task.wait(5)
            end
        end)
    end)
    autoButton.Name = "AutoBuy"
    buy.Activated:Connect(function()
        if not autoBuy then purchase(false) end
    end)
end
reopen.Activated:Connect(function()
    if not logoDragging and os.clock() - logoDraggedAt > 0.3 then show(true) end
end)
local dragStart, dragOrigin, dragInput
table.insert(connections, header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragStart, dragOrigin, dragInput = input.Position, window.Position, input
    end
end))
table.insert(connections, Input.InputChanged:Connect(function(input)
    if dragStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput) then
        local delta = input.Position - dragStart
        window.Position = dragOrigin + UDim2.fromOffset(delta.X, delta.Y)
    end
end))
table.insert(connections, Input.InputEnded:Connect(function(input)
    if input == dragInput then dragStart = nil end
end))
local camera = workspace.CurrentCamera
if camera then
    table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        if animation then animation:Cancel() end
        windowScale.Scale = targetScale()
        window.Visible, reopen.Visible = open, not open
        clampFloatingLogo()
    end))
end
local state = {}
function state.cleanup() gui:Destroy() end
gui.Destroying:Connect(function()
    flushConfigSave()
    alive = false
    collectEnabled = false
    walkEnabled = false
    flyEnabled = false
    cancelCoinTween()
    releaseCollectorPose(true)
    stopFly()
    for _, highlight in pairs(espHighlights) do highlight:Destroy() end
    table.clear(espHighlights)
    if subscribeGui then subscribeGui:Destroy() subscribeGui = nil end
    applyWalk()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    if animation then animation:Cancel() end
    if navTween then navTween:Cancel() end
    if pageTween then pageTween:Cancel() end
    if env.__KairuxMM2Preview == state then env.__KairuxMM2Preview = nil end
end)
env.__KairuxMM2Preview = state
function state.collectorStatus()
    return {enabled = collectEnabled, speed = tweenSpeed, status = collectorMessage}
end
function state.playerStatus()
    return {walkEnabled = walkEnabled, walkSpeed = walkSpeed, flyEnabled = flyEnabled,
        autoReset = autoReset, antiFling = antiFling}
end
function state.overviewStats()
    return {coins = coinsCollected, totalCoins = totalCoinsCollected, totalExp = totalExpGain}
end
function state.espStatus()
    local data = {}
    if roundClient and roundClient.PlayerData then
        for name, info in pairs(roundClient.PlayerData) do
            data[name] = {role = info.Role, dead = info.Dead}
        end
    end
    return {
        Innocent = espRoles.Innocent, Murderer = espRoles.Murderer, Sheriff = espRoles.Sheriff,
        roundData = data,
    }
end
do
    -- Suppress nearby avatar contacts only during the local physics step.
    local contacts = {}
    local trackedRoot, initialVelocity
    local function restoreContacts()
        for _, part in ipairs(contacts) do
            if part.Parent then part.CanCollide = true end
        end
        table.clear(contacts)
    end
    table.insert(connections, RunService.PreSimulation:Connect(function()
        trackedRoot = nil
        if not alive or not antiFling then return end
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or root.Anchored then return end
        for _, other in ipairs(Players:GetPlayers()) do
            local avatar = other ~= player and other.Character
            local body = avatar and avatar:FindFirstChild("HumanoidRootPart")
            if body and (body.Position - root.Position).Magnitude <= 18 then
                trackedRoot, initialVelocity = root, root.AssemblyLinearVelocity
                for _, part in ipairs(avatar:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        table.insert(contacts, part)
                        part.CanCollide = false
                    end
                end
            end
        end
    end))
    table.insert(connections, RunService.PostSimulation:Connect(function()
        restoreContacts()
        local root = trackedRoot
        trackedRoot = nil
        if not alive or not antiFling or not root or root.Parent ~= player.Character then return end
        local velocity = root.AssemblyLinearVelocity
        -- Compare within one step so a long fall or steady flight isn't treated as a hit.
        if velocity.Magnitude > 110 and (velocity - initialVelocity).Magnitude > 90
            and velocity.Magnitude > initialVelocity.Magnitude then
            root.AssemblyLinearVelocity = initialVelocity
        end
        if root.AssemblyAngularVelocity.Magnitude > 35 then
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end))
    gui.Destroying:Connect(restoreContacts)
end
do
    applyWalk = function()
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            humanoid.WalkSpeed = walkEnabled and walkSpeed or 16
        end
    end
    table.insert(connections, player.CharacterAdded:Connect(function()
        task.wait(0.25)
        if alive and walkEnabled then applyWalk() end
    end))
    task.spawn(function()
        while alive do
            if walkEnabled then applyWalk() end
            task.wait(0.3)
        end
    end)
end
do
    local flySpeed = 50
    stopFly = function()
        if flyBody then flyBody:Destroy() flyBody = nil end
    end
    table.insert(connections, player.CharacterRemoving:Connect(stopFly))
    task.spawn(function()
        while alive do
            if flyEnabled then
                local character = player.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local root = character and character:FindFirstChild("HumanoidRootPart")
                if humanoid and root and humanoid.Health > 0 then
                    if not flyBody or flyBody.Parent ~= root then
                        stopFly()
                        flyBody = Instance.new("BodyVelocity")
                        flyBody.Name = "KairuxFly"
                        flyBody.MaxForce = Vector3.new(1e5, 1e5, 1e5)
                        flyBody.Velocity = Vector3.zero
                        flyBody.Parent = root
                    end
                    local direction = humanoid.MoveDirection
                    if Input:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
                    if Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsKeyDown(Enum.KeyCode.LeftControl) then
                        direction -= Vector3.yAxis
                    end
                    flyBody.Velocity = direction.Magnitude > 0.01 and direction.Unit * flySpeed or Vector3.zero
                else
                    stopFly()
                end
            elseif flyBody then
                stopFly()
            end
            task.wait()
        end
    end)
end
do
    local roleColors = {
        Innocent = Color3.fromRGB(64, 220, 104),
        Sheriff = Color3.fromRGB(70, 150, 255),
        Murderer = Color3.fromRGB(255, 72, 72),
    }
    local function attachHighlight(pl, character, role)
        local highlight = espHighlights[pl]
        local camera = workspace.CurrentCamera
        if not highlight then
            highlight = Instance.new("Highlight")
            highlight.Name = "KairuxESP"
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.FillTransparency = 0.55
            highlight.OutlineTransparency = 0.05
            highlight.Parent = camera or workspace
            espHighlights[pl] = highlight
        end
        if camera and highlight.Parent ~= camera then highlight.Parent = camera end
        if highlight.Adornee ~= character then highlight.Adornee = character end
        local color = roleColors[role] or Color3.new(1, 1, 1)
        highlight.FillColor = color
        highlight.OutlineColor = color
        highlight.Enabled = true
    end
    refreshEsp = function()
        local data = (roundClient and roundClient.PlayerData) or {}
        for _, pl in ipairs(Players:GetPlayers()) do
            local info = data[pl.Name]
            local role = info and info.Role
            local enabled = pl ~= player and info ~= nil and info.Dead ~= true
                and role ~= nil and espRoles[role] == true
            local character = pl.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local highlight = espHighlights[pl]
            if enabled and character and humanoid and humanoid.Health > 0 then
                attachHighlight(pl, character, role)
            elseif highlight then
                highlight.Enabled = false
                highlight.Adornee = nil
            end
        end
        for pl, highlight in pairs(espHighlights) do
            if not pl.Parent then
                highlight:Destroy()
                espHighlights[pl] = nil
            end
        end
    end
    table.insert(connections, Players.PlayerRemoving:Connect(function(pl)
        local highlight = espHighlights[pl]
        if highlight then highlight:Destroy() espHighlights[pl] = nil end
    end))
    task.spawn(function()
        local ok, module = pcall(function()
            return require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("CurrentRoundClient"))
        end)
        if not ok and getthreadidentity and setthreadidentity then
            local old = getthreadidentity()
            pcall(setthreadidentity, 2)
            ok, module = pcall(function()
                return require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("CurrentRoundClient"))
            end)
            pcall(setthreadidentity, old)
        end
        if ok and type(module) == "table" then
            roundClient = module
            if module.PlayerDataChanged and module.PlayerDataChanged.Event then
                table.insert(connections, module.PlayerDataChanged.Event:Connect(refreshEsp))
            end
            refreshEsp()
        elseif not ok then
            warn("[KAIRUX MM2] ESP role data failed: " .. tostring(module))
        end
        while alive do
            if roundClient then refreshEsp() end
            task.wait(0.35)
        end
    end)
end
do
    local lastXP
    if player:GetAttribute("DataLoaded") ~= false then
        lastXP = tonumber(player:GetAttribute("XP"))
    end
    addCoinsCollected = function(amount)
        amount = tonumber(amount) or 0
        if amount <= 0 then return end
        coinsCollected += amount
        totalCoinsCollected += amount
        refreshOverview()
        queueConfigSave()
    end
    task.spawn(function()
        while alive do
            local xp = tonumber(player:GetAttribute("XP"))
            if xp then
                if lastXP == nil then
                    if player:GetAttribute("DataLoaded") ~= false then lastXP = xp end
                elseif xp > lastXP then
                    totalExpGain += xp - lastXP
                    lastXP = xp
                    refreshOverview()
                    queueConfigSave()
                elseif xp < lastXP then
                    -- Level/prestige reset; do not subtract from lifetime gain.
                    lastXP = xp
                end
            end
            task.wait(0.25)
        end
    end)
end
do
    -- Must see a bag that is not full before arming. Enabling the toggle (or
    -- loading a saved ON state) while the bag is already full will not reset.
    local resetArmed = false
    local nextResetAt = 0
    disarmReset = function() resetArmed = false end
    local function bagIsFull()
        local main = player.PlayerGui:FindFirstChild("MainGUI")
        local gameUI = main and main:FindFirstChild("Game")
        if not gameUI or not gameUI.Visible then return false end
        local bags = gameUI:FindFirstChild("CoinBags")
        local container = bags and bags:FindFirstChild("Container")
        local bag = container and container:FindFirstChild("Coin")
        if not bag or not bag.Visible then return false end
        local marked = false
        for _, name in ipairs({"Full", "FullBagIcon"}) do
            local marker = bag:FindFirstChild(name)
            if marker and marker:IsA("GuiObject") then
                marked = true
                if marker.Visible then return true end
            end
        end
        if marked then return false end
        local frame = bag:FindFirstChild("CurrencyFrame")
        local icon = frame and frame:FindFirstChild("Icon")
        local count = icon and icon:FindFirstChild("Coins")
        local value = count and tonumber(count.Text)
        return value ~= nil and value >= 40
    end
    task.spawn(function()
        while alive do
            local full = bagIsFull()
            if not full then
                resetArmed = true
            elseif autoReset and resetArmed and os.clock() >= nextResetAt then
                local character = player.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    resetArmed = false
                    nextResetAt = os.clock() + 2
                    humanoid.Health = 0
                end
            end
            task.wait(0.2)
        end
    end)
end
do
    local containers = setmetatable({}, {__mode = "k"})
    local retryAfter = setmetatable({}, {__mode = "k"})
    local roundEpoch = 0
    local gameplay = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
    gameplay = gameplay and gameplay:FindFirstChild("Gameplay")
    local coinsStarted = gameplay and gameplay:FindFirstChild("CoinsStarted")
    if coinsStarted then
        table.insert(connections, coinsStarted.OnClientEvent:Connect(function()
            roundEpoch += 1
            retryAfter = setmetatable({}, {__mode = "k"})
            cancelCoinTween()
            releaseCollectorPose(true)
        end))
    end
    local pose
    local collisionState = setmetatable({}, {__mode = "k"})
    local function floorRaycast(origin, distance)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local excluded = {}
        if player.Character then table.insert(excluded, player.Character) end
        for container in pairs(containers) do table.insert(excluded, container) end
        params.FilterDescendantsInstances = excluded
        local hit = workspace:Raycast(origin, Vector3.new(0, -distance, 0), params)
        if hit and hit.Normal.Y > 0.5 then return hit.Position.Y end
    end
    local function floorBelow(position)
        -- Start just above the queried point and look down only. Never start
        -- far above a coin: a bridge or ceiling above it is not its floor.
        return floorRaycast(position + Vector3.new(0, 0.05, 0), 80)
    end
    local function floorUnderRoot(position)
        return floorRaycast(position + Vector3.new(0, 8, 0), 24)
    end
    releaseCollectorPose = function(emerge)
        local old = pose
        pose = nil
        if old then
            if old.velocity then old.velocity:Destroy() end
            if old.orientation then old.orientation:Destroy() end
            if old.attachment then old.attachment:Destroy() end
            if old.root.Parent and old.humanoid.Parent then
                if emerge and old.humanoid.Health > 0 then
                    local floor = old.floor or floorUnderRoot(old.root.Position)
                    if floor then
                        local standingY = floor + old.humanoid.HipHeight + old.root.Size.Y / 2
                        if old.root.Position.Y < standingY - 0.25 then
                            old.root.CFrame = CFrame.new(old.root.Position.X, standingY, old.root.Position.Z)
                                * old.root.CFrame.Rotation
                        end
                    end
                end
                old.root.AssemblyLinearVelocity = Vector3.zero
                old.root.AssemblyAngularVelocity = Vector3.zero
                old.humanoid.PlatformStand = old.platformStand
                old.humanoid.AutoRotate = old.autoRotate
                if not old.platformStand and old.humanoid.Health > 0 then
                    old.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
                end
            end
        end
        for part, canCollide in pairs(collisionState) do
            if part.Parent then part.CanCollide = canCollide end
            collisionState[part] = nil
        end
    end
    local function preparePose(root)
        if pose and pose.root == root then return pose end
        releaseCollectorPose(false)
        local character = root.Parent
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local head = character:FindFirstChild("Head")
        if not humanoid or not head then return end
        local forward = root.CFrame.LookVector * Vector3.new(1, 0, 1)
        if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) end
        local attachment = Instance.new("Attachment")
        attachment.Parent = root
        local velocity = Instance.new("LinearVelocity")
        velocity.Attachment0 = attachment
        velocity.RelativeTo = Enum.ActuatorRelativeTo.World
        velocity.MaxForce = math.huge
        velocity.VectorVelocity = Vector3.zero
        velocity.Parent = root
        local orientation = Instance.new("AlignOrientation")
        orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
        orientation.Attachment0 = attachment
        orientation.MaxTorque = math.huge
        orientation.Responsiveness = 40
        orientation.CFrame = CFrame.lookAt(Vector3.zero, forward)
        orientation.Parent = root
        pose = {
            root = root, humanoid = humanoid, character = character,
            attachment = attachment, velocity = velocity, orientation = orientation,
            autoRotate = humanoid.AutoRotate, platformStand = humanoid.PlatformStand,
            headOffset = math.max(1, head.Position.Y - root.Position.Y),
            headHalfHeight = head.Size.Y / 2, forward = forward,
        }
        humanoid.AutoRotate = false
        humanoid.PlatformStand = true
        return pose
    end
    table.insert(connections, RunService.PreSimulation:Connect(function()
        if not pose then return end
        if not collectEnabled or pose.humanoid.Health <= 0 then
            cancelCoinTween()
            releaseCollectorPose(true)
            return
        end
        for _, part in ipairs(pose.character:GetDescendants()) do
            if part:IsA("BasePart") then
                if collisionState[part] == nil then collisionState[part] = part.CanCollide end
                part.CanCollide = false
            end
        end
        pose.root.AssemblyAngularVelocity = Vector3.zero
    end))
    local function track(object)
        if object.Name == "CoinContainer" and (object:IsA("Model") or object:IsA("Folder")) then
            containers[object] = true
        end
    end
    table.insert(connections, workspace.DescendantAdded:Connect(track))
    table.insert(connections, player.CharacterRemoving:Connect(function()
        cancelCoinTween()
        releaseCollectorPose(false)
    end))
    task.spawn(function()
        for i, object in ipairs(workspace:GetDescendants()) do
            if not alive then return end
            track(object)
            if i % 400 == 0 then task.wait() end
        end
    end)
    local function ready()
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local main = player.PlayerGui:FindFirstChild("MainGUI")
        local gameUI = main and main:FindFirstChild("Game")
        if not humanoid or humanoid.Health <= 0 or not root or not gameUI or not gameUI.Visible then
            return nil, "waiting for an active round"
        end
        local bags = gameUI:FindFirstChild("CoinBags")
        local bagContainer = bags and bags:FindFirstChild("Container")
        local coinBag = bagContainer and bagContainer:FindFirstChild("Coin")
        if coinBag and not coinBag.Visible then return nil, "waiting for round coins" end
        local full = coinBag and coinBag:FindFirstChild("Full")
        if full and full:IsA("GuiObject") and full.Visible then
            return nil, "coin bag full"
        end
        return root
    end
    local function bagCount(currency)
        local main = player.PlayerGui:FindFirstChild("MainGUI")
        local gameUI = main and main:FindFirstChild("Game")
        local bags = gameUI and gameUI:FindFirstChild("CoinBags")
        local container = bags and bags:FindFirstChild("Container")
        local bag = container and container:FindFirstChild(currency)
        local frame = bag and bag:FindFirstChild("CurrencyFrame")
        local icon = frame and frame:FindFirstChild("Icon")
        local count = icon and icon:FindFirstChild("Coins")
        return count and tonumber(count.Text)
    end
    local function available(coin)
        if not coin:IsDescendantOf(workspace) or not coin.CanTouch then return false end
        local visual = coin:FindFirstChild("CoinVisual")
        -- The server trigger may survive pickup; only target a live visual.
        if not visual or visual:GetAttribute("Collected") or visual:GetAttribute("Delete")
            or visual:GetAttribute("RoundEnd") or visual:GetAttribute("IsSetup") then return false end
        if visual:IsA("BasePart") and visual.Transparency < 0.95 then return true end
        -- Newer maps use an invisible wrapper with visible meshes/decals.
        for _, part in ipairs(visual:GetDescendants()) do
            if (part:IsA("BasePart") or part:IsA("Decal") or part:IsA("Texture"))
                and part.Transparency < 0.95 then return true end
        end
        return false
    end
    local function nearestCoin(root)
        -- Discover round maps directly too, rather than waiting for the
        -- initial full-workspace scan to finish.
        for _, map in ipairs(workspace:GetChildren()) do
            local container = map:FindFirstChild("CoinContainer")
            if container then track(container) end
        end
        -- No distance cap: keep collecting across the whole map instead of
        -- idling while live coins remain farther away.
        local nearest, distance = nil, math.huge
        for container in pairs(containers) do
            if container:IsDescendantOf(workspace) then
                for _, object in ipairs(container:GetDescendants()) do
                    -- Coin_Server is an invisible touch trigger; transparency
                    -- is intentionally not used to filter live coins.
                    if object.Name == "Coin_Server" and object:IsA("BasePart")
                        and available(object) and os.clock() >= (retryAfter[object] or 0) then
                        local length = (root.Position - object.Position).Magnitude
                        if length < distance then nearest, distance = object, length end
                    end
                end
            else
                containers[container] = nil
            end
        end
        return nearest
    end
    local function visit(coin, root)
        if not available(coin) then return end
        local epoch = roundEpoch
        local currency = tostring(coin:GetAttribute("CoinID") or "Coin")
        local before = bagCount(currency)
        local activePose = preparePose(root)
        if not activePose then return end
        local floor = floorBelow(coin.Position)
        activePose.floor = floor
        -- Aim the head at the actual trigger height. Do not clamp the root
        -- against a floor found above the coin (bridges/ceilings): elevated or
        -- under-bridge coins still need the head to reach the trigger.
        local rootY = coin.Position.Y - activePose.headOffset
        local destination = Vector3.new(coin.Position.X, rootY, coin.Position.Z)
        local credited = false
        local function pickupResponded()
            local count = bagCount(currency)
            local responded = not available(coin) or (before ~= nil and count ~= nil and count > before)
            if responded and not credited then
                credited = true
                local gain = 1
                if before ~= nil and count ~= nil and count > before then gain = count - before end
                addCoinsCollected(gain)
            end
            return responded
        end
        local function moveTo(position)
            if not alive or not collectEnabled or roundEpoch ~= epoch or ready() ~= root then return false end
            if pickupResponded() then return false end
            local target = CFrame.lookAt(position, position + activePose.forward)
            local duration = math.max(0.08, (position - root.Position).Magnitude / tweenSpeed)
            local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = target})
            activeCoinTween = tween
            tween:Play()
            while alive and collectEnabled and tween.PlaybackState == Enum.PlaybackState.Playing do
                if ready() ~= root or roundEpoch ~= epoch or pickupResponded() then
                    tween:Cancel()
                    break
                end
                task.wait(0.05)
            end
            if activeCoinTween == tween then activeCoinTween = nil end
            if tween.PlaybackState == Enum.PlaybackState.Playing then tween:Cancel() end
            return tween.PlaybackState == Enum.PlaybackState.Completed
        end
        local function waitForPickup(seconds)
            local deadline = os.clock() + seconds
            while alive and collectEnabled and roundEpoch == epoch and ready() == root
                and not pickupResponded() and os.clock() < deadline do
                task.wait(0.05)
            end
            return pickupResponded()
        end
        collectorMessage = "collecting under floor"
        if not moveTo(destination) then return end
        if waitForPickup(0.75) then return end
        if not alive or not collectEnabled or roundEpoch ~= epoch or ready() ~= root then return end
        -- One real movement pass through the trigger, rather than repeatedly
        -- hovering at its center or fabricating a pickup remote.
        collectorMessage = "retrying coin contact"
        local sideways = Vector3.new(coin.CFrame.RightVector.X, 0, coin.CFrame.RightVector.Z)
        if sideways.Magnitude < 0.01 then sideways = Vector3.xAxis end
        sideways = sideways.Unit * math.max(1.4, coin.Size.X / 2 + 0.8)
        moveTo(destination + sideways)
        if pickupResponded() then return end
        moveTo(destination)
        if not waitForPickup(1) and available(coin) then
            retryAfter[coin] = os.clock() + 4
        end
    end
    task.spawn(function()
        while alive do
            if collectEnabled then
                local ok, err = pcall(function()
                    local root, reason = ready()
                    if not root then
                        collectorMessage = reason
                        cancelCoinTween()
                        releaseCollectorPose(true)
                        return
                    end
                    local coin = nearestCoin(root)
                    if coin then
                        visit(coin, root)
                    else
                        collectorMessage = "waiting for nearby coins"
                        releaseCollectorPose(true)
                    end
                end)
                if not ok then
                    cancelCoinTween()
                    releaseCollectorPose(true)
                    collectorMessage = "collector error"
                    warn("[KAIRUX MM2] Collector: " .. tostring(err))
                end
            end
            task.wait(0.15)
        end
    end)
end
do
    local HttpService = game:GetService("HttpService")
    local configFile = "KairuxMM2Config_" .. tostring(player.UserId) .. ".json"
    local loadingConfig, configBlocked = false, false
    local saveGeneration = 0
    local function snapshotConfig()
        return {
            version = 1,
            autoCollect = collectEnabled == true,
            tweenSpeed = tweenSpeed,
            walkEnabled = walkEnabled == true,
            walkSpeed = walkSpeed,
            flyEnabled = flyEnabled == true,
            autoClose = autoClose == true,
            antiFling = antiFling,
            autoReset = autoReset == true,
            totalCoins = totalCoinsCollected,
            totalExp = totalExpGain,
            season1Stats = seasonStats,
            espInnocent = espRoles.Innocent == true,
            espMurderer = espRoles.Murderer == true,
            espSheriff = espRoles.Sheriff == true,
        }
    end
    local function saveConfig()
        if type(writefile) ~= "function" then return false end
        local ok, err = pcall(function()
            writefile(configFile, HttpService:JSONEncode(snapshotConfig()))
        end)
        if not ok then warn("[KAIRUX MM2] Config save failed: " .. tostring(err)) end
        return ok
    end
    flushConfigSave = function()
        if not loadingConfig and not configBlocked then saveConfig() end
    end
    queueConfigSave = function()
        if loadingConfig or configBlocked or not alive then return end
        saveGeneration += 1
        local generation = saveGeneration
        task.delay(0.4, function()
            if alive and not loadingConfig and not configBlocked and generation == saveGeneration then
                saveConfig()
            end
        end)
    end
    state.configFile = configFile
    state.saveConfig = saveConfig
    if type(readfile) == "function" and (type(isfile) ~= "function" or isfile(configFile)) then
        local ok, saved = pcall(function()
            return HttpService:JSONDecode(readfile(configFile))
        end)
        if ok and type(saved) == "table" and saved.version == 1 then
            loadingConfig = true
            local restored, err = pcall(function()
                tweenSpeed = math.clamp(math.floor((tonumber(saved.tweenSpeed) or 20) + 0.5), 1, 50)
                walkSpeed = math.clamp(math.floor((tonumber(saved.walkSpeed) or 16) + 0.5), 0, 60)
                speedInput.Text, walkInput.Text = tostring(tweenSpeed), tostring(walkSpeed)
                toggleSetters[walkButton](saved.walkEnabled == true, false)
                toggleSetters[flyButton](saved.flyEnabled == true, false)
                toggleSetters[collectButton](saved.autoCollect == true, false)
                toggleSetters[autoCloseButton](saved.autoClose == true, false)
                toggleSetters[antiFlingButton](saved.antiFling == true, false)
                toggleSetters[autoResetButton](saved.autoReset == true, false)
                totalCoinsCollected = math.max(0, math.floor((tonumber(saved.totalCoins) or 0) + 0.5))
                totalExpGain = math.max(0, tonumber(saved.totalExp) or 0)
                updateSeasonStats(saved.season1Stats)
                refreshOverview()
                espSetters.Innocent(saved.espInnocent == true, false)
                espSetters.Murderer(saved.espMurderer == true, false)
                espSetters.Sheriff(saved.espSheriff == true, false)
            end)
            loadingConfig = false
            if not restored then
                configBlocked = true
                warn("[KAIRUX MM2] Config restore failed: " .. tostring(err))
            end
        elseif ok and not (type(saved) == "table" and saved.version == nil) then
            configBlocked = true
            warn("[KAIRUX MM2] Saved config could not be read; it was left untouched.")
        end
    end
end
applyTheme(1)
do
    local popupGeneration = 0
    local function closeSubscribe(generation)
        if generation ~= nil and generation ~= popupGeneration then return end
        popupGeneration += 1
        if subscribeGui then subscribeGui:Destroy() subscribeGui = nil end
    end
    hideSubscribePopup = function() closeSubscribe(nil) end
    showSubscribePopup = function()
        popupGeneration += 1
        local generation = popupGeneration
        if subscribeGui then subscribeGui:Destroy() subscribeGui = nil end
        local stale = player.PlayerGui:FindFirstChild("KairuxSubscribePopup")
        if stale then stale:Destroy() end
        subscribeGui = create("ScreenGui", {
            Name = "KairuxSubscribePopup", ResetOnSpawn = false, DisplayOrder = 95,
        }, player.PlayerGui)
        local card = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(330, 68), BorderSizePixel = 0, BackgroundTransparency = 0.04,
            BackgroundColor3 = Color3.fromRGB(30, 14, 25),
        }, subscribeGui)
        round(card, 14)
        create("UIStroke", {Color = Color3.fromRGB(242, 102, 151), Thickness = 1, Transparency = 0.2}, card)
        local label = text(card, "Please subscribe to @kairuxx", 34, 0, 262, 68, 14, true)
        label.TextXAlignment = Enum.TextXAlignment.Center
        local closeButton = create("TextButton", {
            Position = UDim2.fromOffset(296, 4), Size = UDim2.fromOffset(28, 28),
            Text = "×", TextSize = 16, Font = Enum.Font.GothamBold,
            TextColor3 = Color3.fromRGB(249, 240, 246), BackgroundTransparency = 1,
            BorderSizePixel = 0, AutoButtonColor = false,
        }, card)
        closeButton.Activated:Connect(function() closeSubscribe(generation) end)
    end
end
if autoClose then show(false) else show(true) end
-- Show only once per script execution, never again when the GUI is reopened.
showSubscribePopup()
print("[KAIRUX MM2] GUI ready; settings auto-save per account")
