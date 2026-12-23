--!strict
-- Render script for meshes

local ThumbnailGenerator = game:GetService "ThumbnailGenerator"
local RenderModule = require "../Modules/Render"
local Render = RenderModule(_BASE_URL, _PING_URL) -- avoid ambiguous syntax after compilation
print(`[{game.JobId}] Starting new render for {_RENDER_TYPE} Id {_ASSET_ID}`)

local part = Instance.new "Part"
part.Anchored = true

local mesh = Instance.new "SpecialMesh"
mesh.MeshType = Enum.MeshType.FileMesh
mesh.MeshId = _MESH_LOCATION
mesh.Parent = part
part.Parent = workspace

local click = ThumbnailGenerator:Click("PNG", 1024, 1024, true, true) -- crop it

print(`[{game.JobId}] Successfully rendered mesh`)

Render.Upload(`Completed\n{click}`)
