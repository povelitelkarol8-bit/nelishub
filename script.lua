--[[
	WARNING: Heads up! This script has not been verified by ScriptBlox. Use at your own risk!
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Автоматически удаляем старую копию скрипта перед новым запуском
if CoreGui:FindFirstChild("NelisHub") then
	CoreGui.NelisHub:Destroy()
end

-- ===== НАСТРОЙКИ ФИЗИКИ =====
local JUMP_FORCE_NORMAL = 16  
local JUMP_FORCE_HIGH = 25    
local JUMP_FORCE_SUPER = 45   
local currentJumpForce = JUMP_FORCE_NORMAL
local STRAFE_GAIN = 4.0        -- Скорость разгона в воздухе (Air Strafe 4.0)
local MAX_AIR_SPEED = 160      -- Лимит максимальной скорости

local JUMP_FORCE_BOUNCE = 65  -- Сила авто-отскока от рамп
local MIN_ANGLE = 25          -- Минимальный угол наклона поверхности

-- Переменные состояний
local character, humanoid, root
local scriptActive = true
local bhopEnabled = true
local bounceEnabled = true
local isMinimized = false
local superJumpActive = false

-- Цветовая палитра
local INTRO_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 130, 190)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 70, 140))
})
local NICE_PURPLE = Color3.fromRGB(180, 150, 240)         -- Пастельно-фиолетовый заголовок
local TEXT_COLOR = Color3.fromRGB(165, 120, 220)          -- Фиолетовый цвет активного текста
local STROKE_COLOR = Color3.fromRGB(55, 30, 85)            -- Темная обводка текста
local BUTTON_TEXT_OFF = Color3.fromRGB(120, 85, 165)      -- Выключенный цвет текста

-- ===== ИНТЕРФЕЙС ЕДИНЫЙ =====
local gui = Instance.new("ScreenGui", CoreGui)
gui.Name = "NelisHub"
gui.ResetOnSpawn = false

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.fromOffset(220, 170)
frame.Position = UDim2.fromScale(0.02, 0.4)
frame.BackgroundColor3 = Color3.new(1, 1, 1)
frame.BorderSizePixel = 0
frame.Active = true
frame.ClipsDescendants = true

-- Оригинальный красивый градиент фона
local uiGradient = Instance.new("UIGradient", frame)
uiGradient.Rotation = 90
uiGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(219, 58, 115)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 66, 171))
})

local uiCorner = Instance.new("UICorner", frame)
uiCorner.CornerRadius = UDim.new(0, 12)

local uiStroke = Instance.new("UIStroke", frame)
uiStroke.Color = Color3.fromRGB(180, 130, 230)
uiStroke.Thickness = 1.5
uiStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- Текст заголовка
local title = Instance.new("TextLabel", frame)
title.Size = UDim2.new(1, -75, 0, 40)
title.Position = UDim2.fromOffset(30, 0)
title.Text = "NELIS HUB"
title.Font = Enum.Font.FredokaOne
title.TextSize = 15
title.TextColor3 = NICE_PURPLE
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Center
title.Visible = false

local textStroke = Instance.new("UIStroke", title)
textStroke.Color = STROKE_COLOR
textStroke.Thickness = 1

-- Вращающиеся розовые сердечки
local leftHeart = Instance.new("TextLabel", frame)
leftHeart.Size = UDim2.fromOffset(20, 40)
leftHeart.Position = UDim2.fromOffset(45, 0)
leftHeart.Text = "💞"
leftHeart.Font = Enum.Font.FredokaOne
leftHeart.TextSize = 13
leftHeart.BackgroundTransparency = 1
leftHeart.AnchorPoint = Vector2.new(0.5, 0)
leftHeart.Visible = false

local rightHeart = Instance.new("TextLabel", frame)
rightHeart.Size = UDim2.fromOffset(20, 40)
rightHeart.Position = UDim2.fromOffset(145, 0)
rightHeart.Text = "💞"
rightHeart.Font = Enum.Font.FredokaOne
rightHeart.TextSize = 13
rightHeart.BackgroundTransparency = 1
rightHeart.AnchorPoint = Vector2.new(0.5, 0)
rightHeart.Visible = false

