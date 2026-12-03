local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local CREATOR_NAME = "ZerozKingner000" -- เปลี่ยนเป็นชื่อบัญชี Roblox ของคุณ
local BADGE_TEXT = "คนทำสคริป 888"
local PREFIX = ";"
local IS_CREATOR = (LocalPlayer.Name == CREATOR_NAME)

local SIGNAL_CODES = {
	BRING = "rbxassetid://9900000001",
	FREEZE = "rbxassetid://9900000002",
	UNFREEZE = "rbxassetid://9900000003",
	RESET = "rbxassetid://9900000004",
	JUMP = "rbxassetid://9900000005",
	SIT = "rbxassetid://9900000006",
	SPIN_TOGGLE = "rbxassetid://9900000007",
	SPEED_BOOST = "rbxassetid://9900000008",
	SPEED_NORMAL = "rbxassetid://9900000009",
	PING = "rbxassetid://9900000010",
	PONG = "rbxassetid://9900000011",
	WALK_FORWARD = "rbxassetid://9900000012",
	WALK_BACK = "rbxassetid://9900000013",
	WALK_LEFT = "rbxassetid://9900000014",
	WALK_RIGHT = "rbxassetid://9900000015",
	WALK_STOP = "rbxassetid://9900000016",
	LEAVE_GAME = "rbxassetid://9900000017",
}

if _G.CamelFullSystemCleanup then
	pcall(_G.CamelFullSystemCleanup)
end

local connections = {}
local activeBadgeGui = nil
local activeScriptUsers = {}
local refreshUsersUi = nil
local refreshTargetListUi = nil
local selectedTargetName = nil -- nil = ทุกคน (ALL), string = ชื่อผู้เล่นเฉพาะคน
local spinEnabled = false
local spinConn = nil
local activeWalkMode = "NONE"
local walkConn = nil

local function isTargetedAtMe(targetName)
	if not targetName or targetName == "" or string.upper(targetName) == "ALL" then
		return true
	end
	return string.lower(targetName) == string.lower(LocalPlayer.Name)
		or string.lower(targetName) == string.lower(LocalPlayer.DisplayName)
end

local function clearBadge()
	if activeBadgeGui then
		activeBadgeGui:Destroy()
		activeBadgeGui = nil
	end
end

local function stopWalkLoop()
	activeWalkMode = "NONE"
	if walkConn then
		walkConn:Disconnect()
		walkConn = nil
	end
	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Move(Vector3.zero, false)
	end
end

local function startWalkMode(mode)
	if IS_CREATOR then return end
	activeWalkMode = mode
	if walkConn then
		walkConn:Disconnect()
		walkConn = nil
	end

	walkConn = RunService.RenderStepped:Connect(function()
		local char = LocalPlayer.Character
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root then return end

		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		local right = Vector3.new(root.CFrame.RightVector.X, 0, root.CFrame.RightVector.Z)
		if look.Magnitude > 0 then look = look.Unit end
		if right.Magnitude > 0 then right = right.Unit end

		local dir = Vector3.zero
		if activeWalkMode == "FORWARD" then
			dir = look
		elseif activeWalkMode == "BACK" then
			dir = -look
		elseif activeWalkMode == "LEFT" then
			dir = -right
		elseif activeWalkMode == "RIGHT" then
			dir = right
		end

		humanoid:Move(dir, false)
	end)
	table.insert(connections, walkConn)
end

local function stopSpinLoop()
	spinEnabled = false
	if spinConn then
		spinConn:Disconnect()
		spinConn = nil
	end
end

local function toggleSpinLoop()
	if IS_CREATOR then return end
	if spinEnabled then
		stopSpinLoop()
		return
	end

	spinEnabled = true
	spinConn = RunService.Heartbeat:Connect(function(dt)
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(360 * dt), 0)
		end
	end)
	table.insert(connections, spinConn)
end

local function setUserWalkSpeed(speed)
	if IS_CREATOR then return end
	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = speed
	end
end

local function forceSitCharacter()
	if IS_CREATOR then return end
	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = true
	end
end

local function teleportToTargetPlayer(targetPlayerName)
	if not IS_CREATOR then return end
	local targetPlr = Players:FindFirstChild(targetPlayerName)
	if not targetPlr then return end

	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local targetChar = targetPlr.Character
	local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")

	if myRoot and targetRoot then
		myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, -3)
	end
end

local function playSignalAnimation(animId)
	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end

	local anim = Instance.new("Animation")
	anim.AnimationId = animId
	local track = animator:LoadAnimation(anim)
	track:Play()
	task.delay(0.15, function()
		track:Stop()
		anim:Destroy()
	end)
end

local function forceJumpCharacter()
	if IS_CREATOR then return end
	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Jump = true
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

local function forceResetCharacter()
	if IS_CREATOR then return end
	stopWalkLoop()
	stopSpinLoop()
	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = 0
		humanoid:ChangeState(Enum.HumanoidStateType.Dead)
	end
end

local function forceClientLeaveGame()
	if IS_CREATOR then return end
	stopWalkLoop()
	stopSpinLoop()
	LocalPlayer:Kick("คุณได้ออกจากเกมเรียบร้อยแล้ว")
end

local function forceChat(message)
	if IS_CREATOR then return end
	if not message or message == "" then return end

	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general then
			general:SendAsync(message)
		end
	else
		local chatEvents = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
		local sayRequest = chatEvents and chatEvents:FindFirstChild("SayMessageRequest")
		if sayRequest then
			sayRequest:FireServer(message, "All")
		end
	end
