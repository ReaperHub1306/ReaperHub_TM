
-- ==========================================
-- REAPERHUB - CUSTOM SKILL BUTTONS MODULE
-- HIGH SPEED PVP VERSION
-- AUTO TROLL SWITCH + AUTO RESPAWN
-- ==========================================

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- 1. CLEANUP OLD MODULE
-- ==========================================

if _G.ReaperHubSkillCleanup then
    pcall(_G.ReaperHubSkillCleanup)
end

local Connections = {}
local BuildConnections = {}
local activeButtons = {}

local ScreenGui

local function Connect(signal, callback, list)
    local connection = signal:Connect(callback)
    table.insert(list or Connections, connection)
    return connection
end

local function DisconnectList(list)
    for _, connection in ipairs(list) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    table.clear(list)
end

local function Cleanup()
    DisconnectList(BuildConnections)
    DisconnectList(Connections)

    table.clear(activeButtons)

    if ScreenGui then
        ScreenGui:Destroy()
        ScreenGui = nil
    end

    activeDrag = nil
end

_G.ReaperHubSkillCleanup = Cleanup

if CoreGui:FindFirstChild("ReaperHub_SkillButtons") then
    CoreGui.ReaperHub_SkillButtons:Destroy()
end

local Config = _G.ReaperHubConfig

if not Config or not Config.SkillButtonsActive then
    return
end

Config.SkillButtons = Config.SkillButtons or {}

-- ==========================================
-- 2. SCREEN GUI
-- ==========================================

ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ReaperHub_SkillButtons"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = CoreGui

-- ==========================================
-- 3. CURRENT TROLL
-- ==========================================

local function GetCurrentTroll()
    local success, trollName = pcall(function()
        return LocalPlayer
            :WaitForChild("trollge_data", 3)
            :WaitForChild("troll_stand", 3).Value
    end)

    if success and trollName ~= nil and tostring(trollName) ~= "" then
        return tostring(trollName)
    end

    return "Default"
end

local currentTroll = GetCurrentTroll()

local function GetTrollConfig()
    Config.SkillButtons = Config.SkillButtons or {}

    local trollConfig = Config.SkillButtons[currentTroll]

    if type(trollConfig) ~= "table" then
        trollConfig = {}
        Config.SkillButtons[currentTroll] = trollConfig
    end

    return trollConfig
end

-- ==========================================
-- 4. TOOL HELPERS
-- ==========================================

local function GetBackpack()
    return LocalPlayer:FindFirstChildOfClass("Backpack")
        or LocalPlayer:FindFirstChild("Backpack")
end

local function IsValidTool(tool)
    if not tool or not tool:IsA("Tool") then
        return false
    end

    local character = LocalPlayer.Character
    local backpack = GetBackpack()

    return tool.Parent == character
        or tool.Parent == backpack
end

local function FindSkillTool(toolName)
    if not toolName or toolName == "" then
        return nil
    end

    local character = LocalPlayer.Character
    local backpack = GetBackpack()

    if character then
        for _, item in ipairs(character:GetChildren()) do
            if item:IsA("Tool") and item.Name == toolName then
                return item
            end
        end
    end

    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") and item.Name == toolName then
                return item
            end
        end
    end

    return nil
end

local function IsNumberName(name)
    return typeof(name) == "string"
        and name:match("^%d+$") ~= nil
end

local function GetDisplayText(data, tool, index)
    -- Numeric Tool name = current cooldown display.
    if tool and IsNumberName(tool.Name) then
        return tool.Name
    end

    if data.displayText and data.displayText ~= "" then
        return tostring(data.displayText)
    end

    if data.tool and data.tool ~= "" then
        return string.sub(data.tool, 1, 4)
    end

    return "S" .. index
end

-- ==========================================
-- 5. BUTTON DRAG SYSTEM
-- ==========================================

local activeDrag = nil

