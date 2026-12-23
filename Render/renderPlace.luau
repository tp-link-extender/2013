--!strict
-- Render the published place without starting gameplay.

local ThumbnailGenerator = game:GetService "ThumbnailGenerator"
local RenderModule = require "../Modules/Render"
local Render = RenderModule(_BASE_URL, _PING_URL)

local function capture()
	game:SetPlaceID(_ASSET_ID, false)
	game:Load(_MAP_LOCATION)

	-- RCC draws StarterGui when there is no local player. Only clear the render job's copy.
	game:GetService("StarterGui"):ClearAllChildren()
	game:GetService("CoreGui"):ClearAllChildren()

	if not workspace.CurrentCamera then
		local target = Vector3.new(0, 0, 0)
		for _, item in ipairs(workspace:GetChildren()) do
			if item:IsA "SpawnLocation" then
				target = item.Position
				break
			end
		end

		local camera = Instance.new "Camera"
		camera.CoordinateFrame = CFrame.new(target + Vector3.new(32, 24, 32), target)
		camera.Focus = CFrame.new(target)
		camera.Parent = workspace
		workspace.CurrentCamera = camera
	end

	-- BatchJobEx closes the job when the script yields. Click renders synchronously.
	return ThumbnailGenerator:Click("PNG", 1280, 720, false, false)
end

local ok, image = pcall(capture)
if ok and image then
	Render.Upload("CompletedPlace\n" .. image)
else
	Render.Upload "Error"
end
