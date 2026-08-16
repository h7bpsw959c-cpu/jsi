-- Settings & Services
local TARGET_WEAPON_ID = 285504
local FOV_RADIUS = 250

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = workspace.CurrentCamera
local UserInputService = game:GetService("UserInputService")

-- Script States
local SilentAimEnabled = true
local ExcludedPlayers = {}

---------------------------------------------------------
-- 1. إنشاء واجهة المستخدم (UI)
---------------------------------------------------------
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CustomMenuGUI"
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
ScreenGui.ResetOnSpawn = false

-- زر فتح/إغلاق القائمة (Toggle Menu Button)
local ToggleMenuBtn = Instance.new("TextButton")
ToggleMenuBtn.Size = UDim2.new(0, 100, 0, 35)
ToggleMenuBtn.Position = UDim2.new(0, 10, 0.4, 0)
ToggleMenuBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
ToggleMenuBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleMenuBtn.Text = "القائمة [ON]"
ToggleMenuBtn.Parent = ScreenGui

-- الإطار الرئيسي للقائمة
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 250, 0, 320)
MainFrame.Position = UDim2.new(0.35, 0, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
MainFrame.Visible = true
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

-- عنوان القائمة
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 30)
Title.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Text = "إعدادات الاستهداف"
Title.Parent = MainFrame

-- زر تشغيل/إطفاء الخاصية (Toggle Aim)
local ToggleAimBtn = Instance.new("TextButton")
ToggleAimBtn.Size = UDim2.new(0.9, 0, 0, 35)
ToggleAimBtn.Position = UDim2.new(0.05, 0, 0.13, 0)
ToggleAimBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 0)
ToggleAimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleAimBtn.Text = "الحالة: مفعل"
ToggleAimBtn.Parent = MainFrame

-- عنوان قائمة اللاعبين
local PlayersTitle = Instance.new("TextLabel")
PlayersTitle.Size = UDim2.new(1, 0, 0, 25)
PlayersTitle.Position = UDim2.new(0, 0, 0.27, 0)
PlayersTitle.BackgroundTransparency = 1
PlayersTitle.TextColor3 = Color3.fromRGB(200, 200, 200)
PlayersTitle.Text = "استثناء لاعبين (اضغط لحمايته):"
PlayersTitle.Parent = MainFrame

-- قائمة أسماء اللاعبين (ScrollingFrame)
local ScrollList = Instance.new("ScrollingFrame")
ScrollList.Size = UDim2.new(0.9, 0, 0.6, 0)
ScrollList.Position = UDim2.new(0.05, 0, 0.36, 0)
ScrollList.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
ScrollList.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollList.Parent = MainFrame

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Parent = ScrollList
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder

---------------------------------------------------------
-- 2. إدارات القائمة والتفاعل
---------------------------------------------------------
-- فتح وإغلاق القائمة الرئيسية
ToggleMenuBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
    ToggleMenuBtn.Text = MainFrame.Visible and "القائمة [ON]" or "القائمة [OFF]"
end)

-- تشغيل وإطفاء الاستهداف
ToggleAimBtn.MouseButton1Click:Connect(function()
    SilentAimEnabled = not SilentAimEnabled
    if SilentAimEnabled then
        ToggleAimBtn.Text = "الحالة: مفعل"
        ToggleAimBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 0)
    else
        ToggleAimBtn.Text = "الحالة: معطل"
        ToggleAimBtn.BackgroundColor3 = Color3.fromRGB(170, 0, 0)
    end
end)

-- تحديث قائمة اللاعبين تلقائياً
local function RefreshPlayerList()
    for _, child in pairs(ScrollList:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local Btn = Instance.new("TextButton")
            Btn.Size = UDim2.new(1, 0, 0, 30)
            Btn.Text = player.DisplayName .. " (@" .. player.Name .. ")"
            
            if ExcludedPlayers[player.Name] then
                Btn.BackgroundColor3 = Color3.fromRGB(170, 0, 0)
            else
                Btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
            end
            
            Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            Btn.Parent = ScrollList

            Btn.MouseButton1Click:Connect(function()
                if ExcludedPlayers[player.Name] then
                    ExcludedPlayers[player.Name] = nil
                    Btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                else
                    ExcludedPlayers[player.Name] = true
                    Btn.BackgroundColor3 = Color3.fromRGB(170, 0, 0)
                end
            end)
        end
    end
    
    ScrollList.CanvasSize = UDim2.new(0, 0, 0, #Players:GetPlayers() * 32)
end

Players.PlayerAdded:Connect(RefreshPlayerList)
Players.PlayerRemoving:Connect(RefreshPlayerList)
RefreshPlayerList()

---------------------------------------------------------
-- 3. آليات الاستهداف وتجاوز اللاعبين المحميين
---------------------------------------------------------
local function GetClosestTarget()
    if not SilentAimEnabled then return nil end

    local closestTarget = nil
    local shortestDistance = FOV_RADIUS

    for _, player in pairs(Players:GetPlayers()) do
        -- التجاوز إذا كان اللاعب محمي (موجود في قائمة الاستثناء)
        if player ~= LocalPlayer and not ExcludedPlayers[player.Name] then
            if player.Character and player.Character:FindFirstChild("Head") and player.Character:FindFirstChildOfClass("Humanoid") then
                if player.Character.Humanoid.Health > 0 then
                    local head = player.Character.Head
                    local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
                    
                    if onScreen then
                        local mousePos = Vector2.new(Mouse.X, Mouse.Y)
                        local targetPos = Vector2.new(screenPos.X, screenPos.Y)
                        local distance = (mousePos - targetPos).Magnitude
                        
                        if distance < shortestDistance then
                            shortestDistance = distance
                            closestTarget = head
                        end
                    end
                end
            end
        end
    end
    return closestTarget
end

local function CheckWeapon()
    local char = LocalPlayer.Character
    if not char then return false end
    
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return false end
    
    if tool:GetAttribute("ItemId") == TARGET_WEAPON_ID 
       or tool:GetAttribute("WeaponId") == TARGET_WEAPON_ID 
       or tool:GetAttribute("ID") == TARGET_WEAPON_ID then
        return true
    end
    
    if tool.Name:find(tostring(TARGET_WEAPON_ID)) then
        return true
    end

    for _, v in pairs(tool:GetDescendants()) do
        if v:IsA("ValueBase") and tonumber(v.Value) == TARGET_WEAPON_ID then
            return true
        end
    end

    return false
end

---------------------------------------------------------
-- 4. ربط معالجة الإطلاق (Hooks)
---------------------------------------------------------
local oldIndex
oldIndex = hookmetamethod(game, "__index", function(self, idx)
    if self == Mouse and not checkcaller() then
        if idx == "Hit" or idx == "Target" then
            if CheckWeapon() then
                local targetHead = GetClosestTarget()
                if targetHead then
                    if idx == "Hit" then
                        return targetHead.CFrame
                    elseif idx == "Target" then
                        return targetHead
                    end
                end
            end
        end
    end
    return oldIndex(self, idx)
end)

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local args = {...}
    local method = getnamecallmethod()
    
    if (method == "FireServer" or method == "InvokeServer") and not checkcaller() then
        if CheckWeapon() then
            local targetHead = GetClosestTarget()
            if targetHead then
                for i, arg in pairs(args) do
                    if typeof(arg) == "Vector3" then
                        args[i] = targetHead.Position
                    elseif typeof(arg) == "CFrame" then
                        args[i] = targetHead.CFrame
                    end
                end
                return oldNamecall(self, unpack(args))
            end
        end
    end
    
    return oldNamecall(self, ...)
end)