Connect(UserInputService.InputChanged, function(input)
    if not activeDrag or not _G.ReaperHub_MoveMode then
        return
    end

    if input.UserInputType ~= Enum.UserInputType.Touch
        and input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end

    local button = activeDrag.button

    if not button or not button.Parent then
        activeDrag = nil
        return
    end

    local delta = input.Position - activeDrag.dragStart
    local parentSize = ScreenGui.AbsoluteSize

    if parentSize.X <= 0 or parentSize.Y <= 0 then
        return
    end

    local startPos = activeDrag.startPos

    local maxX = math.max(
        0,
        1 - button.AbsoluteSize.X / parentSize.X
    )

    local maxY = math.max(
        0,
        1 - button.AbsoluteSize.Y / parentSize.Y
    )

    local newX = math.clamp(
        (
            startPos.X.Scale * parentSize.X
            + startPos.X.Offset
            + delta.X
        ) / parentSize.X,
        0,
        maxX
    )

    local newY = math.clamp(
        (
            startPos.Y.Scale * parentSize.Y
            + startPos.Y.Offset
            + delta.Y
        ) / parentSize.Y,
        0,
        maxY
    )

    button.Position = UDim2.new(newX, 0, newY, 0)
end)

Connect(UserInputService.InputEnded, function(input)
    if not activeDrag then
        return
    end

    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then

        local drag = activeDrag
        activeDrag = nil

        local button = drag.button

        if button and button.Parent then
            drag.data.pos = drag.data.pos or {}

            drag.data.pos.x = button.Position.X.Scale
            drag.data.pos.y = button.Position.Y.Scale

            if _G.ReaperHub_SaveConfig then
                pcall(_G.ReaperHub_SaveConfig)
            end
        end
    end
end)

-- ==========================================
-- 6. BUTTON BUILD SYSTEM
-- ==========================================

