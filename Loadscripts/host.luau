--!strict

-- Start Game
print "[Mercury]: Loaded Host corescript"

local BadgeService = game:GetService "BadgeService"
local ChangeHistoryService = game:GetService "ChangeHistoryService"
local ContentProvider = game:GetService "ContentProvider"
local HttpService = game:GetService "HttpService"
local InsertService = game:GetService "InsertService"
local Players = game:GetService "Players"
local RunService = game:GetService "RunService"
local ScriptContext = game:GetService "ScriptContext"
local ScriptInformationProvider =
	game:GetService "ScriptInformationProvider" :: ScriptInformationProvider
local Visit = game:GetService "Visit"

local configureFriends = require "../Modules/Host/friends"
local playerData = require "../Modules/Host/playerData"
local validateJoin = require "../Modules/Host/validateJoin"

-- establish this peer as the Server
local NetworkServer = game:GetService "NetworkServer"

local function inactivityHandler()
	-- better than checking every time because we won't miss anything this way
	local anyoneThere = false

	local conn: RBXScriptConnection
	conn = Players.PlayerAdded:connect(function()
		anyoneThere = true
		conn:disconnect()
	end)

	for i = 1, 300 do
		wait(1)
		if anyoneThere then
			print "Server activity occured, aborting shutdown"
			return
		end
	end

	-- Seeya!
	game:Shutdown()
end

local url = "https://" .. _BASE_URL -- can't use the BaseUrl module because ContentProvider.BaseUrl isn't set yet
local mapLoc = _MAP_LOCATION

local function rejectPlayer(player: Player)
	if not pcall(function()
		player:Kick()
	end) then
		player:Destroy()
	end
end

delay(0, function()
	RunService:Run()

	-----------------------------------"CUSTOM" SHARED CODE----------------------------------

	settings().Network.UseInstancePacketCache = true
	settings().Network.UsePhysicsPacketCache = true
	-- pcall(function()
	-- 	settings()["Task Scheduler"].PriorityMethod = Enum.PriorityMethod.FIFO
	-- end)
	settings()["Task Scheduler"].PriorityMethod =
		Enum.PriorityMethod.AccumulatedError

	--settings().Network.PhysicsSend = 1 -- 1==RoundRobin
	settings().Network.PhysicsSend = Enum.PhysicsSendMethod.ErrorComputation2
	settings().Network.ExperimentalPhysicsEnabled = true
	settings().Network.WaitingForCharacterLogRate = 100
	settings().Diagnostics:LegacyScriptMode()

	-----------------------------------START GAME SHARED SCRIPT------------------------------

	-- pcall(function()
	-- 	ScriptContext:AddStarterScript(libraryRegistrationScriptAssetID)
	-- end)
	ScriptContext.ScriptsDisabled = true

	ChangeHistoryService:SetEnabled(false)

	pcall(function()
		Players:SetAbuseReportUrl(`{url}/Report/Games.ashx`)
	end)
	pcall(function()
		ScriptInformationProvider:SetAssetUrl(`{url}/asset/`) -- needs trailing / for appended paths, like /asset/GetScriptState.ashx
	end)
	pcall(function()
		ContentProvider:SetBaseUrl(url) -- testing whatever
	end)

	BadgeService:SetIsBadgeLegalUrl ""
	InsertService:SetBaseSetsUrl(
		`{url}/Game/Tools/InsertAsset.ashx?nsets=10&type=base`
	)
	InsertService:SetUserSetsUrl(
		`{url}/Game/Tools/InsertAsset.ashx?nsets=20&type=user&userid=%d`
	)
	InsertService:SetCollectionUrl(`{url}/Game/Tools/InsertAsset.ashx?sid=%d`)
	InsertService:SetAssetUrl(`{url}/asset?id=%d`)
	InsertService:SetAssetVersionUrl(`{url}/asset?assetversionid=%d`)

	pcall(function()
		NetworkServer:SetIsPlayerAuthenticationRequired(true)
	end)
	settings().Diagnostics.LuaRamLimit = 0

	Players.PlayerAdded:connect(function(player)
		print(`Player {player.userId} added`)

		validateJoin(player, rejectPlayer, playerData)
	end)

	Players.PlayerRemoving:connect(function(player)
		print(`Player {player.userId} leaving`)
	end)

	if mapLoc and mapLoc ~= "" then
		-- yield so that file load happens in the heartbeat thread
		RunService.Heartbeat:wait()

		-- load the game
		game:Load(mapLoc)
	end

	-- Open the global store before place scripts run. It remembers this URL
	-- even after the normal content URL is restored.
	if _PLACE_ID > 0 and _PERSISTENCE_URL ~= "" then
		game:SetPlaceId(_PLACE_ID, false)
		ContentProvider:SetBaseUrl(_PERSISTENCE_URL)
		local ok, store = pcall(function()
			return game:GetService("DataStoreService"):GetGlobalDataStore()
		end)
		ContentProvider:SetBaseUrl(url)
		if not ok or not store then
			error("Could not initialise DataStores")
		end
	end

	-- Map loading can restore HttpEnabled from the place file.
	if _PLACE_ID ~= 0 and not HttpService.HttpEnabled then
		HttpService.HttpEnabled = true
	end

	configureFriends.start("ReplicatedStorage")
	-- Now start the connection
	NetworkServer:Start(_SERVER_PORT)
	-- Studio has no presence URL and its command-line scripts cannot call SetPing.
	if _SERVER_PRESENCE_URL ~= "" then
		Visit:SetPing(_SERVER_PRESENCE_URL, 30)
	end
	ScriptContext:SetTimeout(10)
	ScriptContext.ScriptsDisabled = false

	-- inactivityHandler yields for up to 5 minutes, so it must not block connecting the handlers below
	delay(0, inactivityHandler)

	Players.PlayerRemoving:connect(function(child)
		-- the leaving player is still counted during PlayerRemoving
		if #Players:GetPlayers() > 1 then
			return
		end

		print "Server is inactive, shutting down in 5 minutes"
		delay(0, inactivityHandler)
	end)

	-- yimy stuff
	Players.PlayerAdded:connect(function(player)
		player.Chatted:connect(function(msg)
			if msg ~= ";mc" then
				return
			end

			local character = player.Character
			if not character then
				return
			end

			local humanoid = character:FindFirstChild "Humanoid" :: Humanoid?
			if not humanoid then
				return
			end

			humanoid.Health = 0
		end)
	end)
end)
