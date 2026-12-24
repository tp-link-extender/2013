--!strict
-- Render script for the torso

local RenderBodyPart = require "../Modules/Render/RenderBodyPart"

RenderBodyPart(_BASE_URL, _PING_URL, _RENDER_TYPE, _ASSET_ID, "Torso", {
	Distance = 3.5,
	Yaw = 10,
	Pitch = 40,
	AimHeight = -0.25,
	CamHeight = -2.25,
})