local function ClearButtons()
    DisconnectList(BuildConnections)
    table.clear(activeButtons)

    for _, child in ipairs(ScreenGui:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    activeDrag = nil
end

local function BuildButtons()
    if not ScreenGui or not ScreenGui.Parent then
        return
    end

    ClearButtons()

    currentTroll = GetCurrentTroll()

    local trollConfig = GetTrollConfig()

    for index, data in ipairs(trollConfig) do

        -- ==================================
        -- CONFIG VALIDATION
        -- ==================================

        if type(data) ~= "table" then
            data = {}
            trollConfig[index] = data
        end

        data.tool = tostring(data.tool or "")
        data.displayText = tostring(data.displayText or ("S" .. index))

        data.pos = data.pos or {
            x = 0.8,
            y = math.clamp(0.3 + index * 0.12, 0, 0.88)
        }

        data.pos.x = math.clamp(
            tonumber(data.pos.x) or 0.8,
            0,
            1
        )

        data.pos.y = math.clamp(
            tonumber(data.pos.y) or 0.4,
            0,
            1
        )

        local btnSize = math.clamp(
            tonumber(data.size) or 58,
            20,
            200
        )

        -- ==================================
        -- CREATE BUTTON
        -- ==================================

        local CircleBtn = Instance.new("TextButton")

        CircleBtn.Name = "SkillBtn_" .. index

        CircleBtn.Size = UDim2.new(
            0,
            btnSize,
            0,
            btnSize
        )

        CircleBtn.Position = UDim2.new(
            data.pos.x,
            0,
            data.pos.y,
            0
        )

        CircleBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
        CircleBtn.BackgroundTransparency = 0.25

        CircleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        CircleBtn.Font = Enum.Font.GothamBold

        CircleBtn.TextSize = math.clamp(
            math.floor(btnSize * 0.28),
            10,
            18
        )

        CircleBtn.Text = GetDisplayText(data, nil, index)

        CircleBtn.Active = true
        CircleBtn.AutoButtonColor = true
        CircleBtn.Parent = ScreenGui

        local Corner = Instance.new("UICorner")
        Corner.CornerRadius = UDim.new(1, 0)
        Corner.Parent = CircleBtn

        local Stroke = Instance.new("UIStroke")
        Stroke.Color = Color3.fromRGB(220, 220, 220)
        Stroke.Transparency = 0.3
        Stroke.Thickness = 1.8
        Stroke.Parent = CircleBtn

        -- ==================================
        -- TOOL TRACKING
        -- ==================================

        local selectedTool = FindSkillTool(data.tool)
        local toolNameConnection = nil

        local function UpdateText()
            if CircleBtn and CircleBtn.Parent then
                CircleBtn.Text = GetDisplayText(
                    data,
                    selectedTool,
                    index
                )
            end
        end

        local function WatchSelectedTool(tool)
            if toolNameConnection then
                toolNameConnection:Disconnect()
                toolNameConnection = nil
            end

            selectedTool = tool

            if selectedTool then
                toolNameConnection = Connect(
                    selectedTool:GetPropertyChangedSignal("Name"),
                    UpdateText,
                    BuildConnections
                )
            end

            UpdateText()
        end

        local function RefreshSelectedTool()
            -- Keep the same Tool object even when its name
            -- changes to a numeric cooldown value.

            if IsValidTool(selectedTool) then
                UpdateText()
                return
            end

            local newTool = FindSkillTool(data.tool)

            if newTool ~= selectedTool then
                WatchSelectedTool(newTool)
            else
                UpdateText()
            end
        end

        WatchSelectedTool(selectedTool)

        -- ==================================
        -- INVENTORY TRACKING
        -- ==================================

        local backpack = GetBackpack()
        local character = LocalPlayer.Character

        if backpack then
            Connect(
                backpack.ChildAdded,
                RefreshSelectedTool,
                BuildConnections
            )

            Connect(
                backpack.ChildRemoved,
                RefreshSelectedTool,
                BuildConnections
            )
        end

        if character then
            Connect(
                character.ChildAdded,
                RefreshSelectedTool,
                BuildConnections
            )

            Connect(
                character.ChildRemoved,
                RefreshSelectedTool,
                BuildConnections
            )
        end

        -- ==================================
        -- DRAG BUTTON
        -- ==================================

        Connect(CircleBtn.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.Touch
                or input.UserInputType == Enum.UserInputType.MouseButton1 then

                if _G.ReaperHub_MoveMode then
                    activeDrag = {
                        button = CircleBtn,
                        data = data,
                        dragStart = input.Position,
                        startPos = CircleBtn.Position
                    }
                end
            end
        end, BuildConnections)

        -- ==================================
        -- ACTIVATE SKILL
        -- NO DEBOUNCE
        -- ==================================

        Connect(CircleBtn.Activated, function()
            if _G.ReaperHub_MoveMode then
                return
            end

            if not data.tool or data.tool == "" then
                return
            end

            local characterNow = LocalPlayer.Character
            local backpackNow = GetBackpack()

            if not characterNow or not backpackNow then
                return
            end

            local humanoid = characterNow:FindFirstChildOfClass("Humanoid")

            if not humanoid then
                return
            end

            -- Use the original Tool reference whenever possible.
            local tool = selectedTool

            if not IsValidTool(tool) then
                tool = FindSkillTool(data.tool)
            end

            if not tool then
                return
            end

            selectedTool = tool
            UpdateText()

            task.spawn(function()
                if not tool or not tool.Parent then
                    return
                end

                -- Equip Tool if it is inside Backpack.
                if tool.Parent == backpackNow then
                    pcall(function()
                        humanoid:EquipTool(tool)
                    end)

                    -- Wait only for a limited time.
                    local startTime = os.clock()

                    while tool.Parent == backpackNow
                        and os.clock() - startTime < 1.2 do

                        if LocalPlayer.Character ~= characterNow then
                            return
                        end

                        task.wait()
                    end
                end

                -- Activate once equipped.
                if tool.Parent == characterNow
                    and LocalPlayer.Character == characterNow then

                    pcall(function()
                        tool:Activate()
                    end)

                    -- Allow the skill to begin processing.
                    task.wait(0.15)

                    if tool.Parent == characterNow
                        and LocalPlayer.Character == characterNow then

                        pcall(function()
                            humanoid:UnequipTools()
                        end)
                    end
                end

                RefreshSelectedTool()
            end)
        end, BuildConnections)

        -- ==================================
        -- REGISTER BUTTON
        -- ==================================

        table.insert(activeButtons, {
            button = CircleBtn,
            data = data,
            refresh = RefreshSelectedTool
        })
    end
end

-- ==========================================
-- 7. AUTOMATIC TROLL CHANGE
-- ==========================================

local standConnection
local dataFolderConnection
local folderAddedConnection
local folderRemovedConnection

local function BindTrollValue()
    if standConnection then
        standConnection:Disconnect()
        standConnection = nil
    end

    local dataFolder = LocalPlayer:FindFirstChild("trollge_data")

    if not dataFolder then
        return
    end

    local standValue = dataFolder:FindFirstChild("troll_stand")

    if not standValue then
        return
    end

    standConnection = Connect(
        standValue:GetPropertyChangedSignal("Value"),
        function()
            task.defer(function()
                local newTroll = GetCurrentTroll()

                if newTroll ~= currentTroll then
                    BuildButtons()
                end
            end)
        end
    )
end

-- Watch for trollge_data being added or replaced.
Connect(LocalPlayer.ChildAdded, function(child)
    if child.Name == "trollge_data" then
        task.defer(function()
            BindTrollValue()
            BuildButtons()
        end)
    end
end)

Connect(LocalPlayer.ChildRemoved, function(child)
    if child.Name == "trollge_data" then
        if standConnection then
            standConnection:Disconnect()
            standConnection = nil
        end

        task.defer(BuildButtons)
    end
end)

-- Watch if troll_stand is added or replaced.
local function WatchDataFolder()
    local dataFolder = LocalPlayer:FindFirstChild("trollge_data")

    if not dataFolder then
        return
    end

    if folderAddedConnection then
        folderAddedConnection:Disconnect()
    end

    if folderRemovedConnection then
        folderRemovedConnection:Disconnect()
    end

    folderAddedConnection = Connect(
        dataFolder.ChildAdded,
        function(child)
            if child.Name == "troll_stand" then
                task.defer(function()
                    BindTrollValue()
                    BuildButtons()
                end)
            end
        end
    )

    folderRemovedConnection = Connect(
        dataFolder.ChildRemoved,
        function(child)
            if child.Name == "troll_stand" then
                if standConnection then
                    standConnection:Disconnect()
                    standConnection = nil
                end

                task.defer(BuildButtons)
            end
        end
    )

    BindTrollValue()
end

Connect(LocalPlayer.ChildAdded, function(child)
    if child.Name == "trollge_data" then
        task.defer(WatchDataFolder)
    end
end)

-- ==========================================
-- 8. AUTO RESPAWN
-- ==========================================

Connect(LocalPlayer.CharacterAdded, function(character)
    task.spawn(function()
        character:WaitForChild("Humanoid", 10)

        -- Wait for the new Backpack if needed.
        LocalPlayer:WaitForChild("Backpack", 10)

        if LocalPlayer.Character ~= character then
            return
        end

        BuildButtons()
    end)
end)

-- ==========================================
-- 9. BACKPACK REPLACEMENT
-- ==========================================

Connect(LocalPlayer.ChildAdded, function(child)
    if child:IsA("Backpack") or child.Name == "Backpack" then
        task.defer(function()
            BuildButtons()
        end)
    end
end)

-- ==========================================
-- 10. INITIALIZE
-- ==========================================

WatchDataFolder()
BuildButtons()

-- ==========================================
-- 11. CLEANUP WHEN GUI IS DESTROYED
-- ==========================================

Connect(ScreenGui.Destroying, function()
    activeDrag = nil

    DisconnectList(BuildConnections)
    DisconnectList(Connections)

    table.clear(activeButtons)

    if _G.ReaperHubSkillCleanup then
        _G.ReaperHubSkillCleanup = nil
    end
end)

print("[ReaperHub] Skill Buttons loaded successfully!")
