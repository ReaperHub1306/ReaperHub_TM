
-- ==========================================
-- REAPERHUB - CUSTOM SKILL BUTTONS MODULE
-- HIGH SPEED PVP VERSION
-- ==========================================

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Backpack = LocalPlayer:WaitForChild("Backpack")

-- ==========================================
-- CLEANUP OLD MODULE
-- ==========================================

if _G.ReaperHubSkillConnections then
    for _, connection in ipairs(_G.ReaperHubSkillConnections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
end

_G.ReaperHubSkillConnections = {}

local Connections = _G.ReaperHubSkillConnections

local function Connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Connections, connection)
    return connection
end

if CoreGui:FindFirstChild("ReaperHub_SkillButtons") then
    CoreGui.ReaperHub_SkillButtons:Destroy()
end

if not _G.ReaperHubConfig
or not _G.ReaperHubConfig.SkillButtonsActive then
    return
end

-- ==========================================
-- SCREEN GUI
-- ==========================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ReaperHub_SkillButtons"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

-- ==========================================
-- CURRENT TROLL
-- ==========================================

local function GetCurrentTroll()
    local success, trollName = pcall(function()
        return LocalPlayer.trollge_data.troll_stand.Value
    end)

    if success and trollName and trollName ~= "" then
        return tostring(trollName)
    end

    return "Default"
end

local currentTroll = GetCurrentTroll()

_G.ReaperHubConfig.SkillButtons =
    _G.ReaperHubConfig.SkillButtons or {}

_G.ReaperHubConfig.SkillButtons[currentTroll] =
    _G.ReaperHubConfig.SkillButtons[currentTroll] or {
        {
            name = "S1",
            tool = "",
            pos = {x = 0.8, y = 0.4},
            size = 58,
            displayText = "S1"
        }
    }

local trollConfig =
    _G.ReaperHubConfig.SkillButtons[currentTroll]

-- ==========================================
-- TOOL HELPERS
-- ==========================================

local function FindSkillTool(toolName)
    if not toolName or toolName == "" then
        return nil
    end

    local character = LocalPlayer.Character

    if character then
        local tool = character:FindFirstChild(toolName)

        if tool and tool:IsA("Tool") then
            return tool
        end
    end

    local tool = Backpack:FindFirstChild(toolName)

    if tool and tool:IsA("Tool") then
        return tool
    end

    return nil
end

local function IsNumberName(name)
    return typeof(name) == "string"
        and name:match("^%d+$") ~= nil
end

local function GetDisplayText(data, tool, index)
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
-- DRAG SYSTEM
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
    local startPos = activeDrag.startPos
    local parentSize = ScreenGui.AbsoluteSize

    if parentSize.X <= 0 or parentSize.Y <= 0 then
        return
    end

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
            drag.data.pos.x = button.Position.X.Scale
            drag.data.pos.y = button.Position.Y.Scale

            if _G.ReaperHub_SaveConfig then
                pcall(_G.ReaperHub_SaveConfig)
            end
        end
    end
end)

-- ==========================================
-- CREATE SKILL BUTTONS
-- ==========================================

