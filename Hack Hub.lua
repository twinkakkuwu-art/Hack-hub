local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

-- Удаляем старый GUI, если он был запущен
if game:GetService("CoreGui"):FindFirstChild("MobileMegaHub") then
    game:GetService("CoreGui").MobileMegaHub:Destroy()
end

-- Создание главного интерфейса
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MobileMegaHub"
ScreenGui.Parent = game:GetService("CoreGui")
ScreenGui.ResetOnSpawn = false

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
MainFrame.Position = UDim2.new(0.1, 0, 0.25, 0)
MainFrame.Size = UDim2.new(0, 320, 0, 240)
MainFrame.Active = true
MainFrame.Draggable = true

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(60, 60, 60)
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

-- Боковая панель вкладок (Табы)
local TabPanel = Instance.new("Frame")
TabPanel.Name = "TabPanel"
TabPanel.Parent = MainFrame
TabPanel.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
TabPanel.Size = UDim2.new(0, 90, 1, 0)
Instance.new("UICorner", TabPanel).CornerRadius = UDim.new(0, 12)

-- Контейнер для содержимого вкладок
local ContentPanel = Instance.new("Frame")
ContentPanel.Name = "ContentPanel"
ContentPanel.Parent = MainFrame
ContentPanel.BackgroundTransparency = 1
ContentPanel.Position = UDim2.new(0, 95, 0, 5)
ContentPanel.Size = UDim2.new(1, -100, 1, -10)

local CombatFrame = Instance.new("ScrollingFrame")
local VisualsFrame = Instance.new("ScrollingFrame")
local MovementFrame = Instance.new("ScrollingFrame")

local frames = {Combat = CombatFrame, Visuals = VisualsFrame, Movement = MovementFrame}

for name, frame in pairs(frames) do
    frame.Name = name .. "Frame"
    frame.Parent = ContentPanel
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundTransparency = 1
    frame.CanvasSize = UDim2.new(0, 0, 0, 300)
    frame.ScrollBarThickness = 2
    frame.Visible = false
    local layout = Instance.new("UIListLayout", frame)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
end
CombatFrame.Visible = true -- Открыта по умолчанию

-- Переменные функций
local aimbotEnabled = false
local espEnabled = false
local flyEnabled = false
local wallbangEnabled = false
local fovRadius = 100
local flySpeed = 50

-- Круг FOV для Аимбота
local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 1.5
FOVCircle.Color = Color3.fromRGB(255, 60, 60)
FOVCircle.Filled = false
FOVCircle.Transparency = 0.7
FOVCircle.Radius = fovRadius
FOVCircle.Visible = false

RunService.RenderStepped:Connect(function()
    FOVCircle.Position = Camera.ViewportSize / 2
end)

-- Функция создания красивых кнопок переключения вкладок
local function createTabButton(name, posTop)
    local btn = Instance.new("TextButton")
    btn.Parent = TabPanel
    btn.Size = UDim2.new(0.9, 0, 0, 35)
    btn.Position = UDim2.new(0.05, 0, 0, posTop)
    btn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    btn.Font = Enum.Font.SourceSansBold
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.TextSize = 14
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    
    btn.MouseButton1Click:Connect(function()
        for fName, frame in pairs(frames) do
            frame.Visible = (fName == name)
        end
    end)
    return btn
end

local combatTab = createTabButton("Combat", 10)
local visualsTab = createTabButton("Visuals", 50)
local movementTab = createTabButton("Movement", 90)

-- Функция создания стандартных кнопок-переключателей функций
local function createToggle(parent, text, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.95, 0, 0, 38)
    btn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    btn.Font = Enum.Font.SourceSansBold
    btn.Text = text .. ": OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 15
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.Parent = parent
    
    local enabled = false
    btn.MouseButton1Click:Connect(function()
        enabled = not enabled
        btn.Text = text .. (enabled and ": ON" or ": OFF")
        btn.BackgroundColor3 = enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
        callback(enabled)
    end)
    return btn
