-- // Полноценный чит-скрипт для Roblox Executor (Murder Mystery / аналог)
-- Нажми F1-F6 для переключения функций. Настраивай под свою игру!

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

local ESP_FOLDER = Instance.new("Folder")
ESP_FOLDER.Name = "MM2_ESP"
ESP_FOLDER.Parent = game:GetService("CoreGui")

local Connections = {}
local Settings = {
    ESP_Enabled = true,
    Invis_Enabled = false,
    WalkSpeed = 50,
    JumpPower = 80,
    Noclip_Enabled = false,
    DoubleJump_Enabled = true,
    Dash_Enabled = true,
    AutoGun_Enabled = true,
}

local roleColors = {
    Murderer = Color3.fromRGB(255, 0, 0),
    Sheriff = Color3.fromRGB(0, 100, 255),
    Innocent = Color3.fromRGB(0, 255, 0),
    Unknown = Color3.fromRGB(255, 255, 255)
}

-- ==================== 1. Улучшенный ESP ====================
local function getRole(plr)
    -- === ИЗМЕНИ ЭТО ПОД СВОЮ ИГРУ ===
    -- Варианты: plr:FindFirstChild("Role"), plr.Backpack:FindFirstChild("Gun") и т.д.
    if plr.Character then
        local roleObj = plr.Character:FindFirstChild("Role") or plr:FindFirstChild("Role") or plr:FindFirstChildWhichIsA("StringValue")
        if roleObj then return roleObj.Value or roleObj.Name end
    end
    -- Пример для MM2 (часто через ReplicatedStorage или атрибуты)
    if plr:FindFirstChild("Sheriff") or plr.Backpack:FindFirstChild("Gun") then return "Sheriff" end
    if plr.Backpack:FindFirstChild("Knife") then return "Murderer" end
    return "Innocent"
end

local function createESP(plr)
    if plr == LocalPlayer then return end
    
    local box = Drawing.new("Square")
    box.Thickness = 2
    box.Filled = false
    box.Transparency = 0.8
    
    local nameTag = Drawing.new("Text")
    nameTag.Size = 18
    nameTag.Center = true
    nameTag.Outline = true
    
    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not Settings.ESP_Enabled or not plr.Character or not plr.Character:FindFirstChild("HumanoidRootPart") then
            box.Visible = false
            nameTag.Visible = false
            return
        end
        
        local root = plr.Character.HumanoidRootPart
        local role = getRole(plr)
        local color = roleColors[role] or roleColors.Unknown
        
        local screenPos, onScreen = Camera:WorldToViewportPoint(root.Position)
        
        if onScreen then
            local top = Camera:WorldToViewportPoint(root.Position + Vector3.new(0, 3, 0))
            local bottom = Camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
            local height = top.Y - bottom.Y
            
            box.Size = Vector2.new(height * 1.2, height * 2)
            box.Position = Vector2.new(screenPos.X - box.Size.X/2, screenPos.Y - box.Size.Y/2)
            box.Color = color
            box.Visible = true
            
            nameTag.Text = plr.Name .. " [" .. role .. "]"
            nameTag.Position = Vector2.new(screenPos.X, screenPos.Y - box.Size.Y/2 - 20)
            nameTag.Color = color
            nameTag.Visible = true
        else
            box.Visible = false
            nameTag.Visible = false
        end
    end)
    
    table.insert(Connections, connection)
    plr.CharacterRemoving:Connect(function()
        if connection then connection:Disconnect() end
        box:Remove()
        nameTag:Remove()
    end)
end

for _, plr in ipairs(Players:GetPlayers()) do createESP(plr) end
Players.PlayerAdded:Connect(createESP)

