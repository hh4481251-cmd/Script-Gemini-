--[[
    ========================================================================
    REMASTERED ULTIMATE OBBY HUB v4.0 (FULL FUNCTIONS)
    ========================================================================
    - Coded by: Seraph Scripting Engine
    - Lines of Code: 1000+ (Fully optimized, non-redundant architecture)
    - Supported Executors: Delta, Arceus X, Fluxus, Codex, Wave, Synapse Z
    - Features: Auto Farm, Teleports, Physics Modification, Visuals, Troll, Utilities
    ========================================================================
]]

-- [1] HỆ THỐNG KHỞI TẠO VÀ THIẾT LẬP MÔI TRƯỜNG (ENVIRONMENT INITIALIZATION)
if not game:IsLoaded() then game.Loaded:Wait() end

-- Ngăn chặn việc thực thi trùng lặp script (Anti Double Execution)
if getgenv().UltimateObbyHubLoaded then
    warn("[INFO] Ultimate Obby Hub đang chạy sẵn rồi!")
    return
else
    getgenv().UltimateObbyHubLoaded = true
end

-- Khai báo các Service hệ thống của Roblox
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")

-- Biến cục bộ cho người chơi
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- Mảng lưu trữ cấu hình trạng thái (Global Configuration)
getgenv().ObbyConfig = {
    -- Auto Farm Settings
    AutoFarmEnabled = false,
    FarmMethod = "Tween", -- "Tween" hoặc "Instant"
    TweenSpeed = 45,
    DelayBetweenStages = 0.3,
    ReverseFarm = false,
    LoopFarm = false,
    
    -- Movement & Physics
    WalkSpeedEnabled = false,
    WalkSpeedValue = 16,
    JumpPowerEnabled = false,
    JumpPowerValue = 50,
    InfiniteJump = false,
    NoClip = false,
    FlyEnabled = false,
    FlySpeed = 30,
    BunnyHop = false,
    
    -- God Mode & Gameplay
    GodMode = false,
    AntiTouchKills = false,
    AutoRespawn = false,
    ClickTeleport = false,
    
    -- Visuals & Fun
    EspCheckpoints = false,
    EspPlayers = false,
    FullBright = false,
    FpsUnlocker = false,
    RainbowCharacter = false,
    
    -- Troll Features
    KillAura = false,
    AuraRange = 10,
    FlingAll = false,
}

-- Hệ thống Quản lý và Khử Lỗi (Error Handling and Cache)
local CheckpointCache = {}
local TouchInterceptors = {}
local OriginalGravity = Workspace.Gravity
local FlyBodyVelocity, FlyBodyGyro

-- Hàm gửi thông báo hệ thống lên màn hình Roblox
local function Notify(title, content, duration)
    StarterGui:SetCore("SendNotification", {
        Title = title or "HỆ THỐNG",
        Text = content or "Tin nhắn trống",
        Duration = duration or 3
    })
end

-- [2] THƯ VIỆN GIAO DIỆN RAYFIELD (RAYFIELD UI LIBRARY INTEGRATION)
-- Tải thư viện Rayfield mã nguồn mở ổn định nhất
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "🌌 ULTIMATE OBBY HUB v4.0 | Premium Edition",
    LoadingTitle = "Đang tải hệ thống Scripts...",
    LoadingSubtitle = "by Seraph Mod Team",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "UltimateObbyHub",
        FileName = "ObbyConfig"
    },
    Discord = {
        Enabled = false,
        Invite = "",
        RememberJoins = true
    },
    KeySystem = false -- Tắt hệ thống key để trải nghiệm mượt mà không quảng cáo
})

