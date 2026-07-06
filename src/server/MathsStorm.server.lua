-- Maths Storm — server authority.
-- Per-player solo arenas, a re-entrant round lifecycle keyed by a monotonic
-- roundId, a rising-storm hazard, and server-side maths generation/checking.
-- The client only renders and sends intents; it is never trusted with answers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local MathsProblems = require(ServerScriptService:WaitForChild("MathsProblems"))

-- Remotes -------------------------------------------------------------------

local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"
remotesFolder.Parent = ReplicatedStorage

local Remotes = {}
for _, name in pairs(GameConfig.Remotes) do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotesFolder
	Remotes[name] = remote
end

-- Per-player state ----------------------------------------------------------
-- state[player] = {
--   slot, arenaFolder, water, platformTop,
--   roundId, active, waterLevel,
--   score, streak, bestStreak, questionIndex, topicQueue,
--   pending = { problem, roundId },
-- }
local state = {}
local nextSlot = 0

local ARENA = GameConfig.Arena
local WATER = GameConfig.Water
local MATHS = GameConfig.Maths

local function roundIsCurrent(player, roundId)
	local s = state[player]
	return s ~= nil and s.active and s.roundId == roundId
end

-- Arena building (all in code — no Studio assets required) ------------------

local function buildArena(slot)
	local originX = slot * ARENA.Spacing
	local folder = Instance.new("Folder")
	folder.Name = "Arena_" .. slot

	local platform = Instance.new("Part")
	platform.Name = "Platform"
	platform.Anchored = true
	platform.Size = Vector3.new(ARENA.Size, 4, ARENA.Size)
	platform.Position = Vector3.new(originX, ARENA.Height, 0)
	platform.Material = Enum.Material.Slate
	platform.Color = Color3.fromRGB(90, 120, 90)
	platform.Parent = folder

	-- Decorative corner pillars so the island reads as a place, not a slab.
	local half = ARENA.Size / 2 - 3
	for _, corner in ipairs({
		Vector3.new(half, 0, half), Vector3.new(-half, 0, half),
		Vector3.new(half, 0, -half), Vector3.new(-half, 0, -half),
	}) do
		local pillar = Instance.new("Part")
		pillar.Anchored = true
		pillar.Size = Vector3.new(4, 14, 4)
		pillar.Position = platform.Position + corner + Vector3.new(0, 9, 0)
		pillar.Material = Enum.Material.SmoothPlastic
		pillar.Color = Color3.fromRGB(235, 200, 90)
		pillar.Parent = folder
	end

	local water = Instance.new("Part")
	water.Name = "StormWater"
	water.Anchored = true
	water.CanCollide = false
	water.Transparency = 0.35
	water.Material = Enum.Material.Neon
	water.Color = Color3.fromRGB(40, 90, 200)
	water.Size = Vector3.new(ARENA.Spacing - 30, 120, ARENA.Spacing - 30)
	water.Parent = folder

	folder.Parent = workspace
	return folder, platform, water
end

local function setWaterLevel(s, level)
	s.waterLevel = level
	-- Position the block so its TOP surface sits at the water level.
	local platformPos = Vector3.new(s.slot * ARENA.Spacing, 0, 0)
	s.water.Position = Vector3.new(platformPos.X, level - s.water.Size.Y / 2, 0)
end

local function teleportToArena(player)
	local s = state[player]
	local character = player.Character
	if not s or not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
	if root then
		root.CFrame = CFrame.new(s.slot * ARENA.Spacing, s.platformTop + 4, 0)
	end
end

-- Maths gating ---------------------------------------------------------------

local function currentTier(streak)
	local tier = 1
	for i, threshold in ipairs(MATHS.TierAtStreak) do
		if streak >= threshold then
			tier = i + 1
		end
	end
	return tier
end

local function nextTopic(s)
	-- Shuffled round-robin so all five topics get practised each cycle.
	if #s.topicQueue == 0 then
		local topics = table.clone(MATHS.Topics)
		for i = #topics, 2, -1 do
			local j = math.random(i)
			topics[i], topics[j] = topics[j], topics[i]
		end
		s.topicQueue = topics
	end
	return table.remove(s.topicQueue, 1)
end

local function sendHud(player)
	local s = state[player]
	if not s then
		return
	end
	Remotes.HudUpdate:FireClient(player, {
		score = s.score,
		target = GameConfig.QuestionsToWin,
		streak = s.streak,
		tier = currentTier(s.streak),
	})
end

local function askNextQuestion(player, roundId)
	if not roundIsCurrent(player, roundId) then
		return
	end
	local s = state[player]
	local tier = currentTier(s.streak)
	local problem = MathsProblems.make(nextTopic(s), tier)
	s.pending = { problem = problem, roundId = roundId }
	s.questionIndex += 1
	Remotes.AskQuestion:FireClient(player, {
		text = problem.text,
		hint = problem.hint,
		topicLabel = problem.topicLabel,
		tier = tier,
		index = s.questionIndex,
	})
end

-- Round lifecycle -------------------------------------------------------------

local function endRound(player, result, detail)
	local s = state[player]
	if not s or not s.active then
		return
	end
	s.active = false -- stops the storm loop and stale answer handling
	s.pending = nil
	Remotes.RoundEnded:FireClient(player, result, detail)
end