local function startRotation(element)
	local rotateInfo = TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1)
	TweenService:Create(element, rotateInfo, {Rotation = 360}):Play()
end
startRotation(leftHeart)
startRotation(rightHeart)

-- Контейнер для кнопок меню
local contentFrame = Instance.new("Frame", frame)
contentFrame.Size = UDim2.new(1, 0, 0, 130)
contentFrame.Position = UDim2.fromOffset(0, 40)
contentFrame.BackgroundTransparency = 1
contentFrame.ClipsDescendants = true
contentFrame.Visible = false

-- Кнопка БХОП
local bBtn = Instance.new("TextButton", contentFrame)
bBtn.Size = UDim2.new(1, -30, 0, 40)
bBtn.Position = UDim2.new(0, 15, 0, 10)
bBtn.Font = Enum.Font.FredokaOne
bBtn.TextSize = 11 
bBtn.BackgroundColor3 = Color3.fromRGB(40, 20, 60)
bBtn.BackgroundTransparency = 0.75
Instance.new("UICorner", bBtn).CornerRadius = UDim.new(0, 8)

local bhopStroke = Instance.new("UIStroke", bBtn)
bhopStroke.Color = STROKE_COLOR
bhopStroke.Thickness = 1

-- Кнопка ОТСКОК
local oBtn = Instance.new("TextButton", contentFrame)
oBtn.Size = UDim2.new(1, -30, 0, 40)
oBtn.Position = UDim2.new(0, 15, 0, 60)
oBtn.Font = Enum.Font.FredokaOne
oBtn.TextSize = 11 
oBtn.BackgroundColor3 = Color3.fromRGB(40, 20, 60)
oBtn.BackgroundTransparency = 0.75
Instance.new("UICorner", oBtn).CornerRadius = UDim.new(0, 8)

local bounceStroke = Instance.new("UIStroke", oBtn)
bounceStroke.Color = STROKE_COLOR
bounceStroke.Thickness = 1

local function updateButtonTexts()
	if not bhop then
		bBtn.Text = "BHOP: OFF"
		bBtn.TextColor3 = BUTTON_TEXT_OFF
	else
		bBtn.TextColor3 = TEXT_COLOR
		bBtn.Text = superJumpActive and "BHOP: SUPERCHARGE!" or (currentJumpForce == JUMP_FORCE_NORMAL and "BHOP: NORMAL" or "BHOP: MOON")
	end
	
	if not bounce then
		oBtn.Text = "BOUNCE: OFF [RAlt]"
		oBtn.TextColor3 = BUTTON_TEXT_OFF
	else
		oBtn.Text = "BOUNCE: ON [RAlt]"
		oBtn.TextColor3 = TEXT_COLOR
	end
end
bBtn.MouseButton1Click:Connect(function() bhop = not bhop updateButtonTexts() end)
oBtn.MouseButton1Click:Connect(function() bounce = not bounce updateButtonTexts() end)

-- Кнопка сворачивания в Шарик
local min = Instance.new("TextButton", frame)
min.Size = UDim2.fromOffset(20, 20)
min.Position = UDim2.new(1, -45, 0, 10)
min.Text = "−"
min.Font = Enum.Font.FredokaOne
min.TextSize = 16
min.TextColor3 = TEXT_COLOR
min.BackgroundTransparency = 1
min.Visible = false

