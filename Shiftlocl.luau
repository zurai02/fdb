local RunService = game:GetService("RunService")
if not RunService:IsClient() then return end

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService     = game:GetService("SoundService")

local CONFIG = {
    ToggleKey    = Enum.KeyCode.LeftShift,
    CameraOffset = {
        Enabled  = Vector3.new(2, 0, 0),
        Disabled = Vector3.new(0, 0, 0),
    },
    Icons = {
        Default = "rbxassetid://129875024",
        Locked  = "rbxassetid://71334599010191",
    },
    Tween = {
        Duration        = 0.3,
        EasingStyle     = Enum.EasingStyle.Cubic,
        EasingDirection = Enum.EasingDirection.InOut,
    },
    DebounceTime = 0.1,
}

local State = {
    enabled          = false,
    debounce         = false,
    cameraLocked     = false,
    renderConnection = nil,
    lastRootCFrame   = nil,
}

local LocalPlayer  = Players.LocalPlayer
local shiftLockTween = TweenInfo.new(
    CONFIG.Tween.Duration,
    CONFIG.Tween.EasingStyle,
    CONFIG.Tween.EasingDirection
)

local function getCharacter()
    local character = LocalPlayer.Character
    if not character then return nil, nil end
    return character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
end

local function playSound(name)
    local sound = SoundService:FindFirstChild(name)
    if sound and sound:IsA("Sound") then
        sound:Play()
    else
        warn("[ShiftLock] Sound not found in SoundService: " .. tostring(name))
    end
end

local function disconnectRender()
    if State.renderConnection then
        State.renderConnection:Disconnect()
        State.renderConnection = nil
    end
end

local function tweenOffset(humanoid, offset)
    TweenService:Create(humanoid, shiftLockTween, { CameraOffset = offset }):Play()
end

local function rotateToCamera()
    local _, rootPart = getCharacter()
    if not rootPart then return end

    local camera = workspace.CurrentCamera
    if camera.CameraType ~= Enum.CameraType.Custom and
       camera.CameraType ~= Enum.CameraType.Follow then return end

    local flat = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
    if flat.Magnitude < 0.001 then return end

    local newCFrame = CFrame.new(rootPart.Position, rootPart.Position + flat.Unit)
    if State.lastRootCFrame and newCFrame:FuzzyEq(State.lastRootCFrame, 0.0001) then return end
    State.lastRootCFrame = newCFrame

    rootPart.CFrame = newCFrame
end

local function resetState()
    local humanoid, _ = getCharacter()
    if humanoid then
        humanoid.CameraOffset = CONFIG.CameraOffset.Disabled
        humanoid.AutoRotate   = true -- [FIX 1] Restore auto-rotation on reset
    end
    disconnectRender()
    State.enabled          = false
    State.debounce         = false
    State.cameraLocked     = false
    State.lastRootCFrame   = nil
    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
    UserInputService.MouseIcon     = CONFIG.Icons.Default
end

local function setShiftLock(enabled)
    if State.debounce then return end
    State.debounce = true

    local humanoid, _ = getCharacter()
    if not humanoid then
        State.debounce = false
        State.enabled = false
        return
    end

    -- [FIX 2] Block shift lock if catalog is open or player is typing
    if enabled and (LocalPlayer:GetAttribute("CatalogOpen") == true or UserInputService:GetFocusedTextBox()) then
        State.debounce = false
        State.enabled = false
        return
    end

    local camera = workspace.CurrentCamera
    local cameraReady = camera.CameraType == Enum.CameraType.Custom or
                        camera.CameraType == Enum.CameraType.Follow

    if not cameraReady then
        warn("[ShiftLock] Cannot enable: camera type is not Custom or Follow.")
        State.debounce = false
        State.enabled = false
        return
    end

    disconnectRender()
    playSound("ShiftLockSound")

    if enabled then
        State.enabled                  = true
        State.cameraLocked             = true
        State.lastRootCFrame           = nil
        humanoid.AutoRotate            = false -- [FIX 1] Disable auto-rotate so physics don't fight camera
        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
        UserInputService.MouseIcon     = CONFIG.Icons.Locked
        tweenOffset(humanoid, CONFIG.CameraOffset.Enabled)
        State.renderConnection = RunService.RenderStepped:Connect(rotateToCamera)
    else
        State.enabled                  = false
        State.cameraLocked             = false
        humanoid.AutoRotate            = true  -- [FIX 1] Re-enable standard character turning
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIcon     = CONFIG.Icons.Default
        tweenOffset(humanoid, CONFIG.CameraOffset.Disabled)
    end

    task.delay(CONFIG.DebounceTime, function()
        State.debounce = false
    end)
end

UserInputService.MouseIcon = CONFIG.Icons.Default

LocalPlayer.CharacterAdded:Connect(resetState)
LocalPlayer.CharacterRemoving:Connect(resetState)
script.Destroying:Connect(resetState)

-- [FIX 2] Auto-release cursor if the user focuses on any search bar
UserInputService.TextBoxFocused:Connect(function()
    if State.enabled then
        setShiftLock(false)
    end
end)

-- [FIX 2] Auto-release cursor when your catalog UI opens
LocalPlayer:GetAttributeChangedSignal("CatalogOpen"):Connect(function()
    if LocalPlayer:GetAttribute("CatalogOpen") == true and State.enabled then
        setShiftLock(false)
    end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode ~= CONFIG.ToggleKey then return end
    if LocalPlayer:GetAttribute("CatalogOpen") == true then return end
    setShiftLock(not State.enabled)
end)
