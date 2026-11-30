-- The Royal Armada and creatures of the deep, marching on your treasure.
-- Health is multiplied by the wave's HealthMult. BaseDamage is taken from your treasure when they reach it.
return {
	Marine = {
		Name = "Armada Marine",
		Health = 40,
		Speed = 8,
		Reward = 12,
		BaseDamage = 2,
		Size = Vector3.new(2, 3, 2),
		Color = Color3.fromRGB(235, 235, 245),
	},
	Corsair = {
		Name = "Swift Corsair",
		Health = 26,
		Speed = 15,
		Reward = 10,
		BaseDamage = 2,
		Size = Vector3.new(1.6, 2.6, 1.6),
		Color = Color3.fromRGB(90, 200, 120),
	},
	Ironclad = {
		Name = "Ironclad Brute",
		Health = 230,
		Speed = 5,
		Reward = 40,
		BaseDamage = 8,
		Size = Vector3.new(3.5, 4.5, 3.5),
		Color = Color3.fromRGB(110, 110, 125),
	},
	Kraken = {
		Name = "Kraken Spawn",
		Health = 1600,
		Speed = 4,
		Reward = 300,
		BaseDamage = 40,
		Size = Vector3.new(7, 7, 7),
		Color = Color3.fromRGB(150, 40, 120),
	},
}
