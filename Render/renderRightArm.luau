--!strict
-- Render script for the right arm

local RenderBodyPart = require "../Modules/Render/RenderBodyPart"

RenderBodyPart(_BASE_URL, _PING_URL, _RENDER_TYPE, _ASSET_ID, "Right Arm", {
	Distance = 3.1,
	Yaw = -20,
	AimHeight = 0,
})
