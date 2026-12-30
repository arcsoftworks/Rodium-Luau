-- Admin Panel + FoodHub, combined into one script on Rayfield Gen2
-- by Talha / PazeDev
-- Docs: https://docs.sirius.menu/rayfield-gen2/getting-started

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------

local Loops = {}       -- running loops, by name
local Connections = {} -- event connections, by name

local function getHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot(player)
    local char = (player or LocalPlayer).Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

-- Starts or stops a named loop. Each run gets its own token, so switching a
-- toggle off and on quickly can't leave two copies running.
local function setLoop(name, enabled, interval, step)
    local token = enabled and {} or nil
    Loops[name] = token
    if not token then return end

    task.spawn(function()
        while Loops[name] == token do
            step()
            task.wait(interval)
        end
    end)
end

local function disconnect(name)
    if Connections[name] then
        Connections[name]:Disconnect()
        Connections[name] = nil
    end
end

---------------------------------------------------------------------
-- Window
---------------------------------------------------------------------

local Window = Rayfield:CreateWindow({
    name = "Rodium",
    subtitle = "by 0neX",
    theme = "default",
    configuration = {
        autoSave = true,
        autoLoad = true,
        customFolder = "Admin Panel Files",
        fileName = "Admin Panel Settings",
    },
})

-- Toggles use forgetState = true so nothing switches itself on at launch.

---------------------------------------------------------------------
-- Player
---------------------------------------------------------------------

local PlayerTab = Window:CreateTab({ name = "Player", icon = "user" })
PlayerTab:CreateSection({ name = "Player Movement" })

local function setWalkSpeed(value)
    local hum = getHumanoid()
    if hum then hum.WalkSpeed = value end
end

local function setJumpPower(value)
    local hum = getHumanoid()
    if hum then
        hum.UseJumpPower = true
        hum.JumpPower = value
    end
end

local SpeedSlider = PlayerTab:CreateSlider({
    name = "WalkSpeed",
    range = { 16, 300 },
    increment = 1,
    value = 16,
    suffix = " studs/s",
    flag = "WalkSpeed",
    callback = setWalkSpeed,
})

local JumpSlider = PlayerTab:CreateSlider({
    name = "JumpPower",
    range = { 50, 500 },
    increment = 1,
    value = 50,
    suffix = " power",
    flag = "JumpPower",
    callback = setJumpPower,
})

-- Keep speed and jump after dying
Connections.Respawn = LocalPlayer.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid")
    task.wait(0.5)
    setWalkSpeed(SpeedSlider.value)
    setJumpPower(JumpSlider.value)
end)

PlayerTab:CreateToggle({
    name = "Infinite Jump",
    flag = "InfiniteJump",
    forgetState = true,
    callback = function(enabled)
        disconnect("InfiniteJump")
        if enabled then
            Connections.InfiniteJump = UserInputService.JumpRequest:Connect(function()
                local hum = getHumanoid()
                if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
            end)
        end
    end,
})

PlayerTab:CreateToggle({
    name = "Noclip",
    flag = "Noclip",
    forgetState = true,
    callback = function(enabled)
        disconnect("Noclip")
        if enabled then
            Connections.Noclip = RunService.Stepped:Connect(function()
                local char = LocalPlayer.Character
                if not char then return end
                for _, part in char:GetDescendants() do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end)
        end
    end,
})

---------------------------------------------------------------------
-- Visuals
---------------------------------------------------------------------

local VisualsTab = Window:CreateTab({ name = "Visuals", icon = "eye" })
VisualsTab:CreateSection({ name = "Rendering" })

local function setHighlights(enabled)
    for _, player in Players:GetPlayers() do
        if player ~= LocalPlayer and player.Character then
            local highlight = player.Character:FindFirstChild("PanelHighlight")
            if enabled and not highlight then
                highlight = Instance.new("Highlight")
                highlight.Name = "PanelHighlight"
                highlight.Parent = player.Character
            elseif not enabled and highlight then
                highlight:Destroy()
            end
        end
    end
end

VisualsTab:CreateToggle({
    name = "Player Highlights (ESP)",
    flag = "ESP",
    forgetState = true,
    callback = setHighlights,
})

VisualsTab:CreateButton({
    name = "Fullbright",
    callback = function()
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
    end,
})

---------------------------------------------------------------------
-- Combat
---------------------------------------------------------------------

local CombatTab = Window:CreateTab({ name = "Combat", icon = "sword" })
CombatTab:CreateSection({ name = "Fight Stuff" })

