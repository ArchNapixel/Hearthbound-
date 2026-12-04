--!strict
-- Adventurer traits (1-3 each). mods use the keys understood by Expedition/Adv.luau:
--   STR/AGI/END/PER/FIN: flat stat bonus
--   gatherSpeed, carry, moveSpeed, staminaUse, hungerRate, moraleDecay, xp, rationMorale: +% (0.1 = +10%)
--   yield_<Skill>: +% yield for one skill;  quality, quality_<Skill>: + quality stars (fractional)
--   combat keys (attack, defense, flee) are read by combat in P5.

export type Trait = { id: string, name: string, desc: string, good: boolean, mods: { [string]: number } }

local list: { Trait } = {
	{ id = "green_thumb", name = "Green Thumb", desc = "+25% foraging yield.", good = true, mods = { yield_Foraging = 0.25 } },
	{ id = "patient_angler", name = "Patient Angler", desc = "Fish come out finer (+0.5 quality).", good = true, mods = { quality_Fishing = 0.5 } },
	{ id = "glutton", name = "Glutton", desc = "Gets hungry 50% faster, but loves a good meal (+50% ration morale).", good = false, mods = { hungerRate = 0.5, rationMorale = 0.5 } },
	{ id = "coward", name = "Coward", desc = "+10% move speed. Flees early in combat (P5).", good = false, mods = { moveSpeed = 0.1, flee = 0.3 } },
	{ id = "butchers_hand", name = "Butcher's Hand", desc = "+25% hunting yield, cleaner cuts (+0.3 quality).", good = true, mods = { yield_Hunting = 0.25, quality_Hunting = 0.3 } },
	{ id = "night_owl", name = "Night Owl", desc = "+2 Perception.", good = true, mods = { PER = 2 } },
	{ id = "clumsy", name = "Clumsy", desc = "-0.4 quality, -10% gather speed.", good = false, mods = { quality = -0.4, gatherSpeed = -0.1 } },
	{ id = "loyal", name = "Loyal", desc = "Morale drains half as fast.", good = true, mods = { moraleDecay = -0.5 } },
	{ id = "strong_back", name = "Strong Back", desc = "+25% carry weight.", good = true, mods = { carry = 0.25 } },
	{ id = "lazy", name = "Lazy", desc = "+30% stamina use, -5% gather speed.", good = false, mods = { staminaUse = 0.3, gatherSpeed = -0.05 } },
	{ id = "lumberjack", name = "Lumberjack", desc = "+25% woodcutting yield.", good = true, mods = { yield_Woodcutting = 0.25 } },
	{ id = "quick_learner", name = "Quick Learner", desc = "+20% experience.", good = true, mods = { xp = 0.2 } },
}

local byId: { [string]: Trait } = {}
for _, t in list do
	byId[t.id] = t
end
return { list = list, byId = byId }
