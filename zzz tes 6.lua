--========================================================
-- ZZZ SYSTEM — ALL WARNINGS FIXED
-- LocalScript | StarterPlayer > StarterPlayerScripts
--========================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
-- `script` may be nil when this source is executed by an external loader.
local runningScript = script

-- CONFIG
local DASH_KEY = Enum.KeyCode.Q
local dashKeybindEnabled = true
local FLY_KEY = nil
local flyKeybindEnabled = false

local DASH_SPEED, DASH_DURATION, DASH_COOLDOWN = 100, 0.25, 0.25
local HOVER_TIME, FORCE_MULTIPLIER = 0.4, 4000
local FLY_SPEED, FLY_FORCE_MULTIPLIER = 55, 4
local ORIGINAL_GRAVITY = Workspace.Gravity
local currentGravity = ORIGINAL_GRAVITY
local ORIGINAL_WALK_SPEED = 16
local currentWalkSpeed = ORIGINAL_WALK_SPEED
local walkSpeedBypassEnabled = false
local DEFAULT_JUMP_POWER = 50
local currentJumpPower = DEFAULT_JUMP_POWER
local autoJumpEnabled = false
local lastAutoJumpAt = 0
local AUTO_JUMP_INTERVAL = 0.18

local autoDashEnabled = false
local autoDashInterval = 1.0
local autoDashLastAt = 0
local autoDashKey = nil

local autoGroundEnabled = false
local autoGroundDuration = 0.5
local autoGroundDelay = 0
local autoGroundSpeed = 250
local autoGroundStartAt = 0
local autoGroundAttempted = false
local autoGroundLV, autoGroundAttachment

local systemEnabled = true
local dashEnabled = true
local flyEnabled = false
local infinityJumpEnabled = false
local noClipEnabled = false
local infinityJumpKey = nil
local noClipKey = nil
local headsitEnabled = false
local headsitTarget = nil
local headsitAutoScan = true
local headsitSearchText = ""
local waitingForKey = nil
local scriptClosed = false
local canDash, isDashing, isHovering = true, false, false

local character, humanoid, rootPart, dashAttachment
local activeDashLV, activeHoverLV, activeFlyLV, flyAttachment
local flyToggleButton, mobileFlyButton, dashButton
local mobileFlyUpButton, mobileFlyDownButton
local mobileFlyVertical = 0
local dashButtonVisible, flyButtonVisible = true, true
local autoDashButtonVisible = true
local autoJumpButtonVisible = true
local mobileAutoDashButton
local mobileAutoJumpButton
local autoDashVisibilityButton
local autoJumpVisibilityButton
-- Forward-declared keybind buttons (dipakai di closure refresh*)
local infinityJumpToggleButton, noClipToggleButton
local infinityJumpKeyButton, noClipKeyButton
local autoDashToggleButton, autoDashKeyButton
local autoGroundToggleButton
local stopFly, stopHeadsit, isAlive, restoreNoClip
local refreshInfinityJumpUI, refreshNoClipUI
local refreshAutoJumpUI, refreshAutoDashUI, refreshAutoGroundUI
local refreshAutoJumpMobileButton, refreshAutoDashMobileButton
local stopAutoGround, resetAutoGround
local originalCollision = {}
local connections = {}

local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(connections, c)
    return c
end

local function applyWalkSpeed()
    if not humanoid or not humanoid.Parent then return end
    if walkSpeedBypassEnabled or systemEnabled then
        humanoid.WalkSpeed = currentWalkSpeed
    else
        humanoid.WalkSpeed = ORIGINAL_WALK_SPEED
    end
end

--========================================================
-- GUI HELPERS
--========================================================

local function makeCorner(p, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = p; return c
end
local function makeStroke(p, c, t)
    local s = Instance.new("UIStroke"); s.Color = c; s.Thickness = t or 1; s.Parent = p; return s
end
local function addGradient(p, t, b, r)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, t), ColorSequenceKeypoint.new(1, b)})
    g.Rotation = r or 90; g.Parent = p; return g
end
local function addPadding(p, l, r, t, b)
    local u = Instance.new("UIPadding")
    u.PaddingLeft = UDim.new(0, l); u.PaddingRight = UDim.new(0, r)
    u.PaddingTop = UDim.new(0, t); u.PaddingBottom = UDim.new(0, b)
    u.Parent = p; return u
end
local function makeText(parent, text, size, pos, font, color, textSize)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1; l.Size = size; l.Position = pos; l.Text = text
    l.TextColor3 = color or Color3.fromRGB(248, 251, 255)
    l.Font = font or Enum.Font.GothamMedium
    l.TextSize = textSize or 12
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.Parent = parent
    return l
end
local function makeActionButton(parent, text, size, pos, bg, tc, textSize)
    local b = Instance.new("TextButton")
    b.Size = size; b.Position = pos; b.BackgroundColor3 = bg; b.BorderSizePixel = 0
    b.Text = text; b.TextColor3 = tc or Color3.fromRGB(248, 251, 255)
    b.Font = Enum.Font.GothamBold; b.TextSize = textSize or 11; b.AutoButtonColor = true
    b.Parent = parent; makeCorner(b, 8); return b
end

--========================================================
-- SCREEN GUI
--========================================================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ModernDashUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 100
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local COLORS = {
    background = Color3.fromRGB(11, 18, 32),
    surface    = Color3.fromRGB(20, 30, 50),
    surface2   = Color3.fromRGB(30, 44, 72),
    stroke     = Color3.fromRGB(60, 95, 142),
    text       = Color3.fromRGB(248, 251, 255),
    muted      = Color3.fromRGB(140, 160, 185),
    blue       = Color3.fromRGB(74, 158, 255),
    blueDark   = Color3.fromRGB(37, 99, 168),
    green      = Color3.fromRGB(30, 158, 106),
    red        = Color3.fromRGB(166, 61, 82),
    amber      = Color3.fromRGB(180, 120, 30),
    amberStroke= Color3.fromRGB(255, 200, 80),
}

local panel = Instance.new("Frame")
panel.Name = "MainPanel"
panel.Size = UDim2.fromOffset(360, 480)
panel.Position = UDim2.new(0, 28, 0.15, 0)
panel.BackgroundColor3 = COLORS.background
panel.BorderSizePixel = 0
panel.Active = true
panel.ClipsDescendants = true
panel.Parent = screenGui
makeCorner(panel, 14)

local menuScale = Instance.new("UIScale")
menuScale.Scale = 1
menuScale.Parent = panel
local menuScaleValue = 1
local MIN_MENU_SCALE, MAX_MENU_SCALE, MENU_SCALE_STEP = 0.70, 1.40, 0.10

makeStroke(panel, Color3.fromRGB(40, 130, 255), 2).Transparency = 0.05

-- HEADER
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 72)
header.BackgroundColor3 = COLORS.surface2
header.BorderSizePixel = 0
header.Active = true
header.Parent = panel
header.ZIndex = 2
makeCorner(header, 16)
addGradient(header, Color3.fromRGB(28, 62, 108), Color3.fromRGB(14, 26, 48), 0)

local accent = Instance.new("Frame")
accent.Size = UDim2.new(1, -28, 0, 3)
accent.Position = UDim2.new(0, 14, 1, -1)
accent.BackgroundColor3 = COLORS.blue
accent.BorderSizePixel = 0
accent.Parent = header
addGradient(accent, Color3.fromRGB(80, 195, 255), Color3.fromRGB(20, 105, 255), 0)

makeText(header, "⚡ ZZZ CONTROL", UDim2.new(1, -180, 0, 22),
    UDim2.fromOffset(16, 12), Enum.Font.GothamBold, COLORS.text, 14)
makeText(header, "Drag header to move", UDim2.new(1, -180, 0, 16),
    UDim2.fromOffset(16, 34), Enum.Font.GothamMedium, COLORS.muted, 10)

local hideButton = makeActionButton(header, "–", UDim2.fromOffset(28, 28),
    UDim2.new(1, -72, 0, 22), Color3.fromRGB(30, 55, 88), COLORS.text, 16)
local exitButton = makeActionButton(header, "×", UDim2.fromOffset(28, 28),
    UDim2.new(1, -38, 0, 22), Color3.fromRGB(90, 40, 60), COLORS.text, 18)

local menuScaleDown = makeActionButton(header, "−", UDim2.fromOffset(22, 20),
    UDim2.new(1, -166, 0, 50), Color3.fromRGB(30, 55, 88), COLORS.text, 11)
local menuScaleLabel = makeText(header, "100%", UDim2.fromOffset(46, 20),
    UDim2.new(1, -142, 0, 50), Enum.Font.GothamBold, COLORS.text, 10)
menuScaleLabel.TextXAlignment = Enum.TextXAlignment.Center
local menuScaleUp = makeActionButton(header, "+", UDim2.fromOffset(22, 20),
    UDim2.new(1, -92, 0, 50), COLORS.blueDark, COLORS.text, 11)

local function applyMenuScale(n)
    menuScaleValue = math.clamp(math.floor(n * 100 + 0.5) / 100, MIN_MENU_SCALE, MAX_MENU_SCALE)
    menuScale.Scale = menuScaleValue
    menuScaleLabel.Text = tostring(math.floor(menuScaleValue * 100 + 0.5)) .. "%"
end
connect(menuScaleDown.Activated, function() applyMenuScale(menuScaleValue - MENU_SCALE_STEP) end)
connect(menuScaleUp.Activated, function() applyMenuScale(menuScaleValue + MENU_SCALE_STEP) end)