CombatTab:CreateToggle({
    name = "Triggerbot",
    flag = "Triggerbot",
    forgetState = true,
    callback = function(enabled)
        setLoop("Triggerbot", enabled, 0, function()
            local target = Mouse.Target
            local char = target and target.Parent
            if char and char:IsA("Accessory") then char = char.Parent end
            if not char then return end

            local player = Players:GetPlayerFromCharacter(char)
            if not player or player == LocalPlayer then return end
            -- Team check: does nothing in games without teams
            if player.Team == LocalPlayer.Team then return end

            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                mouse1press()
                task.wait(0.05)
                mouse1release()
            end
        end)
    end,
})

CombatTab:CreateButton({
    name = "God Mode",
    callback = function()
        local char = LocalPlayer.Character
        local hum = getHumanoid()
        if not hum then return end

        hum.Name = "1"
        local newHum = hum:Clone()
        newHum.Name = "Humanoid"
        newHum.Parent = char
        hum:Destroy()
        workspace.CurrentCamera.CameraSubject = newHum
    end,
})

---------------------------------------------------------------------
-- Teleport
---------------------------------------------------------------------

local TeleportTab = Window:CreateTab({ name = "Teleport", icon = "map-pin" })
TeleportTab:CreateSection({ name = "Players" })

local SelectedPlayer = nil

local PlayerDropdown = TeleportTab:CreateDropdown({
    name = "Select Player",
    options = {},
    forgetState = true,
    flag = "SelectedPlayer",
    callback = function(name)
        SelectedPlayer = name
    end,
})

local function refreshPlayers(leaving)
    local names = {}
    for _, player in Players:GetPlayers() do
        if player ~= LocalPlayer and player ~= leaving then
            table.insert(names, player.Name)
        end
    end
    PlayerDropdown:Refresh(names)
end

refreshPlayers()
Connections.PlayerAdded = Players.PlayerAdded:Connect(function() refreshPlayers() end)
Connections.PlayerRemoving = Players.PlayerRemoving:Connect(refreshPlayers)

local function getSelectedRoot()
    local player = SelectedPlayer and Players:FindFirstChild(SelectedPlayer)
    return player and getRoot(player)
end

TeleportTab:CreateButton({
    name = "Teleport to Player",
    callback = function()
        local root, targetRoot = getRoot(), getSelectedRoot()
        if root and targetRoot then root.CFrame = targetRoot.CFrame end
    end,
})

TeleportTab:CreateButton({
    name = "Teleport Selected to Me",
    callback = function()
        local root, targetRoot = getRoot(), getSelectedRoot()
        if root and targetRoot then
            targetRoot.CFrame = root.CFrame * CFrame.new(0, 0, -3)
        end
    end,
})

TeleportTab:CreateButton({
    name = "Bring All Players",
    callback = function()
        local root = getRoot()
        if not root then return end
        for _, player in Players:GetPlayers() do
            local targetRoot = player ~= LocalPlayer and getRoot(player)
            if targetRoot then
                targetRoot.CFrame = root.CFrame * CFrame.new(0, 0, -3)
            end
        end
    end,
})

TeleportTab:CreateSection({ name = "Waypoints" })

local Waypoints = {}
local WaypointName = ""
local SelectedWaypoint = nil
local WaypointDropdown

TeleportTab:CreateInput({
    name = "Waypoint Name",
    placeholder = "Enter name (e.g. Home)",
    forgetState = true,
    flag = "WaypointName",
    callback = function(text)
        WaypointName = text
    end,
})

TeleportTab:CreateButton({
    name = "Save Current Location",
    callback = function()
        local root = getRoot()
        if not root or WaypointName == "" then return end

        local isNew = Waypoints[WaypointName] == nil
        Waypoints[WaypointName] = root.CFrame
        if isNew then WaypointDropdown:Add(WaypointName) end

        Window:Notify({
            title = "Location Saved!",
            content = "Saved: " .. WaypointName,
            duration = 3,
            icon = "map-pin",
        })
    end,
})

WaypointDropdown = TeleportTab:CreateDropdown({
    name = "Select Waypoint",
    options = {},
    forgetState = true,
    flag = "SelectedWaypoint",
    callback = function(name)
        SelectedWaypoint = name
    end,
})

TeleportTab:CreateButton({
    name = "Teleport to Selected Waypoint",
    callback = function()
        local cframe = SelectedWaypoint and Waypoints[SelectedWaypoint]
        if not cframe then
            Window:Notify({
                title = "Error",
                content = "Please select a valid waypoint first.",
                duration = 3,
            })
            return
        end
        local root = getRoot()
        if root then root.CFrame = cframe end
    end,
})

