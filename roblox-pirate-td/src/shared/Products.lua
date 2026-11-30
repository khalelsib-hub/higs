-- Robux products. Create these on the Creator Dashboard (your experience > Monetization),
-- then paste the IDs here. An ID of 0 means "not set up yet" and the shop button is disabled.
-- The Robux prices are only labels for the shop; the real price is whatever you set on the dashboard.
local Products = {}

-- Developer Products (can be bought again and again).
Products.GemPacks = {
	{ Key = "Gems100", ProductId = 0, Gems = 100, Robux = 25, Label = "Pouch of Gems" },
	{ Key = "Gems550", ProductId = 0, Gems = 550, Robux = 99, Label = "Sack of Gems" },
	{ Key = "Gems1200", ProductId = 0, Gems = 1200, Robux = 199, Label = "Chest of Gems" },
	{ Key = "Gems3000", ProductId = 0, Gems = 3000, Robux = 449, Label = "Captain's Hoard" },
}

-- Game Passes (bought once, owned forever).
Products.Passes = {
	DoubleGems = {
		PassId = 0,
		Name = "2x Gems",
		Description = "Double gems from every wave and victory.",
		Robux = 199,
	},
	Lucky = {
		PassId = 0,
		Name = "Lucky Summoner",
		Description = "1.5x chance of Legendary and Mythic summons.",
		Robux = 299,
	},
	ExtraSlots = {
		PassId = 0,
		Name = "+2 Crew Slots",
		Description = "Bring 6 units into battle instead of 4.",
		Robux = 149,
	},
}

Products.PassOrder = { "DoubleGems", "Lucky", "ExtraSlots" }

return Products
