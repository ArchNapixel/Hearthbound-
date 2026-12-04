--!strict
-- Server bootstrap: require every service, run Init() in order, then Start() each.
-- Services talk to each other by requiring siblings; no service owns another's data.

local services: { { name: string, mod: any } } = {}
for _, m in script.Services:GetChildren() do
	if m:IsA("ModuleScript") then
		table.insert(services, { name = m.Name, mod = (require :: any)(m) })
	end
end
-- Init order matters only for DataService (creates remotes) and WorldService (builds map).
local priority = { DataService = 1, WorldService = 2 }
table.sort(services, function(a, b)
	local pa, pb = priority[a.name] or 99, priority[b.name] or 99
	if pa ~= pb then
		return pa < pb
	end
	return a.name < b.name
end)

for _, s in services do
	if s.mod.Init then
		s.mod.Init()
	end
end
for _, s in services do
	if s.mod.Start then
		task.spawn(s.mod.Start)
	end
end
print(`[Hearthbound] {#services} services started`)
