--!nocheck
-- Writes assets/blender/data/vale_layout.json (WorldLayout.Vale + Zones), hub_layout.json (WorldLayout.Hub) and
-- tavern_layout.json (TavernLayout):
-- the Blender pipeline's only inputs.
-- Run from the repo root:  lune run tools/export_layout
-- Vector3 -> [x, y, z] (Roblox world studs), Vector2 -> [x, y], Color3 -> [r, g, b] 0..255.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")

local env = { Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, Color3 = roblox.Color3 }

local function load(path: string)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

local function plain(v)
	local t = typeof(v)
	if t == "Vector3" then
		return { v.X, v.Y, v.Z }
	elseif t == "Vector2" then
		return { v.X, v.Y }
	elseif t == "Color3" then
		return { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) }
	elseif t == "table" then
		local out = {}
		for k, x in v do
			out[k] = plain(x)
		end
		return out
	end
	return v
end

local layout = load("src/shared/Data/WorldLayout.luau")
local zones = load("src/shared/Data/Zones.luau")

fs.writeDir("assets/blender/data")
fs.writeFile("assets/blender/data/vale_layout.json", serde.encode("json", { vale = plain(layout.Vale), zones = plain(zones.list) }, true))
print("wrote assets/blender/data/vale_layout.json")
fs.writeFile("assets/blender/data/hub_layout.json", serde.encode("json", { hub = plain(layout.Hub) }, true))
print("wrote assets/blender/data/hub_layout.json")
fs.writeFile("assets/blender/data/tavern_layout.json", serde.encode("json", { tavern = plain(load("src/shared/Data/TavernLayout.luau")) }, true))
print("wrote assets/blender/data/tavern_layout.json")
