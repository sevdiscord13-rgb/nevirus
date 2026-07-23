-- ============================================================
-- ROBLOX МЕНЮ ТОЧЕК (БЕСКОНЕЧНЫЕ ТОЧКИ + БИНДЫ I и X)
-- ============================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

-- Глобальное хранилище координат
if not _G.savedCoords then
    _G.savedCoords = {}
end

-- === ГЛОБАЛЬНЫЙ СЧЁТЧИК ДЛЯ ОТСЛЕЖИВАНИЯ СОБЫТИЙ ===
if not _G._coordSaverEvents then
    _G._coordSaverEvents = {}
end

-- === ФУНКЦИЯ ДЛЯ БЕЗОПАСНОГО ДОБАВЛЕНИЯ СОБЫТИЙ ===
local function addEvent(connection)
    table.insert(_G._coordSaverEvents, connection)
    return connection
end

-- === ФУНКЦИЯ ДЛЯ ПОЛНОЙ ОЧИСТКИ (FULL UNLOAD) ===
local function fullUnload()
    print("=== FULL UNLOAD НАЧАТ ===")
    
    local gui = LocalPlayer.PlayerGui:FindFirstChild("CoordSaverGui")
    if gui then
        gui:Destroy()
        print("[OK] Главный GUI удалён")
    end
    
    for _, child in ipairs(LocalPlayer.PlayerGui:GetChildren()) do
        if child:IsA("ScreenGui") and child.Name == "InputDialog" then
            child:Destroy()
        end
    end
    print("[OK] Диалоговые окна удалены")
    
    if _G._coordSaverEvents then
        for _, conn in ipairs(_G._coordSaverEvents) do
            if conn and conn.Disconnect then
                conn:Disconnect()
            end
        end
        _G._coordSaverEvents = {}
        print("[OK] Все события отключены (включая бинды клавиш)")
    end
    
    -- Очистка глобальных функций и данных
    _G.createPoint = nil
    _G.toggleMenu = nil
    _G.renamePoint = nil
    _G.fullUnload = nil
    _G.refreshList = nil
    -- Оставляем таблицу точек, но при желании ее тоже можно обнулить: _G.savedCoords = nil
    _G._coordSaverEvents = nil
    
    print("=== FULL UNLOAD ЗАВЕРШЁН ===")
end

-- === ФУНКЦИЯ ДЛЯ ВВОДА ТЕКСТА (АВТОЗАКРЫТИЕ) ===
local function getTextInput(defaultText, callback)
    local inputGui = Instance.new("ScreenGui")
    inputGui.Name = "InputDialog"
    inputGui.Parent = LocalPlayer.PlayerGui
    inputGui.ResetOnSpawn = false
    inputGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    local bg = Instance.new("Frame")
    bg.Name = "Background"
    bg.Parent = inputGui
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bg.BackgroundTransparency = 0.5
    
    local dialog = Instance.new("Frame")
    dialog.Name = "Dialog"
    dialog.Parent = inputGui
    dialog.Size = UDim2.new(0, 350, 0, 150)
    dialog.Position = UDim2.new(0.5, -175, 0.5, -75)
    dialog.AnchorPoint = Vector2.new(0.5, 0.5)
    dialog.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
    dialog.BorderSizePixel = 2
    dialog.BorderColor3 = Color3.fromRGB(100, 149, 237)
    
    local label = Instance.new("TextLabel")
    label.Parent = dialog
    label.Size = UDim2.new(1, 0, 0, 30)
    label.Position = UDim2.new(0, 0, 0, 10)
    label.BackgroundTransparency = 1
    label.Text = "Введите имя точки:"
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextScaled = true
    label.Font = Enum.Font.SourceSansBold
    
    local textBox = Instance.new("TextBox")
    textBox.Parent = dialog
    textBox.Size = UDim2.new(0.9, 0, 0, 35)
    textBox.Position = UDim2.new(0.05, 0, 0, 45)
    textBox.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    textBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    textBox.Text = defaultText or ""
    textBox.TextScaled = true
    textBox.Font = Enum.Font.SourceSans
    textBox.ClearTextOnFocus = false
    
    local function onConfirm()
        local result = textBox.Text
        if result and #result > 0 then
            callback(result)
        else
            callback(defaultText)
        end
        inputGui:Destroy()
    end
    
    addEvent(textBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            onConfirm()
        end
    end))
    
    local okBtn = Instance.new("TextButton")
    okBtn.Parent = dialog
    okBtn.Size = UDim2.new(0, 80, 0, 35)
    okBtn.Position = UDim2.new(0.5, -85, 0, 100)
    okBtn.BackgroundColor3 = Color3.fromRGB(34, 139, 34)
    okBtn.Text = "ОК"
    okBtn.TextColor3 = Color3.new(1,1,1)
    okBtn.TextScaled = true
    okBtn.Font = Enum.Font.SourceSansBold
    addEvent(okBtn.MouseButton1Click:Connect(onConfirm))
    
    local cancelBtn = Instance.new("TextButton")
    cancelBtn.Parent = dialog
    cancelBtn.Size = UDim2.new(0, 80, 0, 35)
    cancelBtn.Position = UDim2.new(0.5, 5, 0, 100)
    cancelBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    cancelBtn.Text = "ОТМЕНА"
    cancelBtn.TextColor3 = Color3.new(1,1,1)
    cancelBtn.TextScaled = true
    cancelBtn.Font = Enum.Font.SourceSansBold
    addEvent(cancelBtn.MouseButton1Click:Connect(function()
        inputGui:Destroy()
    end))
    
    textBox:CaptureFocus()
