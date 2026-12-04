--!strict
-- Client bootstrap: same Init/Start lifecycle as the server, for controllers.

local controllers: { { name: string, mod: any } } = {}
for _, m in script.Controllers:GetChildren() do
	if m:IsA("ModuleScript") then
		table.insert(controllers, { name = m.Name, mod = (require :: any)(m) })
	end
end
local priority = { StateController = 1, UIController = 2 }
table.sort(controllers, function(a, b)
	local pa, pb = priority[a.name] or 99, priority[b.name] or 99
	if pa ~= pb then
		return pa < pb
	end
	return a.name < b.name
end)
for _, c in controllers do
	if c.mod.Init then
		c.mod.Init()
	end
end
for _, c in controllers do
	if c.mod.Start then
		task.spawn(c.mod.Start)
	end
end
