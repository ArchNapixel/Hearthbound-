--!strict
-- Global tuning knobs. Asset ids (models, meshes, sounds, icons) live in Data/Assets.luau.

return {
	KitchenTick = 0.25, -- seconds per cooking simulation step (server)
	KitchenSnapshotHz = 4,
	CounterCap = 12,
	ReferenceResolution = Vector2.new(1920, 1080),
	MinUIScale = 0.42,
}