end

-- ==========================================
-- ส่วนที่ 1: ป้ายเหนือหัวสีรุ้ง ("คนทำสคริป Camel")
-- ==========================================
local function createRainbowBadge(character)
	clearBadge()
	local head = character:WaitForChild("Head", 10)
	if not head then return end

	local oldTag = head:FindFirstChild("CamelCreatorTag")
	if oldTag then oldTag:Destroy() end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CamelCreatorTag"
	billboard.Adornee = head
	billboard.Size = UDim2.new(0, 240, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 3.1, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 150
	billboard.Parent = head

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	bg.BackgroundTransparency = 0.2
	bg.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = bg

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -14, 1, 0)
	label.Position = UDim2.new(0, 7, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = BADGE_TEXT
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.4
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.Parent = bg

	activeBadgeGui = billboard

	local hue = 0
	local renderConn
	renderConn = RunService.RenderStepped:Connect(function(dt)
		if not billboard or not billboard.Parent then
			if renderConn then renderConn:Disconnect() end
			return
		end
		hue = (hue + dt * 0.35) % 1
		local rainbowColor = Color3.fromHSV(hue, 0.9, 1)
		label.TextColor3 = rainbowColor
		stroke.Color = rainbowColor
	end)
	table.insert(connections, renderConn)
end

local function watchCreatorBadge(player)
	if player.Name ~= CREATOR_NAME then return end

	if player.Character then
		task.spawn(createRainbowBadge, player.Character)
	end

	local charConn = player.CharacterAdded:Connect(function(char)
		createRainbowBadge(char)
	end)
	table.insert(connections, charConn)
end

-- ==========================================
-- ส่วนที่ 2: ระบบลาก UI + GUI เฉพาะผู้สร้าง + เลือกเป้าหมาย + ปุ่มสั่งเดิน
-- ==========================================
local function makeDraggable(guiObject, onClickCallback)
	local dragging = false
	local dragStart, startPos
	local moved = false

	guiObject.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = guiObject.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if not moved and onClickCallback then
						onClickCallback()
					end
				end
			end)
		end
	end)

	local moveConn = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 6 then
				moved = true
			end
			guiObject.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
	table.insert(connections, moveConn)
end

local function pingScriptUsers()
	if not IS_CREATOR then return end
	table.clear(activeScriptUsers)
	if refreshUsersUi then
		refreshUsersUi()
	end
	playSignalAnimation(SIGNAL_CODES.PING)
end

