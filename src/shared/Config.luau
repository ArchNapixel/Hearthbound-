--!strict
-- Global tuning knobs and asset ids.
-- Sounds: Roblox audio must be owned by (or shared with) the experience. Paste your own
-- "rbxassetid://..." ids here; an empty string means "no sound" and the code skips it.

return {
	KitchenTick = 0.25, -- seconds per cooking simulation step (server)
	KitchenSnapshotHz = 4,
	CounterCap = 12,
	ReferenceResolution = Vector2.new(1920, 1080),
	MinUIScale = 0.42,
	Sounds = {
		Sizzle = "", -- looped; PlaybackSpeed follows pan temperature
		Boil = "", -- looped while a pot boils
		Chop = "", -- each cutting tap
		GradeStamp = "", -- grade reveal sting
		Discovery = "", -- new recipe fanfare
		Coins = "",
	},
}
