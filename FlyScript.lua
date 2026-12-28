local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()

local MIN_SPEED, MAX_SPEED, STEP = 10, 300, 10
local speed = 50
local flying = false
local attachment, velocity, orientation, flyingHumanoid

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "FlyGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function makeButton(text, x, width)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(width, 40)
	button.Position = UDim2.new(0, x, 0.5, 0)
	button.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.Text = text
	button.Parent = gui
	Instance.new("UICorner").Parent = button
	return button
end

local toggleButton = makeButton("Fly: OFF", 10, 100)
local slowerButton = makeButton("-", 115, 40)
local speedButton = makeButton("Speed: " .. speed, 160, 110)
local fasterButton = makeButton("+", 275, 40)
speedButton.AutoButtonColor = false

local function changeSpeed(amount)
	speed = math.clamp(speed + amount, MIN_SPEED, MAX_SPEED)
	speedButton.Text = "Speed: " .. speed
end

local function stopFlying()
	flying = false
	toggleButton.Text = "Fly: OFF"

	if velocity then velocity:Destroy() end
	if orientation then orientation:Destroy() end
	if attachment then attachment:Destroy() end
	velocity, orientation, attachment = nil, nil, nil

	if flyingHumanoid and flyingHumanoid.Health > 0 then
		flyingHumanoid.PlatformStand = false
		flyingHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	flyingHumanoid = nil
end

local function startFlying()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end

	flying = true
	flyingHumanoid = humanoid
	toggleButton.Text = "Fly: ON"
	humanoid.Sit = false
	humanoid.PlatformStand = true

	attachment = Instance.new("Attachment")
	attachment.Parent = root

	velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.MaxForce = math.huge
	velocity.VectorVelocity = Vector3.zero
	velocity.Parent = root

	orientation = Instance.new("AlignOrientation")
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.Attachment0 = attachment
	orientation.MaxTorque = math.huge
	orientation.Responsiveness = 50
	orientation.CFrame = root.CFrame.Rotation
	orientation.Parent = root
end

local function toggle()
	if flying then stopFlying() else startFlying() end
end

toggleButton.Activated:Connect(toggle)
slowerButton.Activated:Connect(function() changeSpeed(-STEP) end)
fasterButton.Activated:Connect(function() changeSpeed(STEP) end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.F then
		toggle()
	elseif input.KeyCode == Enum.KeyCode.Equals then
		changeSpeed(STEP)
	elseif input.KeyCode == Enum.KeyCode.Minus then
		changeSpeed(-STEP)
	end
end)

RunService.RenderStepped:Connect(function()
	if not flying then return end

	-- Stop if the character died or was removed
	if not flyingHumanoid.Parent or flyingHumanoid.Health <= 0 or not velocity.Parent then
		stopFlying()
		return
	end

	local camera = workspace.CurrentCamera
	local move = controls:GetMoveVector() -- keyboard, thumbstick or gamepad

	local vertical = 0
	if not UserInputService:GetFocusedTextBox() then
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical -= 1 end
	end

	local direction = camera.CFrame.RightVector * move.X
		- camera.CFrame.LookVector * move.Z
		+ Vector3.yAxis * vertical

	if direction.Magnitude > 1 then
		direction = direction.Unit
	end

	velocity.VectorVelocity = direction * speed
	orientation.CFrame = camera.CFrame.Rotation
end)
player.CharacterRemoving:Connect(stopFlying)