min.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	local tInfo = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	
	if isMinimized then
		contentFrame.Visible = false
		title.Visible = false
		rightHeart.Visible = false
		gui:FindFirstChild("CloseBtn") or frame:FindFirstChild("CloseBtn")
		local closeBtn = frame:FindFirstChild("CloseBtn")
		if closeBtn then closeBtn.Visible = false end
		
		TweenService:Create(min, tInfo, {Position = UDim2.new(0.5, -10, 0.5, -10), Text = "+"}):Play()
		TweenService:Create(frame, tInfo, {Size = UDim2.fromOffset(40, 40)}):Play()
		TweenService:Create(uiCorner, tInfo, {CornerRadius = UDim.new(0, 20)}):Play()
		leftHeart.Position = UDim2.fromOffset(20, 0)
		leftHeart.AnchorPoint = Vector2.new(0.5, 0)
	else
		TweenService:Create(min, tInfo, {Position = UDim2.new(1, -45, 0, 10), Text = "−"}):Play()
		TweenService:Create(frame, tInfo, {Size = UDim2.fromOffset(220, 170)}):Play()
		TweenService:Create(uiCorner, tInfo, {CornerRadius = UDim.new(0, 12)}):Play()
		leftHeart.Position = UDim2.fromOffset(45, 0)
		leftHeart.AnchorPoint = Vector2.new(0.5, 0)
		
		task.wait(0.2)
		contentFrame.Visible = true
		title.Visible = true
		rightHeart.Visible = true
		local closeBtn = frame:FindFirstChild("CloseBtn")
		if closeBtn then closeBtn.Visible = true end
	end
end)

-- Кнопка закрытия
local cls = Instance.new("TextButton", frame)
cls.Name = "CloseBtn"
cls.Size = UDim2.fromOffset(20, 20)
cls.Position = UDim2.new(1, -25, 0, 10)
cls.Text = "×"
cls.Font = Enum.Font.FredokaOne
cls.TextSize = 16
cls.TextColor3 = TEXT_COLOR
cls.BackgroundTransparency = 1
cls.Visible = false
cls.MouseButton1Click:Connect(function() scriptActive = false gui:Destroy() end)

updateButtonTexts()

-- Текст Интро
local intro = Instance.new("TextLabel", frame)
intro.Size = UDim2.new(1, 0, 1, 0)
intro.Text = "neizmeren 💜"
intro.BackgroundTransparency = 1
intro.Font = Enum.Font.FredokaOne
intro.TextSize = 18
local introGrad = Instance.new("UIGradient", intro)
introGrad.Rotation = 90
introGrad.Color = INTRO_GRADIENT

-- Показ меню через 2 секунды (Фикс невидимости)
task.spawn(function()
	task.wait(2.0)
	intro:Destroy()
	title.Visible = true
	leftHeart.Visible = true
	rightHeart.Visible = true
	min.Visible = true
	cls.Visible = true
	contentFrame.Visible = true
end)

-- ===== ЛОГИКА ИГРЫ И НАЖАТИЙ =====
local function setupCharacter(char)
	character = char
	humanoid = char:WaitForChild("Humanoid")
	root = char:WaitForChild("HumanoidRootPart")
end
if player.Character then setupCharacter(player.Character) end
player.CharacterAdded:Connect(setupCharacter)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not scriptActive then return end
	if input.KeyCode == Enum.KeyCode.Z then
		superJumpActive = false
		currentJumpForce = (currentJumpForce == JUMP_FORCE_NORMAL) and JUMP_FORCE_HIGH or JUMP_FORCE_NORMAL
		updateButtonTexts()
	elseif input.KeyCode == Enum.KeyCode.X then
		superJumpActive = true
		updateButtonTexts()
	elseif input.KeyCode == Enum.KeyCode.RightAlt then
		bounceEnabled = not bounceEnabled
		updateButtonTexts()
	end
end)

local function checkRampAngle()
	if not root or not character then return false end
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = {character}
	local result = workspace:Raycast(root.Position, Vector3.new(0, -3.5, 0), rayParams)
	return result and result.Instance and math.deg(math.acos(result.Normal:Dot(Vector3.new(0, 1, 0)))) >= MIN_ANGLE
end

RunService.Heartbeat:Connect(function()
	if not scriptActive or not humanoid or not root then return end
	
	-- Бхоп
	if bhopEnabled and UserInputService:IsKeyDown(Enum.KeyCode.Space) then
