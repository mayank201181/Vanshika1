-- Maths Storm — client UI.
-- Renders the Play / Play Again menu, the question panel and the HUD.
-- All truth lives on the server; this script only displays and sends intents.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")

local Remotes = {}
for _, name in pairs(GameConfig.Remotes) do
	Remotes[name] = remotesFolder:WaitForChild(name)
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Palette: big, high-contrast, friendly.
local NAVY = Color3.fromRGB(24, 32, 54)
local NAVY_LIGHT = Color3.fromRGB(38, 50, 82)
local WHITE = Color3.fromRGB(245, 247, 255)
local YELLOW = Color3.fromRGB(255, 205, 66)
local GREEN = Color3.fromRGB(88, 200, 120)
local RED = Color3.fromRGB(235, 105, 100)
local BLUE = Color3.fromRGB(90, 160, 255)

local function new(className, props, parent)
	local inst = Instance.new(className)
	for key, value in pairs(props) do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local function round(inst, radius)
	new("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, inst)
end

local gui = new("ScreenGui", {
	Name = "MathsStormGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
}, playerGui)

-- Menu (Play / Play Again) ----------------------------------------------------

local menu = new("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(440, 320),
	BackgroundColor3 = NAVY,
	Visible = true,
}, gui)
round(menu, 18)

local menuTitle = new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 74),
	Position = UDim2.fromOffset(0, 18),
	BackgroundTransparency = 1,
	Text = "⛈️ MATHS STORM",
	TextColor3 = YELLOW,
	Font = Enum.Font.FredokaOne,
	TextSize = 44,
}, menu)

new("TextLabel", {
	Size = UDim2.new(1, -40, 0, 30),
	Position = UDim2.fromOffset(20, 92),
	BackgroundTransparency = 1,
	Text = "Year 8 · Fractions · Decimals · % · Ratio · Proportion",
	TextColor3 = BLUE,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
}, menu)

local menuDetail = new("TextLabel", {
	Size = UDim2.new(1, -40, 0, 70),
	Position = UDim2.fromOffset(20, 128),
	BackgroundTransparency = 1,
	Text = "Answer 10 questions to calm the storm before it swallows your island. Wrong answers make the water jump — streaks push it right back!",
	TextColor3 = WHITE,
	Font = Enum.Font.Gotham,
	TextSize = 16,
	TextWrapped = true,
}, menu)

local playButton = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(240, 62),
	BackgroundColor3 = GREEN,
	Text = "▶  Play",
	TextColor3 = NAVY,
	Font = Enum.Font.FredokaOne,
	TextSize = 30,
	AutoButtonColor = true,
}, menu)
round(playButton, 16)

-- Question panel ---------------------------------------------------------------

local panel = new("Frame", {
	Name = "QuestionPanel",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -28),
	Size = UDim2.fromOffset(600, 250),
	BackgroundColor3 = NAVY,
	BackgroundTransparency = 0.06,
	Visible = false,
}, gui)
round(panel, 18)

local topicChip = new("TextLabel", {
	Position = UDim2.fromOffset(18, 14),
	Size = UDim2.fromOffset(150, 30),
	BackgroundColor3 = BLUE,
	Text = "Fractions",
	TextColor3 = NAVY,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
}, panel)
round(topicChip, 15)

local tierLabel = new("TextLabel", {
	Position = UDim2.fromOffset(180, 14),
	Size = UDim2.fromOffset(110, 30),
	BackgroundTransparency = 1,
	Text = "★☆☆",
	TextColor3 = YELLOW,
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local progressLabel = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -18, 0, 14),
	Size = UDim2.fromOffset(200, 30),
	BackgroundTransparency = 1,
	Text = "0 / 10 · streak 0",
	TextColor3 = WHITE,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Right,
}, panel)

local questionLabel = new("TextLabel", {
	Position = UDim2.fromOffset(18, 52),
	Size = UDim2.new(1, -36, 0, 78),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = WHITE,
	Font = Enum.Font.FredokaOne,
	TextSize = 30,
	TextWrapped = true,
}, panel)