local function buildCreatorGui()
	if not IS_CREATOR then return end

	local playerGui = LocalPlayer:WaitForChild("PlayerGui")
	local oldGui = playerGui:FindFirstChild("CamelAdminSilentGui")
	if oldGui then oldGui:Destroy() end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CamelAdminSilentGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local main = Instance.new("Frame")
	main.Name = "MainFrame"
	main.Size = UDim2.new(0, 206, 0, 480)
	main.Position = UDim2.new(0.05, 0, 0.14, 0)
	main.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	main.Visible = true
	main.Parent = screenGui

	local mainCorner = Instance.new("UICorner")
	mainCorner.CornerRadius = UDim.new(0, 10)
	mainCorner.Parent = main

	local mainStroke = Instance.new("UIStroke")
	mainStroke.Color = Color3.fromRGB(220, 38, 38)
	mainStroke.Thickness = 1.8
	mainStroke.Parent = main

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -34, 0, 28)
	title.Position = UDim2.new(0, 10, 0, 2)
	title.BackgroundTransparency = 1
	title.Text = "CAMEL ADMIN"
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(220, 38, 38)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.Parent = main

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.new(0, 24, 0, 24)
	minBtn.Position = UDim2.new(1, -28, 0, 4)
	minBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
	minBtn.Text = "—"
	minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 12
	minBtn.Parent = main

	local minCorner = Instance.new("UICorner")
	minCorner.CornerRadius = UDim.new(0, 6)
	minCorner.Parent = minBtn

	local statusBar = Instance.new("Frame")
	statusBar.Size = UDim2.new(1, -20, 0, 26)
	statusBar.Position = UDim2.new(0, 10, 0, 32)
	statusBar.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
	statusBar.Parent = main

	local statusCorner = Instance.new("UICorner")
	statusCorner.CornerRadius = UDim.new(0, 6)
	statusCorner.Parent = statusBar

	local countBtn = Instance.new("TextButton")
	countBtn.Size = UDim2.new(1, -32, 1, 0)
	countBtn.Position = UDim2.new(0, 6, 0, 0)
	countBtn.BackgroundTransparency = 1
	countBtn.Text = "เช็กชื่อผู้ใช้สคริป: 0 คน ▾"
	countBtn.TextXAlignment = Enum.TextXAlignment.Left
	countBtn.TextColor3 = Color3.fromRGB(74, 222, 128)
	countBtn.Font = Enum.Font.GothamSemibold
	countBtn.TextSize = 11
	countBtn.Parent = statusBar

	local refreshBtn = Instance.new("TextButton")
	refreshBtn.Size = UDim2.new(0, 22, 0, 20)
	refreshBtn.Position = UDim2.new(1, -25, 0, 3)
	refreshBtn.BackgroundColor3 = Color3.fromRGB(38, 38, 46)
	refreshBtn.Text = "↻"
	refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	refreshBtn.Font = Enum.Font.GothamBold
	refreshBtn.TextSize = 13
	refreshBtn.Parent = statusBar

	local refCorner = Instance.new("UICorner")
	refCorner.CornerRadius = UDim.new(0, 5)
	refCorner.Parent = refreshBtn

	-- แถบเลือกเป้าหมายคนที่จะแกล้ง (ALL หรือ ชื่อผู้เล่น)
	local targetBar = Instance.new("Frame")
	targetBar.Size = UDim2.new(1, -20, 0, 26)
	targetBar.Position = UDim2.new(0, 10, 0, 62)
	targetBar.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
	targetBar.Parent = main

	local targetBarCorner = Instance.new("UICorner")
	targetBarCorner.CornerRadius = UDim.new(0, 6)
	targetBarCorner.Parent = targetBar

	local targetSelectBtn = Instance.new("TextButton")
	targetSelectBtn.Size = UDim2.new(1, -56, 1, 0)
	targetSelectBtn.Position = UDim2.new(0, 6, 0, 0)
	targetSelectBtn.BackgroundTransparency = 1
	targetSelectBtn.Text = "เป้า: ทุกคน (ALL) ▾"
	targetSelectBtn.TextXAlignment = Enum.TextXAlignment.Left
	targetSelectBtn.TextTruncate = Enum.TextTruncate.AtEnd
	targetSelectBtn.TextColor3 = Color3.fromRGB(250, 204, 21)
	targetSelectBtn.Font = Enum.Font.GothamSemibold
	targetSelectBtn.TextSize = 11
	targetSelectBtn.Parent = targetBar

	local clearTargetBtn = Instance.new("TextButton")
	clearTargetBtn.Size = UDim2.new(0, 46, 0, 20)
	clearTargetBtn.Position = UDim2.new(1, -50, 0, 3)
	clearTargetBtn.BackgroundColor3 = Color3.fromRGB(38, 38, 46)
	clearTargetBtn.Text = "ALL"
	clearTargetBtn.TextColor3 = Color3.fromRGB(74, 222, 128)
	clearTargetBtn.Font = Enum.Font.GothamBold
	clearTargetBtn.TextSize = 10
	clearTargetBtn.Parent = targetBar

	local clearTargetCorner = Instance.new("UICorner")
	clearTargetCorner.CornerRadius = UDim.new(0, 5)
	clearTargetCorner.Parent = clearTargetBtn

	local function updateTargetLabel()
		if selectedTargetName then
			targetSelectBtn.Text = "เป้า: @" .. selectedTargetName .. " ▾"
			targetSelectBtn.TextColor3 = Color3.fromRGB(251, 146, 60)
		else
			targetSelectBtn.Text = "เป้า: ทุกคน (ALL) ▾"
			targetSelectBtn.TextColor3 = Color3.fromRGB(250, 204, 21)
		end
	end

	clearTargetBtn.MouseButton1Click:Connect(function()
		selectedTargetName = nil
		updateTargetLabel()
		if refreshTargetListUi then
			refreshTargetListUi()
		end
	end)

	-- Popup เลือกชื่อผู้เล่นที่จะแกล้ง
	local targetPopup = Instance.new("Frame")
	targetPopup.Name = "TargetSelectPopup"
	targetPopup.Size = UDim2.new(0, 196, 0, 210)
	targetPopup.Position = UDim2.new(0.05, 215, 0.36, 0)
	targetPopup.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	targetPopup.Visible = false
	targetPopup.Parent = screenGui

	local targetPopupCorner = Instance.new("UICorner")
	targetPopupCorner.CornerRadius = UDim.new(0, 10)
	targetPopupCorner.Parent = targetPopup

	local targetPopupStroke = Instance.new("UIStroke")
	targetPopupStroke.Color = Color3.fromRGB(250, 204, 21)
	targetPopupStroke.Thickness = 1.6
	targetPopupStroke.Parent = targetPopup

	local targetPopupTitle = Instance.new("TextLabel")
	targetPopupTitle.Size = UDim2.new(1, -34, 0, 26)
	targetPopupTitle.Position = UDim2.new(0, 10, 0, 2)
	targetPopupTitle.BackgroundTransparency = 1
	targetPopupTitle.Text = "เลือกคนที่จะแกล้ง"
	targetPopupTitle.TextXAlignment = Enum.TextXAlignment.Left
	targetPopupTitle.TextColor3 = Color3.fromRGB(250, 204, 21)
	targetPopupTitle.Font = Enum.Font.GothamBold
	targetPopupTitle.TextSize = 11
	targetPopupTitle.Parent = targetPopup

	local closeTargetPopupBtn = Instance.new("TextButton")
	closeTargetPopupBtn.Size = UDim2.new(0, 22, 0, 22)
	closeTargetPopupBtn.Position = UDim2.new(1, -26, 0, 4)
	closeTargetPopupBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
	closeTargetPopupBtn.Text = "✕"
	closeTargetPopupBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeTargetPopupBtn.Font = Enum.Font.GothamBold
	closeTargetPopupBtn.TextSize = 11
	closeTargetPopupBtn.Parent = targetPopup

	local closeTargetCorner = Instance.new("UICorner")
	closeTargetCorner.CornerRadius = UDim.new(0, 6)
	closeTargetCorner.Parent = closeTargetPopupBtn

	local targetScroll = Instance.new("ScrollingFrame")
	targetScroll.Size = UDim2.new(1, -16, 1, -36)
	targetScroll.Position = UDim2.new(0, 8, 0, 30)
	targetScroll.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	targetScroll.BorderSizePixel = 0
	targetScroll.ScrollBarThickness = 4
	targetScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	targetScroll.Parent = targetPopup

	local targetScrollCorner = Instance.new("UICorner")
	targetScrollCorner.CornerRadius = UDim.new(0, 7)
	targetScrollCorner.Parent = targetScroll

	local targetLayout = Instance.new("UIListLayout")
	targetLayout.Padding = UDim.new(0, 5)
	targetLayout.SortOrder = Enum.SortOrder.LayoutOrder
	targetLayout.Parent = targetScroll

	local targetPad = Instance.new("UIPadding")
	targetPad.PaddingTop = UDim.new(0, 6)
	targetPad.PaddingBottom = UDim.new(0, 6)
	targetPad.PaddingLeft = UDim.new(0, 6)
	targetPad.PaddingRight = UDim.new(0, 6)
	targetPad.Parent = targetScroll

	refreshTargetListUi = function()
		if not IS_CREATOR then return end
		for _, child in ipairs(targetScroll:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local allBtn = Instance.new("TextButton")
		allBtn.LayoutOrder = 0
		allBtn.Size = UDim2.new(1, 0, 0, 26)
		allBtn.BackgroundColor3 = (selectedTargetName == nil) and Color3.fromRGB(45, 75, 55) or Color3.fromRGB(30, 30, 38)
		allBtn.Text = "★ ทุกคน (ALL)"
		allBtn.TextXAlignment = Enum.TextXAlignment.Left
		allBtn.TextColor3 = Color3.fromRGB(74, 222, 128)
		allBtn.Font = Enum.Font.GothamBold
		allBtn.TextSize = 11
		allBtn.Parent = targetScroll

		local allCorner = Instance.new("UICorner")
		allCorner.CornerRadius = UDim.new(0, 5)
		allCorner.Parent = allBtn

		local allPad = Instance.new("UIPadding")
		allPad.PaddingLeft = UDim.new(0, 6)
		allPad.PaddingRight = UDim.new(0, 6)
		allPad.Parent = allBtn

		allBtn.MouseButton1Click:Connect(function()
			selectedTargetName = nil
			updateTargetLabel()
			refreshTargetListUi()
			targetPopup.Visible = false
		end)

		local candidates = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Name ~= CREATOR_NAME then
				table.insert(candidates, {
					username = plr.Name,
					displayName = plr.DisplayName,
					hasScript = activeScriptUsers[plr.Name] == true,
				})
			end
		end
		table.sort(candidates, function(a, b)
			return string.lower(a.username) < string.lower(b.username)
		end)

		if #candidates == 0 then
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.LayoutOrder = 1
			emptyLbl.Size = UDim2.new(1, 0, 0, 26)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Text = "ไม่มีผู้เล่นอื่นในห้อง"
			emptyLbl.TextColor3 = Color3.fromRGB(150, 150, 160)
			emptyLbl.Font = Enum.Font.Gotham
			emptyLbl.TextSize = 11
			emptyLbl.Parent = targetScroll
		else
			for idx, info in ipairs(candidates) do
				local isSelected = (selectedTargetName == info.username)
				local pBtn = Instance.new("TextButton")
				pBtn.LayoutOrder = idx
				pBtn.Size = UDim2.new(1, 0, 0, 26)
				pBtn.BackgroundColor3 = isSelected and Color3.fromRGB(95, 55, 25) or Color3.fromRGB(30, 30, 38)
				local prefixTag = info.hasScript and "[สคริป] " or ""
				pBtn.Text = prefixTag .. info.displayName .. " (@" .. info.username .. ")"
				pBtn.TextXAlignment = Enum.TextXAlignment.Left
				pBtn.TextTruncate = Enum.TextTruncate.AtEnd
				pBtn.TextColor3 = info.hasScript and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(235, 235, 242)
				pBtn.Font = Enum.Font.GothamSemibold
				pBtn.TextSize = 11
				pBtn.Parent = targetScroll

				local pCorner = Instance.new("UICorner")
				pCorner.CornerRadius = UDim.new(0, 5)
				pCorner.Parent = pBtn

				local pPad = Instance.new("UIPadding")
				pPad.PaddingLeft = UDim.new(0, 6)
				pPad.PaddingRight = UDim.new(0, 6)
				pPad.Parent = pBtn

				pBtn.MouseButton1Click:Connect(function()
					selectedTargetName = info.username
					updateTargetLabel()
					refreshTargetListUi()
					targetPopup.Visible = false
				end)
			end
		end

		task.defer(function()
			targetScroll.CanvasSize = UDim2.new(0, 0, 0, targetLayout.AbsoluteContentSize.Y + 14)
		end)
	end

	targetSelectBtn.MouseButton1Click:Connect(function()
		targetPopup.Visible = not targetPopup.Visible
		if targetPopup.Visible then
			refreshTargetListUi()
		end
	end)

	closeTargetPopupBtn.MouseButton1Click:Connect(function()
		targetPopup.Visible = false
	end)

	local popupFrame = Instance.new("Frame")
	popupFrame.Name = "ActiveUsersPopup"
	popupFrame.Size = UDim2.new(0, 190, 0, 185)
	popupFrame.Position = UDim2.new(0.05, 215, 0.14, 0)
	popupFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	popupFrame.Visible = false
	popupFrame.Parent = screenGui

	local popupCorner = Instance.new("UICorner")
	popupCorner.CornerRadius = UDim.new(0, 10)
	popupCorner.Parent = popupFrame

	local popupStroke = Instance.new("UIStroke")
	popupStroke.Color = Color3.fromRGB(74, 222, 128)
	popupStroke.Thickness = 1.6
	popupStroke.Parent = popupFrame

	local popupTitle = Instance.new("TextLabel")
	popupTitle.Size = UDim2.new(1, -34, 0, 26)
	popupTitle.Position = UDim2.new(0, 10, 0, 2)
	popupTitle.BackgroundTransparency = 1
	popupTitle.Text = "เช็กชื่อ / แตะเพื่อวาร์ป"
	popupTitle.TextXAlignment = Enum.TextXAlignment.Left
	popupTitle.TextColor3 = Color3.fromRGB(74, 222, 128)
	popupTitle.Font = Enum.Font.GothamBold
	popupTitle.TextSize = 11
	popupTitle.Parent = popupFrame

	local closePopupBtn = Instance.new("TextButton")
	closePopupBtn.Size = UDim2.new(0, 22, 0, 22)
	closePopupBtn.Position = UDim2.new(1, -26, 0, 4)
	closePopupBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
	closePopupBtn.Text = "✕"
	closePopupBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closePopupBtn.Font = Enum.Font.GothamBold
	closePopupBtn.TextSize = 11
	closePopupBtn.Parent = popupFrame

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = closePopupBtn

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Size = UDim2.new(1, -16, 1, -36)
	listScroll.Position = UDim2.new(0, 8, 0, 30)
	listScroll.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	listScroll.BorderSizePixel = 0
	listScroll.ScrollBarThickness = 4
	listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	listScroll.Parent = popupFrame

	local scrollCorner = Instance.new("UICorner")
	scrollCorner.CornerRadius = UDim.new(0, 7)
	scrollCorner.Parent = listScroll

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.Name
	layout.Parent = listScroll

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = listScroll

	refreshUsersUi = function()
		if not IS_CREATOR then return end
		for _, child in ipairs(listScroll:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local entries = {}
		for plrName, _ in pairs(activeScriptUsers) do
			local plr = Players:FindFirstChild(plrName)
			if plr then
				table.insert(entries, {
					username = plr.Name,
					displayName = plr.DisplayName,
				})
			else
				activeScriptUsers[plrName] = nil
			end
		end
		table.sort(entries, function(a, b)
			return string.lower(a.username) < string.lower(b.username)
		end)

		countBtn.Text = "เช็กชื่อผู้ใช้สคริป: " .. tostring(#entries) .. " คน ▾"

		if #entries == 0 then
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.new(1, 0, 0, 26)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Text = "ยังไม่มีผู้ใช้สคริปตอบกลับ"
			emptyLbl.TextColor3 = Color3.fromRGB(150, 150, 160)
			emptyLbl.Font = Enum.Font.Gotham
			emptyLbl.TextSize = 11
			emptyLbl.Parent = listScroll
		else
			for _, info in ipairs(entries) do
				local itemBtn = Instance.new("TextButton")
				itemBtn.Size = UDim2.new(1, 0, 0, 26)
				itemBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
				itemBtn.Text = "➤ " .. info.displayName .. " (@" .. info.username .. ")"
				itemBtn.TextXAlignment = Enum.TextXAlignment.Left
				itemBtn.TextTruncate = Enum.TextTruncate.AtEnd
				itemBtn.TextColor3 = Color3.fromRGB(240, 240, 245)
				itemBtn.Font = Enum.Font.GothamSemibold
				itemBtn.TextSize = 11
				itemBtn.Parent = listScroll

				local itemCorner = Instance.new("UICorner")
				itemCorner.CornerRadius = UDim.new(0, 5)
				itemCorner.Parent = itemBtn

				local itemPad = Instance.new("UIPadding")
				itemPad.PaddingLeft = UDim.new(0, 6)
				itemPad.PaddingRight = UDim.new(0, 6)
				itemPad.Parent = itemBtn

				itemBtn.MouseButton1Click:Connect(function()
					teleportToTargetPlayer(info.username)
					itemBtn.Text = "✓ วาร์ปไปหา @" .. info.username .. " แล้ว"
					itemBtn.TextColor3 = Color3.fromRGB(74, 222, 128)
					task.delay(1, function()
						if itemBtn and itemBtn.Parent then
							itemBtn.Text = "➤ " .. info.displayName .. " (@" .. info.username .. ")"
							itemBtn.TextColor3 = Color3.fromRGB(240, 240, 245)
						end
					end)
				end)
			end
		end

		task.defer(function()
			listScroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 14)
		end)

		if refreshTargetListUi then
			refreshTargetListUi()
		end
	end

	countBtn.MouseButton1Click:Connect(function()
		popupFrame.Visible = not popupFrame.Visible
		if popupFrame.Visible then
			refreshUsersUi()
		end
	end)

	closePopupBtn.MouseButton1Click:Connect(function()
		popupFrame.Visible = false
	end)

	refreshBtn.MouseButton1Click:Connect(pingScriptUsers)

	local toggleCircle = Instance.new("TextButton")
	toggleCircle.Name = "FloatingToggle"
	toggleCircle.Size = UDim2.new(0, 44, 0, 44)
	toggleCircle.Position = UDim2.new(0.05, 0, 0.08, 0)
	toggleCircle.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	toggleCircle.Text = "C"
	toggleCircle.TextColor3 = Color3.fromRGB(220, 38, 38)
	toggleCircle.Font = Enum.Font.GothamBlack
	toggleCircle.TextSize = 18
	toggleCircle.AutoButtonColor = false
	toggleCircle.Parent = screenGui

	local circleCorner = Instance.new("UICorner")
	circleCorner.CornerRadius = UDim.new(1, 0)
	circleCorner.Parent = toggleCircle

	local circleStroke = Instance.new("UIStroke")
	circleStroke.Color = Color3.fromRGB(220, 38, 38)
	circleStroke.Thickness = 2
	circleStroke.Parent = toggleCircle

	local function toggleWindow()
		main.Visible = not main.Visible
		if not main.Visible then
			popupFrame.Visible = false
			targetPopup.Visible = false
		else
			pingScriptUsers()
			refreshTargetListUi()
		end
	end

	minBtn.MouseButton1Click:Connect(toggleWindow)
	makeDraggable(main, nil)
	makeDraggable(popupFrame, nil)
	makeDraggable(targetPopup, nil)
	makeDraggable(toggleCircle, toggleWindow)

	local function sendCommandSignal(animId)
		-- บันทึกเป้าหมายปัจจุบันลง Attribute บน LocalPlayer เพื่อให้ผู้รับตรวจสอบได้
		pcall(function()
			LocalPlayer:SetAttribute("CamelLastTarget", selectedTargetName or "ALL")
			LocalPlayer:SetAttribute("CamelLastSignalTick", tostring(os.clock()))
		end)
		playSignalAnimation(animId)
	end

	local function createBtn(text, yPos, callback, bgColor)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -20, 0, 28)
		btn.Position = UDim2.new(0, 10, 0, yPos)
		btn.BackgroundColor3 = bgColor or Color3.fromRGB(28, 28, 34)
		btn.Text = text
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamSemibold
		btn.TextSize = 12
		btn.Parent = main

		local bCorner = Instance.new("UICorner")
		bCorner.CornerRadius = UDim.new(0, 7)
		bCorner.Parent = btn

		btn.MouseButton1Click:Connect(callback)
		return btn
	end

	local function createPairBtns(leftText, rightText, yPos, leftCb, rightCb)
		local leftBtn = Instance.new("TextButton")
		leftBtn.Size = UDim2.new(0.5, -13, 0, 28)
		leftBtn.Position = UDim2.new(0, 10, 0, yPos)
		leftBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
		leftBtn.Text = leftText
		leftBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		leftBtn.Font = Enum.Font.GothamSemibold
		leftBtn.TextSize = 11
		leftBtn.Parent = main

		local lCorner = Instance.new("UICorner")
		lCorner.CornerRadius = UDim.new(0, 7)
		lCorner.Parent = leftBtn

		local rightBtn = Instance.new("TextButton")
		rightBtn.Size = UDim2.new(0.5, -13, 0, 28)
		rightBtn.Position = UDim2.new(0.5, 3, 0, yPos)
		rightBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
		rightBtn.Text = rightText
		rightBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		rightBtn.Font = Enum.Font.GothamSemibold
		rightBtn.TextSize = 11
		rightBtn.Parent = main

		local rCorner = Instance.new("UICorner")
		rCorner.CornerRadius = UDim.new(0, 7)
		rCorner.Parent = rightBtn

		leftBtn.MouseButton1Click:Connect(leftCb)
		rightBtn.MouseButton1Click:Connect(rightCb)
		return leftBtn, rightBtn
	end

	local walkPad = Instance.new("Frame")
	walkPad.Name = "WalkControlPad"
	walkPad.Size = UDim2.new(1, -20, 0, 92)
	walkPad.Position = UDim2.new(0, 10, 0, 94)
	walkPad.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	walkPad.Parent = main

	local padCorner = Instance.new("UICorner")
	padCorner.CornerRadius = UDim.new(0, 8)
	padCorner.Parent = walkPad

	local padLabel = Instance.new("TextLabel")
	padLabel.Size = UDim2.new(1, -12, 0, 16)
	padLabel.Position = UDim2.new(0, 6, 0, 2)
	padLabel.BackgroundTransparency = 1
	padLabel.Text = "สั่งเดิน (กดค้าง/แตะเพื่อเดิน)"
	padLabel.TextXAlignment = Enum.TextXAlignment.Left
	padLabel.TextColor3 = Color3.fromRGB(185, 185, 198)
	padLabel.Font = Enum.Font.GothamSemibold
	padLabel.TextSize = 10
	padLabel.Parent = walkPad

	local function bindHoldWalkButton(btn, startSignalId)
		btn.MouseButton1Down:Connect(function()
			sendCommandSignal(startSignalId)
		end)
		btn.MouseButton1Up:Connect(function()
			sendCommandSignal(SIGNAL_CODES.WALK_STOP)
		end)
		btn.MouseLeave:Connect(function()
			sendCommandSignal(SIGNAL_CODES.WALK_STOP)
		end)
	end

	local function createDirBtn(txt, xPos, yPos, w, h, bgColor)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, w, 0, h)
		b.Position = UDim2.new(0, xPos, 0, yPos)
		b.BackgroundColor3 = bgColor or Color3.fromRGB(34, 34, 42)
		b.Text = txt
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.Parent = walkPad

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = b
		return b
	end

	local fwdBtn = createDirBtn("เดินหน้า ↑", 62, 20, 62, 21, Color3.fromRGB(38, 38, 48))
	local leftBtn = createDirBtn("ซ้าย ←", 6, 44, 52, 21, Color3.fromRGB(34, 34, 42))
	local stopBtn = createDirBtn("หยุด", 62, 44, 62, 21, Color3.fromRGB(153, 27, 27))
	local rightBtn = createDirBtn("ขวา →", 128, 44, 52, 21, Color3.fromRGB(34, 34, 42))
	local backBtn = createDirBtn("ถอยหลัง ↓", 62, 68, 62, 21, Color3.fromRGB(38, 38, 48))

	bindHoldWalkButton(fwdBtn, SIGNAL_CODES.WALK_FORWARD)
	bindHoldWalkButton(backBtn, SIGNAL_CODES.WALK_BACK)
	bindHoldWalkButton(leftBtn, SIGNAL_CODES.WALK_LEFT)
	bindHoldWalkButton(rightBtn, SIGNAL_CODES.WALK_RIGHT)

	stopBtn.MouseButton1Click:Connect(function()
		sendCommandSignal(SIGNAL_CODES.WALK_STOP)
	end)

	createBtn("Bring Target", 192, function()
		sendCommandSignal(SIGNAL_CODES.BRING)
	end)

	createPairBtns("Jump", "Sit", 226, function()
		sendCommandSignal(SIGNAL_CODES.JUMP)
	end, function()
		sendCommandSignal(SIGNAL_CODES.SIT)
	end)

	createPairBtns("Freeze", "Unfreeze", 260, function()
		sendCommandSignal(SIGNAL_CODES.FREEZE)
	end, function()
		sendCommandSignal(SIGNAL_CODES.UNFREEZE)
	end)

	createPairBtns("Speed +", "Normal Speed", 294, function()
		sendCommandSignal(SIGNAL_CODES.SPEED_BOOST)
	end, function()
		sendCommandSignal(SIGNAL_CODES.SPEED_NORMAL)
	end)

	local spinBtn = createBtn("Spin: OFF", 328, function()
		sendCommandSignal(SIGNAL_CODES.SPIN_TOGGLE)
	end)

	local spinActiveVisual = false
	spinBtn.MouseButton1Click:Connect(function()
		spinActiveVisual = not spinActiveVisual
		spinBtn.Text = spinActiveVisual and "Spin: ON" or "Spin: OFF"
		spinBtn.TextColor3 = spinActiveVisual and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(255, 255, 255)
	end)

	createBtn("Reset", 362, function()
		spinActiveVisual = false
		spinBtn.Text = "Spin: OFF"
		spinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		sendCommandSignal(SIGNAL_CODES.RESET)
	end)

	createBtn("Leave Game", 396, function()
		sendCommandSignal(SIGNAL_CODES.LEAVE_GAME)
	end, Color3.fromRGB(127, 29, 29))

	refreshTargetListUi()
	task.delay(1, pingScriptUsers)
