--!strict
-- Market: fixed-price staples + farmer's cart, and the sell-back stall for dishes/ingredients.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local MARKET_RANGE = 90 -- studs from the market centre
local CART_QUALITY = 2 -- market produce is middling; foraged goods are better
local STAPLE_QUALITY = 3
local SELLBACK = 0.4 -- raw ingredients sell back at 40% of value

local MarketService = {}

local function nearMarket(player: Player): boolean
	local hub = workspace:FindFirstChild("Hub")
	local anchor = hub and hub:FindFirstChild("Anchors") and (hub :: any).Anchors:FindFirstChild("SellStall") :: BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return anchor ~= nil and root ~= nil and (root.Position - anchor.Position).Magnitude <= MARKET_RANGE
end

local function addPrompt(anchor: BasePart, action: string, tab: string)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = "Market"
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Parent = anchor
	p.Triggered:Connect(function(player)
		Net.Fire("OpenPanel", player, "Market", tab)
	end)
end

function MarketService.Start()
	local anchors = workspace:WaitForChild("Hub"):WaitForChild("Anchors")
	for i = 1, 4 do
		addPrompt(anchors:WaitForChild("MarketStall" .. i) :: BasePart, "Shop", "Buy")
	end
	addPrompt(anchors:WaitForChild("SellStall") :: BasePart, "Sell", "Sell")

	Net.On("MarketBuy", function(player, id: string, units: number)
		local def = Ingredients.byId[id]
		units = math.floor(units)
		if not def or not def.marketPrice or units < 1 or units > 20 or not nearMarket(player) then
			return
		end
		local cost = def.marketPrice * units
		if not DataService.AddGold(player, -cost) then
			Net.Fire("Notify", player, "Not enough gold.", "bad")
			return
		end
		if not InventoryService.give(player, id, if def.cart then CART_QUALITY else STAPLE_QUALITY, units) then
			DataService.AddGold(player, cost)
			Net.Fire("Notify", player, "Your pantry is full.", "bad")
			return
		end
		Net.Fire("Notify", player, `Bought {units}x {def.name} for {cost}g.`, "good")
	end)

	Net.On("MarketSellDish", function(player, uid: string)
		if not nearMarket(player) then
			return
		end
		local dish = InventoryService.removeDish(player, uid)
		if dish then
			DataService.AddGold(player, dish.value)
			Net.Fire("Notify", player, `Sold {dish.name} for {dish.value}g.`, "good")
		end
	end)

	Net.On("MarketSellIngredient", function(player, uid: string, count: number)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local index, s = InventoryService.find(data, uid)
		count = math.floor(count)
		if not data or not index or not s or count < 1 or count > s.n or not nearMarket(player) then
			return
		end
		local def = Ingredients.byId[s.id]
		if not def then
			return
		end
		local each = def.value * (0.6 + 0.1 * s.q) * InventoryService.freshness(s) * SELLBACK
		local total = math.max(1, math.floor(each * count + 0.5))
		s.n -= count
		if s.n <= 0 then
			table.remove(data.pantry, index)
		end
		DataService.Replicate(player, "pantry")
		DataService.AddGold(player, total)
		Net.Fire("Notify", player, `Sold {count}x {def.name} for {total}g.`, "good")
	end)
end

return MarketService