local answerBox = new("TextBox", {
	Position = UDim2.fromOffset(18, 138),
	Size = UDim2.fromOffset(340, 52),
	BackgroundColor3 = NAVY_LIGHT,
	Text = "",
	PlaceholderText = "Type your answer…",
	PlaceholderColor3 = Color3.fromRGB(140, 150, 180),
	TextColor3 = WHITE,
	Font = Enum.Font.GothamBold,
	TextSize = 24,
	ClearTextOnFocus = false,
}, panel)
round(answerBox, 12)

local submitButton = new("TextButton", {
	Position = UDim2.fromOffset(372, 138),
	Size = UDim2.fromOffset(120, 52),
	BackgroundColor3 = YELLOW,
	Text = "Go!",
	TextColor3 = NAVY,
	Font = Enum.Font.FredokaOne,
	TextSize = 26,
}, panel)
round(submitButton, 12)

local feedbackLabel = new("TextLabel", {
	Position = UDim2.fromOffset(18, 198),
	Size = UDim2.new(1, -36, 0, 44),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = WHITE,
	Font = Enum.Font.GothamBold,
	TextSize = 17,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

-- Wiring ------------------------------------------------------------------------

local waitingForQuestion = false

local function showMenu(title, detail, buttonText)
	menu.Visible = true
	panel.Visible = false
	menuTitle.Text = title
	menuDetail.Text = detail
	playButton.Text = buttonText
	playButton.Active = true
	playButton.AutoButtonColor = true
end

local function submitAnswer()
	if waitingForQuestion then
		return
	end
	local text = answerBox.Text
	if text == nil or text:gsub("%s", "") == "" then
		return
	end
	Remotes.AnswerQuestion:FireServer(text)
	answerBox.Text = ""
end

playButton.Activated:Connect(function()
	playButton.Active = false -- debounce until the round actually starts
	playButton.AutoButtonColor = false
	Remotes.PlayAgain:FireServer()
end)

submitButton.Activated:Connect(submitAnswer)

answerBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		submitAnswer()
		task.defer(function()
			answerBox:CaptureFocus()
		end)
	end
end)

Remotes.RoundStarted.OnClientEvent:Connect(function()
	menu.Visible = false
	panel.Visible = true
	waitingForQuestion = true
	questionLabel.Text = "Get ready…"
	feedbackLabel.Text = ""
	answerBox.Text = ""
end)

Remotes.AskQuestion.OnClientEvent:Connect(function(q)
	waitingForQuestion = false
	topicChip.Text = q.topicLabel
	tierLabel.Text = string.rep("★", q.tier) .. string.rep("☆", 3 - q.tier)
	questionLabel.Text = q.text
	answerBox.PlaceholderText = "Answer as " .. q.hint
	answerBox.Text = ""
	answerBox:CaptureFocus()
end)

Remotes.AnswerFeedback.OnClientEvent:Connect(function(verdict, message)
	feedbackLabel.Text = message
	if verdict == "correct" then
		feedbackLabel.TextColor3 = GREEN
		waitingForQuestion = true
	elseif verdict == "wrong" then
		feedbackLabel.TextColor3 = RED
		waitingForQuestion = true
	else -- invalid input: keep the same question, just nudge the format
		feedbackLabel.TextColor3 = YELLOW
	end
end)

Remotes.HudUpdate.OnClientEvent:Connect(function(hud)
	progressLabel.Text = ("%d / %d · streak %d"):format(hud.score, hud.target, hud.streak)
end)

Remotes.RoundEnded.OnClientEvent:Connect(function(result, detail)
	detail = detail or {}
	local stats = ("Score %d · Best streak %d"):format(detail.score or 0, detail.bestStreak or 0)
	if result == "survived" then
		showMenu("🏆 You Did It!", (detail.message or "") .. "\n" .. stats, "Play Again")
	else
		showMenu("💪 Try Again!", (detail.message or "") .. "\n" .. stats, "Play Again")
	end
end)