end

-- === ФУНКЦИЯ СОЗДАНИЯ ТОЧКИ (БЕСКОНЕЧНО) ===
local function createPoint()
    local character = LocalPlayer.Character
    if not character then
        warn("Персонаж не найден")
        return
    end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then
        warn("HumanoidRootPart не найден")
        return
    end
    
    local pos = hrp.Position
    local idx = #_G.savedCoords + 1
    local defaultName = "Точка #" .. idx
    
    local coords = {
        X = math.floor(pos.X * 100 + 0.5) / 100,
        Y = math.floor(pos.Y * 100 + 0.5) / 100,
        Z = math.floor(pos.Z * 100 + 0.5) / 100,
        name = defaultName
    }
    
    getTextInput(defaultName, function(newName)
        coords.name = newName or defaultName
        table.insert(_G.savedCoords, coords)
        print(string.format("[СОЗДАНА #%d] %s: X=%.2f Y=%.2f Z=%.2f", 
            #_G.savedCoords, coords.name, coords.X, coords.Y, coords.Z))
        if _G.refreshList then _G.refreshList() end
    end)
end

-- === ФУНКЦИЯ ПЕРЕИМЕНОВАНИЯ ===
local function renamePoint(index)
    local data = _G.savedCoords[index]
    if not data then return end
    
    getTextInput(data.name, function(newName)
        if newName and #newName > 0 then
            data.name = newName
            print(string.format("[ПЕРЕИМЕНОВАНО #%d] → %s", index, newName))
            if _G.refreshList then _G.refreshList() end
        end
    end)
end

-- === ФУНКЦИЯ ТЕЛЕПОРТА ===
local function teleportToPoint(index)
    local data = _G.savedCoords[index]
    if not data then return end
    
    local character = LocalPlayer.Character
    if not character then
        LocalPlayer.CharacterAdded:Wait()
        character = LocalPlayer.Character
    end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid then humanoid.AutoRotate = false end
    
    hrp.CFrame = CFrame.new(data.X, data.Y, data.Z)
    hrp.Velocity = Vector3.new(0, 0, 0)
    hrp.RotVelocity = Vector3.new(0, 0, 0)
    
    if humanoid then humanoid.AutoRotate = true end
    
    print(string.format("[ТЕЛЕПОРТ #%d] %s → X=%.2f Y=%.2f Z=%.2f", 
        index, data.name, data.X, data.Y, data.Z))
end

-- === ФУНКЦИЯ УДАЛЕНИЯ ТОЧКИ ===
local function deletePoint(index)
    if _G.savedCoords[index] then
        local name = _G.savedCoords[index].name
        table.remove(_G.savedCoords, index)
        print("[УДАЛЕНА] " .. name)
        if _G.refreshList then _G.refreshList() end
    end
end

-- === СОЗДАНИЕ ГЛАВНОГО GUI ===
local gui = Instance.new("ScreenGui")
gui.Name = "CoordSaverGui"
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local isDragging = false
local dragStartPos = nil
local dragStartMouse = nil
local mainFrame = nil

local function createMainMenu()
    mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainMenu"
    mainFrame.Parent = gui
    mainFrame.Size = UDim2.new(0, 520, 0, 550) -- Возвращен большой размер для бесконечных точек
    mainFrame.Position = UDim2.new(0.5, -260, 0.5, -275)
    mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    mainFrame.BackgroundTransparency = 0.05
    mainFrame.BorderSizePixel = 3
    mainFrame.BorderColor3 = Color3.fromRGB(100, 149, 237)
    mainFrame.ClipsDescendants = true
    
    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Parent = mainFrame
    titleBar.Size = UDim2.new(1, 0, 0, 40)
    titleBar.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    titleBar.BorderSizePixel = 0
    
    local titleText = Instance.new("TextLabel")
    titleText.Parent = titleBar
    titleText.Size = UDim2.new(0.85, 0, 1, 0)
    titleText.Position = UDim2.new(0, 10, 0, 0)
    titleText.BackgroundTransparency = 1
    titleText.Text = "📍 ТОЧКИ (I - Меню, X - Unload)"
    titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleText.TextScaled = true
    titleText.TextXAlignment = Enum.TextXAlignment.Left
    titleText.Font = Enum.Font.SourceSansBold
    
    local unloadBtn = Instance.new("TextButton")
    unloadBtn.Name = "UnloadBtn"
    unloadBtn.Parent = titleBar
    unloadBtn.Size = UDim2.new(0, 35, 1, 0)
    unloadBtn.Position = UDim2.new(1, -35, 0, 0)
    unloadBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    unloadBtn.Text = "X"
    unloadBtn.TextColor3 = Color3.new(1,1,1)
    unloadBtn.TextScaled = true
    unloadBtn.Font = Enum.Font.SourceSansBold
    unloadBtn.BorderSizePixel = 0
    addEvent(unloadBtn.MouseButton1Click:Connect(function()
        fullUnload()
    end))
    
    local controlPanel = Instance.new("Frame")
    controlPanel.Parent = mainFrame
    controlPanel.Size = UDim2.new(1, 0, 0, 50)
    controlPanel.Position = UDim2.new(0, 0, 0, 40)
    controlPanel.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
    controlPanel.BorderSizePixel = 0
    
    local createBtn = Instance.new("TextButton")
    createBtn.Parent = controlPanel
    createBtn.Size = UDim2.new(0, 200, 0, 35)
    createBtn.Position = UDim2.new(0.5, -100, 0.5, -17.5)
    createBtn.BackgroundColor3 = Color3.fromRGB(34, 139, 34)
    createBtn.Text = "➕ СОЗДАТЬ ТОЧКУ"
    createBtn.TextColor3 = Color3.new(1,1,1)
    createBtn.TextScaled = true
    createBtn.Font = Enum.Font.SourceSansBold
    addEvent(createBtn.MouseButton1Click:Connect(function()
        createPoint()
    end))
    
    local listFrame = Instance.new("ScrollingFrame")
    listFrame.Name = "ListFrame"
    listFrame.Parent = mainFrame
    listFrame.Size = UDim2.new(1, 0, 1, -90)
    listFrame.Position = UDim2.new(0, 0, 0, 90)
    listFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    listFrame.BorderSizePixel = 0
    listFrame.ScrollBarThickness = 8
    listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    
    local layout = Instance.new("UIListLayout")
    layout.Parent = listFrame
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    
    addEvent(titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            dragStartPos = mainFrame.Position
            dragStartMouse = input.Position
        end
    end))
    
    addEvent(titleBar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if not isDragging or not mainFrame then return end
            local delta = input.Position - dragStartMouse
            mainFrame.Position = UDim2.new(dragStartPos.X.Scale, dragStartPos.X.Offset + delta.X, dragStartPos.Y.Scale, dragStartPos.Y.Offset + delta.Y)
        end
    end))
    
    addEvent(titleBar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = false
        end
    end))
    
    return mainFrame
