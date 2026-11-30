--!strict

local Spawn = require "./Spawn"
local typeof = require "../../../Modules/Polyfill/typeof"

type BinItem = Instance | RBXScriptConnection | () -> ...any

return function()
	local Bin: { BinItem } = {}

	return function(Item: BinItem)
		table.insert(Bin, Item)
	end, function()
		for _, Item in ipairs(Bin) do
			local ItemType = typeof(Item)

			if ItemType == "Instance" then
				(Item :: Instance):Destroy()
			elseif ItemType == "RBXScriptConnection" then
				(Item :: RBXScriptConnection):disconnect()
			elseif ItemType == "function" then
				Spawn(Item :: () -> ...any)
			end
		end

		-- table.clear(Bin)
		for i, _ in ipairs(Bin) do
			Bin[i] = nil
		end
	end
end
