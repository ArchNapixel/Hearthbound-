--!strict
-- Global tuning knobs. Asset ids (models, meshes, sounds, icons) live in Data/Assets.luau.

return {
	KitchenTick = 0.25, -- seconds per cooking simulation step (server)
	CookSpeed = 3, -- cooking runs this many times faster than real time (whole simulation: heat-up, doneness, tenderising)
	KitchenSnapshotHz = 4,
	CounterCap = 12,
	ReferenceResolution = Vector2.new(1920, 1080),
	MinUIScale = 0.42,
}