end

-- === ФУНКЦИЯ ОБНОВЛЕНИЯ СПИСКА ===
function _G.refreshList()
    local listFrame = gui:FindFirstChild("MainMenu") and gui.MainMenu:FindFirstChild("ListFrame")
    if not listFrame then return end
    
    for _, child in ipairs(listFrame:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("Frame") then
            child:Destroy()
        end
    end
    
    for i, data in ipairs(_G.savedCoords) do
        local row = Instance.new("Frame")
        row.Name = "Row_" .. i
        row.Parent = listFrame
        row.Size = UDim2.new(1, -10, 0, 40)
        row.BackgroundColor3 = Color3.fromRGB(45, 45, 60)
        row.BorderSizePixel = 1
        row.BorderColor3 = Color3.fromRGB(80, 80, 100)
        
        local teleportBtn = Instance.new("TextButton")
        teleportBtn.Name = "TeleportBtn"
        teleportBtn.Parent = row
        teleportBtn.Size = UDim2.new(0, 45, 1, 0)
        teleportBtn.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
        teleportBtn.Text = "🚀"
        teleportBtn.TextColor3 = Color3.new(1,1,1)
        teleportBtn.TextScaled = true
        teleportBtn.Font = Enum.Font.SourceSansBold
        teleportBtn.BorderSizePixel = 0
        addEvent(teleportBtn.MouseButton1Click:Connect(function() teleportToPoint(i) end))
        
        local nameBtn = Instance.new("TextButton")
        nameBtn.Name = "NameBtn"
        nameBtn.Parent = row
        nameBtn.Size = UDim2.new(0, 190, 1, 0)
        nameBtn.Position = UDim2.new(0, 45, 0, 0)
        nameBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
        nameBtn.Text = data.name or "Точка #" .. i
        nameBtn.TextColor3 = Color3.fromRGB(255, 215, 0)
        nameBtn.TextScaled = true
        nameBtn.Font = Enum.Font.SourceSansBold
        nameBtn.BorderSizePixel = 0
        addEvent(nameBtn.MouseButton1Click:Connect(function() renamePoint(i) end))
        
        local coordLabel = Instance.new("TextLabel")
        coordLabel.Parent = row
        coordLabel.Size = UDim2.new(0, 190, 1, 0)
        coordLabel.Position = UDim2.new(0, 235, 0, 0)
        coordLabel.BackgroundTransparency = 1
        coordLabel.Text = string.format("X=%.2f Y=%.2f Z=%.2f", data.X, data.Y, data.Z)
        coordLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
        coordLabel.TextScaled = true
        coordLabel.Font = Enum.Font.SourceSans
        coordLabel.BorderSizePixel = 0
        
        local deleteBtn = Instance.new("TextButton")
        deleteBtn.Name = "DeleteBtn"
        deleteBtn.Parent = row
        deleteBtn.Size = UDim2.new(0, 35, 1, 0)
        deleteBtn.Position = UDim2.new(1, -35, 0, 0)
        deleteBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        deleteBtn.Text = "✕"
        deleteBtn.TextColor3 = Color3.new(1,1,1)
        deleteBtn.TextScaled = true
        deleteBtn.Font = Enum.Font.SourceSansBold
        deleteBtn.BorderSizePixel = 0
        addEvent(deleteBtn.MouseButton1Click:Connect(function() deletePoint(i) end))
    end
    
    listFrame.CanvasSize = UDim2.new(0, 0, 0, #_G.savedCoords * 44 + 10)
end

-- === БИНДЫ КЛАВИШ (I - Меню, X - Unload) ===
addEvent(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Enum.KeyCode.I then
        if _G.toggleMenu then _G.toggleMenu() end
    elseif input.KeyCode == Enum.KeyCode.X then
        if _G.fullUnload then _G.fullUnload() end
    end
end))

-- === ИНИЦИАЛИЗАЦИЯ ===
local menu = createMainMenu()

_G.createPoint = createPoint
_G.toggleMenu = function()
    if menu then
        menu.Visible = not menu.Visible
        if menu.Visible and _G.refreshList then _G.refreshList() end
    end
end
_G.renamePoint = renamePoint
_G.fullUnload = fullUnload

if _G.refreshList then _G.refreshList() end

print("========================================")
print("✅ МЕНЮ ГОТОВО К РАБОТЕ (БЕСКОНЕЧНЫЕ ТОЧКИ)")
print("========================================")
print("📌 Нажмите 'I' для скрытия/показа меню")
print("📌 Нажмите 'X' для полной выгрузки (Unload)")
print("========================================")