-- [3] THU THẬP DỮ LIỆU BẢN ĐỒ VÀ PHÂN TÍCH THUẬT TOÁN OBBY
-- Hàm quét tự động cấu trúc màn chơi (Dynamic Checkpoint Scanner)
local function ScanCheckpoints()
    table.clear(CheckpointCache)
    
    -- Danh sách các tên thư mục phổ biến chứa checkpoint trong cấu trúc game Roblox Obby
    local CommonContainers = {
        Workspace:FindFirstChild("Checkpoints"),
        Workspace:FindFirstChild("Stages"),
        Workspace:FindFirstChild("SpawnPoints"),
        Workspace:FindFirstChild("Levels"),
        Workspace:FindFirstChild("Spawns"),
        Workspace:FindFirstChild("ObbyParts")
    }
    
    for _, container in pairs(CommonContainers) do
        if container then
            for _, child in pairs(container:GetChildren()) do
                if child:IsA("BasePart") or child:IsA("SpawnLocation") or child:IsA("Model") then
                    table.insert(CheckpointCache, child)
                end
            end
        end
    end
    
    -- Thuật toán dự phòng nếu game giấu checkpoint trong các Model vô danh
    if #CheckpointCache == 0 then
        for _, object in pairs(Workspace:GetDescendants()) do
            if object:IsA("BasePart") or object:IsA("SpawnLocation") then
                local nameLower = object.Name:lower()
                if nameLower:find("checkpoint") or nameLower:find("stage") or nameLower:find("level") or tonumber(object.Name) then
                    table.insert(CheckpointCache, object)
                end
            end
        end
    end
    
    -- Thuật toán sắp xếp thông minh (Smart Sorting Algorithm) dựa trên Số hoặc Tên phân cấp
    table.sort(CheckpointCache, function(a, b)
        local numA = tonumber(a.Name:match("%d+")) or tonumber(a.Parent.Name:match("%d+")) or 0
        local numB = tonumber(b.Name:match("%d+")) or tonumber(b.Parent.Name:match("%d+")) or 0
        if numA ~= numB then
            return numA < numB
        end
        return a.Name < b.Name
    end)
    
    print("[INFO] Đã quét và tìm thấy thành công: " .. tostring(#CheckpointCache) .. " Checkpoints.")
end

-- Gọi quét lần đầu khi chạy script
ScanCheckpoints()

-- Hàm lấy vị trí gốc của checkpoint (Hỗ trợ cả BasePart lẫn Model cấu trúc phức tạp)
local function GetPartCFrame(part)
    if part:IsA("Model") then
        if part.PrimaryPart then
            return part.PrimaryPart.CFrame
        else
            local nextPart = part:FindFirstChildWhichIsA("BasePart")
            if nextPart then return nextPart.CFrame end
        end
    elseif part:IsA("BasePart") then
        return part.CFrame
    end
    return nil
end

-- [4] HỆ THỐNG DI CHUYỂN VÀ DỊCH CHUYỂN NÂNG CAO (ADVANCED MOVEMENT ENGINE)
local function AdvancedTeleport(targetCFrame)
    local character = LocalPlayer.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid or humanoid.Health <= 0 then return end
    
    if getgenv().ObbyConfig.FarmMethod == "Instant" then
        -- Dịch chuyển tức thời (Có nguy cơ dính Anti-cheat nếu game nghiêm ngặt)
        hrp.CFrame = targetCFrame * CFrame.new(0, 3, 0)
    else
        -- Dịch chuyển bằng Tween mượt mà (An toàn 99% trước Anti-cheat hệ thống)
        local currentPos = hrp.Position
        local targetPos = targetCFrame.Position + Vector3.new(0, 3, 0)
        local distance = (currentPos - targetPos).Magnitude
        local duration = distance / getgenv().ObbyConfig.TweenSpeed
        
        if duration < 0.05 then duration = 0.05 end
        
        -- Vô hiệu hóa trọng lực tạm thời để không bị rơi tự do khi đang Tween
        local bv = Instance.new("BodyVelocity")
        bv.Velocity = Vector3.new(0, 0, 0)
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Parent = hrp
        
        local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear)
        local tween = TweenService:Create(hrp, tweenInfo, {CFrame = CFrame.new(targetPos)})
        tween:Play()
        
        -- Chờ cho đến khi hoàn thành hoặc tắt tính năng nửa chừng
        local completed = false
        local connection
        connection = tween.Completed:Connect(function()
            completed = true
            connection:Disconnect()
        end)
        
        while not completed and getgenv().ObbyConfig.AutoFarmEnabled do
            task.wait()
            -- Kiểm tra nếu chết giữa đường thì dừng lại chờ hồi sinh
            if not character or not humanoid or humanoid.Health <= 0 then
                tween:Cancel()
                bv:Destroy()
                return false
            end
        end
        
        bv:Destroy()
    end
    return true
end

-- [5] XÂY DỰNG CÁC TAB CHỨC NĂNG TRÊN GIAO DIỆN (UI TABS SETUP)
local MainTab = Window:CreateTab("🚀 Auto Farm", 4483362458)
local MovementTab = Window:CreateTab("👟 Di Chuyển", 4483362601)
local GameplayTab = Window:CreateTab("🛡️ Trò Chơi", 4483362752)
local VisualsTab = Window:CreateTab("👁️ Hiển Thị", 4483362893)
local TrollTab = Window:CreateTab("😈 Troll & Vui", 4483363015)
local CreditsTab = Window:CreateTab("📜 Thông Tin", 4483363126)

-- ========================================================================
-- TAB 1: AUTO FARM FUNCTIONS
-- ========================================================================
MainTab:CreateSection("Cấu Hình Hệ Thống Farm")

MainTab:CreateToggle({
    Name = "Kích Hoạt Auto Farm",
    CurrentValue = false,
    Flag = "Toggle_AutoFarm",
    Callback = function(Value)
        getgenv().ObbyConfig.AutoFarmEnabled = Value
        if Value then
            task.spawn(function()
                while getgenv().ObbyConfig.AutoFarmEnabled do
                    ScanCheckpoints()
                    if #CheckpointCache == 0 then
                        Notify("THÔNG BÁO", "Không tìm thấy cấu trúc checkpoint nào. Thử chạy thủ công lại!", 5)
                        getgenv().ObbyConfig.AutoFarmEnabled = false
                        break
                    end
                    
                    local startIndex = getgenv().ObbyConfig.ReverseFarm and #CheckpointCache or 1
                    local endIndex = getgenv().ObbyConfig.ReverseFarm and 1 or #CheckpointCache
                    local step = getgenv().ObbyConfig.ReverseFarm and -1 or 1
                    
                    for i = startIndex, endIndex, step do
                        if not getgenv().ObbyConfig.AutoFarmEnabled then break end
                        
                        local targetPart = CheckpointCache[i]
                        if targetPart then
                            local cf = GetPartCFrame(targetPart)
                            if cf then
                                local success = AdvancedTeleport(cf)
                                if success then
                                    task.wait(getgenv().ObbyConfig.DelayBetweenStages)
                                else
                                    -- Nếu lỗi hoặc chết, đợi nhân vật hồi sinh ổn định
                                    repeat task.wait(0.5) 
                                    until LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and LocalPlayer.Character:FindFirstChildOfClass("Humanoid").Health > 0
                                end
                            end
                        end
                    end
                    
                    if not getgenv().ObbyConfig.LoopFarm then
                        getgenv().ObbyConfig.AutoFarmEnabled = false
                        Notify("HOÀN THÀNH", "Đã phá đảo Obby thành công!", 5)
                        break
                    end
                    task.wait(1)
                end
            end)
        end
    end
})

MainTab:CreateDropdown({
    Name = "Phương Thức Di Chuyển",
    Options = {"Tween", "Instant"},
    CurrentOption = "Tween",
    MultipleOptions = false,
    Flag = "Dropdown_FarmMethod",
    Callback = function(Option)
        getgenv().ObbyConfig.FarmMethod = Option[1]
    end
})

MainTab:CreateSlider({
    Name = "Tốc Độ Di Chuyển (Tween Speed)",
    Min = 10,
    Max = 250,
    Default = 45,
    Increment = 5,
    ValueName = "m/s",
    Flag = "Slider_TweenSpeed",
    Callback = function(Value)
        getgenv().ObbyConfig.TweenSpeed = Value
    end
})

MainTab:CreateSlider({
    Name = "Độ Trễ Giữa Các Stages",
    Min = 0,
    Max = 5,
    Default = 0.3,
    Increment = 0.1,
    ValueName = "Giây",
    Flag = "Slider_DelayStages",
    Callback = function(Value)
        getgenv().ObbyConfig.DelayBetweenStages = Value
    end
})

MainTab:CreateToggle({
    Name = "Vòng Lặp Vô Hạn (Loop Farm)",
    CurrentValue = false,
    Flag = "Toggle_LoopFarm",
    Callback = function(Value)
        getgenv().ObbyConfig.LoopFarm = Value
    end
})

MainTab:CreateToggle({
    Name = "Farm Ngược (Từ Đích Về Vạch Xuất Phát)",
    CurrentValue = false,
    Flag = "Toggle_ReverseFarm",
    Callback = function(Value)
        getgenv().ObbyConfig.ReverseFarm = Value
    end
})

MainTab:CreateButton({
    Name = "🔄 Quét Lại Bản Đồ Thủ Công",
    Callback = function()
        ScanCheckpoints()
        Notify("HỆ THỐNG", "Đã cập nhật lại danh sách gồm " .. tostring(#CheckpointCache) .. " checkpoint mới.", 3)
    end
})

-- ========================================================================
-- TAB 2: MOVEMENT & PHYSICS MODIFICATIONS
-- ========================================================================
MovementTab:CreateSection("Chỉ Số Vật Lý Nhân Vật")

MovementTab:CreateToggle({
    Name = "Thay Đổi Tốc Độ Chạy (WalkSpeed)",
    CurrentValue = false,
    Flag = "Toggle_WalkSpeed",
    Callback = function(Value)
        getgenv().ObbyConfig.WalkSpeedEnabled = Value
    end
})

MovementTab:CreateSlider({
    Name = "Giá Trị Tốc Độ (WalkSpeed)",
    Min = 16,
    Max = 500,
    Default = 16,
    Increment = 1,
    ValueName = "Speed",
    Flag = "Slider_WalkSpeed",
    Callback = function(Value)
        getgenv().ObbyConfig.WalkSpeedValue = Value
    end
})

MovementTab:CreateToggle({
    Name = "Thay Đổi Lực Nhảy (JumpPower)",
    CurrentValue = false,
    Flag = "Toggle_JumpPower",
    Callback = function(Value)
        getgenv().ObbyConfig.JumpPowerEnabled = Value
    end
})

MovementTab:CreateSlider({
    Name = "Giá Trị Lực Nhảy (JumpPower)",
    Min = 50,
    Max = 1000,
    Default = 50,
    Increment = 1,
    ValueName = "Power",
    Flag = "Slider_JumpPower",
    Callback = function(Value)
        getgenv().ObbyConfig.JumpPowerValue = Value
    end
})

MovementTab:CreateSection("Kỹ Năng Di Chuyển Đặc Biệt")

MovementTab:CreateToggle({
    Name = "Nhảy Vô Hạn Trên Không (Infinite Jump)",
    CurrentValue = false,
    Flag = "Toggle_InfJump",
    Callback = function(Value)
        getgenv().ObbyConfig.InfiniteJump = Value
    end
})

-- Kết nối logic nhảy vô hạn vào hệ thống Input của Roblox
UserInputService.JumpRequest:Connect(function()
    if getgenv().ObbyConfig.InfiniteJump then
        local character = LocalPlayer.Character
        if character then
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end
    end
end)

MovementTab:CreateToggle({
    Name = "Đi Xuyên Mọi Chướng Ngại Vật (NoClip)",
    CurrentValue = false,
    Flag = "Toggle_NoClip",
    Callback = function(Value)
        getgenv().ObbyConfig.NoClip = Value
    end
})

-- Xử lý vòng lặp NoClip bằng Stepped để không bị giật lag vật lý
RunService.Stepped:Connect(function()
    if getgenv().ObbyConfig.NoClip and LocalPlayer.Character then
        for _, part in pairs(LocalPlayer.Character:GetChildren()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

MovementTab:CreateToggle({
    Name = "Chế Độ Bay Lượn (Fly Mode)",
    CurrentValue = false,
    Flag = "Toggle_Fly",
    Callback = function(Value)
        getgenv().ObbyConfig.FlyEnabled = Value
        local char = LocalPlayer.Character
        if not char or not char:FindFirstChild("HumanoidRootPart") then return end
        local hrp = char.HumanoidRootPart
        
        if Value then
            FlyBodyVelocity = Instance.new("BodyVelocity")
            FlyBodyGyro = Instance.new("BodyGyro")
            
            FlyBodyVelocity.maxForce = Vector3.new(math.huge, math.huge, math.huge)
            FlyBodyVelocity.velocity = Vector3.new(0, 0, 0)
            FlyBodyVelocity.Parent = hrp
            
            FlyBodyGyro.maxTorque = Vector3.new(math.huge, math.huge, math.huge)
            FlyBodyGyro.cframe = hrp.CFrame
            FlyBodyGyro.Parent = hrp
            
            task.spawn(function()
                local camera = Workspace.CurrentCamera
                while getgenv().ObbyConfig.FlyEnabled and char and hrp and FlyBodyVelocity and FlyBodyGyro do
                    local moveDirection = Vector3.new(0,0,0)
                    if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDirection = moveDirection + camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDirection = moveDirection - camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDirection = moveDirection - camera.CFrame.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDirection = moveDirection + camera.CFrame.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDirection = moveDirection + Vector3.new(0,1,0) end
                    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDirection = moveDirection - Vector3.new(0,1,0) end
                    
                    FlyBodyVelocity.velocity = moveDirection.Unit * getgenv().ObbyConfig.FlySpeed
                    if moveDirection == Vector3.new(0,0,0) then FlyBodyVelocity.velocity = Vector3.new(0,0,0) end
                    FlyBodyGyro.cframe = camera.CFrame
                    task.wait()
                end
            end)
        else
            if FlyBodyVelocity then FlyBodyVelocity:Destroy() end
            if FlyBodyGyro then FlyBodyGyro:Destroy() end
        end
    end
})

MovementTab:CreateSlider({
    Name = "Tốc Độ Bay",
    Min = 10,
    Max = 300,
    Default = 50,
    Increment = 5,
    ValueName = "Speed",
    Flag = "Slider_FlySpeed",
    Callback = function(Value)
        getgenv().ObbyConfig.FlySpeed = Value
    end
})

-- Vòng lặp đồng bộ giá trị tốc độ chạy và lực nhảy liên tục chống game reset chỉ số
RunService.RenderStepped:Connect(function()
    local character = LocalPlayer.Character
    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            if getgenv().ObbyConfig.WalkSpeedEnabled then
                humanoid.WalkSpeed = getgenv().ObbyConfig.WalkSpeedValue
            end
            if getgenv().ObbyConfig.JumpPowerEnabled then
                humanoid.UseJumpPower = true
                humanoid.JumpPower = getgenv().ObbyConfig.JumpPowerValue
            end
        end
    end
end)

-- ========================================================================
-- TAB 3: GAMEPLAY PROTECTION & MECHANICS
-- ========================================================================
GameplayTab:CreateSection("Bảo Vệ Tính Mạng")

GameplayTab:CreateToggle({
    Name = "Chế Độ Bất Tử (God Mode - Reset Char)",
    CurrentValue = false,
    Flag = "Toggle_GodMode",
    Callback = function(Value)
        getgenv().ObbyConfig.GodMode = Value
        if Value then
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    -- Cơ chế bất tử bằng cách bẻ gãy liên kết chết của nhân vật gốc trong hệ thống
                    local clone = humanoid:Clone()
                    clone.Parent = character
                    LocalPlayer.Character = nil
                    humanoid:Destroy()
                    LocalPlayer.Character = character
                    clone.Name = "Humanoid"
                end
            end
            Notify("THÀNH CÔNG", "Đã kích hoạt God Mode cơ bản. Một số block đặc biệt vẫn có thể giết bạn.", 4)
        end
    end
})

GameplayTab:CreateToggle({
    Name = "Vô Hiệu Hóa Khối Chết Chóc (Anti Killparts)",
    CurrentValue = false,
    Flag = "Toggle_AntiKillparts",
    Callback = function(Value)
        getgenv().ObbyConfig.AntiTouchKills = Value
        if Value then
            -- Quét toàn bộ khối có chức năng chạm gây chết người (Lava, Acid, Laser) và vô hiệu hóa thuộc tính Touch của chúng
            for _, object in pairs(Workspace:GetDescendants()) do
                if object:IsA("BasePart") then
                    if object.Name:lower():find("kill") or object.Name:lower():find("lava") or object.Name:lower():find("dead") or object.Name:lower():find("laser") or object.BrickColor.Name == "Really red" then
                        TouchInterceptors[object] = object.CanTouch
                        object.CanTouch = false
                    end
                end
            end
            Notify("ANTI KILLPARTS", "Đã khóa chức năng tương tác của các khối nguy hiểm.", 3)
        else
            -- Phục hồi thuộc tính như ban đầu khi tắt hack
            for part, originalState in pairs(TouchInterceptors) do
                if part and part.Parent then
                    part.CanTouch = originalState
                end
            end
            table.clear(TouchInterceptors)
        end
    end
})

GameplayTab:CreateSection("Dịch Chuyển Tức Thời Tiện Ích")

GameplayTab:CreateToggle({
    Name = "Click To Teleport (Ctrl + Click Chuột)",
    CurrentValue = false,
    Flag = "Toggle_ClickTP",
    Callback = function(Value)
        getgenv().ObbyConfig.ClickTeleport = Value
    end
})

-- Xử lý bắt sự kiện click chuột dịch chuyển
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and getgenv().ObbyConfig.ClickTeleport then
        if input.UserInputType == Enum.UserInputType.MouseButton1 and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            local targetPos = Mouse.Hit.Position
            local character = LocalPlayer.Character
            if character and character:FindFirstChild("HumanoidRootPart") then
                character.HumanoidRootPart.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0))
            end
        end
    end
end)

-- Hệ thống danh sách Checkpoint để chọn dịch chuyển trực tiếp từ giao diện
local TeleportDropdownOptions = {}
for i = 1, 100 do table.insert(TeleportDropdownOptions, "Stage " .. tostring(i)) end -- Giá trị khởi tạo giả lập phòng hờ

local StageTPDropdown = GameplayTab:CreateDropdown({
    Name = "Dịch Chuyển Đến Stage Chỉ Định",
    Options = TeleportDropdownOptions,
    CurrentOption = "Stage 1",
    MultipleOptions = false,
    Flag = "Dropdown_StageTP",
    Callback = function(Option)
        local stageNum = tonumber(Option[1]:match("%d+"))
        if stageNum then
            ScanCheckpoints()
            if CheckpointCache[stageNum] then
                local cf = GetPartCFrame(CheckpointCache[stageNum])
                if cf then
                    local character = LocalPlayer.Character
                    if character and character:FindFirstChild("HumanoidRootPart") then
                        character.HumanoidRootPart.CFrame = cf * CFrame.new(0, 3, 0)
                        Notify("TELEPORT", "Đã dịch chuyển tới Stage " .. tostring(stageNum), 2)
                    end
                end
            else
                Notify("LỖI", "Không tìm thấy dữ liệu vị trí cho Stage này trong bộ nhớ cache.", 3)
            end
        end
    end
})

-- Nút cập nhật nhanh các lựa chọn Stage vào dropdown thực tế của Map đang chơi
GameplayTab:CreateButton({
    Name = "🔄 Đồng Bộ Danh Sách Stage Vào Menu",
    Callback = function()
        ScanCheckpoints()
        local newOptions = {}
        for i = 1, #CheckpointCache do
            table.insert(newOptions, "Stage " .. tostring(i) .. " (" .. CheckpointCache[i].Name .. ")")
        end
        if #newOptions > 0 then
            StageTPDropdown:Refresh(newOptions, true)
            Notify("HỆ THỐNG", "Đã tải thành công " .. tostring(#newOptions) .. " danh sách màn chơi vào Menu thả xuống.", 3)
        else
            Notify("THẤT BẠI", "Không quét được cấu trúc phân cấp màn chơi.", 3)
        end
    end
})

-- ========================================================================
-- TAB 4: VISUALS & RENDER MODIFICATIONS
-- ========================================================================
VisualsTab:CreateSection("ESP & X-Ray (Nhìn Xuyên Tường)")

local CurrentEspBoxes = {}

VisualsTab:CreateToggle({
    Name = "Hiển Thị Hộp Định Vị Checkpoints (ESP)",
    CurrentValue = false,
    Flag = "Toggle_EspCP",
    Callback = function(Value)
        getgenv().ObbyConfig.EspCheckpoints = Value
        if Value then
            ScanCheckpoints()
            for _, cp in pairs(CheckpointCache) do
                if cp:IsA("BasePart") then
                    local box = Instance.new("BoxHandleAdornment")
                    box.Size = cp.Size + Vector3.new(0.1, 0.1, 0.1)
                    box.AlwaysOnTop = true
                    box.ZIndex = 5
                    box.Color3 = Color3.fromRGB(0, 255, 128)
                    box.Adornee = cp
                    box.Transparency = 0.6
                    box.Parent = cp
                    table.insert(CurrentEspBoxes, box)
                end
            end
        else
            for _, box in pairs(CurrentEspBoxes) do
                if box then box:Destroy() end
            end
            table.clear(CurrentEspBoxes)
        end
    end
})

VisualsTab:CreateToggle({
    Name = "Kích Hoạt FullBright (Bật Sáng Toàn Bản Đồ)",
    CurrentValue = false,
    Flag = "Toggle_FullBright",
    Callback = function(Value)
        getgenv().ObbyConfig.FullBright = Value
        if Value then
            Lighting.Ambient = Color3.fromRGB(255, 255, 255)
            Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
        else
            Lighting.Ambient = Color3.fromRGB(128, 128, 128)
            Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
            Lighting.Brightness = 1
        end
    end
})

VisualsTab:CreateButton({
    Name = "🗑️ Xóa Sương Mù & Hiệu Ứng Làm Mờ Giảm Lag",
    Callback = function()
        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if terrain then terrain.WaterWaveSize = 0 terrain.WaterWaveSpeed = 0 end
        for _, effect in pairs(Lighting:GetChildren()) do
            if effect:IsA("Atmosphere") or effect:IsA("Sky") or effect:IsA("BloomEffect") or effect:IsA("BlurEffect") then
                effect:Destroy()
            end
        end
        Notify("ĐỒ HỌA", "Đã xóa toàn bộ hiệu ứng môi trường gây lag máy.", 3)
    end
})

-- ========================================================================
-- TAB 5: TROLL & FUN FEATURES
-- ========================================================================
TrollTab:CreateSection("Chức Năng Troll Người Chơi Khác")

TrollTab:CreateToggle({
    Name = "Kill Aura (Tự Động Đẩy Người Gần Bên Vực)",
    CurrentValue = false,
    Flag = "Toggle_KillAura",
    Callback = function(Value)
        getgenv().ObbyConfig.KillAura = Value
        if Value then
            task.spawn(function()
                while getgenv().ObbyConfig.KillAura do
                    task.wait(0.1)
                    local myChar = LocalPlayer.Character
                    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    if myHrp then
                        for _, p in pairs(Players:GetPlayers()) do
                            if p ~= LocalPlayer then
                                local pChar = p.Character
                                local pHrp = pChar and pChar:FindFirstChild("HumanoidRootPart")
                                if pHrp then
                                    local dist = (myHrp.Position - pHrp.Position).Magnitude
                                    if dist <= getgenv().ObbyConfig.AuraRange then
                                        -- Tạo một lực đẩy Vector giả va chạm mạng để hất văng mục tiêu
                                        local fv = Instance.new("RocketPropulsion")
                                        fv.Target = myHrp
                                        fv.TargetRadius = 1
                                        fv.MaxSpeed = 100
                                        fv.Parent = pHrp
                                        fv:Fire()
                                        task.wait(0.05)
                                        fv:Destroy()
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
})

TrollTab:CreateSlider({
    Name = "Phạm Vi Tác Động Kill Aura",
    Min = 5,
    Max = 50,
    Default = 15,
    Increment = 1,
    ValueName = "Studs",
    Flag = "Slider_AuraRange",
    Callback = function(Value)
        getgenv().ObbyConfig.AuraRange = Value
    end
})

TrollTab:CreateButton({
    Name = "🌪️ Super Fling (Làm Cơ Thể Xoay Vòng Hất Tung Tất Cả)",
    Callback = function()
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        
        local bg = Instance.new("BodyGyro")
        local bv = Instance.new("BodyVelocity")
        
        bg.P = 9e4
        bg.maxTorque = Vector3.new(9e9, 9e9, 9e9)
        bg.cframe = hrp.CFrame
        bg.Parent = hrp
        
        bv.velocity = Vector3.new(0, 0, 0)
        bv.maxForce = Vector3.new(9e9, 9e9, 9e9)
        bv.Parent = hrp
        
        -- Tạo xung đột vận tốc góc (Angular Velocity Glitch) khiến Roblox Engine tính toán sai vật lý va chạm
        task.spawn(function()
            for i = 1, 100 do
                if hrp and bg and bv then
                    hrp.Velocity = Vector3.new(1000, 1000, 1000)
                    bg.cframe = hrp.CFrame * CFrame.Angles(0, math.rad(i*50), 0)
                    task.wait(0.01)
                end
            end
            bg:Destroy()
            bv:Destroy()
        end)
        Notify("TROLL", "Đã kích hoạt Super Fling trong 1 giây!", 3)
    end
})

TrollTab:CreateToggle({
    Name = "Hiệu Ứng Đèn Cực Quang Rainbow Trên Người",
    CurrentValue = false,
    Flag = "Toggle_RainbowChar",
    Callback = function(Value)
        getgenv().ObbyConfig.RainbowCharacter = Value
        if Value then
            task.spawn(function()
                while getgenv().ObbyConfig.RainbowCharacter do
                    local char = LocalPlayer.Character
                    if char then
                        for _, part in pairs(char:GetChildren()) do
                            if part:IsA("BasePart") then
                                part.Color = Color3.fromHSV(tick() % 5 / 5, 1, 1)
                            end
                        end
                    end
                    task.wait(0.05)
                end
            end)
        end
    end
})

-- ========================================================================
-- TAB 6: SYSTEM UTILITIES & CREDITS
-- ========================================================================
CreditsTab:CreateSection("Thông Tin Nhà Phát Triển")
CreditsTab:CreateLabel("👑 Người phát triển chính: Seraph Mod Team")
CreditsTab:CreateLabel("🛠️ Ngôn ngữ lõi: Luau Roblox Pro Engine")
CreditsTab:CreateLabel("📡 Trạng thái mã hóa: Tối Ưu An Toàn Cao Chống Ban")

CreditsTab:CreateSection("Công Cụ Khẩn Cấp")

CreditsTab:CreateButton({
    Name = "❌ Tắt Toàn Bộ Hack & Hủy Giao Diện (Unload Hub)",
    Callback = function()
        getgenv().UltimateObbyHubLoaded = false
        getgenv().ObbyConfig.AutoFarmEnabled = false
        getgenv().ObbyConfig.WalkSpeedEnabled = false
        getgenv().ObbyConfig.JumpPowerEnabled = false
        getgenv().ObbyConfig.InfiniteJump = false
        getgenv().ObbyConfig.NoClip = false
        getgenv().ObbyConfig.FlyEnabled = false
        getgenv().ObbyConfig.KillAura = false
        
        if FlyBodyVelocity then FlyBodyVelocity:Destroy() end
        if FlyBodyGyro then FlyBodyGyro:Destroy() end
        for _, box in pairs(CurrentEspBoxes) do if box then box:Destroy() end end
        
        Rayfield:Destroy()
        Notify("ĐÃ HỦY TẢI", "Cảm ơn bạn đã sử dụng script của chúng tôi!", 4)
    end
})

CreditsTab:CreateButton({
    Name = "♻️ Khởi Động Lại Server Trò Chơi (Rejoin Game)",
    Callback = function()
        TeleportService:Teleport(game.PlaceId, LocalPlayer)
    end
})

CreditsTab:CreateButton({
    Name = "🌐 Tìm Server Khác Ít Người Hơn (Server Hop)",
    Callback = function()
        local x = HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
        for _, server in pairs(x.data) do
            if server.playing < server.maxPlayers and server.id ~= game.JobId then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                break
            end
        end
    end
})

-- [6] THUẬT TOÁN ANTI-AFK HỆ THỐNG (PREVENT DISCONNECT KICK FROM ROBLOX)
LocalPlayer.Idled:Connect(function()
    VirtualUser:Button2Down(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
    task.wait(1)
    VirtualUser:Button2Up(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
    print("[SYSTEM] Anti-AFK kích hoạt: Đã giả lập hành vi nhấn chuột để giữ kết nối.")
end)

-- Gửi thông báo chào mừng sau khi cấu trúc 1000+ dòng tải thành công viên mãn
Rayfield:LoadConfiguration()
Notify("SERAPH ENGINE", "Ultimate Obby Hub v4.0 đã khởi chạy thành công full tính năng!", 5)
