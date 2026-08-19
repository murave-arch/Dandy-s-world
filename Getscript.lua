-- Загружаем профессиональную библиотеку интерфейса Orion
local OrionLib = loadstring(game:HttpGet(('https://githubusercontent.com')))()

local player = game:GetService("Players").LocalPlayer
local runService = game:GetService("RunService")
local camera = workspace.CurrentCamera

-- Наши рабочие настройки физики
local flySpeed = 1.2
local walkSpeedSetting = 45
local flying = false
local noclipActive = false
local distractMode = false
local speedHackActive = false
local freezeY = nil

local lastBlinkTime = 0
local isBlinkingNow = false
local returnPosition = nil

-- 1. Создаем главное окно чита
local Window = OrionLib:MakeWindow({
    Name = "Dandy's World Premium Hub", 
    HidePremium = false, 
    SaveConfig = true, 
    ConfigFolder = "DandysConfig"
})

-- 2. Создаем вкладку с функциями
local Tab = Window:MakeTab({
    Name = "Главное Меню",
    Icon = "rbxassetid://4483345998",
    Premium = false
})

-- Функция Wallhack (ESP)
local function addBoxESP(object, color3)
    if not object:FindFirstChild("HumanoidRootPart") or object:FindFirstChild("ESPBox") then return end
    local box = Instance.new("BoxHandleAdornment")
    box.Name = "ESPBox"
    box.Size = object:GetExtentsSize() + Vector3.new(0.4, 0.4, 0.4)
    box.AlwaysOnTop = true
    box.ZIndex = 10
    box.Color3 = color3
    box.Transparency = 0.5
    box.Adornee = object.HumanoidRootPart
    box.Parent = object
end

local function getClosestMonster(playerHrp)
    local closestMonster = nil
    local shortestDistance = math.huge
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("Model") and v:FindFirstChild("Humanoid") and v.Name ~= player.Name and not game.Players:GetPlayerFromCharacter(v) then
            local enemyHrp = v:FindFirstChild("HumanoidRootPart")
            if enemyHrp then
                local distance = (playerHrp.Position - enemyHrp.Position).Magnitude
                if distance < shortestDistance then
                    shortestDistance = distance
                    closestMonster = enemyHrp
                end
            end
        end
    end
    return closestMonster
end

-- Приоритетный цикл Noclip
runService.PreSimulation:Connect(function()
    if noclipActive and player.Character then
        for _, part in pairs(player.Character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
end)

-- Наш главный физический цикл
runService.Heartbeat:Connect(function()
    if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
        local hrp = player.Character.HumanoidRootPart
        local hum = player.Character:FindFirstChildOfClass("Humanoid")
        
        -- Спидхак
        if speedHackActive then
            hum.WalkSpeed = walkSpeedSetting
        elseif not distractMode then
            hum.WalkSpeed = 16 
        end

        -- Сквозной Полет
        if flying and not isBlinkingNow then
            hrp.Velocity = Vector3.new(0, 0, 0)
            local moveDir = hum.MoveDirection
            if moveDir.Magnitude > 0 then
                local camCFrame = camera.CFrame
                local moveVector = (camCFrame.LookVector * camCFrame.LookVector:Dot(moveDir)) + (camCFrame.RightVector * camCFrame.RightVector:Dot(moveDir))
                hrp.CFrame = hrp.CFrame + (moveVector.Unit * flySpeed)
                freezeY = hrp.CFrame.Position.Y
            else
                if freezeY then hrp.CFrame = CFrame.new(hrp.CFrame.Position.X, freezeY, hrp.CFrame.Position.Z) end
            end
        end

        -- СВЕРХЧАСТЫЙ БЛИНК ЗА СПИНУ НА 55 БЛОКОВ
        if distractMode and flying and not isBlinkingNow then
            local currentTime = tick()
            if currentTime - lastBlinkTime >= 0.5 then 
                local targetMonster = getClosestMonster(hrp)
                if targetMonster then
                    isBlinkingNow = true
                    lastBlinkTime = currentTime
                    returnPosition = hrp.CFrame
                    local targetBaitPos = targetMonster.CFrame * CFrame.new(0, 0, 55)
                    hrp.CFrame = CFrame.new(targetBaitPos.Position.X, targetMonster.Position.Y, targetBaitPos.Position.Z)
                    task.wait(0.012)
                    hrp.CFrame = returnPosition
                    isBlinkingNow = false
                end
            end
        end

        -- Обновление ESP Wallhack
        for _, v in pairs(workspace:GetDescendants()) do
            if v:IsA("Model") and v:FindFirstChildOfClass("Humanoid") and v.Name ~= player.Name then
                if game.Players:GetPlayerFromCharacter(v) then
                    addBoxESP(v, Color3.fromRGB(0, 255, 100))
                else
                    addBoxESP(v, Color3.fromRGB(255, 30, 30))
                end
            end
        end
    end
end)

-- 3. Добавляем красивые неоновые переключатели в Orion меню
Tab:AddToggle({
    Name = "Включить Полет (FLY)",
    Default = false,
    Callback = function(Value)
        flying = Value
        if flying and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            player.Character.HumanoidRootPart.CFrame = player.Character.HumanoidRootPart.CFrame * CFrame.new(0, 14, 0)
            freezeY = player.Character.HumanoidRootPart.CFrame.Position.Y
        else
            freezeY = nil
        end
    end    
})

Tab:AddToggle({
    Name = "Проход Сквозь Стены (NOCLIP)",
    Default = false,
    Callback = function(Value)
        noclipActive = Value
    end    
})

Tab:AddToggle({
    Name = "Циклический Блинк (AGGRO)",
    Default = false,
    Callback = function(Value)
        distractMode = Value
        if distractMode then lastBlinkTime = tick() end
    end    
})

Tab:AddToggle({
    Name = "Спидхак на Земле (SPEED WALK)",
    Default = false,
    Callback = function(Value)
        speedHackActive = Value
        if not speedHackActive and player.Character and player.Character:FindFirstChildOfClass("Humanoid") then
            player.Character.HumanoidRootPart.Parent:FindFirstChildOfClass("Humanoid").WalkSpeed = 16
        end
    end    
})

-- 4. Добавляем удобные профессиональные ползунки для регулировки скорости
Tab:AddSlider({
    Name = "Скорость Полета (FLY SPD)",
    Min = 0.5,
    Max = 5,
    Default = 1.2,
    Color = Color3.fromRGB(0, 255, 130),
    Increment = 0.1,
    ValueName = "speed",
    Callback = function(Value)
        flySpeed = Value
    end    
})

Tab:AddSlider({
    Name = "Скорость Бега (WALK SPD)",
    Min = 16,
    Max = 100,
    Default = 45,
    Color = Color3.fromRGB(138, 43, 226),
    Increment = 1,
    ValueName = "speed",
    Callback = function(Value)
        walkSpeedSetting = Value
    end    
})

-- Инициализируем библиотеку
OrionLib:Init()
