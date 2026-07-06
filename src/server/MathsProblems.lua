-- Year 8 (IGCSE) maths problem generator: fractions, decimals, percentages,
-- ratio and proportion, each at three difficulty tiers driven by the player's
-- streak. Lives in ServerScriptService so answers never replicate to clients.
--
-- Every problem is a table:
--   kind    "number" | "fraction" | "ratio"   (how the answer is checked)
--   text    the question shown to the player
--   hint    format hint shown under the answer box
--   explain one-line worked answer for fail-soft feedback
--   answer / num,den / ra,rb   the expected value (server-only)
-- All generated numbers are chosen so answers come out exact (no messy
-- rounding), which keeps checking honest and feedback friendly.

local MathsProblems = {}

MathsProblems.Labels = {
	fractions   = "Fractions",
	decimals    = "Decimals",
	percentages = "Percentages",
	ratio       = "Ratio",
	proportion  = "Proportion",
}

local function gcd(a, b)
	a, b = math.abs(a), math.abs(b)
	while b ~= 0 do
		a, b = b, a % b
	end
	return a
end

local function simplify(n, d)
	local g = gcd(n, d)
	if g == 0 then
		return n, d
	end
	-- exact divisions; floor keeps the results integer-typed
	return math.floor(n / g), math.floor(d / g)
end

-- Format a number without trailing zeros: 28 -> "28", 4.50 -> "4.5"
local function fmt(n)
	if n % 1 == 0 then
		return string.format("%d", n)
	end
	local s = string.format("%.4f", n)
	s = s:gsub("0+$", "")
	s = s:gsub("%.$", "")
	return s
end

