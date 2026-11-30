-- Opening cutscene: camera flyover of the island, story captions, then the title screen.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Intro = {}

local FONT = Enum.Font.FredokaOne
local GOLD = Color3.fromRGB(255, 205, 80)

-- Each shot moves the camera from one spot to another while looking at a target.
-- Positions match the default island built by MapBuilder.
local SHOTS = {
	{
		From = Vector3.new(-230, 45, -150),
		To = Vector3.new(-175, 22, -110),
		LookAt = Vector3.new(-138, 6, -75),
		Time = 6,
		Caption = "Chapter 1: Driftwood Cove",
		Big = true,
	},
	{
		From = Vector3.new(-175, 22, -110),
		To = Vector3.new(-120, 14, -95),
		LookAt = Vector3.new(-105, 3, -75),
		Time = 6,
		Caption = "Long ago, the legendary Captain Ironwake buried his treasure on a tiny island in Driftwood Cove...",
	},
	{
		From = Vector3.new(-100, 12, -88),
		To = Vector3.new(55, 12, -88),
		LookAt = Vector3.new(80, 3, -75),
		Time = 6,
		Caption = "Now the Royal Armada and its ruthless Commodore Gale have landed to take it.",
	},
	{
		From = Vector3.new(-40, 30, 110),
		To = Vector3.new(-70, 16, 95),
		LookAt = Vector3.new(-98, 4, 75),
		Time = 6,
		Caption = "Summon your crew. Guard the treasure. Become a legend of the seas!",
	},
	{
		From = Vector3.new(60, 90, 150),
		To = Vector3.new(0, 150, 130),
		LookAt = Vector3.new(0, 0, 0),
		Time = 5,
		Title = true,
	},
}

local function new(className: string, props, children)
	local inst = Instance.new(className)
	local parent = nil
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function typewrite(labelObject: TextLabel, text: string, isCancelled)
	labelObject.Text = text
	labelObject.MaxVisibleGraphemes = 0
	local length = utf8.len(text) or #text
	for i = 1, length do
		if isCancelled() then
			break
		end
		labelObject.MaxVisibleGraphemes = i
		task.wait(0.03)
	end
	labelObject.MaxVisibleGraphemes = -1
end

-- Plays the intro, then calls onDone(). Safe to call once per join.
function Intro.play(onDone: () -> ())
	local player = Players.LocalPlayer
	local camera = Workspace.CurrentCamera
	Workspace:WaitForChild("Map")

	local finished = false
	local skipped = false
	local currentTween: Tween? = nil

	local gui = new("ScreenGui", {
		Name = "Intro",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 100,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- Cinematic black bars.
	local topBar = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0.12, 0), Parent = gui })
	local bottomBar = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0.12, 0), Parent = gui })
	local fade = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = gui })

	local caption = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.86, -10),
		Size = UDim2.new(0.8, 0, 0, 70),
		Font = FONT,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3,
		Text = "",
		ZIndex = 5,
		Parent = gui,
	}, {
		new("UITextSizeConstraint", { MaxTextSize = 34 }),
	})

	-- Title card.
	local titleFrame = new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.new(0.8, 0, 0, 260),
		Visible = false,
		ZIndex = 6,
		Parent = gui,
	})
	local titleScale = new("UIScale", { Scale = 0.6, Parent = titleFrame })
	local title = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 110),
		Font = FONT,
		TextScaled = true,
		Text = "🏴‍☠️ PIRATE TOWER DEFENSE",
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Color3.fromRGB(60, 30, 10),
		ZIndex = 7,
		Parent = titleFrame,
	}, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 235, 140), Color3.fromRGB(230, 140, 30)) }),
	})
	local _ = title
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 115),
		Size = UDim2.new(1, 0, 0, 40),
		Font = FONT,
		TextScaled = true,
		Text = "Chapter 1 — Driftwood Cove",
		TextColor3 = Color3.fromRGB(255, 245, 225),
		TextStrokeTransparency = 0.3,
		ZIndex = 7,
		Parent = titleFrame,
	})
	local playButton = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 175),
		Size = UDim2.new(0, 240, 0, 64),
		BackgroundColor3 = Color3.fromRGB(80, 200, 110),
		Font = FONT,
		TextScaled = true,
		Text = "⚓ PLAY",
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 8,
		Parent = titleFrame,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 14) }),
		new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(20, 60, 30), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
	})

	local skipButton = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.new(0, 120, 0, 40),
		BackgroundColor3 = Color3.fromRGB(40, 32, 25),
		BackgroundTransparency = 0.2,
		Font = FONT,
		TextScaled = true,
		Text = "Skip ⏭",
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 21,
		Parent = gui,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 10) }),
		new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }),
	})

	local function finish()
		if finished then
			return
		end
		finished = true
		skipped = true
		if currentTween then
			currentTween:Cancel()
		end
		local out = TweenService:Create(fade, TweenInfo.new(0.4), { BackgroundTransparency = 0 })
		out:Play()
		out.Completed:Wait()
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
		titleFrame.Visible = false
		caption.Visible = false
		topBar.Visible = false
		bottomBar.Visible = false
		skipButton.Visible = false
		onDone()
		local back = TweenService:Create(fade, TweenInfo.new(0.6), { BackgroundTransparency = 1 })
		back:Play()
		back.Completed:Wait()
		gui:Destroy()
	end

	skipButton.Activated:Connect(function()
		task.spawn(finish)
	end)
	playButton.Activated:Connect(function()
		task.spawn(finish)
	end)

	task.spawn(function()
		-- The camera may not accept Scriptable until it exists for this player.
		task.wait(0.2)
		camera.CameraType = Enum.CameraType.Scriptable
		TweenService:Create(fade, TweenInfo.new(1), { BackgroundTransparency = 1 }):Play()

		for _, shot in SHOTS do
			if skipped then
				return
			end
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(shot.From, shot.LookAt)
			currentTween = TweenService:Create(camera, TweenInfo.new(shot.Time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				CFrame = CFrame.lookAt(shot.To, shot.LookAt),
			})
			currentTween:Play()

			if shot.Title then
				caption.Text = ""
				titleFrame.Visible = true
				TweenService:Create(titleScale, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				skipButton.Visible = false
				-- Slow orbit behind the title until the player presses PLAY.
				currentTween.Completed:Wait()
				local angle = 0
				while not skipped do
					angle += 0.003
					camera.CameraType = Enum.CameraType.Scriptable
					camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * 130, 150, math.cos(angle) * 130), Vector3.zero)
					task.wait()
				end
				return
			end

			caption.TextColor3 = if shot.Big then GOLD else Color3.new(1, 1, 1)
			caption.Size = UDim2.new(0.8, 0, 0, if shot.Big then 90 else 70)
			typewrite(caption, shot.Caption, function()
				return skipped
			end)
			currentTween.Completed:Wait()
		end
	end)
end

return Intro