-- CONTENT
local content = Instance.new("ScrollingFrame")
content.Position = UDim2.fromOffset(14, 84)
content.Size = UDim2.new(1, -50, 1, -98)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 5
content.ScrollBarImageColor3 = COLORS.stroke
content.ScrollingDirection = Enum.ScrollingDirection.Y
content.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.fromOffset(0, 0)
content.ScrollingEnabled = true
content.Parent = panel
addPadding(content, 6, 12, 4, 14)

local contentLayout = Instance.new("UIListLayout")
contentLayout.Padding = UDim.new(0, 8)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Parent = content

local _order = 0
local function nextOrder()
    _order = _order + 1
    return _order
end

local scrollTween
local SCROLL_STEP, SCROLL_TWEEN_TIME = 170, 0.24

local function scrollMenuBy(amount)
    if scriptClosed then return end
    local maxY = math.max(0, content.AbsoluteCanvasSize.Y - content.AbsoluteSize.Y)
    local targetY = math.clamp(content.CanvasPosition.Y + amount, 0, maxY)
    if scrollTween then scrollTween:Cancel(); scrollTween = nil end
    scrollTween = TweenService:Create(content,
        TweenInfo.new(SCROLL_TWEEN_TIME, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        {CanvasPosition = Vector2.new(content.CanvasPosition.X, targetY)})
    scrollTween:Play()
end

local scrollUpButton = makeActionButton(panel, "▲", UDim2.fromOffset(26, 26),
    UDim2.new(1, -34, 0, 94), Color3.fromRGB(22, 78, 130), COLORS.text, 11)
scrollUpButton.ZIndex = 8
connect(scrollUpButton.Activated, function() scrollMenuBy(-SCROLL_STEP) end)

local scrollDownButton = makeActionButton(panel, "▼", UDim2.fromOffset(26, 26),
    UDim2.new(1, -34, 0, 126), Color3.fromRGB(22, 78, 130), COLORS.text, 11)
scrollDownButton.ZIndex = 8
connect(scrollDownButton.Activated, function() scrollMenuBy(SCROLL_STEP) end)

local function makeSectionHeader(text)
    local l = makeText(content, text, UDim2.new(1, 0, 0, 14),
        UDim2.fromOffset(4, 0), Enum.Font.GothamBold, COLORS.muted, 9)
    l.LayoutOrder = nextOrder()
    return l
end

local function makeCard()
    local c = Instance.new("Frame")
    c.Size = UDim2.new(1, 0, 0, 56)
    c.BackgroundColor3 = COLORS.surface
    c.BorderSizePixel = 0
    c.Parent = content
    c.LayoutOrder = nextOrder()
    makeCorner(c, 11)
    makeStroke(c, Color3.fromRGB(50, 82, 122), 1)
    return c
end

local function addCardTexts(card, title, desc)
    makeText(card, title, UDim2.new(1, -140, 0, 20), UDim2.fromOffset(14, 8),
        Enum.Font.GothamBold, COLORS.text, 12)
    if desc and desc ~= "" then
        makeText(card, desc, UDim2.new(1, -140, 0, 14), UDim2.fromOffset(14, 29),
            Enum.Font.Gotham, COLORS.muted, 9)
    end
end

--========================================================
-- QUICK CONTROL SECTION
--========================================================
makeSectionHeader("QUICK CONTROL")

local resetCard = makeCard()
addCardTexts(resetCard, "Reset to default", "Restore all settings and keybinds")
local resetButton = makeActionButton(resetCard, "RESET", UDim2.fromOffset(72, 28),
    UDim2.new(1, -86, 0.5, -14), COLORS.blueDark, COLORS.text, 10)

local toggleCard = makeCard()
addCardTexts(toggleCard, "System control", "Enable or pause movement tools")
local toggleButton = makeActionButton(toggleCard, "ON", UDim2.fromOffset(60, 28),
    UDim2.new(1, -74, 0.5, -14), COLORS.green, COLORS.text, 10)
makeStroke(toggleButton, Color3.fromRGB(105, 143, 171), 1)

local function refreshSystemControlUI()
    toggleButton.Text = systemEnabled and "ON" or "OFF"
    toggleButton.BackgroundColor3 = systemEnabled and COLORS.green or COLORS.red
end

local function setSystemEnabled(enabled)
    systemEnabled = enabled; dashEnabled = enabled
    if enabled then
        Workspace.Gravity = currentGravity; applyWalkSpeed()
    else
        if flyEnabled and stopFly then stopFly() end
        if stopHeadsit then stopHeadsit() end
        infinityJumpEnabled = false; restoreNoClip()
        if stopAutoGround then stopAutoGround() end
        Workspace.Gravity = ORIGINAL_GRAVITY
        if humanoid and humanoid.Parent then humanoid.WalkSpeed = ORIGINAL_WALK_SPEED end
        if refreshInfinityJumpUI then refreshInfinityJumpUI() end
        if refreshNoClipUI then refreshNoClipUI() end
    end
    refreshSystemControlUI()
end
connect(toggleButton.MouseButton1Click, function() setSystemEnabled(not systemEnabled) end)

-- FIX: makeKeybindCard returns ONLY 2 buttons (card never used by caller)
local function makeKeybindCard(title, keyText, toggleText, toggleColor)
    local c = makeCard()
    makeText(c, title, UDim2.new(1, -148, 0, 20), UDim2.fromOffset(14, 8),
        Enum.Font.GothamBold, COLORS.text, 12)

    local keyBtn = makeActionButton(c, keyText, UDim2.fromOffset(72, 28),
        UDim2.new(1, -146, 0.5, -14), Color3.fromRGB(30, 48, 72), COLORS.text, 10)
    makeStroke(keyBtn, Color3.fromRGB(75, 153, 224), 1.3)

    local toggleBtn = makeActionButton(c, toggleText, UDim2.fromOffset(56, 28),
        UDim2.new(1, -68, 0.5, -14), toggleColor, COLORS.text, 10)
    makeStroke(toggleBtn, Color3.fromRGB(105, 143, 171), 1)

    return keyBtn, toggleBtn
end

-- Dash keybind (fresh locals — not forward-declared)
local keybindButton, dashKeyToggleButton =
    makeKeybindCard("🏃💨  Dash key", "[ Q ]", "ON", COLORS.green)

local function refreshDashKeyUI()
    keybindButton.Text = DASH_KEY and ("[ " .. DASH_KEY.Name .. " ]") or "[ NONE ]"
    dashKeyToggleButton.Text = dashKeybindEnabled and "ON" or "OFF"
    dashKeyToggleButton.BackgroundColor3 = dashKeybindEnabled and COLORS.green or COLORS.red
end
connect(dashKeyToggleButton.MouseButton1Click, function()
    dashKeybindEnabled = not dashKeybindEnabled; refreshDashKeyUI()
end)
connect(keybindButton.MouseButton1Click, function()
    waitingForKey = "DASH"; keybindButton.Text = "PRESS KEY"
    keybindButton.BackgroundColor3 = COLORS.blueDark
end)

-- Fly keybind (fresh locals)
local flyKeyButton, flyKeyToggleButton =
    makeKeybindCard("✈  Fly key", "[ NONE ]", "OFF", COLORS.red)

local function refreshFlyKeyUI()
    flyKeyButton.Text = FLY_KEY and ("[ " .. FLY_KEY.Name .. " ]") or "[ NONE ]"
    flyKeyToggleButton.Text = flyKeybindEnabled and "ON" or "OFF"
    flyKeyToggleButton.BackgroundColor3 = flyKeybindEnabled and COLORS.green or COLORS.red
end
connect(flyKeyToggleButton.MouseButton1Click, function()
    flyKeybindEnabled = not flyKeybindEnabled; refreshFlyKeyUI()
end)
connect(flyKeyButton.MouseButton1Click, function()
    waitingForKey = "FLY"; flyKeyButton.Text = "PRESS KEY"
    flyKeyButton.BackgroundColor3 = COLORS.blueDark
end)

-- Fly mode
local flyCard = makeCard()
addCardTexts(flyCard, "✈  Fly mode", "Toggle flight mode")
flyToggleButton = makeActionButton(flyCard, "FLY OFF", UDim2.fromOffset(72, 28),
    UDim2.new(1, -86, 0.5, -14), COLORS.blueDark, COLORS.text, 10)
makeStroke(flyToggleButton, Color3.fromRGB(75, 153, 224), 1.3)

-- Mobile visibility (compact 60x26, 4 buttons)
local mobileCard = Instance.new("Frame")
mobileCard.Size = UDim2.new(1, 0, 0, 66)
mobileCard.BackgroundColor3 = COLORS.surface
mobileCard.BorderSizePixel = 0
mobileCard.Parent = content
mobileCard.LayoutOrder = nextOrder()
makeCorner(mobileCard, 11)
makeStroke(mobileCard, Color3.fromRGB(50, 82, 122), 1)

makeText(mobileCard, "Mobile button visibility", UDim2.new(1, -20, 0, 18),
    UDim2.fromOffset(12, 6), Enum.Font.GothamBold, COLORS.text, 11)

local visButtonY = UDim2.fromOffset(12, 30)
local visButtonW, visButtonH, visGap = 60, 26, 6

local dashVisibilityButton = makeActionButton(mobileCard, "DASH",
    UDim2.fromOffset(visButtonW, visButtonH), visButtonY,
    COLORS.green, COLORS.text, 8)
local flyVisibilityButton = makeActionButton(mobileCard, "FLY",
    UDim2.fromOffset(visButtonW, visButtonH),
    visButtonY + UDim2.fromOffset(visButtonW + visGap, 0),
    COLORS.green, COLORS.text, 8)
autoDashVisibilityButton = makeActionButton(mobileCard, "AUTO",
    UDim2.fromOffset(visButtonW, visButtonH),
    visButtonY + UDim2.fromOffset((visButtonW + visGap) * 2, 0),
    COLORS.green, COLORS.text, 8)
autoJumpVisibilityButton = makeActionButton(mobileCard, "JUMP",
    UDim2.fromOffset(visButtonW, visButtonH),
    visButtonY + UDim2.fromOffset((visButtonW + visGap) * 3, 0),
    COLORS.green, COLORS.text, 8)

local function refreshMobileButtonVisibility()
    if dashButton and dashButton.Parent then
        dashButton.Visible = UIS.TouchEnabled and dashButtonVisible
    end
    if mobileFlyButton and mobileFlyButton.Parent then
        mobileFlyButton.Visible = UIS.TouchEnabled and flyButtonVisible
    end
    local showVerticalFly = UIS.TouchEnabled and flyButtonVisible and flyEnabled
    if mobileFlyUpButton and mobileFlyUpButton.Parent then
        mobileFlyUpButton.Visible = showVerticalFly
    end
    if mobileFlyDownButton and mobileFlyDownButton.Parent then
        mobileFlyDownButton.Visible = showVerticalFly
    end
    if not showVerticalFly then mobileFlyVertical = 0 end
    if mobileAutoDashButton and mobileAutoDashButton.Parent then
        mobileAutoDashButton.Visible = UIS.TouchEnabled and autoDashButtonVisible
    end
    if mobileAutoJumpButton and mobileAutoJumpButton.Parent then
        mobileAutoJumpButton.Visible = UIS.TouchEnabled and autoJumpButtonVisible
    end
    dashVisibilityButton.BackgroundColor3 = dashButtonVisible and COLORS.green or COLORS.red
    flyVisibilityButton.BackgroundColor3 = flyButtonVisible and COLORS.green or COLORS.red
    autoDashVisibilityButton.BackgroundColor3 = autoDashButtonVisible and COLORS.green or COLORS.red
    autoJumpVisibilityButton.BackgroundColor3 = autoJumpButtonVisible and COLORS.green or COLORS.red
end

connect(dashVisibilityButton.Activated, function()
    dashButtonVisible = not dashButtonVisible; refreshMobileButtonVisibility()
end)
connect(flyVisibilityButton.Activated, function()
    flyButtonVisible = not flyButtonVisible; refreshMobileButtonVisibility()
end)
connect(autoDashVisibilityButton.Activated, function()
    autoDashButtonVisible = not autoDashButtonVisible; refreshMobileButtonVisibility()
end)
connect(autoJumpVisibilityButton.Activated, function()
    autoJumpButtonVisible = not autoJumpButtonVisible; refreshMobileButtonVisibility()
end)

-- Infinity Jump (FIX: assignment, no `local` — avoid shadowing forward-declared)
infinityJumpKeyButton, infinityJumpToggleButton =
    makeKeybindCard("∞  Infinity Jump", "[ NONE ]", "OFF", COLORS.red)

refreshInfinityJumpUI = function()
    infinityJumpKeyButton.Text = infinityJumpKey and ("[ " .. infinityJumpKey.Name .. " ]") or "[ NONE ]"
    infinityJumpToggleButton.Text = infinityJumpEnabled and "ON" or "OFF"
    infinityJumpToggleButton.BackgroundColor3 = infinityJumpEnabled and COLORS.green or COLORS.red
end
connect(infinityJumpToggleButton.Activated, function()
    if not systemEnabled then return end
    infinityJumpEnabled = not infinityJumpEnabled; refreshInfinityJumpUI()
end)
connect(infinityJumpKeyButton.Activated, function()
    waitingForKey = "INFINITY"; infinityJumpKeyButton.Text = "PRESS KEY"
    infinityJumpKeyButton.BackgroundColor3 = COLORS.blueDark
end)

-- No Clip (FIX: assignment)
noClipKeyButton, noClipToggleButton =
    makeKeybindCard("◈  No Clip", "[ NONE ]", "OFF", COLORS.red)

refreshNoClipUI = function()
    noClipKeyButton.Text = noClipKey and ("[ " .. noClipKey.Name .. " ]") or "[ NONE ]"
    noClipToggleButton.Text = noClipEnabled and "ON" or "OFF"
    noClipToggleButton.BackgroundColor3 = noClipEnabled and COLORS.green or COLORS.red
end

restoreNoClip = function()
    noClipEnabled = false
    for part, cc in pairs(originalCollision) do
        if part and part.Parent then part.CanCollide = cc end
    end
    table.clear(originalCollision)
    if noClipToggleButton and noClipToggleButton.Parent then refreshNoClipUI() end
end

local function setNoClip(enabled)
    if enabled and (not systemEnabled or not character or not character.Parent) then return end
    if enabled == noClipEnabled then return end
    if enabled then noClipEnabled = true else restoreNoClip(); return end
    refreshNoClipUI()
end
connect(noClipToggleButton.Activated, function() setNoClip(not noClipEnabled) end)
connect(noClipKeyButton.Activated, function()
    waitingForKey = "NOCLIP"; noClipKeyButton.Text = "PRESS KEY"
    noClipKeyButton.BackgroundColor3 = COLORS.blueDark
end)

-- Auto Jump
local autoJumpCard = makeCard()
addCardTexts(autoJumpCard, "⬆️  Auto Jump", "Jump automatically while moving")
local autoJumpToggleButton = makeActionButton(autoJumpCard, "OFF", UDim2.fromOffset(60, 28),
    UDim2.new(1, -74, 0.5, -14), COLORS.red, COLORS.text, 10)
makeStroke(autoJumpToggleButton, Color3.fromRGB(105, 143, 171), 1)

refreshAutoJumpMobileButton = function()
    if mobileAutoJumpButton and mobileAutoJumpButton.Parent then
        if autoJumpEnabled then
            mobileAutoJumpButton.BackgroundColor3 = COLORS.green
            mobileAutoJumpButton.Text = "JUMP\nON"
            local s = mobileAutoJumpButton:FindFirstChildOfClass("UIStroke")
            if s then s.Color = Color3.fromRGB(100, 220, 130) end
        else
            mobileAutoJumpButton.BackgroundColor3 = COLORS.amber
            mobileAutoJumpButton.Text = "JUMP"
            local s = mobileAutoJumpButton:FindFirstChildOfClass("UIStroke")
            if s then s.Color = COLORS.amberStroke end
        end
    end
end

refreshAutoJumpUI = function()
    autoJumpToggleButton.Text = autoJumpEnabled and "ON" or "OFF"
    autoJumpToggleButton.BackgroundColor3 = autoJumpEnabled and COLORS.green or COLORS.red
    if refreshAutoJumpMobileButton then refreshAutoJumpMobileButton() end
end
connect(autoJumpToggleButton.Activated, function()
    if not systemEnabled then return end
    autoJumpEnabled = not autoJumpEnabled
    lastAutoJumpAt = 0
    refreshAutoJumpUI()
end)

-- Auto Dash (FIX: assignment)
autoDashKeyButton, autoDashToggleButton =
    makeKeybindCard("💨  Auto Dash", "[ NONE ]", "OFF", COLORS.red)

refreshAutoDashMobileButton = function()
    if mobileAutoDashButton and mobileAutoDashButton.Parent then
        if autoDashEnabled then
            mobileAutoDashButton.BackgroundColor3 = COLORS.green
            mobileAutoDashButton.Text = "ADASH\nON"
        else
            mobileAutoDashButton.BackgroundColor3 = COLORS.blueDark
            mobileAutoDashButton.Text = "ADASH"
        end
    end
end

refreshAutoDashUI = function()
    autoDashKeyButton.Text = autoDashKey and ("[ " .. autoDashKey.Name .. " ]") or "[ NONE ]"
    autoDashToggleButton.Text = autoDashEnabled and "ON" or "OFF"
    autoDashToggleButton.BackgroundColor3 = autoDashEnabled and COLORS.green or COLORS.red
    if refreshAutoDashMobileButton then refreshAutoDashMobileButton() end
end
connect(autoDashToggleButton.Activated, function()
    if not systemEnabled then return end
    autoDashEnabled = not autoDashEnabled
    autoDashLastAt = 0
    refreshAutoDashUI()
end)
connect(autoDashKeyButton.Activated, function()
    waitingForKey = "AUTODASH"
    autoDashKeyButton.Text = "PRESS KEY"
    autoDashKeyButton.BackgroundColor3 = COLORS.blueDark
end)

-- Auto Return to Ground
local autoGroundCard = makeCard()
addCardTexts(autoGroundCard, "⬇  Auto Return to Ground", "Pull character down when airborne")
autoGroundToggleButton = makeActionButton(autoGroundCard, "OFF", UDim2.fromOffset(60, 28),
    UDim2.new(1, -74, 0.5, -14), COLORS.red, COLORS.text, 10)
makeStroke(autoGroundToggleButton, Color3.fromRGB(105, 143, 171), 1)

refreshAutoGroundUI = function()
    autoGroundToggleButton.Text = autoGroundEnabled and "ON" or "OFF"
    autoGroundToggleButton.BackgroundColor3 = autoGroundEnabled and COLORS.green or COLORS.red
end
connect(autoGroundToggleButton.Activated, function()
    if not systemEnabled then return end
    autoGroundEnabled = not autoGroundEnabled
    if resetAutoGround then resetAutoGround() end
    refreshAutoGroundUI()
end)

--========================================================
-- HEADSIT
--========================================================

local headsitCard = Instance.new("Frame")
headsitCard.Size = UDim2.new(1, 0, 0, 220)
headsitCard.BackgroundColor3 = COLORS.surface
headsitCard.BorderSizePixel = 0
headsitCard.Parent = content
headsitCard.LayoutOrder = nextOrder()
makeCorner(headsitCard, 11)
makeStroke(headsitCard, Color3.fromRGB(50, 82, 122), 1)

makeText(headsitCard, "🗿  HEADSIT TARGET", UDim2.new(1, -20, 0, 22),
    UDim2.fromOffset(14, 8), Enum.Font.GothamBold, COLORS.text, 12)

local headsitSearch = Instance.new("TextBox")
headsitSearch.Size = UDim2.new(1, -110, 0, 28)
headsitSearch.Position = UDim2.fromOffset(12, 36)
headsitSearch.BackgroundColor3 = COLORS.surface2
headsitSearch.BorderSizePixel = 0
headsitSearch.ClearTextOnFocus = false
headsitSearch.PlaceholderText = "Search player..."
headsitSearch.PlaceholderColor3 = COLORS.muted
headsitSearch.Text = ""
headsitSearch.TextColor3 = COLORS.text
headsitSearch.Font = Enum.Font.Gotham
headsitSearch.TextSize = 11
headsitSearch.Parent = headsitCard
makeCorner(headsitSearch, 7)
addPadding(headsitSearch, 10, 6, 0, 0)

local autoScanButton = makeActionButton(headsitCard, "SCAN: ON", UDim2.fromOffset(86, 28),
    UDim2.new(1, -98, 0, 36), COLORS.green, COLORS.text, 9)

local selectedPlayerLabel = makeText(headsitCard, "Selected: none",
    UDim2.new(1, -24, 0, 16), UDim2.fromOffset(14, 68),
    Enum.Font.Gotham, COLORS.muted, 9)
selectedPlayerLabel.TextTruncate = Enum.TextTruncate.AtEnd

local playerList = Instance.new("ScrollingFrame")
playerList.Size = UDim2.new(1, -24, 0, 74)
playerList.Position = UDim2.fromOffset(12, 88)
playerList.BackgroundColor3 = COLORS.surface2
playerList.BorderSizePixel = 0
playerList.ScrollBarThickness = 3
playerList.ScrollBarImageColor3 = COLORS.stroke
playerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
playerList.CanvasSize = UDim2.fromOffset(0, 0)
playerList.Parent = headsitCard
makeCorner(playerList, 7)

local playerListLayout = Instance.new("UIListLayout")
playerListLayout.Padding = UDim.new(0, 3)
playerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
playerListLayout.Parent = playerList
addPadding(playerList, 4, 4, 4, 4)

local headsitButton = makeActionButton(headsitCard, "HEADSIT: OFF",
    UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 172),
    COLORS.blueDark, COLORS.text, 10)

