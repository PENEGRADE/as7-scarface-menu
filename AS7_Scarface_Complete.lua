-- AS7 SCARFACE | Complete client menu (v3)
-- Menu + floating buttons + HUD in one LocalScript, for your own experience.
-- Auto Grab needs AS7AutoGrab_Server.lua (ServerScriptService) and a Workspace.Collectibles folder.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function getAutoGrabEvent()
    local event = ReplicatedStorage:FindFirstChild("AS7AutoGrab")
    if event and event:IsA("RemoteEvent") then
        return event
    end
    return nil
end

-- Remove any previous copy (its Destroying handler disconnects its listeners)
local old = playerGui:FindFirstChild("AS7_SCARFACE")
if old then old:Destroy() end

----------------------------------------------------------------------
-- Themes + binding registry (everything accent-colored registers here)
----------------------------------------------------------------------
local THEMES = {
    ["SCARFACE"] = {
        accent = Color3.fromRGB(190, 35, 48),
        dark = Color3.fromRGB(75, 19, 27),
        bg = Color3.fromRGB(12, 12, 16),
    },
    ["MIAMI GOLD"] = {
        accent = Color3.fromRGB(224, 169, 102),
        dark = Color3.fromRGB(84, 58, 28),
        bg = Color3.fromRGB(17, 15, 17),
    },
    ["NIGHT"] = {
        accent = Color3.fromRGB(160, 110, 190),
        dark = Color3.fromRGB(52, 34, 70),
        bg = Color3.fromRGB(13, 12, 19),
    },
}
local theme = THEMES["SCARFACE"]

local PANEL = Color3.fromRGB(20, 19, 23)
local PANEL_2 = Color3.fromRGB(31, 29, 34)
local WHITE = Color3.fromRGB(245, 239, 232)
local MUTED = Color3.fromRGB(163, 155, 151)

local bindings = {}   -- {instance, property, themeKey}
local refreshers = {} -- functions re-run when the theme changes

local function tween(object, props, duration, style)
    TweenService:Create(
        object,
        TweenInfo.new(duration or 0.15, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        props
    ):Play()
end

local function bind(object, property, key)
    object[property] = theme[key]
    table.insert(bindings, {object, property, key})
    return object
end

local function applyTheme(name)
    local newTheme = THEMES[name]
    if not newTheme then return end
    theme = newTheme
    for _, entry in ipairs(bindings) do
        local object, property, key = entry[1], entry[2], entry[3]
        if object.Parent then tween(object, {[property] = theme[key]}, 0.25) end
    end
    for _, refresh in ipairs(refreshers) do refresh() end
end

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local connections = {}
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function make(className, props, parent)
    local object = Instance.new(className)
    if object:IsA("GuiObject") then object.BorderSizePixel = 0 end
    for key, value in pairs(props or {}) do object[key] = value end
    object.Parent = parent
    return object
end

local function corner(object, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, object)
end

local function outline(object, key, thickness)
    local stroke = make("UIStroke", {Thickness = thickness or 1, Transparency = 0.2}, object)
    return bind(stroke, "Color", key)
end

-- Smooth press-in / release on any button
local function pressable(button, pressedScale)
    local scaler = make("UIScale", {Scale = 1}, button)
    connect(button.MouseButton1Down, function() tween(scaler, {Scale = pressedScale or 0.94}, 0.08) end)
    connect(button.MouseButton1Up, function() tween(scaler, {Scale = 1}, 0.12) end)
    connect(button.MouseLeave, function() tween(scaler, {Scale = 1}, 0.12) end)
end

local function isPointer(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

----------------------------------------------------------------------
-- Root GUI
----------------------------------------------------------------------
local gui = make("ScreenGui", {
    Name = "AS7_SCARFACE",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
}, playerGui)

gui.Destroying:Connect(function()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
end)

local statusHud -- forward declarations
local hudToggle
local mini

local main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 24, 0.5, 0),
    Size = UDim2.fromOffset(390, 650),
    ClipsDescendants = true,
}, gui)
bind(main, "BackgroundColor3", "bg")
corner(main, 18)
outline(main, "accent", 2)

