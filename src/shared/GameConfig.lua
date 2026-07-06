-- Shared tuning + RemoteEvent names for Maths Storm.
-- Server and client both read this; nothing here is secret.

local GameConfig = {}

GameConfig.Remotes = {
	PlayAgain      = "PlayAgain",      -- client -> server: play / replay
	RoundStarted   = "RoundStarted",   -- server -> client: hide menu
	RoundEnded     = "RoundEnded",     -- server -> client: result + detail
	AskQuestion    = "AskQuestion",    -- server -> client: show a maths problem
	AnswerQuestion = "AnswerQuestion", -- client -> server: submit a raw answer
	AnswerFeedback = "AnswerFeedback", -- server -> client: correct/wrong + message
	HudUpdate      = "HudUpdate",      -- server -> client: score / streak / target
}

-- Arena (one solo island per player, offset so they never overlap)
GameConfig.Arena = {
	Size        = 60,   -- studs, square platform
	Height      = 40,   -- Y of the platform centre
	Spacing     = 250,  -- world-space X offset between player arenas
}

-- The storm (rising water = the hazard; answers push it back down)
GameConfig.Water = {
	StartDepthBelow  = 35,   -- studs below the platform top at round start
	RiseSpeed        = 1.1,  -- studs/second at tier 1
	RisePerTier      = 0.25, -- extra studs/second per tier above 1
	DropPerCorrect   = 9,    -- studs the water falls on a correct answer
	RisePenaltyWrong = 4,    -- extra studs the water jumps on a wrong answer
	MaxAbovePlatform = 20,   -- storm this far above the platform ends the round
	DamagePerTick    = 20,   -- damage while under water
	DamageInterval   = 0.6,  -- seconds between damage ticks
}

-- Round shape: survive by answering, not by parkour
GameConfig.QuestionsToWin = 10
GameConfig.MaxRoundTime   = 300 -- safety net, seconds

-- Maths settings (Year 8 / IGCSE)
GameConfig.Maths = {
	Enabled = true,
	-- Topics rotate in a shuffled cycle so every concept gets practised.
	Topics = { "fractions", "decimals", "percentages", "ratio", "proportion" },
	-- Streak thresholds that bump the difficulty tier (1 -> 2 -> 3).
	TierAtStreak = { 3, 6 },
	-- Every N-streak triggers a bonus storm pushback (answer-to-unlock).
	StreakBonusEvery = 5,
	StreakBonusDrop  = 12,
}

return GameConfig
