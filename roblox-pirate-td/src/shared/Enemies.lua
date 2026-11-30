-- The Royal Armada and creatures of the deep, marching on your treasure.
-- Health is multiplied by the wave's HealthMult. BaseDamage is taken from your treasure when they reach it.
return {
	Marine = {
		Look = { Shirt = Color3.fromRGB(245, 245, 250), Coat = Color3.fromRGB(240, 240, 248), CoatTrim = Color3.fromRGB(40, 80, 170), Pants = Color3.fromRGB(40, 70, 150), Hat = "cap", HatColor = Color3.fromRGB(40, 70, 160), HatTrim = Color3.fromRGB(255, 255, 255), HairStyle = "short", Hair = Color3.fromRGB(60, 40, 25), Angry = true, Weapon = "musket" },
		Name = "Armada Marine",
		Health = 40,
		Speed = 8,
		Reward = 12,
		BaseDamage = 2,
		Size = Vector3.new(2, 3, 2),
		Color = Color3.fromRGB(235, 235, 245),
	},
	Corsair = {
		Look = { Shirt = Color3.fromRGB(60, 160, 90), Pants = Color3.fromRGB(50, 50, 40), Hat = "bandana", HatColor = Color3.fromRGB(30, 110, 60), HairStyle = "spiky", Hair = Color3.fromRGB(30, 30, 30), Angry = true, Earring = true, Weapon = "dagger", Scale = 0.85 },
		Name = "Swift Corsair",
		Health = 26,
		Speed = 15,
		Reward = 10,
		BaseDamage = 2,
		Size = Vector3.new(1.6, 2.6, 1.6),
		Color = Color3.fromRGB(90, 200, 120),
	},
	Ironclad = {
		Look = { Skin = Color3.fromRGB(220, 175, 140), Shirt = Color3.fromRGB(120, 120, 135), Coat = Color3.fromRGB(95, 95, 110), Epaulettes = Color3.fromRGB(150, 150, 165), Pants = Color3.fromRGB(70, 70, 80), Hat = "helmet", HatColor = Color3.fromRGB(130, 130, 145), HatTrim = Color3.fromRGB(40, 70, 160), Beard = Color3.fromRGB(80, 50, 30), Angry = true, Weapon = "shieldmace", Scale = 1.35 },
		Name = "Ironclad Brute",
		Health = 230,
		Speed = 5,
		Reward = 40,
		BaseDamage = 8,
		Size = Vector3.new(3.5, 4.5, 3.5),
		Color = Color3.fromRGB(110, 110, 125),
	},
	Kraken = {
		Look = { Kind = "Kraken", Color = Color3.fromRGB(150, 40, 120), Spots = Color3.fromRGB(210, 100, 180), Scale = 0.9 },
		Name = "Kraken Spawn",
		Health = 1600,
		Speed = 4,
		Reward = 300,
		BaseDamage = 40,
		Size = Vector3.new(7, 7, 7),
		Color = Color3.fromRGB(150, 40, 120),
	},
}