local function refreshHeadsitButton()
    headsitButton.Text = headsitEnabled and "STOP HEADSIT" or "HEADSIT: OFF"
    headsitButton.BackgroundColor3 = headsitEnabled and COLORS.red or COLORS.blueDark
    if headsitTarget and headsitTarget.Parent == Players then
        selectedPlayerLabel.Text = "Selected: " .. headsitTarget.DisplayName .. " (@" .. headsitTarget.Name .. ")"
    else
        selectedPlayerLabel.Text = "Selected: none"
    end
end

local function playerMatchesSearch(otherPlayer)
    if otherPlayer == player then return false end
    if not otherPlayer.Parent then return false end
    local q = string.lower(headsitSearchText)
    if q == "" then return true end
    return string.find(string.lower(otherPlayer.DisplayName), q, 1, true) ~= nil
        or string.find(string.lower(otherPlayer.Name), q, 1, true) ~= nil
end

local function rebuildHeadsitPlayerList()
    if not playerList or not playerList.Parent then return end
    for _, c in ipairs(playerList:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
    end
    local available = {}
    for _, op in ipairs(Players:GetPlayers()) do
        if playerMatchesSearch(op) then table.insert(available, op) end
    end
    table.sort(available, function(a, b)
        return string.lower(a.DisplayName) < string.lower(b.DisplayName)
    end)
    if #available == 0 then
        local lbl = makeText(playerList, "No matching players",
            UDim2.new(1, -8, 0, 25), UDim2.fromOffset(4, 0),
            Enum.Font.Gotham, COLORS.muted, 9)
        lbl.TextXAlignment = Enum.TextXAlignment.Center
    end
    for i, op in ipairs(available) do
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, -2, 0, 32)
        row.BackgroundColor3 = op == headsitTarget and Color3.fromRGB(30, 72, 112) or COLORS.surface
        row.BorderSizePixel = 0; row.Text = ""; row.LayoutOrder = i
        row.Parent = playerList; makeCorner(row, 6)
        local nn = makeText(row, op.DisplayName, UDim2.new(1, -10, 0, 15),
            UDim2.fromOffset(7, 1), Enum.Font.GothamBold, COLORS.text, 10)
        nn.TextTruncate = Enum.TextTruncate.AtEnd
        local un = makeText(row, "@" .. op.Name, UDim2.new(1, -10, 0, 12),
            UDim2.fromOffset(7, 16), Enum.Font.Gotham, COLORS.muted, 8)
        un.TextTruncate = Enum.TextTruncate.AtEnd
        row.Activated:Connect(function()
            if headsitEnabled and stopHeadsit then stopHeadsit() end
            headsitTarget = op
            refreshHeadsitButton()
            rebuildHeadsitPlayerList()
        end)
    end
