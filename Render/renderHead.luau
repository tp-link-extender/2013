--!strict
-- Render a Head asset on the R6 rig so that its mesh and face are applied.

local ThumbnailGenerator =
	game:GetService "ThumbnailGenerator" :: ThumbnailGenerator
local RenderModule = require "../Modules/Render"
local SetupAvatar = require "../Modules/Render/SetupAvatar"
local Render = RenderModule(_BASE_URL, _PING_URL)
local New = require("../Modules/New").New

local char = SetupAvatar(
	_BASE_URL,
	_RENDER_TYPE,
	_ASSET_ID,
	"/api/render/characterasset?id="
)
if not char then
	error(`[{game.JobId}] Failed to set up head render for ID {_ASSET_ID}`)
end

local head = char.Head :: BasePart
for _, part in pairs(char:GetChildren()) do
	if part:IsA "BasePart" and part ~= head then
		part.Transparency = 1
	end
end

local position = (head.CFrame * CFrame.new(-0.9, 0.45, -2.6)).p
workspace.CurrentCamera = New "Camera" {
	Name = "ThumbnailCamera",
	CameraType = Enum.CameraType.Scriptable,
	CoordinateFrame = CFrame.new(position, head.Position),
	FieldOfView = 52.5,
	Parent = char,
}

local click = ThumbnailGenerator:Click("PNG", 840, 840, true)
Render.Upload(`Completed\n{click}`)
