--!strict
-- Client mirror of the server-replicated profile slices ("State" remote).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)

local StateController = {}
local data: { [string]: any } = {}
local listeners: { [string]: { (any) -> () } } = {}

function StateController.Get(key: string): any
	return data[key]
end

-- Subscribe to a key; fires immediately if a value is already known.
function StateController.On(key: string, fn: (any) -> ())
	local l = listeners[key] or {}
	listeners[key] = l
	table.insert(l, fn)
	if data[key] ~= nil then
		task.spawn(fn, data[key])
	end
end

function StateController.Init()
	Net.Listen("State", function(key: string, value: any)
		data[key] = value
		for _, fn in (listeners[key] or {}) :: { (any) -> () } do
			task.spawn(fn, value)
		end
	end)
end

return StateController