end

-- ==========================================
-- ВКЛАДКА COMBAT (БОЙ)
-- ==========================================

-- 1. Аимбот
createToggle(CombatFrame, "Aimbot", function(val)
    aimbotEnabled = val
    FOVCircle.Visible = val
end)

-- Функция проверки видимости игрока (проверка на стены)
local function isVisible(targetPart)
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("Head") then return false end
    
    local origin = Camera.CFrame.Position
    local direction = (targetPart.Position - origin).Unit * (targetPart.Position - origin).Magnitude
    
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    -- Игнорируем себя и персонажа цели при проверке препятствий
    raycastParams.FilterDescendantsInstances = {LocalPlayer.Character, targetPart.Parent}
    raycastParams.IgnoreWater = true
    
    local raycastResult = workspace:Raycast(origin, direction, raycastParams)
    
    -- Если луч ни обо что не ударился по пути, значит игрок виден
    return raycastResult == nil
end

-- Поиск цели для аима (с проверкой на стены)
local function getClosestPlayer()
    local closestPlayer = nil
    local shortestDistance = math.huge
    local screenCenter = Camera.ViewportSize / 2
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Head") and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
            local head = player.Character.Head
            local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
            
            if onScreen then
                local distanceToMouse = (Vector2.new(pos.X, pos.Y) - screenCenter).Magnitude
                -- Проверяем, входит ли в FOV круг и виден ли из-за стены
                if distanceToMouse < shortestDistance and distanceToMouse <= fovRadius then
                    if isVisible(head) then
                        shortestDistance = distanceToMouse
                        closestPlayer = player
                    end
                end
            end
        end
    end
    return closestPlayer
end

RunService.RenderStepped:Connect(function()
    if aimbotEnabled then
        local target = getClosestPlayer()
        if target and target.Character and target.Character:FindFirstChild("Head") then
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Character.Head.Position)
        end
    end
end)

-- 2. Урон сквозь стены (Wallbang)
createToggle(CombatFrame, "Wallbang", function(val)
    wallbangEnabled = val
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and not obj.Parent:FindFirstChild("Humanoid") and not obj:IsDescendantOf(LocalPlayer.Character) then
            if wallbangEnabled then
                if obj.CanCollide == true then
                    obj.CanCollide = false
                    obj.Transparency = 0.5
                end
            else
                obj.CanCollide = true
                obj.Transparency = 0
            end
        end
    end
end)

-- ==========================================
-- ВКЛАДКА VISUALS (ВИЗУАЛЫ)
-- ==========================================

-- 1. ЕСП с дистанцией
local function createESP(player)
    if player == LocalPlayer then return end
    local function applyESP(character)
        if not character then return end
        if character:FindFirstChild("ESPHighlight") then character.ESPHighlight:Destroy() end
        if character:FindFirstChild("ESPTag") then character.ESPTag:Destroy() end
        
        local highlight = Instance.new("Highlight")
        highlight.Name = "ESPHighlight"
        highlight.Parent = character
        highlight.FillColor = Color3.fromRGB(0, 170, 255)
        highlight.FillTransparency = 0.5
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Enabled = espEnabled
        
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "ESPTag"
        billboard.Size = UDim2.new(0, 120, 0, 30)
        billboard.AlwaysOnTop = true
        billboard.Adornee = character:WaitForChild("Head", 5) or character.PrimaryPart
        billboard.StudsOffset = Vector3.new(0, 2.5, 0)
        billboard.Enabled = espEnabled
        billboard.Parent = character
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.Font = Enum.Font.SourceSansBold
        label.TextSize = 13
        label.TextStrokeTransparency = 0
        label.Parent = billboard
        
        local connection
        connection = RunService.RenderStepped:Connect(function()
            if not character or not character:Parent() or not billboard or not billboard.Parent then
                connection:Disconnect()
                return
            end
            if espEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and character:FindFirstChild("HumanoidRootPart") then
          