end

headsitSearch:GetPropertyChangedSignal("Text"):Connect(function()
    headsitSearchText = headsitSearch.Text; rebuildHeadsitPlayerList()
end)
connect(autoScanButton.Activated, function()
    headsitAutoScan = not headsitAutoScan
    autoScanButton.Text = headsitAutoScan and "SCAN: ON" or "SCAN: OFF"
    autoScanButton.BackgroundColor3 = headsitAutoScan and COLORS.green or COLORS.red
    if headsitAutoScan then rebuildHeadsitPlayerList() end
end)
connect(Players.PlayerAdded, function()
    if headsitAutoScan then task.defer(rebuildHeadsitPlayerList) end
end)
connect(Players.PlayerRemoving, function(lp)
    if lp == headsitTarget then
        if stopHeadsit then stopHeadsit() end
        headsitTarget = nil; refreshHeadsitButton()
    end
    if headsitAutoScan then task.defer(rebuildHeadsitPlayerList) end
end)

task.spawn(function()
    while not scriptClosed and screenGui.Parent do
        if headsitAutoScan then rebuildHeadsitPlayerList() end
        task.wait(1)
    end
end)

local function getHeadsitTargetParts(tp)
    if not tp or tp == player or tp.Parent ~= Players then return nil, nil end
    local tc = tp.Character; if not tc then return nil, nil end
    local th = tc:FindFirstChild("Head")
    local tr = tc:FindFirstChild("HumanoidRootPart")
    local thum = tc:FindFirstChildOfClass("Humanoid")
    if not th or not tr or not thum or thum.Health <= 0 then return nil, nil end
    return th, tr
end

local headsitPosC, headsitOriC, headsitLA, headsitTA, headsitTOA
local prevAutoRotate, prevPlatformStand

stopHeadsit = function()
    headsitEnabled = false
    if headsitPosC then headsitPosC:Destroy() end
    if headsitOriC then headsitOriC:Destroy() end
    if headsitLA then headsitLA:Destroy() end
    if headsitTA then headsitTA:Destroy() end
    if headsitTOA then headsitTOA:Destroy() end
    headsitPosC, headsitOriC, headsitLA, headsitTA, headsitTOA = nil, nil, nil, nil, nil
    if humanoid and humanoid.Parent then
        if prevAutoRotate ~= nil then humanoid.AutoRotate = prevAutoRotate end
        if prevPlatformStand ~= nil then humanoid.PlatformStand = prevPlatformStand end
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    prevAutoRotate, prevPlatformStand = nil, nil
    refreshHeadsitButton()
end

local function startHeadsit()
    if not systemEnabled or not isAlive() then return end
    local th, tr = getHeadsitTargetParts(headsitTarget)
    if not th or not tr then
        selectedPlayerLabel.Text = "Target character unavailable"; return
    end
    stopHeadsit()
    headsitEnabled = true
    prevAutoRotate = humanoid.AutoRotate
    prevPlatformStand = humanoid.PlatformStand
    humanoid.AutoRotate = false; humanoid.PlatformStand = true

    headsitLA = Instance.new("Attachment"); headsitLA.Parent = rootPart
    headsitTA = Instance.new("Attachment"); headsitTA.Position = Vector3.new(0, 1.25, 0)
    headsitTA.Parent = th
    headsitTOA = Instance.new("Attachment"); headsitTOA.Parent = tr

    headsitPosC = Instance.new("AlignPosition")
    headsitPosC.Mode = Enum.PositionAlignmentMode.TwoAttachment
    headsitPosC.Attachment0 = headsitLA; headsitPosC.Attachment1 = headsitTA
    headsitPosC.MaxForce = 100000; headsitPosC.MaxVelocity = 80
    headsitPosC.Responsiveness = 35; headsitPosC.Parent = rootPart

    headsitOriC = Instance.new("AlignOrientation")
    headsitOriC.Mode = Enum.OrientationAlignmentMode.TwoAttachment
    headsitOriC.Attachment0 = headsitLA; headsitOriC.Attachment1 = headsitTOA
    headsitOriC.MaxTorque = 100000; headsitOriC.Responsiveness = 30
    headsitOriC.Parent = rootPart
    refreshHeadsitButton()
