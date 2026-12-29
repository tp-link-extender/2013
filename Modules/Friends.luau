--!nonstrict
-- The Site confirms each specific action. Never infer "unfriend" from a stale decline.
local Players = game:GetService("Players")
local changed = Instance.new("BindableEvent")
local failed = Instance.new("BindableEvent")
local Friends = { Changed = changed.Event, Failed = failed.Event }
local records = {}
local statuses = {
	none = Enum.FriendStatus.NotFriend,
	sent = Enum.FriendStatus.FriendRequestSent,
	incoming = Enum.FriendStatus.FriendRequestReceived,
	friend = Enum.FriendStatus.Friend,
}
local verbs = { none = "send", sent = "cancel", incoming = "accept", friend = "unfriend" }
local messages = {
	full = "One of you has reached the 200 friend limit.",
	stale = "This request has changed. Please check the player list.",
	busy = "Please wait before trying again.",
}
local function preview(record, body)
	if not record then return "" end
	return game:GetService("ContentProvider").BaseUrl .. "asset/avatar?image=" .. record.image ..
		(body and "&shot=body&x=352&y=352" or "&x=48&y=48")
end

function Friends.get(player)
	local r = records[player]
	if not r then return Enum.FriendStatus.Unknown, nil, nil, "", "" end
	return statuses[r.state], verbs[r.state], r.version, preview(r, false), preview(r, true)
end

function Friends.image(player, body)
	return preview(records[player], body)
end

local function sync(text)
	local seen = {}
	for name, state, version, image in string.gmatch(text, "([%w_]+) (%a+) ([%w_%-]+) ([%w_%-]+)") do
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") and statuses[state] then
			local old = records[player]
			seen[player] = true
			local r = {state=state, version=version, image=image}
			records[player] = r
			if not old or old.state ~= state or old.version ~= version or old.image ~= image then
				local notice
				if state == "incoming" and (not old or old.version ~= version or old.state ~= state) then
					notice = "incoming"
				elseif state == "friend" and old and old.state ~= state then
					notice = "friend"
				end
				changed:Fire(player, statuses[state], notice, version)
			end
		end
	end
	for player in pairs(records) do
		if not seen[player] then
			records[player] = nil
			changed:Fire(player, Enum.FriendStatus.Unknown)
		end
	end
end

local nextRead = 0
local writing = false
local reading = false
local function invoke(action, target, version)
	local ok, result = ypcall(function()
		local remote = game:GetService("ReplicatedStorage"):FindFirstChild("MercuryFriends")
		if not remote or not remote:IsA("RemoteFunction") then return "offline" end
		local proof = game:GetService("CoreGui"):FindFirstChild("MercuryFriendProof"):Invoke()
		if not proof or #proof ~= 43 then return "offline" end
		return remote:InvokeServer(proof, action, target, version)
	end)
	if ok and type(result) == "string" then return result end
	return "offline"
end

function Friends.act(player, action, version)
	if writing then return end
	local status, expected, current = Friends.get(player)
	if not action or player == Players.LocalPlayer or player.Parent ~= Players or current ~= version or
		(action ~= expected and not (action == "decline" and expected == "accept")) then
		failed:Fire(messages.stale)
		nextRead = 0
		return
	end
	writing = true
	spawn(function()
		while reading do wait(0.1) end
		local result = invoke(action, player.Name, version)
		if result ~= "ok" then
			failed:Fire(messages[result] or "Could not confirm the change. Check the player list.")
		end
		nextRead = 0
		writing = false
	end)
end

Players.PlayerRemoving:connect(function(player) records[player] = nil end)
Players.PlayerAdded:connect(function() nextRead = 0 end)
spawn(function()
	while true do
		if not writing and tick() >= nextRead and Players.LocalPlayer then
			reading = true
			local result = invoke("sync", "-", "-")
			reading = false
			if string.sub(result, 1, 3) == "ok\n" then
				sync(result)
				nextRead = tick() + 5
			else
				nextRead = tick() + (result == "offline" and 5 or 1)
			end
		end
		wait(0.4)
	end
end)
return Friends