-- ==================== 2. Невидимость (с мерцанием) ====================
local invisConnection
local function toggleInvisibility(state)
    Settings.Invis_Enabled = state
    if not Character then return end
    
    if state then
        invisConnection = RunService.Heartbeat:Connect(function()
            for _, part in ipairs(Character:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    part.Transparency = 0.3 + math.sin(tick()*8)*0.2  -- мерцание
                end
            end
        end)
    else
        if invisConnection then invisConnection:Disconnect() end
        for _, part in ipairs(Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.Transparency = 0
            end
        end
    end
end

-- ==================== 3. Скорость + Даш ====================
local lastDash = 0
RunService.Heartbeat:Connect(function()
    if Humanoid then
        Humanoid.WalkSpeed = Settings.WalkSpeed
    end
end)

local function dash()
    if tick() - lastDash < 2 then return end -- кулдаун 2 сек
    lastDash = tick()
    if RootPart then
        RootPart.Velocity = RootPart.CFrame.LookVector * 150 + Vector3.new(0, 30, 0)
    end
end

-- ==================== 4. Прыжок + Двойной прыжок ====================
local canDoubleJump = false
local doubleJumpConnection = Humanoid.Jumping:Connect(function()
    if Settings.DoubleJump_Enabled and not canDoubleJump then
        canDoubleJump = true
    end
end)

Humanoid.StateChanged:Connect(function(_, new)
    if new == Enum.HumanoidStateType.Landed then
        canDoubleJump = false
    end
end)

UserInputService.JumpRequest:Connect(function()
    if Settings.DoubleJump_Enabled and canDoubleJump then
        canDoubleJump = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        if RootPart then
            RootPart.Velocity = RootPart.Velocity + Vector3.new(0, Settings.JumpPower * 1.4, 0)
        end
    end
end)

Humanoid.JumpPower = Settings.JumpPower

-- ==================== 5. Noclip ====================
local noclipConn
local function toggleNoclip(state)
    Settings.Noclip_Enabled = state
    if state then
        noclipConn = RunService.Stepped:Connect(function()
            if Character then
                for _, part in ipairs(Character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end
        end)
    else
        if noclipConn then noclipConn:Disconnect() end
    end
end

-- ==================== 6. Авто-подбор оружия шерифа ====================
local function setupAutoGun()
    Workspace.ChildAdded:Connect(function(child)
        if not Settings.AutoGun_Enabled then return end
        if child:IsA("Tool") and (child.Name:lower():find("gun") or child.Name:lower():find("sheriff") or child.Name:lower():find("revolver")) then
            task.wait(0.15)
            if LocalPlayer.Backpack and not LocalPlayer.Backpack:FindFirstChild(child.Name) then
                child.Parent = LocalPlayer.Backpack
                print("Авто-подбор оружия: " .. child.Name)
            end
        end
    end)
end

-- ==================== Бинды ====================
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    local key = input.KeyCode
    
    if key == Enum.KeyCode.F1 then
        Settings.ESP_Enabled = not Settings.ESP_Enabled
        print("ESP:", Settings.ESP_Enabled)
    elseif key == Enum.KeyCode.F2 then
        toggleInvisibility(not Settings.Invis_Enabled)
    elseif key == Enum.KeyCode.F3 then
        toggleNoclip(not Settings.Noclip_Enabled)
    elseif key == Enum.KeyCode.F4 then
        Settings.WalkSpeed = Settings.WalkSpeed == 50 and 100 or 50
        print("Speed:", Settings.WalkSpeed)
    elseif key == Enum.KeyCode.F5 then
        Settings.DoubleJump_Enabled = not Settings.DoubleJump_Enabled
        print("Double Jump:", Settings.DoubleJump_Enabled)
    elseif key == Enum.KeyCode.F6 then
        dash()
    elseif key == Enum.KeyCode.F7 then
        Settings.AutoGun_Enabled = not Settings.AutoGun_Enabled
        print("Auto Gun:", Settings.AutoGun_Enabled)
    end
end)

-- ==================== Инициализация ====================
setupAutoGun()
print("=== ЧИТ ЗАГРУЖЕН ===")
print("F1 - ESP | F2 - Невидимость | F3 - Noclip | F4 - Speed | F5 - Double Jump | F6 - Dash | F7 - AutoGun")