TeleportTab:CreateButton({
    name = "Spawn Location",
    callback = function()
        local root = getRoot()
        local spawnPoint = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
        if root and spawnPoint then
            root.CFrame = spawnPoint.CFrame * CFrame.new(0, 5, 0)
        end
    end,
})

---------------------------------------------------------------------
-- Misc
---------------------------------------------------------------------

local MiscTab = Window:CreateTab({ name = "Misc", icon = "layout-dashboard" })
MiscTab:CreateSection({ name = "Main" })

MiscTab:CreateToggle({
    name = "Bring All NPCs",
    flag = "BringNPCs",
    forgetState = true,
    callback = function(enabled)
        setLoop("BringNPCs", enabled, 0.1, function()
            local root = getRoot()
            if not root then return end
            for _, model in workspace:GetDescendants() do
                if model:IsA("Model")
                    and model:FindFirstChildOfClass("Humanoid")
                    and not Players:GetPlayerFromCharacter(model)
                then
                    local npcRoot = model:FindFirstChild("HumanoidRootPart")
                    if npcRoot then
                        npcRoot.CFrame = root.CFrame * CFrame.new(0, 0, -5)
                    end
                end
            end
        end)
    end,
})

MiscTab:CreateToggle({
    name = "Auto-Clicker Macro",
    flag = "AutoClicker",
    forgetState = true,
    callback = function(enabled)
        setLoop("AutoClicker", enabled, 0.1, function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendMouseButtonEvent(0, 0, 0, true, game, 0)
            task.wait(0.01)
            vim:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)
    end,
})

---------------------------------------------------------------------
-- Fun thingies
---------------------------------------------------------------------

local GoofyTab = Window:CreateTab({ name = "Fun thingies", icon = "party-popper" })
GoofyTab:CreateSection({ name = "Fun Stuff to mess with" })

GoofyTab:CreateToggle({
    name = "Boinggg",
    flag = "GoofyJump",
    forgetState = true,
    callback = function(enabled)
        setLoop("GoofyJump", enabled, 0.01, function()
            local hum = getHumanoid()
            if hum then hum.Jump = true end
        end)
    end,
})

GoofyTab:CreateSlider({
    name = "Flying santa into earth",
    range = { 0, 196 },
    increment = 1,
    value = 196,
    suffix = " gravity",
    flag = "Gravity",
    forgetState = true,
    callback = function(value)
        workspace.Gravity = value
    end,
})

local function setSpin(enabled)
    local root = getRoot()
    if not root then return end

    local old = root:FindFirstChild("GoofySpin")
    if old then old:Destroy() end

    if enabled then
        local spin = Instance.new("AngularVelocity")
        spin.Name = "GoofySpin"
        spin.MaxTorque = math.huge
        spin.AngularVelocity = Vector3.new(0, 50, 0) -- Adjust 50 for speed
        spin.Attachment0 = root:FindFirstChildOfClass("Attachment") or Instance.new("Attachment", root)
        spin.Parent = root
    end
end

GoofyTab:CreateToggle({
    name = "HELLICOPTEAR HELLICOPTEAR",
    flag = "GoofySpin",
    forgetState = true,
    callback = setSpin,
})

GoofyTab:CreateButton({
    name = "Mr bombastic bombo fantastic",
    callback = function()
        local color = Instance.new("ColorCorrectionEffect")
        color.Saturation = 5
        color.Contrast = 2
        color.Brightness = 1
        color.Parent = Lighting

        local bloom = Instance.new("BloomEffect")
        bloom.Intensity = 10
        bloom.Parent = Lighting

        Window:Notify({
            title = "EYES BLEEDING?",
            content = "You've successfully deep-fried your GPU.",
            duration = 5,
            icon = "flame",
        })
    end,
})

GoofyTab:CreateButton({
    name = "imagine falling couldnt be me",
    callback = function()
        local hum = getHumanoid()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Physics) end
    end,
})

---------------------------------------------------------------------
-- Utility
---------------------------------------------------------------------

local UtilTab = Window:CreateTab({ name = "Utility", icon = "settings" })
UtilTab:CreateSection({ name = "Interface Management" })

UtilTab:CreateKeybind({
    name = "Toggle UI",
    value = Enum.KeyCode.RightShift,
    flag = "ToggleUI",
    callback = function()
        Window:ToggleHide()
    end,
})

UtilTab:CreateButton({
    name = "Unload UI",
    callback = function()
        -- Stop everything first so nothing keeps running without a menu
        table.clear(Loops)
        for _, connection in Connections do
            connection:Disconnect()
        end
        table.clear(Connections)
        setHighlights(false)
        setSpin(false)
        Window:Unload()
    end,
})
