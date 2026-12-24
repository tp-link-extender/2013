--!strict
-- Renders a single part of an R6 character

local ThumbnailGenerator =
	game:GetService "ThumbnailGenerator" :: ThumbnailGenerator
local New = require("../New").New
local RenderModule = require "../Render"
local SetupAvatar = require "./SetupAvatar"

-- Body Part Camera: zoomed in on the limb, viewed at an angle
type View = {
	Distance: number, -- how far the camera sits from the limb (smaller = more zoomed in)
	Yaw: number, -- angle around the limb in degrees; sign decides which side we view it from
	Pitch: number?, -- angle above the part looking down in degrees (positive = camera raised)
	AimHeight: number, -- vertical offset of the point the camera looks at
	CamHeight: number?, -- vertical offset of the camera itself (negative = lower)
}

return function(
	baseUrl: string,
	pingUrl: string,
	renderType: string,
	assetId: string | number,
	partName: string,
	view: View
)
	local Render = RenderModule(baseUrl, pingUrl)
	local description = string.lower(partName)

	print(`[{game.JobId}] Starting new render for {renderType} Id {assetId}`)

	local char =
		SetupAvatar(baseUrl, renderType, assetId, "/api/render/bodypart?id=")
	if not char then
		error(
			`[{game.JobId}] Failed to set up {description} render for {renderType} ID {assetId}`
		)
	end

	local part = (char :: any)[partName] :: BasePart

	print(
		`[{game.JobId}] Got part {part.Name} ({part.ClassName}) at {part.Position}`
	)

	local cameraPosition = (
		part.CFrame
		* CFrame.Angles(math.rad(view.Pitch or 0), math.rad(view.Yaw), 0)
		* CFrame.new(0, view.CamHeight or 0, -view.Distance)
	).p
	local aimPoint = part.Position + Vector3.new(0, view.AimHeight, 0)

	workspace.CurrentCamera = New "Camera" {
		Name = "ThumbnailCamera",
		CameraType = Enum.CameraType.Scriptable,
		CoordinateFrame = CFrame.new(cameraPosition, aimPoint),
		FieldOfView = 52.5,
		Parent = char,
	}

	local click = ThumbnailGenerator:Click("PNG", 840, 840, true)

	print(
		`[{game.JobId}] Rendered {description} (click length {#click})`
	)

	Render.Upload(`Completed\n{click}`)
end