-- Scale = min(auto-fit, user choice) * open/close pop animation
local uiScale = make("UIScale", {Scale = 1}, main)
local pop = make("NumberValue", {Value = 1}, gui)
local autoFit, userScale = 1, 1
local function applyScale()
    uiScale.Scale = math.min(autoFit, userScale) * pop.Value
end
connect(pop.Changed, applyScale)

local camera = workspace.CurrentCamera
local function updateAutoFit()
    local view = camera and camera.ViewportSize or Vector2.new(1200, 800)
    autoFit = math.clamp(math.min((view.X - 25) / 390, (view.Y - 25) / 650), 0.4, 1.1)
    applyScale()
end
updateAutoFit()
if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), updateAutoFit) end

-- Animated open / close
local menuToken = 0
local function setMenu(open, useMini)
    menuToken += 1
    local token = menuToken
    if mini then mini.Visible = (not open) and (useMini == true) end
    if open then
        main.Visible = true
        pop.Value = 0.9
        tween(pop, {Value = 1}, 0.2, Enum.EasingStyle.Back)
    else
        tween(pop, {Value = 0.9}, 0.15)
        task.delay(0.16, function()
            if menuToken == token and main.Parent then main.Visible = false end
        end)
    end
end

----------------------------------------------------------------------
-- Header
----------------------------------------------------------------------
local header = make("Frame", {
    Position = UDim2.fromOffset(10, 10),
    Size = UDim2.new(1, -20, 0, 105),
    BackgroundColor3 = PANEL,
}, main)
corner(header, 13)
outline(header, "dark", 1)

local badge = make("TextLabel", {
    Position = UDim2.fromOffset(14, 9),
    Size = UDim2.fromOffset(132, 21),
    Text = "MIAMI  •  DUELS",
    TextColor3 = WHITE,
    TextSize = 10,
    Font = Enum.Font.GothamBold,
}, header)
bind(badge, "BackgroundColor3", "dark")

