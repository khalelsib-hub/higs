-- Wave generator. Tweak these numbers to balance difficulty and rewards.
local Waves = {}

Waves.Max = 20
Waves.WinGems = 150

function Waves.get(n: number)
	local groups = {}
	table.insert(groups, { Enemy = "Marine", Count = 4 + n * 2, Interval = math.max(0.35, 1 - n * 0.03) })
	if n >= 3 then
		table.insert(groups, { Enemy = "Corsair", Count = 2 + n, Interval = 0.5 })
	end
	if n >= 5 then
		table.insert(groups, { Enemy = "Ironclad", Count = math.floor(n / 2), Interval = 1.5 })
	end
	if n % 5 == 0 then
		table.insert(groups, { Enemy = "Kraken", Count = math.floor(n / 10) + 1, Interval = 3 })
	end

	local healthMult = 1 + (n - 1) * 0.18
	if n > 10 then
		healthMult += (n - 10) * 0.12
	end

	return {
		Groups = groups,
		HealthMult = healthMult,
		GemReward = 5 + n, -- gems per player for clearing the wave
		CashBonus = 100 + n * 20, -- in-match doubloons per player for clearing the wave
	}
end

return Waves
