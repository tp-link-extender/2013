--!nonstrict
-- Each 2013 CoreScript is compiled separately. A single private controller handles polling.
local ui = game:GetService("CoreGui")
local read = ui:FindFirstChild("MercuryFriendRead")
local act = ui:FindFirstChild("MercuryFriendAction")
local changed = ui:FindFirstChild("MercuryFriendChanged")
local failed = ui:FindFirstChild("MercuryFriendFailed")
if not (read and act and changed and failed) then
	local empty = Instance.new("BindableEvent")
	return {
		get = function() return Enum.FriendStatus.Unknown, nil, nil, "", "" end,
		act = function() end,
		image = function() return "" end,
		Changed = empty.Event,
		Failed = empty.Event,
	}
end
local function get(player)
	return read:Invoke(player)
end
return {
	get = get,
	act = function(player, action, version) act:Fire(player, action, version) end,
	image = function(player, body)
		local _, _, _, small, large = get(player)
		return body and large or small
	end,
	Changed = changed.Event,
	Failed = failed.Event,
}