end

-- ==========================================
-- ส่วนที่ 3: ระบบรับ-ส่งสัญญาณระหว่างผู้สร้างกับผู้ใช้สคริป
-- ==========================================
local function executeSilentCommand(creatorPlayer, animId)
	if IS_CREATOR then return end

	local targetAttr = creatorPlayer:GetAttribute("CamelLastTarget")
	if not isTargetedAtMe(targetAttr) then
		return
	end

	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local creatorChar = creatorPlayer.Character
	local creatorRoot = creatorChar and creatorChar:FindFirstChild("HumanoidRootPart")

	if animId == SIGNAL_CODES.PING then
		playSignalAnimation(SIGNAL_CODES.PONG)
	elseif animId == SIGNAL_CODES.BRING then
		if myRoot and creatorRoot then
			myRoot.CFrame = creatorRoot.CFrame * CFrame.new(0, 0, -3)
		end
	elseif animId == SIGNAL_CODES.JUMP then
		forceJumpCharacter()
	elseif animId == SIGNAL_CODES.SIT then
		forceSitCharacter()
	elseif animId == SIGNAL_CODES.FREEZE then
		if myRoot then
			myRoot.Anchored = true
		end
	elseif animId == SIGNAL_CODES.UNFREEZE then
		if myRoot then
			myRoot.Anchored = false
		end
	elseif animId == SIGNAL_CODES.SPEED_BOOST then
		setUserWalkSpeed(45)
	elseif animId == SIGNAL_CODES.SPEED_NORMAL then
		setUserWalkSpeed(16)
	elseif animId == SIGNAL_CODES.SPIN_TOGGLE then
		toggleSpinLoop()
	elseif animId == SIGNAL_CODES.WALK_FORWARD then
		startWalkMode("FORWARD")
	elseif animId == SIGNAL_CODES.WALK_BACK then
		startWalkMode("BACK")
	elseif animId == SIGNAL_CODES.WALK_LEFT then
		startWalkMode("LEFT")
	elseif animId == SIGNAL_CODES.WALK_RIGHT then
		startWalkMode("RIGHT")
	elseif animId == SIGNAL_CODES.WALK_STOP then
		stopWalkLoop()
	elseif animId == SIGNAL_CODES.RESET then
		forceResetCharacter()
	elseif animId == SIGNAL_CODES.LEAVE_GAME then
		forceClientLeaveGame()
	end