end

connect(headsitButton.Activated, function()
    if headsitEnabled then stopHeadsit() else startHeadsit() end
end)

rebuildHeadsitPlayerList()
refreshHeadsitButton()
refreshAutoJumpUI()
refreshAutoDashUI()
refreshAutoGroundUI()
refreshDashKeyUI()
refreshFlyKeyUI()
refreshInfinityJumpUI()
refreshNoClipUI()
refreshSystemControlUI()

--========================================================
-- SLIDERS
--========================================================

makeSectionHeader("MOVEMENT")

local sliderSetters = {}
local refreshWalkSpeedBypassUI

local function createSlider(name, minV, maxV, defV, cb, decimals, suffix)
    local c = Instance.new("Frame")
    c.Size = UDim2.new(1, 0, 0, 50)
    c.BackgroundColor3 = COLORS.surface
    c.BorderSizePixel = 0
    c.Parent = content
    c.LayoutOrder = nextOrder()
    makeCorner(c, 10)
    makeStroke(c, Color3.fromRGB(50, 82, 122), 1)
    addPadding(c, 12, 12, 6, 6)

    local vl = makeText(c, name, UDim2.new(0.65, 0, 0, 16), UDim2.fromOffset(0, 0),
        Enum.Font.GothamBold, COLORS.text, 11)

    if name == "WALK SPEED" then
        local bp = makeActionButton(c, "BYPASS: OFF", UDim2.fromOffset(84, 22),
            UDim2.new(1, -84, 0, -1), COLORS.red, COLORS.text, 8)
        refreshWalkSpeedBypassUI = function()
            bp.Text = walkSpeedBypassEnabled and "BYPASS: ON" or "BYPASS: OFF"
            bp.BackgroundColor3 = walkSpeedBypassEnabled and COLORS.green or COLORS.red
        end
        connect(bp.Activated, function()
            walkSpeedBypassEnabled = not walkSpeedBypassEnabled
            applyWalkSpeed(); refreshWalkSpeedBypassUI()
        end)
        refreshWalkSpeedBypassUI()
    end

    local bar = Instance.new("TextButton")
    bar.Size = UDim2.new(1, 0, 0, 8)
    bar.Position = UDim2.fromOffset(0, 24)
    bar.BackgroundColor3 = Color3.fromRGB(35, 52, 80)
    bar.BorderSizePixel = 0
    bar.Text = ""; bar.AutoButtonColor = false; bar.Parent = c
    makeCorner(bar, 4)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(24, 145, 255)
    addGradient(fill, Color3.fromRGB(62, 195, 255), Color3.fromRGB(19, 105, 255), 0)
    fill.BorderSizePixel = 0; fill.Parent = bar; makeCorner(fill, 4)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(14, 14)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.BackgroundColor3 = Color3.fromRGB(245, 248, 255)
    knob.BorderSizePixel = 0; knob.Parent = bar
    makeCorner(knob, 10)
    makeStroke(knob, Color3.fromRGB(23, 151, 255), 1.5)

    local dragging = false
    local prevScroll = content.ScrollingEnabled
    local function setScrollLock(l)
        if l then prevScroll = content.ScrollingEnabled; content.ScrollingEnabled = false
        else content.ScrollingEnabled = prevScroll end
    end

    local function updateValue(x)
        local w = bar.AbsoluteSize.X; if w <= 0 then return end
        local p = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
        local v = minV + (maxV - minV) * p
        local m = 10 ^ (decimals or 0)
        v = math.floor(v * m + 0.5) / m
        fill.Size = UDim2.new(p, 0, 1, 0)
        knob.Position = UDim2.new(p, 0, 0.5, 0)
        vl.Text = name .. "     " .. tostring(v) .. (suffix or "")
        cb(v)
    end

    connect(bar.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
            or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true; setScrollLock(true); updateValue(inp.Position.X)
        end
    end)
    connect(knob.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
            or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true; setScrollLock(true); updateValue(inp.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(inp)
        if not dragging then return end
        if inp.UserInputType == Enum.UserInputType.MouseMovement
            or inp.UserInputType == Enum.UserInputType.Touch then
            updateValue(inp.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
            or inp.UserInputType == Enum.UserInputType.Touch then
            if dragging then dragging = false; setScrollLock(false) end
        end
    end)

    local function setVal(v)
        local p = math.clamp((v - minV) / (maxV - minV), 0, 1)
        updateValue(bar.AbsolutePosition.X + bar.AbsoluteSize.X * p)
    end
    sliderSetters[name] = setVal

    task.defer(function()
        if scriptClosed or not bar.Parent then return end
        RunService.RenderStepped:Wait()
        if not scriptClosed and bar.Parent then setVal(defV) end
    end)
end

createSlider("WALK SPEED", 4, 120, currentWalkSpeed, function(v)
    currentWalkSpeed = v; applyWalkSpeed()
end, 0)
createSlider("DASH SPEED", 20, 200, DASH_SPEED, function(v) DASH_SPEED = v end, 0)
createSlider("DASH DURATION", 0.05, 1, DASH_DURATION, function(v) DASH_DURATION = v end, 2)
createSlider("DASH COOLDOWN", 0.1, 5, DASH_COOLDOWN, function(v) DASH_COOLDOWN = v end, 2)
createSlider("WORLD GRAVITY", 0, 300, ORIGINAL_GRAVITY, function(v)
    currentGravity = v; if systemEnabled then Workspace.Gravity = v end
end, 1)
createSlider("FLY SPEED", 10, 250, FLY_SPEED, function(v) FLY_SPEED = v end, 0)
createSlider("JUMP POWER", 20, 150, currentJumpPower, function(v)
    currentJumpPower = v
    if humanoid and humanoid.Parent then
        humanoid.UseJumpPower = true; humanoid.JumpPower = currentJumpPower
    end
end, 0)
createSlider("AUTO DASH INTERVAL", 0.3, 5, autoDashInterval, function(v)
    autoDashInterval = v
end, 2, "s")
createSlider("AUTO GROUND DURATION", 0.1, 3, autoGroundDuration, function(v)
    autoGroundDuration = v
end, 2, "s")
createSlider("AUTO GROUND DELAY", 0, 2, autoGroundDelay, function(v)
    autoGroundDelay = v
end, 2, "s")

connect(RunService.Heartbeat, function()
    if walkSpeedBypassEnabled and humanoid and humanoid.Parent then
        if math.abs(humanoid.WalkSpeed - currentWalkSpeed) > 0.01 then
            humanoid.WalkSpeed = currentWalkSpeed
        end
    end
end)

-- RESET
connect(resetButton.Activated, function()
    if flyEnabled and stopFly then stopFly() end
    if stopHeadsit then stopHeadsit() end
    headsitTarget = nil; refreshHeadsitButton()
    headsitSearchText = ""; headsitSearch.Text = ""
    headsitAutoScan = true; autoScanButton.Text = "SCAN: ON"
    autoScanButton.BackgroundColor3 = COLORS.green
    rebuildHeadsitPlayerList()
    infinityJumpEnabled = false; autoJumpEnabled = false
    autoDashEnabled = false; autoGroundEnabled = false
    if resetAutoGround then resetAutoGround() end
    refreshAutoJumpUI(); refreshAutoDashUI(); refreshAutoGroundUI()
    restoreNoClip()
    dashButtonVisible = true; flyButtonVisible = true
    autoDashButtonVisible = true; autoJumpButtonVisible = true
    refreshMobileButtonVisibility()
    DASH_KEY = Enum.KeyCode.Q; dashKeybindEnabled = true
    FLY_KEY = nil; flyKeybindEnabled = false
    infinityJumpKey = nil; noClipKey = nil; autoDashKey = nil
    waitingForKey = nil
    DASH_SPEED = 100; DASH_DURATION = 0.25; DASH_COOLDOWN = 0.25
    FLY_SPEED = 55; currentJumpPower = DEFAULT_JUMP_POWER
    currentWalkSpeed = ORIGINAL_WALK_SPEED; walkSpeedBypassEnabled = false
    autoDashInterval = 1.0; autoGroundDuration = 0.5; autoGroundDelay = 0
    autoDashLastAt = 0
    if refreshWalkSpeedBypassUI then refreshWalkSpeedBypassUI() end
    currentGravity = ORIGINAL_GRAVITY
    refreshDashKeyUI(); refreshFlyKeyUI()
    refreshInfinityJumpUI(); refreshNoClipUI()
    if flyToggleButton and flyToggleButton.Parent then
        flyToggleButton.Text = "FLY OFF"; flyToggleButton.BackgroundColor3 = COLORS.blueDark
    end
    for sName, dVal in pairs({
        ["WALK SPEED"] = ORIGINAL_WALK_SPEED, ["DASH SPEED"] = 100,
        ["DASH DURATION"] = 0.25, ["DASH COOLDOWN"] = 0.25,
        ["WORLD GRAVITY"] = ORIGINAL_GRAVITY, ["FLY SPEED"] = 55,
        ["JUMP POWER"] = DEFAULT_JUMP_POWER, ["AUTO DASH INTERVAL"] = 1.0,
        ["AUTO GROUND DURATION"] = 0.5, ["AUTO GROUND DELAY"] = 0,
    }) do
        local setter = sliderSetters[sName]
        if setter then setter(dVal) end
    end
    setSystemEnabled(true); applyMenuScale(1)
end)

-- FOOTER
local footerLine = Instance.new("Frame")
footerLine.Size = UDim2.new(1, 0, 0, 1)
footerLine.BackgroundColor3 = Color3.fromRGB(50, 70, 95)
footerLine.BorderSizePixel = 0
footerLine.Parent = content
footerLine.LayoutOrder = nextOrder()

local footerHint = makeText(content, "DRAG HEADER TO MOVE",
    UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 0),
    Enum.Font.GothamMedium, COLORS.muted, 8)
footerHint.TextXAlignment = Enum.TextXAlignment.Center
footerHint.LayoutOrder = nextOrder()

-- SHOW/HIDE
local showButton = Instance.new("TextButton")
showButton.Size = UDim2.fromOffset(58, 58)
showButton.Position = panel.Position
showButton.BackgroundColor3 = COLORS.surface2
showButton.Text = "⚡"
showButton.TextColor3 = Color3.fromRGB(90, 200, 255)
showButton.TextSize = 32
showButton.Font = Enum.Font.GothamBlack
showButton.Visible = false
showButton.Parent = screenGui
makeCorner(showButton, 29)
makeStroke(showButton, Color3.fromRGB(65, 183, 255), 2)

connect(hideButton.MouseButton1Click, function()
    panel.Visible = false; showButton.Visible = true; showButton.Position = panel.Position
end)
connect(showButton.MouseButton1Click, function()
    panel.Visible = true; showButton.Visible = false
end)

local panelDragging, panelDragStart, panelStartPosition = false, nil, nil
connect(header.InputBegan, function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
        panelDragging = true; panelDragStart = inp.Position; panelStartPosition = panel.Position
    end
end)
connect(UIS.InputChanged, function(inp)
    if not panelDragging then return end
    if inp.UserInputType == Enum.UserInputType.MouseMovement
        or inp.UserInputType == Enum.UserInputType.Touch then
        local d = inp.Position - panelDragStart
        panel.Position = UDim2.new(panelStartPosition.X.Scale,
            panelStartPosition.X.Offset + d.X,
            panelStartPosition.Y.Scale, panelStartPosition.Y.Offset + d.Y)
        showButton.Position = panel.Position
    end
end)
connect(UIS.InputEnded, function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
        panelDragging = false
    end
end)

-- CHARACTER SETUP
local function setupCharacter(newChar)
    if stopHeadsit then stopHeadsit() end
    restoreNoClip()
    if resetAutoGround then resetAutoGround() end
    character = newChar
    local nh = newChar:WaitForChild("Humanoid")
    local nr = newChar:WaitForChild("HumanoidRootPart")
    if scriptClosed then return end
    if dashAttachment then dashAttachment:Destroy() end
    humanoid = nh; rootPart = nr
    humanoid.UseJumpPower = true; humanoid.JumpPower = currentJumpPower
    if ORIGINAL_WALK_SPEED == 16 and humanoid.WalkSpeed > 0 then
        ORIGINAL_WALK_SPEED = humanoid.WalkSpeed
        currentWalkSpeed = ORIGINAL_WALK_SPEED
    end
    applyWalkSpeed()
    dashAttachment = Instance.new("Attachment")
    dashAttachment.Name = "DashAttachment"; dashAttachment.Parent = rootPart
    canDash = true; isDashing = false; isHovering = false
    if flyEnabled and stopFly then stopFly() end
end

connect(player.CharacterAdded, setupCharacter)
if player.Character then task.spawn(setupCharacter, player.Character) end

-- HELPERS
isAlive = function()
    return not scriptClosed
        and character and character.Parent
        and humanoid and humanoid.Health > 0
        and rootPart and rootPart.Parent
        and dashAttachment and dashAttachment.Parent
end

local dash
local makeLinearVelocity
local getDashDirection
local startHover

connect(UIS.JumpRequest, function()
    if scriptClosed or not systemEnabled or not infinityJumpEnabled then return end
    if isAlive() then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

local AUTO_JUMP_BLOCKED = {
    [Enum.HumanoidStateType.Jumping] = true,
    [Enum.HumanoidStateType.Freefall] = true,
    [Enum.HumanoidStateType.Climbing] = true,
    [Enum.HumanoidStateType.Swimming] = true,
    [Enum.HumanoidStateType.Seated] = true,
    [Enum.HumanoidStateType.PlatformStanding] = true,
    [Enum.HumanoidStateType.FallingDown] = true,
    [Enum.HumanoidStateType.Ragdoll] = true,
    [Enum.HumanoidStateType.GettingUp] = true,
    [Enum.HumanoidStateType.Dead] = true,
}

connect(RunService.Heartbeat, function()
    if scriptClosed or not systemEnabled or not autoJumpEnabled then return end
    if not isAlive() then return end
    if humanoid.PlatformStand or humanoid.Sit then return end
    if humanoid.Health <= 0 then return end
    if humanoid.MoveDirection.Magnitude < 0.05 then return end
    if humanoid.FloorMaterial == Enum.Material.Air then return end
    if AUTO_JUMP_BLOCKED[humanoid:GetState()] then return end
    local now = os.clock()
    if now - lastAutoJumpAt < AUTO_JUMP_INTERVAL then return end
    lastAutoJumpAt = now
    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end)

connect(UIS.InputBegan, function(inp, gp)
    if gp then return end
    if inp.UserInputType == Enum.UserInputType.Keyboard then
        local kc = inp.KeyCode
        if kc == Enum.KeyCode.W or kc == Enum.KeyCode.A
            or kc == Enum.KeyCode.S or kc == Enum.KeyCode.D
            or kc == Enum.KeyCode.Up or kc == Enum.KeyCode.Down
            or kc == Enum.KeyCode.Left or kc == Enum.KeyCode.Right then
            lastAutoJumpAt = 0
        end
    end
end)

connect(RunService.Heartbeat, function()
    if scriptClosed or not systemEnabled or not autoDashEnabled then return end
    if not isAlive() then return end
    if flyEnabled or headsitEnabled then return end
    if not canDash or isDashing then return end
    local now = os.clock()
    if now - autoDashLastAt >= autoDashInterval then
        autoDashLastAt = now
        if dash then task.spawn(dash) end
    end
end)

stopAutoGround = function()
    autoGroundStartAt = 0
    if autoGroundLV then autoGroundLV:Destroy(); autoGroundLV = nil end
    if autoGroundAttachment then autoGroundAttachment:Destroy(); autoGroundAttachment = nil end
end

resetAutoGround = function()
    stopAutoGround()
    autoGroundAttempted = false
end

connect(RunService.Heartbeat, function()
    if scriptClosed then return end
    local canGround = autoGroundEnabled and systemEnabled and isAlive()
        and not flyEnabled and not headsitEnabled
        and not humanoid.PlatformStand
        and humanoid.Health > 0
    if not canGround then
        stopAutoGround(); autoGroundAttempted = false; return
    end
    if humanoid.FloorMaterial ~= Enum.Material.Air then
        resetAutoGround(); return
    end
    if rootPart.AssemblyLinearVelocity.Y > 1 then return end
    if autoGroundAttempted then return end
    if autoGroundStartAt == 0 then
        autoGroundStartAt = os.clock()
    end
    local elapsed = os.clock() - autoGroundStartAt
    if elapsed < autoGroundDelay then return end
    if not autoGroundLV then
        autoGroundAttachment = Instance.new("Attachment")
        autoGroundAttachment.Parent = rootPart
        autoGroundLV = Instance.new("LinearVelocity")
        autoGroundLV.Attachment0 = autoGroundAttachment
        autoGroundLV.RelativeTo = Enum.ActuatorRelativeTo.World
        autoGroundLV.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        autoGroundLV.ForceLimitMode = Enum.ForceLimitMode.PerAxis
        local force = math.max(rootPart.AssemblyMass * Workspace.Gravity * 6, 8000)
        autoGroundLV.MaxAxesForce = Vector3.new(0, force, 0)
        autoGroundLV.VectorVelocity = Vector3.new(0, -autoGroundSpeed, 0)
        autoGroundLV.Parent = rootPart
    end
    if elapsed >= autoGroundDelay + autoGroundDuration then
        autoGroundAttempted = true
        stopAutoGround()
    end
end)

connect(RunService.Stepped, function()
    if not noClipEnabled or not systemEnabled or not character or not character.Parent then return end
    for _, d in ipairs(character:GetDescendants()) do
        if d:IsA("BasePart") then
            if originalCollision[d] == nil then
                originalCollision[d] = d.CanCollide
            end
            d.CanCollide = false
        end
    end
end)

getDashDirection = function()
    local direction
    if humanoid.MoveDirection.Magnitude > 0 then
        direction = humanoid.MoveDirection
    else
        direction = rootPart.CFrame.LookVector
    end
    direction = Vector3.new(direction.X, 0, direction.Z)
    if direction.Magnitude < 0.01 then return nil end
    return direction.Unit
end

makeLinearVelocity = function(name, velocity, maxAxes)
    if not isAlive() then return nil end
    local lv = Instance.new("LinearVelocity")
    lv.Name = name; lv.Attachment0 = dashAttachment
    lv.RelativeTo = Enum.ActuatorRelativeTo.World
    lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
    lv.MaxAxesForce = maxAxes; lv.VectorVelocity = velocity
    lv.Parent = rootPart
    return lv
end

stopFly = function()
    flyEnabled = false
    mobileFlyVertical = 0
    if mobileFlyUpButton and mobileFlyUpButton.Parent then mobileFlyUpButton.Visible = false end
    if mobileFlyDownButton and mobileFlyDownButton.Parent then mobileFlyDownButton.Visible = false end
    if activeFlyLV then activeFlyLV:Destroy(); activeFlyLV = nil end
    if flyAttachment then flyAttachment:Destroy(); flyAttachment = nil end
    if humanoid and humanoid.Parent then
        humanoid.PlatformStand = false
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    if flyToggleButton and flyToggleButton.Parent then
        flyToggleButton.Text = "FLY OFF"
        flyToggleButton.BackgroundColor3 = COLORS.blueDark
    end
    if mobileFlyButton and mobileFlyButton.Parent then
        mobileFlyButton.BackgroundColor3 = COLORS.blueDark
        mobileFlyButton.Text = "FLY"
    end
end

local function startFly()
    if not systemEnabled or not isAlive() or flyEnabled then return end
    flyEnabled = true
    flyAttachment = Instance.new("Attachment"); flyAttachment.Parent = rootPart
    local force = math.max(rootPart.AssemblyMass * Workspace.Gravity * FLY_FORCE_MULTIPLIER, 5000)
    local velocity = Instance.new("LinearVelocity")
    velocity.Attachment0 = flyAttachment
    velocity.RelativeTo = Enum.ActuatorRelativeTo.World
    velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    velocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
    velocity.MaxAxesForce = Vector3.new(force, force, force)
    velocity.VectorVelocity = Vector3.zero
    velocity.Parent = rootPart
    activeFlyLV = velocity

    flyToggleButton.Text = "FLY ON"
    flyToggleButton.BackgroundColor3 = COLORS.green
    if mobileFlyButton and mobileFlyButton.Parent then
        mobileFlyButton.BackgroundColor3 = COLORS.green
        mobileFlyButton.Text = "FLY ON"
    end
    if mobileFlyUpButton and mobileFlyUpButton.Parent then mobileFlyUpButton.Visible = UIS.TouchEnabled and flyButtonVisible end
    if mobileFlyDownButton and mobileFlyDownButton.Parent then mobileFlyDownButton.Visible = UIS.TouchEnabled and flyButtonVisible end

    task.spawn(function()
        while flyEnabled and systemEnabled and isAlive() and activeFlyLV == velocity do
            -- MoveDirection already represents camera-relative WASD/thumbstick input.
            -- Space ascends and LeftControl descends while flight is active.
            local move = humanoid.MoveDirection
            local vertical = mobileFlyVertical
            if UIS.KeyboardEnabled then
                if UIS:IsKeyDown(Enum.KeyCode.Space) then vertical = math.max(vertical, 1) end
                if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vertical = math.min(vertical, -1) end
            end
            local cf = math.max(rootPart.AssemblyMass * Workspace.Gravity * FLY_FORCE_MULTIPLIER, 5000)
            velocity.MaxAxesForce = Vector3.new(cf, cf, cf)
            velocity.VectorVelocity = Vector3.new(move.X * FLY_SPEED, vertical * FLY_SPEED, move.Z * FLY_SPEED)
            RunService.Heartbeat:Wait()
        end
        if activeFlyLV == velocity then stopFly() end
    end)
end

local function toggleFly()
    if not systemEnabled then return end
    if flyEnabled then stopFly() else startFly() end
end
connect(flyToggleButton.Activated, toggleFly)

startHover = function(duration)
    if isHovering or not isAlive() then return end
    isHovering = true
    local force = rootPart.AssemblyMass * FORCE_MULTIPLIER
    local hover = makeLinearVelocity("DashHover", Vector3.zero, Vector3.new(0, force, 0))
    activeHoverLV = hover
    local st = os.clock()
    while not scriptClosed and os.clock() - st < duration do
        RunService.Heartbeat:Wait()
    end
    if hover then hover:Destroy() end
    if activeHoverLV == hover then activeHoverLV = nil end
    if not scriptClosed then isHovering = false end
end

dash = function()
    if scriptClosed then return end
    if not systemEnabled or not dashEnabled then return end
    if not canDash or isDashing then return end
    if not isAlive() then return end
    local direction = getDashDirection()
    if not direction then return end

    canDash = false; isDashing = true
    local isInAir = humanoid.FloorMaterial == Enum.Material.Air
    local force = rootPart.AssemblyMass * FORCE_MULTIPLIER
    local dashLV = makeLinearVelocity("DashVelocity", direction * DASH_SPEED,
        Vector3.new(force, 0, force))
    activeDashLV = dashLV
    dashButton.BackgroundColor3 = Color3.fromRGB(27, 139, 255)

    if isInAir then task.spawn(startHover, HOVER_TIME) end

    local st = os.clock()
    while not scriptClosed and os.clock() - st < DASH_DURATION do
        RunService.Heartbeat:Wait()
    end
    if scriptClosed then return end
    if dashLV then dashLV:Destroy() end
    if activeDashLV == dashLV then activeDashLV = nil end

    if isAlive() then
        local v = rootPart.AssemblyLinearVelocity
        local exitSpeed = humanoid.WalkSpeed
        rootPart.AssemblyLinearVelocity = Vector3.new(
            direction.X * exitSpeed, v.Y, direction.Z * exitSpeed)
    end
    isDashing = false
    dashButton.BackgroundColor3 = Color3.fromRGB(10, 76, 170)

    st = os.clock()
    while not scriptClosed and os.clock() - st < DASH_COOLDOWN do
        local rem = math.max(0, DASH_COOLDOWN - (os.clock() - st))
        dashButton.Text = string.format("%.1f", rem)
        RunService.Heartbeat:Wait()
    end
    if scriptClosed then return end
    dashButton.Text = "DASH"
    canDash = true
end

-- KEYBOARD INPUT
connect(UIS.InputBegan, function(inp, gp)
    if scriptClosed then return end

    if waitingForKey then
        if inp.UserInputType == Enum.UserInputType.Keyboard then
            if waitingForKey == "DASH" then
                if inp.KeyCode ~= Enum.KeyCode.Escape then
                    DASH_KEY = inp.KeyCode; dashKeybindEnabled = true
                end
                refreshDashKeyUI()
                keybindButton.BackgroundColor3 = Color3.fromRGB(30, 48, 72)
            elseif waitingForKey == "FLY" then
                if inp.KeyCode ~= Enum.KeyCode.Escape then
                    FLY_KEY = inp.KeyCode; flyKeybindEnabled = true
                end
                refreshFlyKeyUI()
                flyKeyButton.BackgroundColor3 = Color3.fromRGB(30, 48, 72)
            elseif waitingForKey == "INFINITY" then
                if inp.KeyCode ~= Enum.KeyCode.Escape then infinityJumpKey = inp.KeyCode end
                refreshInfinityJumpUI()
                infinityJumpKeyButton.BackgroundColor3 = Color3.fromRGB(30, 48, 72)
            elseif waitingForKey == "NOCLIP" then
                if inp.KeyCode ~= Enum.KeyCode.Escape then noClipKey = inp.KeyCode end
                refreshNoClipUI()
                noClipKeyButton.BackgroundColor3 = Color3.fromRGB(30, 48, 72)
            elseif waitingForKey == "AUTODASH" then
                if inp.KeyCode ~= Enum.KeyCode.Escape then autoDashKey = inp.KeyCode end
                refreshAutoDashUI()
                autoDashKeyButton.BackgroundColor3 = Color3.fromRGB(30, 48, 72)
            end
            waitingForKey = nil
        end
        return
    end

    if gp then return end

    if inp.UserInputType == Enum.UserInputType.Keyboard then
        if dashKeybindEnabled and DASH_KEY and inp.KeyCode == DASH_KEY then
            dash()
        elseif flyKeybindEnabled and FLY_KEY and inp.KeyCode == FLY_KEY then
            toggleFly()
        elseif infinityJumpKey and inp.KeyCode == infinityJumpKey then
            if systemEnabled then
                infinityJumpEnabled = not infinityJumpEnabled
                refreshInfinityJumpUI()
            end
        elseif noClipKey and inp.KeyCode == noClipKey then
            if systemEnabled then setNoClip(not noClipEnabled) end
        elseif autoDashKey and inp.KeyCode == autoDashKey then
            if systemEnabled then
                autoDashEnabled = not autoDashEnabled
                autoDashLastAt = 0
                refreshAutoDashUI()
            end
        end
    end
end)

-- MOBILE BUTTONS
dashButton = Instance.new("TextButton")
dashButton.Size = UDim2.fromOffset(80, 80)
dashButton.Position = UDim2.new(1, -112, 1, -160)
dashButton.BackgroundColor3 = COLORS.blueDark
dashButton.BackgroundTransparency = 0.05
dashButton.Text = "DASH"
dashButton.TextColor3 = Color3.new(1, 1, 1)
dashButton.TextSize = 14
dashButton.Font = Enum.Font.GothamBold
dashButton.Visible = UIS.TouchEnabled and dashButtonVisible
dashButton.Active = true
dashButton.Parent = screenGui
makeCorner(dashButton, 40)
makeStroke(dashButton, Color3.fromRGB(70, 190, 255), 2)
addGradient(dashButton, Color3.fromRGB(45, 165, 255), Color3.fromRGB(10, 60, 150), 90)

mobileFlyButton = Instance.new("TextButton")
mobileFlyButton.Size = UDim2.fromOffset(80, 80)
mobileFlyButton.Position = UDim2.new(1, -112, 1, -250)
mobileFlyButton.BackgroundColor3 = COLORS.blueDark
mobileFlyButton.BackgroundTransparency = 0.05
mobileFlyButton.Text = "FLY"
mobileFlyButton.TextColor3 = Color3.new(1, 1, 1)
mobileFlyButton.TextSize = 14
mobileFlyButton.Font = Enum.Font.GothamBold
mobileFlyButton.Visible = UIS.TouchEnabled and flyButtonVisible
mobileFlyButton.Active = true
mobileFlyButton.Parent = screenGui
makeCorner(mobileFlyButton, 40)
makeStroke(mobileFlyButton, Color3.fromRGB(85, 230, 195), 2)
addGradient(mobileFlyButton, Color3.fromRGB(40, 200, 170), Color3.fromRGB(10, 80, 105), 90)

-- Hold controls for vertical flight on touch devices.
local function makeFlyVerticalButton(label, position, direction, color)
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(64, 64)
    button.Position = position
    button.BackgroundColor3 = color
    button.BackgroundTransparency = 0.05
    button.Text = label
    button.TextColor3 = Color3.new(1, 1, 1)
    button.TextSize = 13
    button.Font = Enum.Font.GothamBold
    button.Visible = false
    button.Active = true
    button.AutoButtonColor = true
    button.Parent = screenGui
    makeCorner(button, 32)
    makeStroke(button, Color3.fromRGB(220, 240, 255), 1.5)
    connect(button.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            if flyEnabled and systemEnabled then mobileFlyVertical = direction end
        end
    end)
    local function release(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            if mobileFlyVertical == direction then mobileFlyVertical = 0 end
        end
    end
    connect(button.InputEnded, release)
    connect(UIS.InputEnded, release)
    return button
end

mobileFlyUpButton = makeFlyVerticalButton("UP", UDim2.new(1, -194, 1, -270), 1, Color3.fromRGB(20, 145, 115))
mobileFlyDownButton = makeFlyVerticalButton("DOWN", UDim2.new(1, -194, 1, -194), -1, Color3.fromRGB(45, 100, 175))

mobileAutoDashButton = Instance.new("TextButton")
mobileAutoDashButton.Size = UDim2.fromOffset(80, 80)
mobileAutoDashButton.Position = UDim2.new(1, -112, 1, -340)
mobileAutoDashButton.BackgroundColor3 = COLORS.blueDark
mobileAutoDashButton.BackgroundTransparency = 0.05
mobileAutoDashButton.Text = "ADASH"
mobileAutoDashButton.TextColor3 = Color3.new(1, 1, 1)
mobileAutoDashButton.TextSize = 13
mobileAutoDashButton.Font = Enum.Font.GothamBold
mobileAutoDashButton.Visible = UIS.TouchEnabled and autoDashButtonVisible
mobileAutoDashButton.Active = true
mobileAutoDashButton.Parent = screenGui
makeCorner(mobileAutoDashButton, 40)
makeStroke(mobileAutoDashButton, Color3.fromRGB(150, 100, 230), 2)
addGradient(mobileAutoDashButton, Color3.fromRGB(115, 75, 210), Color3.fromRGB(50, 25, 120), 90)

mobileAutoJumpButton = Instance.new("TextButton")
mobileAutoJumpButton.Size = UDim2.fromOffset(80, 80)
mobileAutoJumpButton.Position = UDim2.new(1, -112, 1, -430)
mobileAutoJumpButton.BackgroundColor3 = COLORS.amber
mobileAutoJumpButton.BackgroundTransparency = 0.05
mobileAutoJumpButton.Text = "JUMP"
mobileAutoJumpButton.TextColor3 = Color3.new(1, 1, 1)
mobileAutoJumpButton.TextSize = 13
mobileAutoJumpButton.Font = Enum.Font.GothamBold
mobileAutoJumpButton.Visible = UIS.TouchEnabled and autoJumpButtonVisible
mobileAutoJumpButton.Active = true
mobileAutoJumpButton.Parent = screenGui
makeCorner(mobileAutoJumpButton, 40)
makeStroke(mobileAutoJumpButton, COLORS.amberStroke, 2)
addGradient(mobileAutoJumpButton, Color3.fromRGB(245, 185, 60), Color3.fromRGB(105, 65, 20), 90)

refreshAutoJumpUI()
refreshAutoDashUI()

-- DRAG LOGIC
local DRAG_THRESHOLD, DRAG_SMOOTHING = 8, 0.42

local function makeSmoothDraggableButton(button, onTap)
    local activeInput, dragStart, startPos, targetPos, hasMoved
    hasMoved = false

    local function clampPos(x, y)
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local sz = button.AbsoluteSize
        return Vector2.new(
            math.clamp(x, 0, math.max(0, vp.X - sz.X)),
            math.clamp(y, 0, math.max(0, vp.Y - sz.Y))
        )
    end

    connect(button.InputBegan, function(inp)
        if inp.UserInputType ~= Enum.UserInputType.Touch
            and inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if activeInput then return end
        activeInput = inp
        dragStart = inp.Position
        startPos = Vector2.new(button.Position.X.Offset, button.Position.Y.Offset)
        targetPos = startPos
        hasMoved = false
    end)

    connect(UIS.InputChanged, function(inp)
        if not activeInput then return end
        local match = false
        if activeInput.UserInputType == Enum.UserInputType.Touch then
            match = inp == activeInput
        elseif activeInput.UserInputType == Enum.UserInputType.MouseButton1 then
            match = inp.UserInputType == Enum.UserInputType.MouseMovement
        end
        if not match then return end
        local d = inp.Position - dragStart
        if math.abs(d.X) >= DRAG_THRESHOLD or math.abs(d.Y) >= DRAG_THRESHOLD then
            hasMoved = true
        end
        if hasMoved then
            local desired = startPos + Vector2.new(d.X, d.Y)
            targetPos = clampPos(desired.X, desired.Y)
        end
    end)

    connect(RunService.RenderStepped, function()
        if not activeInput or not hasMoved or not targetPos or not button.Parent then return end
        local cur = Vector2.new(button.Position.X.Offset, button.Position.Y.Offset)
        local nxt = cur:Lerp(targetPos, DRAG_SMOOTHING)
        button.Position = UDim2.fromOffset(nxt.X, nxt.Y)
    end)

    connect(UIS.InputEnded, function(inp)
        if not activeInput then return end
        local match = false
        if activeInput.UserInputType == Enum.UserInputType.Touch then
            match = inp == activeInput
        elseif activeInput.UserInputType == Enum.UserInputType.MouseButton1 then
            match = inp.UserInputType == Enum.UserInputType.MouseButton1
        end
        if not match then return end
        local wasDragged = hasMoved
        if wasDragged and targetPos then
            button.Position = UDim2.fromOffset(targetPos.X, targetPos.Y)
        end
        activeInput = nil; dragStart = nil; startPos = nil; targetPos = nil; hasMoved = false
        if not wasDragged and not scriptClosed then onTap() end
    end)
end

makeSmoothDraggableButton(dashButton, dash)
makeSmoothDraggableButton(mobileFlyButton, toggleFly)
makeSmoothDraggableButton(mobileAutoDashButton, function()
    if not systemEnabled then return end
    autoDashEnabled = not autoDashEnabled
    autoDashLastAt = 0
    refreshAutoDashUI()
end)
makeSmoothDraggableButton(mobileAutoJumpButton, function()
    if not systemEnabled then return end
    autoJumpEnabled = not autoJumpEnabled
    lastAutoJumpAt = 0
    refreshAutoJumpUI()
end)

-- CLOSE
local function closeDashScript()
    if scriptClosed then return end
    scriptClosed = true; systemEnabled = false; dashEnabled = false
    walkSpeedBypassEnabled = false
    stopFly()
    if stopHeadsit then stopHeadsit() end
    infinityJumpEnabled = false
    if resetAutoGround then resetAutoGround() end
    restoreNoClip()
    Workspace.Gravity = ORIGINAL_GRAVITY
    if humanoid and humanoid.Parent then humanoid.WalkSpeed = ORIGINAL_WALK_SPEED end
    canDash, isDashing, isHovering = false, false, false
    if activeDashLV then activeDashLV:Destroy(); activeDashLV = nil end
    if activeHoverLV then activeHoverLV:Destroy(); activeHoverLV = nil end
    if dashAttachment then dashAttachment:Destroy(); dashAttachment = nil end
    if scrollTween then scrollTween:Cancel(); scrollTween = nil end
    for _, c in ipairs(connections) do
        if c.Connected then c:Disconnect() end
    end
    table.clear(connections)
    if screenGui and screenGui.Parent then screenGui:Destroy() end
    -- A loader/executor may not provide a `script` Instance; never index nil here.
    if runningScript and runningScript.Parent then
        pcall(function() runningScript:Destroy() end)
    end
end

connect(exitButton.MouseButton1Click, closeDashScript)

--========================================================
-- END
--========================================================