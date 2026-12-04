# Blender Preset List

Every model to be made in Blender. Tick a box once the model is made, uploaded, and its id is set in `src/shared/Data/Assets.luau`.
Names match the registry there. Authoring scale doesn't matter: `AssetLoader` fits each model to its greybox footprint.

## Stations

Stations may include a BasePart named `Glow` (heat indicator / food surface).

- [ ] `Stations.Pan`
- [ ] `Stations.Pot`
- [ ] `Stations.Oven`
- [ ] `Stations.Fryer`
- [ ] `Stations.Smoker`
- [ ] `Stations.Pantry`
- [ ] `Stations.CuttingBoard`
- [ ] `Stations.Pass`
- [ ] `Stations.ScryingTable`
- [ ] `Stations.Ledger`

## Props

- [ ] `Props.Fountain`
- [ ] `Props.Sign`: text is drawn on its largest part (front and back)
- [ ] `Props.Waygate`: arch only; the glowing portal plane stays
- [ ] `Props.SpectatorPlatform`
- [ ] `Props.GuildHall`
- [ ] `Props.Library`
- [ ] `Props.Blacksmith`
- [ ] `Props.Counter`
- [ ] `Props.MarketStall`
- [ ] `Props.SellStall`
- [ ] `Props.TavernShell`
- [ ] `Props.Lamp`
- [ ] `Props.Table`
- [ ] `Props.Bridge`
- [ ] `Props.ArrivalGate`
- [ ] `Props.Dock`
- [ ] `Props.Pawn`: adventurer in the field; a part named "Body" is tinted with the class colour
- [ ] `Props.LostPack`: bag left behind by a party wipe
- [ ] `Props.Customer`: tavern customer; a part named "Body" is tinted with the archetype colour
- [ ] `Props.MenuBoard`: the tavern's menu board (the menu text is drawn on its largest part)

## Nature

- [ ] `Nature.Tree`: hub + Meadow
- [ ] `Nature.ForestTree`: Whisperwood
- [ ] `Nature.RiverTree`: Riverbend
- [ ] `Nature.AncientTree`: Old Grove
- [ ] `Nature.StandingStone`
- [ ] `Nature.Bush`
- [ ] `Nature.Warren`
- [ ] `Nature.AppleTree`
- [ ] `Nature.OakTree`
- [ ] `Nature.Mushrooms`
- [ ] `Nature.Beehive`
- [ ] `Nature.DeerTrail`
- [ ] `Nature.Cress`

## Monsters

- [ ] `Monsters.Slime`
- [ ] `Monsters.Wolf`
- [ ] `Monsters.GiantWasp`
- [ ] `Monsters.RiverCrab`
- [ ] `Monsters.ThornbackBoar`

## Food

One `Whole` model per ingredient (other cuts fall back to it, scaled down). Untextured parts are tinted for browning via Color; textured food needs a SurfaceAppearance.

- [ ] `Food.salt.Whole`: Salt
- [ ] `Food.sugar.Whole`: Sugar
- [ ] `Food.vinegar.Whole`: Vinegar
- [ ] `Food.pepper.Whole`: Black Pepper
- [ ] `Food.oil.Whole`: Cooking Oil
- [ ] `Food.butter.Whole`: Butter
- [ ] `Food.milk.Whole`: Milk
- [ ] `Food.water.Whole`: Water
- [ ] `Food.flour.Whole`: Flour
- [ ] `Food.egg.Whole`: Egg
- [ ] `Food.onion.Whole`: Onion
- [ ] `Food.carrot.Whole`: Carrot
- [ ] `Food.potato.Whole`: Potato
- [ ] `Food.apple.Whole`: Red Apple
- [ ] `Food.thyme.Whole`: Meadow Thyme
- [ ] `Food.wild_garlic.Whole`: Wild Garlic
- [ ] `Food.bramble_berry.Whole`: Bramble Berry
- [ ] `Food.rabbit.Whole`: Whole Rabbit
- [ ] `Food.rabbit_loin.Whole`: Rabbit Loin
- [ ] `Food.rabbit_leg.Whole`: Rabbit Leg
- [ ] `Food.apple_wood.Whole`: Apple Wood
- [ ] `Food.slime_gel.Whole`: Slime Gel
- [ ] `Food.chanterelle.Whole`: Chanterelle
- [ ] `Food.honey.Whole`: Wild Honey
- [ ] `Food.oak_wood.Whole`: Oak Wood
- [ ] `Food.deer.Whole`: Whole Deer
- [ ] `Food.venison_loin.Whole`: Venison Loin
- [ ] `Food.venison_shank.Whole`: Venison Shank
- [ ] `Food.trout.Whole`: River Trout
- [ ] `Food.crayfish.Whole`: Crayfish
- [ ] `Food.watercress.Whole`: Watercress
- [ ] `Food.river_crab.Whole`: River Crab
- [ ] `Food.truffle.Whole`: Black Truffle
- [ ] `Food.golden_boar.Whole`: Golden Boar
- [ ] `Food.boar_chop.Whole`: Golden Boar Chop
- [ ] `Food.boar_belly.Whole`: Golden Boar Belly
- [ ] `Food.lake_eel.Whole`: Black Lake Eel
- [ ] `Food.moonleaf.Whole`: Moonleaf
- [ ] `Food.ironbark.Whole`: Ironbark Wood

Optional per-cut models (`Chunk`, `Fillet`, `Slice`, `Dice`, `Mince`): add an item here when one is wanted.