local function pick(list)
	return list[math.random(#list)]
end

-- A pair a < b with gcd 1, for fractions that are already in simplest form.
local function coprimeFraction(maxDen)
	while true do
		local d = math.random(2, maxDen)
		local n = math.random(1, d - 1)
		if gcd(n, d) == 1 then
			return n, d
		end
	end
end

local function numberProblem(text, answer, explain, hint)
	return {
		kind = "number",
		text = text,
		answer = answer,
		explain = explain,
		hint = hint or "a number, e.g. 28",
	}
end

-- requireSimplest: for "write in simplest form" questions, an equivalent but
-- unsimplified answer gets the fail-soft "almost" verdict instead of "correct".
local function fractionProblem(text, n, d, explain, requireSimplest)
	local sn, sd = simplify(n, d)
	return {
		kind = "fraction",
		text = text,
		num = sn,
		den = sd,
		requireSimplest = requireSimplest or false,
		explain = explain,
		hint = "a fraction, e.g. 3/4",
	}
end

local function ratioProblem(text, a, b, explain, requireSimplest)
	local sa, sb = simplify(a, b)
	return {
		kind = "ratio",
		text = text,
		ra = sa,
		rb = sb,
		requireSimplest = requireSimplest or false,
		explain = explain,
		hint = "a ratio, e.g. 2:3",
	}
end

--------------------------------------------------------------------- fractions

local function fractions(tier)
	if tier == 1 then
		if math.random(2) == 1 then
			local n, d = coprimeFraction(9)
			local k = math.random(2, 6)
			return fractionProblem(
				string.format("Simplify %d/%d", n * k, d * k),
				n, d,
				string.format("Divide top and bottom by %d: %d/%d", k, n, d),
				true
			)
		else
			local d = math.random(2, 9)
			local m = math.random(3, 12)
			return numberProblem(
				string.format("What is 1/%d of %d?", d, d * m),
				m,
				string.format("%d ÷ %d = %d", d * m, d, m)
			)
		end
	elseif tier == 2 then
		if math.random(2) == 1 then
			local dens = { 2, 3, 4, 5, 6, 8, 10, 12 }
			local d1, d2 = pick(dens), pick(dens)
			local n1 = math.random(1, d1 - 1)
			local n2 = math.random(1, d2 - 1)
			local add = math.random(2) == 1
			local N = add and (n1 * d2 + n2 * d1) or (n1 * d2 - n2 * d1)
			if not add and N < 0 then
				n1, d1, n2, d2 = n2, d2, n1, d1
				N = n1 * d2 - n2 * d1
			end
			if N == 0 then -- equal fractions subtracted; ask the sum instead
				add = true
				N = n1 * d2 + n2 * d1
			end
			local D = d1 * d2
			local sn, sd = simplify(N, D)
			local sym = add and "+" or "-"
			return fractionProblem(
				string.format("%d/%d %s %d/%d = ?", n1, d1, sym, n2, d2),
				N, D,
				string.format("Use denominator %d: %d/%d %s %d/%d = %s",
					D, n1 * d2, D, sym, n2 * d1, D,
					sd == 1 and fmt(sn) or (fmt(sn) .. "/" .. fmt(sd)))
			)
		else
			local n, d = coprimeFraction(9)
			local m = math.random(3, 12)
			return numberProblem(
				string.format("What is %d/%d of %d?", n, d, d * m),
				n * m,
				string.format("%d ÷ %d = %d, then × %d = %d", d * m, d, m, n, n * m)
			)
		end
	else
		local n1, d1 = coprimeFraction(9)
		local n2, d2 = coprimeFraction(9)
		if math.random(2) == 1 then
			local sn, sd = simplify(n1 * n2, d1 * d2)
			return fractionProblem(
				string.format("%d/%d × %d/%d = ? (simplest form)", n1, d1, n2, d2),
				n1 * n2, d1 * d2,
				string.format("Multiply tops and bottoms: %d/%d = %s/%s",
					n1 * n2, d1 * d2, fmt(sn), fmt(sd)),
				true
			)
		else
			local sn, sd = simplify(n1 * d2, d1 * n2)
			return fractionProblem(
				string.format("%d/%d ÷ %d/%d = ? (simplest form)", n1, d1, n2, d2),
				n1 * d2, d1 * n2,
				string.format("Flip and multiply: %d/%d × %d/%d = %s/%s",
					n1, d1, d2, n2, fmt(sn), fmt(sd)),
				true
			)
		end
	end
end

---------------------------------------------------------------------- decimals

local FRACTION_DECIMALS = {
	{ 1, 2, 0.5 }, { 1, 4, 0.25 }, { 3, 4, 0.75 },
	{ 1, 5, 0.2 }, { 2, 5, 0.4 }, { 3, 5, 0.6 }, { 4, 5, 0.8 },
	{ 1, 8, 0.125 }, { 3, 8, 0.375 }, { 5, 8, 0.625 }, { 7, 8, 0.875 },
	{ 1, 10, 0.1 }, { 3, 10, 0.3 }, { 7, 10, 0.7 }, { 9, 10, 0.9 },
	{ 1, 20, 0.05 }, { 3, 20, 0.15 }, { 7, 20, 0.35 },
}

local function decimals(tier)
	if tier == 1 then
		if math.random(2) == 1 then
			-- multiply or divide by a power of ten
			local p = pick({ 10, 100, 1000 })
			local places = p == 10 and 1 or p == 100 and 2 or 3
			if math.random(2) == 1 then
				local hundredths = math.random(11, 999) -- value has 2 dp
				local value = hundredths / 100
				local answer = hundredths * p / 100
				return numberProblem(
					string.format("%s × %d = ?", fmt(value), p),
					answer,
					string.format("Digits move %d place(s) left: %s", places, fmt(answer))
				)
			else
				local value = math.random(2, 999) -- whole number, keeps answers tidy
				local answer = value / p
				return numberProblem(
					string.format("%d ÷ %d = ?", value, p),
					answer,
					string.format("Digits move %d place(s) right: %s", places, fmt(answer))
				)
			end
		else
			-- add two 1-dp decimals
			local at = math.random(11, 99)
			local bt = math.random(11, 99)
			return numberProblem(
				string.format("%s + %s = ?", fmt(at / 10), fmt(bt / 10)),
				(at + bt) / 10,
				string.format("Line up the decimal points: %s", fmt((at + bt) / 10))
			)
		end
	elseif tier == 2 then
		local variant = math.random(3)
		if variant == 1 then
			-- decimal × whole number
			local tenths = math.random(11, 99)
			local w = math.random(3, 12)
			return numberProblem(
				string.format("%s × %d = ?", fmt(tenths / 10), w),
				tenths * w / 10,
				string.format("%d × %d = %d, then ÷ 10 = %s", tenths, w, tenths * w, fmt(tenths * w / 10))
			)
		elseif variant == 2 then
			-- subtract 2-dp decimals
			local ah = math.random(200, 999)
			local bh = math.random(101, ah - 50)
			return numberProblem(
				string.format("%s − %s = ?", fmt(ah / 100), fmt(bh / 100)),
				(ah - bh) / 100,
				string.format("Line up the decimal points: %s", fmt((ah - bh) / 100))
			)
		else
			-- round to 1 decimal place
			local th = math.random(1001, 9999)
			if th % 100 == 0 then
				th += 7 -- avoid values that are already 1 dp
			end
			local value = th / 1000
			local answer = math.floor(value * 10 + 0.5) / 10
			return numberProblem(
				string.format("Round %s to 1 decimal place", fmt(value)),
				answer,
				string.format("Look at the second decimal digit: %s", fmt(answer)),
				"a decimal, e.g. 3.5"
			)
		end
	else
		local variant = math.random(3)
		if variant == 1 then
			-- decimal × decimal
			local at = math.random(11, 99)
			local bt = math.random(2, 9)
			return numberProblem(
				string.format("%s × %s = ?", fmt(at / 10), fmt(bt / 10)),
				at * bt / 100,
				string.format("%d × %d = %d, two decimal places in the question, so %s",
					at, bt, at * bt, fmt(at * bt / 100))
			)
		elseif variant == 2 then
			-- fraction -> decimal
			local f = pick(FRACTION_DECIMALS)
			return numberProblem(
				string.format("Write %d/%d as a decimal", f[1], f[2]),
				f[3],
				string.format("%d ÷ %d = %s", f[1], f[2], fmt(f[3])),
				"a decimal, e.g. 0.75"
			)
		else
			-- decimal ÷ decimal with a whole answer (computed in tenths so
			-- everything stays exact)
			local dTenths = math.random(2, 9)
			local q = math.random(2, 12)
			local dividendTenths = dTenths * q
			return numberProblem(
				string.format("%s ÷ %s = ?", fmt(dividendTenths / 10), fmt(dTenths / 10)),
				q,
				string.format("Multiply both by 10: %d ÷ %d = %d", dividendTenths, dTenths, q)
			)
		end
	end
end

------------------------------------------------------------------- percentages

local function percentages(tier)
	if tier == 1 then
		local p = pick({ 5, 10, 20, 25, 50, 75 })
		local amount = math.random(2, 12) * 20
		return numberProblem(
			string.format("What is %d%% of %d?", p, amount),
			p * amount / 100,
			string.format("%d ÷ 100 × %d = %s", amount, p, fmt(p * amount / 100))
		)
	elseif tier == 2 then
		if math.random(2) == 1 then
			local p = math.random(1, 19) * 5
			local amount = math.random(1, 25) * 20
			return numberProblem(
				string.format("What is %d%% of %d?", p, amount),
				p * amount / 100,
				string.format("10%% of %d is %s, so %d%% is %s",
					amount, fmt(amount / 10), p, fmt(p * amount / 100))
			)
		else
			local b = pick({ 10, 20, 25, 50 })
			local a = math.random(1, b - 1)
			return numberProblem(
				string.format("You score %d out of %d in a test. What percentage is that?", a, b),
				a / b * 100,
				string.format("%d/%d = %s/100 = %s%%", a, b, fmt(a / b * 100), fmt(a / b * 100)),
				"a percentage, e.g. 40"
			)
		end
	else
		if math.random(2) == 1 then
			local p = pick({ 5, 10, 15, 20, 25, 30, 40, 50 })
			local amount = math.random(2, 12) * 20
			local change = p * amount / 100
			local increase = math.random(2) == 1
			local answer = increase and (amount + change) or (amount - change)
			return numberProblem(
				string.format("%s %d by %d%%", increase and "Increase" or "Decrease", amount, p),
				answer,
				string.format("%d%% of %d is %s, so %d %s %s = %s",
					p, amount, fmt(change), amount, increase and "+" or "−", fmt(change), fmt(answer))
			)
		else
			-- reverse percentage
			local p = pick({ 10, 20, 25, 50 })
			local original = math.random(2, 15) * 20
			local increase = math.random(2) == 1
			local newPrice = increase and (original * (100 + p) / 100) or (original * (100 - p) / 100)
			return numberProblem(
				string.format("After a %d%% %s, a price is £%s. What was the original price?",
					p, increase and "increase" or "decrease", fmt(newPrice)),
				original,
				string.format("£%s is %d%% of the original: %s ÷ %s × 100 = £%d",
					fmt(newPrice), increase and (100 + p) or (100 - p),
					fmt(newPrice), fmt(increase and (100 + p) or (100 - p)), original),
				"a price in £, e.g. 60"
			)
		end
	end
end

------------------------------------------------------------------------- ratio

local function coprimeRatio(maxPart)
	while true do
		local a = math.random(1, maxPart)
		local b = math.random(1, maxPart)
		if a ~= b and gcd(a, b) == 1 then
			return a, b
		end
	end
end

local function ratio(tier)
	if tier == 1 then
		local a, b = coprimeRatio(9)
		local k = math.random(2, 8)
		return ratioProblem(
			string.format("Write the ratio %d:%d in its simplest form", a * k, b * k),
			a, b,
			string.format("Divide both sides by %d: %d:%d", k, a, b),
			true
		)
	elseif tier == 2 then
		local a, b = coprimeRatio(7)
		local m = math.random(2, 12)
		local total = (a + b) * m
		local wantLarger = math.random(2) == 1
		local part = wantLarger and math.max(a, b) or math.min(a, b)
		return numberProblem(
			string.format("Share £%d in the ratio %d:%d. How much is the %s share?",
				total, a, b, wantLarger and "larger" or "smaller"),
			part * m,
			string.format("%d parts in total, each part is £%d, so %d × %d = £%d",
				a + b, m, part, m, part * m),
			"an amount in £, e.g. 24"
		)
	else
		local a, b, c
		repeat
			a, b, c = math.random(1, 5), math.random(1, 5), math.random(1, 5)
		until a ~= b or b ~= c
		local m = math.random(2, 10)
		local total = (a + b + c) * m
		if math.random(2) == 1 then
			return numberProblem(
				string.format("£%d is shared between Ava, Ben and Cai in the ratio %d:%d:%d. How much does Ben get?",
					total, a, b, c),
				b * m,
				string.format("%d parts in total, each part is £%d, Ben has %d parts = £%d",
					a + b + c, m, b, b * m),
				"an amount in £, e.g. 24"
			)
		else
			local biggest, smallest = math.max(a, b, c), math.min(a, b, c)
			return numberProblem(
				string.format("£%d is shared in the ratio %d:%d:%d. How much more does the largest share get than the smallest?",
					total, a, b, c),
				(biggest - smallest) * m,
				string.format("Each part is £%d; (%d − %d) parts × £%d = £%d",
					m, biggest, smallest, m, (biggest - smallest) * m),
				"an amount in £, e.g. 24"
			)
		end
	end
end

-------------------------------------------------------------------- proportion

local function proportion(tier)
	if tier == 1 then
		local unit = math.random(2, 9)
		local n1 = math.random(2, 6)
		local n2
		repeat
			n2 = math.random(2, 12)
		until n2 ~= n1
		return numberProblem(
			string.format("%d pens cost £%d. How much do %d pens cost?", n1, n1 * unit, n2),
			n2 * unit,
			string.format("One pen costs £%d, so %d pens cost £%d", unit, n2, n2 * unit),
			"an amount in £, e.g. 24"
		)
	elseif tier == 2 then
		if math.random(2) == 1 then
			-- recipe scaling
			local per = math.random(3, 15) * 5
			local n1 = math.random(2, 6)
			local n2
			repeat
				n2 = math.random(2, 12)
			until n2 ~= n1
			return numberProblem(
				string.format("A recipe for %d people uses %d g of flour. How much flour is needed for %d people?",
					n1, n1 * per, n2),
				n2 * per,
				string.format("Each person needs %d g, so %d × %d = %d g", per, n2, per, n2 * per),
				"grams, e.g. 300"
			)
		else
			-- direct proportion with money in decimals
			local pence = math.random(6, 18) * 5 -- 30p .. 90p each
			local n1 = math.random(2, 6)
			local n2
			repeat
				n2 = math.random(2, 12)
			until n2 ~= n1
			return numberProblem(
				string.format("%d apples cost £%.2f. How much do %d apples cost?",
					n1, n1 * pence / 100, n2),
				n2 * pence / 100,
				string.format("One apple costs £%.2f, so %d cost £%.2f",
					pence / 100, n2, n2 * pence / 100),
				"a price in £, e.g. 4.50"
			)
		end
	else
		-- inverse proportion with a whole-number answer
		local w1 = pick({ 2, 3, 4, 6 })
		local d1 = math.random(2, 12)
		local total = w1 * d1
		local divisors = {}
		for w2 = 2, 12 do
			if w2 ~= w1 and total % w2 == 0 then
				table.insert(divisors, w2)
			end
		end
		local w2 = pick(divisors)
		return numberProblem(
			string.format("%d workers take %d days to paint a fence. How long would %d workers take?",
				w1, d1, w2),
			total / w2,
			string.format("Total work = %d × %d = %d worker-days; %d ÷ %d = %d days",
				w1, d1, total, total, w2, total / w2),
			"days, e.g. 6"
		)
	end
end

----------------------------------------------------------------------- exports

local GENERATORS = {
	fractions   = fractions,
	decimals    = decimals,
	percentages = percentages,
	ratio       = ratio,
	proportion  = proportion,
}

function MathsProblems.make(topic, tier)
	local generator = GENERATORS[topic] or fractions
	local problem = generator(math.clamp(tier, 1, 3))
	problem.topic = topic
	problem.topicLabel = MathsProblems.Labels[topic] or topic
	problem.tier = tier
	return problem
end

-- The text a player should have typed, for fail-soft feedback.
function MathsProblems.answerText(problem)
	if problem.kind == "fraction" then
		if problem.den == 1 then
			return fmt(problem.num)
		end
		return fmt(problem.num) .. "/" .. fmt(problem.den)
	elseif problem.kind == "ratio" then
		return fmt(problem.ra) .. ":" .. fmt(problem.rb)
	end
	return fmt(problem.answer)
end

-- Server-side answer checking. Returns:
--   "correct"  right answer
--   "almost"   right value but not in simplest form (only when the question
--              demands simplest form) — no penalty, the player retries
--   "wrong"    a maths mistake
--   "invalid"  unparseable input; costs nothing, the player just retries
function MathsProblems.check(problem, raw)
	local s = tostring(raw or "")
	s = s:gsub("%s+", ""):gsub("£", ""):gsub("%%", ""):gsub(",", ""):gsub("%$", ""):gsub("p$", "")
	if s == "" then
		return "invalid"
	end

	if problem.kind == "number" then
		local v = tonumber(s)
		if not v then
			return "invalid"
		end
		return math.abs(v - problem.answer) < 0.005 and "correct" or "wrong"
	elseif problem.kind == "fraction" then
		local n, d = s:match("^(%-?%d+)/(%d+)$")
		if n then
			n, d = tonumber(n), tonumber(d)
			if d == 0 then
				return "invalid"
			end
			if n * problem.den ~= problem.num * d then
				return "wrong"
			end
			-- Equivalent fractions are accepted (fail-soft), e.g. 2/4 for 1/2 —
			-- unless the question explicitly asked for simplest form.
			if problem.requireSimplest and not (n == problem.num and d == problem.den) then
				return "almost"
			end
			return "correct"
		end
		local whole = tonumber(s)
		if whole and whole % 1 == 0 then
			return (whole * problem.den == problem.num) and "correct" or "wrong"
		end
		return "invalid"
	else -- ratio
		local a, b = s:match("^(%d+):(%d+)$")
		if not a then
			return "invalid"
		end
		a, b = tonumber(a), tonumber(b)
		if a == 0 or b == 0 then
			return "invalid"
		end
		local g = gcd(a, b)
		if not (a / g == problem.ra and b / g == problem.rb) then
			return "wrong"
		end
		if problem.requireSimplest and not (a == problem.ra and b == problem.rb) then
			return "almost"
		end
		return "correct"
	end
end

return MathsProblems