bind(make("TextLabel", {
    Position = UDim2.fromOffset(14, 29),
    Size = UDim2.fromOffset(250, 48),
    BackgroundTransparency = 1,
    Text = "AS7",
    TextSize = 40,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header), "TextColor3", "accent")

make("TextLabel", {
    Position = UDim2.fromOffset(17, 73),
    Size = UDim2.fromOffset(220, 18),
    BackgroundTransparency = 1,
    Text = "SCARFACE EDITION  /  V3",
    TextColor3 = MUTED,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local closeButton = make("TextButton", {
    Position = UDim2.new(1, -42, 0, 10),
    Size = UDim2.fromOffset(30, 30),
    Text = "×",
    TextColor3 = WHITE,
    TextSize = 21,
    Font = Enum.Font.GothamBold,
}, header)
bind(closeButton, "BackgroundColor3", "dark")
corner(closeButton, 8)
pressable(closeButton)

local minimizeButton = make("TextButton", {
    Position = UDim2.new(1, -79, 0, 10),
    Size = UDim2.fromOffset(30, 30),
    BackgroundColor3 = PANEL_2,
    Text = "−",
    TextColor3 = WHITE,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
}, header)
corner(minimizeButton, 8)
pressable(minimizeButton)

-- Drag window by the header
local dragging, dragInput, dragStart, startPosition = false, nil, nil, nil
connect(header.InputBegan, function(input)
    if isPointer(input) then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
connect(header.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
connect(UserInputService.InputChanged, function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

mini = make("TextButton", {
    Position = UDim2.new(0, 18, 0.5, -23),
    Size = UDim2.fromOffset(82, 46),
    Text = "AS7",
    TextSize = 22,
    Font = Enum.Font.GothamBlack,
    Visible = false,
}, gui)
bind(mini, "BackgroundColor3", "bg")
bind(mini, "TextColor3", "accent")
corner(mini, 10)
outline(mini, "accent", 2)
pressable(mini)

connect(minimizeButton.MouseButton1Click, function() setMenu(false, true) end)
connect(mini.MouseButton1Click, function() setMenu(true) end)
connect(closeButton.MouseButton1Click, function()
    local event = getAutoGrabEvent()
    if event then event:FireServer(false) end
    gui:Destroy()
end)

----------------------------------------------------------------------
-- Page title + content region
----------------------------------------------------------------------
local pageTitle = bind(make("TextLabel", {
    Position = UDim2.fromOffset(14, 125),
    Size = UDim2.new(1, -28, 0, 28),
    BackgroundTransparency = 1,
    Text = "01  /  HOME",
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, main), "TextColor3", "accent")

local content = make("Frame", {
    Position = UDim2.fromOffset(12, 160),
    Size = UDim2.new(1, -24, 1, -246),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
}, main)

local pages = {}
local pageOrder = {"HOME", "MOVE", "COMBAT", "GRAB", "STYLE"}
for _, name in ipairs(pageOrder) do
    local page = make("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, content)
    bind(page, "ScrollBarImageColor3", "accent")
    make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    make("UIPadding", {PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 5)}, page)
    pages[name] = page
end

----------------------------------------------------------------------
-- Row builders
----------------------------------------------------------------------
local function addSection(page, text)
    return bind(make("TextLabel", {
        Size = UDim2.new(1, -4, 0, 26),
        BackgroundTransparency = 1,
        Text = "—  " .. text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, page), "TextColor3", "accent")
end

local function addRow(page, title)
    local row = make("Frame", {
        Size = UDim2.new(1, -4, 0, 53),
        BackgroundColor3 = PANEL,
    }, page)
    corner(row, 10)
    outline(row, "dark", 1)
    make("TextLabel", {
        Position = UDim2.fromOffset(13, 0),
        Size = UDim2.new(0.57, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = WHITE,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    return row
end

local function addInfo(page, title, initialValue)
    local row = addRow(page, title)
    return bind(make("TextLabel", {
        Position = UDim2.new(0.60, 0, 0, 0),
        Size = UDim2.new(0.35, -8, 1, 0),
        BackgroundTransparency = 1,
        Text = tostring(initialValue),
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row), "TextColor3", "accent")
end

local function addButton(page, title, buttonText, callback)
    local row = addRow(page, title)
    local button = make("TextButton", {
        Position = UDim2.new(1, -111, 0.5, -16),
        Size = UDim2.fromOffset(98, 32),
        Text = buttonText,
        TextColor3 = WHITE,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
    }, row)
    bind(button, "BackgroundColor3", "dark")
    corner(button, 7)
    pressable(button)
    connect(button.MouseButton1Click, callback)
    return button
end

local function addToggle(page, title, defaultValue, callback)
    local row = addRow(page, title)
    local enabled = defaultValue == true
    local button = make("TextButton", {
        Position = UDim2.new(1, -77, 0.5, -14),
        Size = UDim2.fromOffset(64, 28),
        Text = "OFF",
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
    }, row)
    corner(button, 8)
    pressable(button)
    local function refresh()
        button.Text = enabled and "ON" or "OFF"
        tween(button, {
            BackgroundColor3 = enabled and theme.dark or PANEL_2,
            TextColor3 = enabled and WHITE or MUTED,
        }, 0.15)
    end
    table.insert(refreshers, refresh)
    connect(button.MouseButton1Click, function()
        enabled = not enabled
        refresh()
        if callback then callback(enabled) end
    end)
    refresh()
    return {
        Get = function() return enabled end,
        Set = function(value)
            enabled = value == true
            refresh()
            if callback then callback(enabled) end
        end,
    }
end

local function addStepper(page, title, initial, minValue, maxValue, step, callback)
    local row = addRow(page, title)
    local value = initial
    local valueLabel = bind(make("TextLabel", {
        Position = UDim2.new(1, -72, 0, 0),
        Size = UDim2.fromOffset(34, 53),
        BackgroundTransparency = 1,
        Text = tostring(value),
        TextSize = 12,
        Font = Enum.Font.GothamBold,
    }, row), "TextColor3", "accent")
    local function setValue(v)
        value = math.clamp(v, minValue, maxValue)
        valueLabel.Text = tostring(value)
        if callback then callback(value) end
    end
    local function stepButton(text, xOffset)
        local button = make("TextButton", {
            Position = UDim2.new(1, xOffset, 0.5, -12),
            Size = UDim2.fromOffset(23, 24),
            BackgroundColor3 = PANEL_2,
            Text = text,
            TextColor3 = WHITE,
            TextSize = 16,
            Font = Enum.Font.GothamBold,
            AutoButtonColor = false,
        }, row)
        corner(button, 5)
        pressable(button, 0.88)
        return button
    end
    local minus = stepButton("−", -108)
    local plus = stepButton("+", -31)
    connect(minus.MouseButton1Click, function() setValue(value - step) end)
    connect(plus.MouseButton1Click, function() setValue(value + step) end)
end

----------------------------------------------------------------------
-- Side movement (shared by the MOVE page and the floating buttons)
----------------------------------------------------------------------
local movementBusy = false
local function sideStep(direction)
    if movementBusy then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not (humanoid and root and humanoid.Health > 0) then return end

    movementBusy = true
    local cam = workspace.CurrentCamera
    local right = cam and cam.CFrame.RightVector or root.CFrame.RightVector
    right = Vector3.new(right.X, 0, right.Z)
    if right.Magnitude > 0 then
        humanoid:MoveTo(root.Position + right.Unit * direction * 8)
    end
    task.delay(0.8, function() movementBusy = false end)
end

----------------------------------------------------------------------
-- Floating buttons (tap = action, drag = move)
----------------------------------------------------------------------
local floatingButtons = {}

local function floatButton(text, position, size, action)
    local button = make("TextButton", {
        Position = position,
        Size = size,
        Text = text,
        TextColor3 = WHITE,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
    }, gui)
    bind(button, "BackgroundColor3", "dark")
    corner(button, 12)
    outline(button, "accent", 1.5)
    pressable(button, 0.92)
    table.insert(floatingButtons, button)

    local activeInput, startPointer, startPos, moved
    connect(button.InputBegan, function(input)
        if not isPointer(input) then return end
        activeInput = input
        startPointer = input.Position
        startPos = button.Position
        moved = false
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                if activeInput == input and not moved then action(button) end
                activeInput = nil
            end
        end)
    end)
    connect(UserInputService.InputChanged, function(input)
        if not activeInput then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = input.Position - startPointer
        if delta.Magnitude > 6 then moved = true end
        if moved then
            button.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
    return button
end

----------------------------------------------------------------------
-- HOME
----------------------------------------------------------------------
addSection(pages.HOME, "SESSION OVERVIEW")
local wins, losses = 0, 0
local winsLabel = addInfo(pages.HOME, "Wins", wins)
local lossesLabel = addInfo(pages.HOME, "Losses", losses)
local brainrotLabel = addInfo(pages.HOME, "Brainrots collected", 0)
addButton(pages.HOME, "Record a win", "+ WIN", function() wins += 1; winsLabel.Text = tostring(wins) end)
addButton(pages.HOME, "Record a loss", "+ LOSS", function() losses += 1; lossesLabel.Text = tostring(losses) end)
addButton(pages.HOME, "Reset match stats", "RESET", function()
    wins, losses = 0, 0
    winsLabel.Text, lossesLabel.Text = "0", "0"
end)

----------------------------------------------------------------------
-- MOVE
----------------------------------------------------------------------
addSection(pages.MOVE, "ONE-TAP MOVEMENT")
addButton(pages.MOVE, "Move one step left", "AUTO LEFT", function() sideStep(-1) end)
addButton(pages.MOVE, "Move one step right", "AUTO RIGHT", function() sideStep(1) end)
local speedLabel = addInfo(pages.MOVE, "Current walk speed", "0")
hudToggle = addToggle(pages.MOVE, "Show status HUD", true, function(value)
    if statusHud then statusHud.Visible = value end
end)
addToggle(pages.MOVE, "Floating buttons", true, function(value)
    for _, button in ipairs(floatingButtons) do button.Visible = value end
end)

----------------------------------------------------------------------
-- COMBAT (countdown)
----------------------------------------------------------------------
addSection(pages.COMBAT, "DUEL COUNTDOWN")
local remaining = 60
local timerRunning = false
local runId = 0 -- invalidates older timer loops so only one ever runs
local timerLabel = addInfo(pages.COMBAT, "Time remaining", "01:00")

local function renderTimer()
    timerLabel.Text = string.format("%02d:%02d", math.floor(remaining / 60), remaining % 60)
end

local function stopTimer()
    timerRunning = false
    runId += 1
end

local function flashTimer()
    task.spawn(function()
        for i = 1, 6 do
            if not gui.Parent then return end
            timerLabel.TextColor3 = (i % 2 == 1) and WHITE or theme.accent
            task.wait(0.25)
        end
        if gui.Parent then timerLabel.TextColor3 = theme.accent end
    end)
end

addButton(pages.COMBAT, "Start countdown", "START", function()
    if timerRunning or remaining <= 0 then return end
    timerRunning = true
    runId += 1
    local myId = runId
    task.spawn(function()
        while timerRunning and runId == myId and remaining > 0 and gui.Parent do
            task.wait(1)
            if timerRunning and runId == myId then
                remaining -= 1
                renderTimer()
            end
        end
        if runId == myId then
            timerRunning = false
            if remaining == 0 and gui.Parent then flashTimer() end
        end
    end)
end)
addButton(pages.COMBAT, "Pause countdown", "PAUSE", stopTimer)
addButton(pages.COMBAT, "Reset to one minute", "RESET", function()
    stopTimer()
    remaining = 60
    renderTimer()
end)
addStepper(pages.COMBAT, "Set timer seconds", 60, 0, 300, 5, function(value)
    stopTimer()
    remaining = value
    renderTimer()
end)

----------------------------------------------------------------------
-- GRAB (needs your own server handler)
----------------------------------------------------------------------
addSection(pages.GRAB, "COLLECTION")
local serverLabel = addInfo(pages.GRAB, "Server link", getAutoGrabEvent() and "Connected" or "Not installed")
local grabState
local suppressGrabCallback = false
grabState = addToggle(pages.GRAB, "AUTO GRAB NEARBY", false, function(enabled)
    if suppressGrabCallback then return end
    local event = getAutoGrabEvent()

    if not enabled then
        if event then event:FireServer(false) end
        return
    end

    if not event then
        serverLabel.Text = "Not installed"
        warn("AS7: Auto Grab needs the AS7AutoGrab RemoteEvent and AS7AutoGrab_Server.lua in your own experience.")
        suppressGrabCallback = true
        grabState.Set(false)
        suppressGrabCallback = false
        return
    end

    serverLabel.Text = "Connected"
    event:FireServer(true)
end)
addInfo(pages.GRAB, "Collection range", "12 studs")
addInfo(pages.GRAB, "Pickup method", "Server checked")
addButton(pages.GRAB, "Turn Auto Grab off", "STOP", function() grabState.Set(false) end)

----------------------------------------------------------------------
-- STYLE
----------------------------------------------------------------------
addSection(pages.STYLE, "SCARFACE THEMES")
addButton(pages.STYLE, "Red and black theme", "SCARFACE", function() applyTheme("SCARFACE") end)
addButton(pages.STYLE, "Gold Miami theme", "GOLD", function() applyTheme("MIAMI GOLD") end)
addButton(pages.STYLE, "Dark purple theme", "NIGHT", function() applyTheme("NIGHT") end)
addStepper(pages.STYLE, "Menu scale percent", 100, 55, 110, 5, function(value)
    userScale = value / 100
    applyScale()
end)

----------------------------------------------------------------------
-- Bottom navigation (with slide-in page transitions)
----------------------------------------------------------------------
local footer = make("Frame", {
    Position = UDim2.new(0, 10, 1, -76),
    Size = UDim2.new(1, -20, 0, 64),
    BackgroundColor3 = PANEL,
}, main)
corner(footer, 12)
outline(footer, "dark", 1)

local navButtons = {}
local currentPage = nil

local function refreshNav()
    for i, button in ipairs(navButtons) do
        tween(button, {
            BackgroundColor3 = (pageOrder[i] == currentPage) and theme.dark or PANEL_2,
        }, 0.15)
    end
end
table.insert(refreshers, refreshNav)

local function showPage(name)
    if currentPage == name then return end
    currentPage = name
    for pageName, page in pairs(pages) do
        if pageName ~= name then page.Visible = false end
    end
    local target = pages[name]
    target.Position = UDim2.fromOffset(0, 14)
    target.Visible = true
    tween(target, {Position = UDim2.fromOffset(0, 0)}, 0.2)

    local index = table.find(pageOrder, name) or 1
    pageTitle.Text = string.format("%02d  /  %s", index, name)
    refreshNav()
end

for i, name in ipairs(pageOrder) do
    local button = make("TextButton", {
        Position = UDim2.new((i - 1) * 0.2, 3, 0, 7),
        Size = UDim2.new(0.2, -6, 1, -14),
        BackgroundColor3 = PANEL_2,
        Text = name,
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
    }, footer)
    bind(button, "TextColor3", "accent")
    corner(button, 8)
    pressable(button)
    table.insert(navButtons, button)
    connect(button.MouseButton1Click, function() showPage(name) end)
end
showPage("HOME")

----------------------------------------------------------------------
-- Status HUD
----------------------------------------------------------------------
statusHud = make("Frame", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -18, 0, 24),
    Size = UDim2.fromOffset(210, 78),
    BackgroundColor3 = PANEL,
}, gui)
corner(statusHud, 12)
outline(statusHud, "accent", 1)
bind(make("TextLabel", {
    Position = UDim2.fromOffset(12, 7),
    Size = UDim2.new(1, -24, 0, 23),
    BackgroundTransparency = 1,
    Text = "AS7  /  SCARFACE",
    TextSize = 12,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
}, statusHud), "TextColor3", "accent")
local hudReadout = make("TextLabel", {
    Position = UDim2.fromOffset(12, 34),
    Size = UDim2.new(1, -24, 0, 25),
    BackgroundTransparency = 1,
    Text = "READY  |  SPD: 0",
    TextColor3 = MUTED,
    TextSize = 10,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, statusHud)

----------------------------------------------------------------------
-- Floating button set (right side, under the HUD)
----------------------------------------------------------------------
floatButton("AUTO LEFT", UDim2.new(1, -200, 0.55, 0), UDim2.fromOffset(88, 52), function() sideStep(-1) end)
floatButton("AUTO RIGHT", UDim2.new(1, -100, 0.55, 0), UDim2.fromOffset(88, 52), function() sideStep(1) end)
floatButton("HUD", UDim2.new(1, -200, 0.55, 64), UDim2.fromOffset(88, 40), function()
    hudToggle.Set(not hudToggle.Get())
end)
floatButton("MENU", UDim2.new(1, -100, 0.55, 64), UDim2.fromOffset(88, 40), function()
    setMenu(not main.Visible)
end)

----------------------------------------------------------------------
-- Leaderstats hookup (waits with a timeout, handles late creation)
----------------------------------------------------------------------
task.spawn(function()
    local leaderstats = player:WaitForChild("leaderstats", 10)
    local brainrots = leaderstats and leaderstats:WaitForChild("Brainrots", 10)
    if brainrots and brainrots:IsA("ValueBase") then
        brainrotLabel.Text = tostring(brainrots.Value)
        connect(brainrots:GetPropertyChangedSignal("Value"), function()
            brainrotLabel.Text = tostring(brainrots.Value)
        end)
    end
end)

----------------------------------------------------------------------
-- Status readout
----------------------------------------------------------------------
local frames = 0
connect(RunService.RenderStepped, function() frames += 1 end)
task.spawn(function()
    while gui.Parent do
        task.wait(1)
        local fps = frames
        frames = 0
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local speed = humanoid and math.floor(humanoid.WalkSpeed * 10) / 10 or 0
        speedLabel.Text = tostring(speed)
        hudReadout.Text = string.format("FPS: %d  |  SPD: %s", fps, tostring(speed))
    end
end)

----------------------------------------------------------------------
-- Hotkeys: RightShift toggles menu; 1-5 switch pages
----------------------------------------------------------------------
local hotkeys = {
    [Enum.KeyCode.One] = "HOME",
    [Enum.KeyCode.Two] = "MOVE",
    [Enum.KeyCode.Three] = "COMBAT",
    [Enum.KeyCode.Four] = "GRAB",
    [Enum.KeyCode.Five] = "STYLE",
}
connect(UserInputService.InputBegan, function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        setMenu(not main.Visible)
    elseif hotkeys[input.KeyCode] then
        showPage(hotkeys[input.KeyCode])
    end
end)

print("AS7 SCARFACE v3 loaded.")