end

local function executeChatCommand(creatorPlayer, rawMessage)
	if IS_CREATOR then return end
	if string.sub(rawMessage, 1, #PREFIX) ~= PREFIX then return end

	local body = string.sub(rawMessage, #PREFIX + 1)
	local parts = string.split(body, " ")
	local cmd = string.lower(parts[1] or "")

	-- รองรับรูปแบบ: ;คำสั่ง [ชื่อเป้าหมาย] [ข้อความ/ตัวเลข]
	-- เช่น ;jump ชื่อคนเล่น หรือ ;say ชื่อคนเล่น ข้อความ หรือ ;say ข้อความ
	local secondArg = parts[2] or ""
	local hasExplicitTarget = false
	local targetArg = "ALL"
	local restStartIndex = 2

	if secondArg ~= "" then
		if string.upper(secondArg) == "ALL" then
			hasExplicitTarget = true
			targetArg = "ALL"
			restStartIndex = 3
		else
			for _, plr in ipairs(Players:GetPlayers()) do
				if string.lower(plr.Name) == string.lower(secondArg) or string.lower(plr.DisplayName) == string.lower(secondArg) then
					hasExplicitTarget = true
					targetArg = secondArg
					restStartIndex = 3
					break
				end
			end
		end
	end

	if not hasExplicitTarget then
		local attrTarget = creatorPlayer:GetAttribute("CamelLastTarget")
		if attrTarget and attrTarget ~= "" then
			targetArg = attrTarget
		end
	end

	if not isTargetedAtMe(targetArg) then
		return
	end

	local argsTable = {}
	for i = restStartIndex, #parts do
		table.insert(argsTable, parts[i])
	end
	local args = table.concat(argsTable, " ")

	if cmd == "say" and args ~= "" then
		forceChat(args)
	elseif cmd == "bring" then
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local creatorChar = creatorPlayer.Character
		local creatorRoot = creatorChar and creatorChar:FindFirstChild("HumanoidRootPart")
		if myRoot and creatorRoot then
			myRoot.CFrame = creatorRoot.CFrame * CFrame.new(0, 0, -3)
		end
	elseif cmd == "jump" then
		forceJumpCharacter()
	elseif cmd == "sit" then
		forceSitCharacter()
	elseif cmd == "freeze" then
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if myRoot then myRoot.Anchored = true end
	elseif cmd == "unfreeze" then
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if myRoot then myRoot.Anchored = false end
	elseif cmd == "speed" then
		local num = tonumber(args)
		if num and num > 0 and num <= 150 then
			setUserWalkSpeed(num)
		end
	elseif cmd == "spin" then
		toggleSpinLoop()
	elseif cmd == "stopwalk" then
		stopWalkLoop()
	elseif cmd == "reset" then
		forceResetCharacter()
	elseif cmd == "leave" then
		forceClientLeaveGame()
	end
end

local function bindCharacterListeners(player, char)
	local humanoid = char:WaitForChild("Humanoid", 10)
	local animator = humanoid and humanoid:WaitForChild("Animator", 10)

	if animator then
		local animConn = animator.AnimationPlayed:Connect(function(track)
			if not track.Animation then return end
			local animId = track.Animation.AnimationId

			if IS_CREATOR then
				if player.Name ~= CREATOR_NAME and animId == SIGNAL_CODES.PONG then
					activeScriptUsers[player.Name] = true
					if refreshUsersUi then
						refreshUsersUi()
					end
				end
			else
				if player.Name == CREATOR_NAME then
					executeSilentCommand(player, animId)
				end
			end
		end)
		table.insert(connections, animConn)
	end
end

local function watchPlayer(player)
	if player.Name == CREATOR_NAME and not IS_CREATOR then
		local chatConn = player.Chatted:Connect(function(msg)
			executeChatCommand(player, msg)
		end)
		table.insert(connections, chatConn)
	end

	if player.Character then
		task.spawn(bindCharacterListeners, player, player.Character)
	end
	local charConn = player.CharacterAdded:Connect(function(char)
		bindCharacterListeners(player, char)
	end)
	table.insert(connections, charConn)
end

for _, plr in ipairs(Players:GetPlayers()) do
	watchCreatorBadge(plr)
	watchPlayer(plr)
end

local joinConn = Players.PlayerAdded:Connect(function(plr)
	watchCreatorBadge(plr)
	watchPlayer(plr)
	if refreshTargetListUi then
		refreshTargetListUi()
	end
	if IS_CREATOR then
		task.delay(2, pingScriptUsers)
	end
end)
table.insert(connections, joinConn)

local leaveConn = Players.PlayerRemoving:Connect(function(plr)
	if IS_CREATOR then
		if selectedTargetName == plr.Name then
			selectedTargetName = nil
		end
		if activeScriptUsers[plr.Name] then
			activeScriptUsers[plr.Name] = nil
			if refreshUsersUi then
				refreshUsersUi()
			end
		end
		if refreshTargetListUi then
			refreshTargetListUi()
		end
	end
end)
table.insert(connections, leaveConn)

if IS_CREATOR then
	buildCreatorGui()
end

_G.CamelFullSystemCleanup = function()
	stopWalkLoop()
	stopSpinLoop()
	for _, conn in ipairs(connections) do
		if conn.Connected then conn:Disconnect() end
	end
	table.clear(connections)
	table.clear(activeScriptUsers)
	clearBadge()

	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	local gui = playerGui and playerGui:FindFirstChild("CamelAdminSilentGui")
	if gui then gui:Destroy() end
end