local function startRound(player)
	local s = state[player]
	if not s then
		return
	end
	s.roundId += 1 -- cancels every stale loop from previous rounds
	local roundId = s.roundId
	s.active = true
	s.score = 0
	s.streak = 0
	s.bestStreak = 0
	s.questionIndex = 0
	s.topicQueue = {}
	s.pending = nil
	setWaterLevel(s, s.platformTop - WATER.StartDepthBelow)

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = humanoid.MaxHealth
	end
	teleportToArena(player)

	Remotes.RoundStarted:FireClient(player)
	sendHud(player)
	task.delay(1, askNextQuestion, player, roundId)

	-- The storm: rises continuously; self-cancels via roundId.
	task.spawn(function()
		local sinceDamage = 0
		local startedAt = os.clock()
		while roundIsCurrent(player, roundId) do
			local dt = task.wait(0.2)
			local rate = WATER.RiseSpeed + (currentTier(s.streak) - 1) * WATER.RisePerTier
			setWaterLevel(s, s.waterLevel + rate * dt)

			-- Storm fully swallowed the island: round over.
			if s.waterLevel > s.platformTop + WATER.MaxAbovePlatform then
				endRound(player, "died", {
					message = "The storm swallowed the island!",
					score = s.score,
					bestStreak = s.bestStreak,
				})
				break
			end

			-- Player under the water line takes damage in ticks.
			sinceDamage += dt
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 and root.Position.Y < s.waterLevel then
				if sinceDamage >= WATER.DamageInterval then
					sinceDamage = 0
					hum:TakeDamage(WATER.DamagePerTick)
				end
			end

			if os.clock() - startedAt > GameConfig.MaxRoundTime then
				endRound(player, "died", {
					message = "Time ran out!",
					score = s.score,
					bestStreak = s.bestStreak,
				})
				break
			end
		end
	end)
end

-- Answer checking (server owns truth) -----------------------------------------

Remotes.AnswerQuestion.OnServerEvent:Connect(function(player, submitted)
	local s = state[player]
	local pending = s and s.pending
	if not pending or not roundIsCurrent(player, pending.roundId) then
		return
	end
	local roundId = pending.roundId
	local problem = pending.problem
	local verdict = MathsProblems.check(problem, submitted)

	if verdict == "invalid" then
		-- Unparseable input never punishes — just nudge the format.
		Remotes.AnswerFeedback:FireClient(player, "invalid",
			"Hmm, I couldn't read that — try " .. problem.hint .. ".")
		return
	end

	if verdict == "almost" then
		-- Right value, not in simplest form: free retry, no penalty.
		Remotes.AnswerFeedback:FireClient(player, "almost",
			"That's the right value — now write it in its simplest form!")
		return
	end

	s.pending = nil

	if verdict == "correct" then
		s.score += 1
		s.streak += 1
		s.bestStreak = math.max(s.bestStreak, s.streak)

		local drop = WATER.DropPerCorrect
		local message = "Nice! The storm falls back."
		if s.streak > 0 and s.streak % MATHS.StreakBonusEvery == 0 then
			drop += MATHS.StreakBonusDrop
			message = ("🔥 %d in a row! Bonus pushback!"):format(s.streak)
		end
		local floor = s.platformTop - WATER.StartDepthBelow
		setWaterLevel(s, math.max(floor, s.waterLevel - drop))

		Remotes.AnswerFeedback:FireClient(player, "correct", message)
		sendHud(player)

		if s.score >= GameConfig.QuestionsToWin then
			endRound(player, "survived", {
				message = "You calmed the storm!",
				score = s.score,
				bestStreak = s.bestStreak,
			})
		else
			task.delay(1.2, askNextQuestion, player, roundId)
		end
	else
		s.streak = 0
		setWaterLevel(s, s.waterLevel + WATER.RisePenaltyWrong)
		-- Fail soft: show the right answer AND the working, then move on.
		Remotes.AnswerFeedback:FireClient(player, "wrong",
			("So close! The answer was %s. %s"):format(
				MathsProblems.answerText(problem), problem.explain))
		sendHud(player)
		task.delay(2.8, askNextQuestion, player, roundId)
	end
end)

-- THE core feature: Play Again starts a fresh solo round -----------------------

Remotes.PlayAgain.OnServerEvent:Connect(function(player)
	local s = state[player]
	if not s then
		return
	end
	if s.active then
		return -- ignore double-taps mid-round
	end
	startRound(player)
end)

-- Player lifecycle -------------------------------------------------------------

local function onCharacterAdded(player, character)
	-- Respawn gotcha: wait for the root, then place them on THEIR island,
	-- or Roblox drops them at the default world spawn.
	character:WaitForChild("HumanoidRootPart", 10)
	teleportToArena(player)

	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Connect(function()
			local s = state[player]
			if s and s.active then
				endRound(player, "died", {
					message = "The storm got you this time!",
					score = s.score,
					bestStreak = s.bestStreak,
				})
			end
		end)
	end
end

Players.PlayerAdded:Connect(function(player)
	nextSlot += 1
	local slot = nextSlot
	local folder, platform, water = buildArena(slot)
	local s = {
		slot = slot,
		arenaFolder = folder,
		water = water,
		platformTop = platform.Position.Y + platform.Size.Y / 2,
		roundId = 0,
		active = false,
		waterLevel = 0,
		score = 0,
		streak = 0,
		bestStreak = 0,
		questionIndex = 0,
		topicQueue = {},
		pending = nil,
	}
	state[player] = s
	setWaterLevel(s, s.platformTop - WATER.StartDepthBelow)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local s = state[player]
	if s then
		s.active = false
		if s.arenaFolder then
			s.arenaFolder:Destroy()
		end
		state[player] = nil
	end
end)