for index, data in ipairs(trollConfig) do

    data.pos = data.pos or {
        x = 0.8,
        y = 0.4
    }

    local btnSize = math.clamp(
        tonumber(data.size) or 58,
        20,
        200
    )

    -- ======================================
    -- FIND TOOL
    -- ======================================

    local selectedTool = FindSkillTool(data.tool)

    -- ======================================
    -- CREATE BUTTON
    -- ======================================

    local CircleBtn = Instance.new("TextButton")

    CircleBtn.Name = "SkillBtn_" .. index

    CircleBtn.Size = UDim2.new(
        0,
        btnSize,
        0,
        btnSize
    )

    CircleBtn.Position = UDim2.new(
        data.pos.x or 0.8,
        0,
        data.pos.y or (0.3 + index * 0.15),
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

    CircleBtn.Text = GetDisplayText(
        data,
        selectedTool,
        index
    )

    CircleBtn.Active = true
    CircleBtn.AutoButtonColor = true
    CircleBtn.Parent = ScreenGui

    -- ======================================
    -- BUTTON DESIGN
    -- ======================================

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(1, 0)
    Corner.Parent = CircleBtn

    local Stroke = Instance.new("UIStroke")
    Stroke.Color = Color3.fromRGB(220, 220, 220)
    Stroke.Transparency = 0.3
    Stroke.Thickness = 1.8
    Stroke.Parent = CircleBtn

    -- ======================================
    -- COOLDOWN DISPLAY
    -- ======================================

    local toolNameConnection = nil

    local function WatchSelectedTool(tool)
        if toolNameConnection then
            toolNameConnection:Disconnect()
            toolNameConnection = nil
        end

        selectedTool = tool

        if selectedTool then
            toolNameConnection = selectedTool
                :GetPropertyChangedSignal("Name")
                :Connect(function()
                    CircleBtn.Text = GetDisplayText(
                        data,
                        selectedTool,
                        index
                    )
                end)

            table.insert(Connections, toolNameConnection)
        end

        CircleBtn.Text = GetDisplayText(
            data,
            selectedTool,
            index
        )
    end

    local function RefreshSelectedTool()
        local tool = FindSkillTool(data.tool)

        if tool ~= selectedTool then
            WatchSelectedTool(tool)
        else
            CircleBtn.Text = GetDisplayText(
                data,
                selectedTool,
                index
            )
        end
    end

    WatchSelectedTool(selectedTool)

    Connect(Backpack.ChildAdded, RefreshSelectedTool)
    Connect(Backpack.ChildRemoved, RefreshSelectedTool)

    -- ======================================
    -- CHARACTER TOOL TRACKING
    -- ======================================

    local characterConnections = {}

    local function WatchCharacter(character)
        for _, connection in ipairs(characterConnections) do
            connection:Disconnect()
        end

        table.clear(characterConnections)

        table.insert(
            characterConnections,
            character.ChildAdded:Connect(RefreshSelectedTool)
        )

        table.insert(
            characterConnections,
            character.ChildRemoved:Connect(RefreshSelectedTool)
        )

        selectedTool = FindSkillTool(data.tool)
        WatchSelectedTool(selectedTool)
    end

    if LocalPlayer.Character then
        WatchCharacter(LocalPlayer.Character)
    end

    Connect(LocalPlayer.CharacterAdded, WatchCharacter)

    -- ======================================
    -- DRAG BUTTON
    -- ======================================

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
    end)

    -- ======================================
    -- ACTIVATE SKILL
    -- NO DEBOUNCE / NO ARTIFICIAL COOLDOWN
    -- ======================================

    CircleBtn.Activated:Connect(function()
        if _G.ReaperHub_MoveMode then
            return
        end

        if not data.tool or data.tool == "" then
            return
        end

        local character = LocalPlayer.Character
        local backpack = LocalPlayer:FindFirstChild("Backpack")

        if not character or not backpack then
            return
        end

        local humanoid = character:FindFirstChildOfClass("Humanoid")

        if not humanoid then
            return
        end

        local tool = FindSkillTool(data.tool)

        if not tool then
            return
        end

        selectedTool = tool

        -- Equip and activate without an artificial debounce.
        task.spawn(function()
            if tool.Parent == backpack then
                humanoid:EquipTool(tool)

                -- Chỉ chờ trang bị thành công.
                while tool.Parent == backpack do
                    task.wait()
                end
            end

            if tool.Parent == character then
                pcall(function()
                    tool:Activate()
                end)

                -- Cho Tool bắt đầu xử lý thao tác.
                task.wait(0.15)

                if tool.Parent == character then
                    humanoid:UnequipTools()
                end
            end
        end)
    end)

end

-- ==========================================
-- CLEANUP
-- ==========================================

Connect(ScreenGui.Destroying, function()
    activeDrag = nil

    for _, connection in ipairs(Connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    table.clear(Connections)
end)
