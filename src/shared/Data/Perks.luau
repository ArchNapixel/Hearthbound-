--!strict
-- Perks: one is chosen every 5 levels (from 2 class perks + 1 general perk). Same mod keys as Traits.
export type Perk = { id: string, name: string, desc: string, mods: { [string]: number } }

local list: { Perk } = {
	-- Hunter
	{ id = "keen_tracker", name = "Keen Tracker", desc = "+20% hunting yield.", mods = { yield_Hunting = 0.2 } },
	{ id = "clean_kill", name = "Clean Kill", desc = "+0.5 hunting quality.", mods = { quality_Hunting = 0.5 } },
	{ id = "fleet_foot", name = "Fleet Foot", desc = "+15% move speed.", mods = { moveSpeed = 0.15 } },
	{ id = "deadeye", name = "Deadeye", desc = "+3 Finesse.", mods = { FIN = 3 } },
	-- Forager
	{ id = "green_fingers", name = "Green Fingers", desc = "+20% foraging yield.", mods = { yield_Foraging = 0.2 } },
	{ id = "gentle_hands", name = "Gentle Hands", desc = "+0.5 foraging quality.", mods = { quality_Foraging = 0.5 } },
	{ id = "herbalist", name = "Herbalist", desc = "+15% gather speed.", mods = { gatherSpeed = 0.15 } },
	{ id = "pack_mule", name = "Pack Mule", desc = "+30% carry weight.", mods = { carry = 0.3 } },
	-- Angler
	{ id = "river_reader", name = "River Reader", desc = "+20% fishing yield.", mods = { yield_Fishing = 0.2 } },
	{ id = "steady_line", name = "Steady Line", desc = "+0.5 fishing quality.", mods = { quality_Fishing = 0.5 } },
	{ id = "net_caster", name = "Net Caster", desc = "+15% gather speed.", mods = { gatherSpeed = 0.15 } },
	{ id = "early_riser", name = "Early Riser", desc = "-25% stamina use.", mods = { staminaUse = -0.25 } },
	-- Warden
	{ id = "timber", name = "Timber!", desc = "+25% woodcutting yield.", mods = { yield_Woodcutting = 0.25 } },
	{ id = "broad_back", name = "Broad Back", desc = "+40% carry weight.", mods = { carry = 0.4 } },
	{ id = "iron_hide", name = "Iron Hide", desc = "+4 Endurance.", mods = { END = 4 } },
	{ id = "rally", name = "Rally", desc = "Party morale drains 30% slower (this adventurer).", mods = { moraleDecay = -0.3 } },
	-- General
	{ id = "hardy", name = "Hardy", desc = "+3 Endurance.", mods = { END = 3 } },
	{ id = "light_eater", name = "Light Eater", desc = "-30% hunger rate.", mods = { hungerRate = -0.3 } },
	{ id = "studious", name = "Studious", desc = "+15% experience.", mods = { xp = 0.15 } },
}
local general = { "hardy", "light_eater", "studious" }

local byId: { [string]: Perk } = {}
for _, p in list do
	byId[p.id] = p
end
return { list = list, byId = byId, general = general }
