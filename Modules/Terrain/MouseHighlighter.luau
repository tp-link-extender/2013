--!strict
local CoreGui = game:GetService "CoreGui"

local New = require("../New").New
local PlaneIntersection = require "./PlaneIntersection"

-- What color to use for the mouse highlighter.
local mouseHighlightColor = BrickColor.new "Lime green"

-- Used to create a highlighter that follows the mouse.
-- It is a class mouse highlighter.  To use, call MouseHighlighter.Create(mouse, isOn) where mouse is the mouse to track.
local MouseHighlighter = {}
MouseHighlighter.__index = MouseHighlighter

-- Create a mouse movement highlighter.
-- mouse - Mouse to track.
-- isOn  - Function that returns whether the plugin is on.  The highlighter only follows the mouse while it is.
function MouseHighlighter.Create(mouse: Mouse, isOn: () -> boolean)
	-- Not looked up when this module loads, as that is before the plugins wait for the terrain to exist
	local c = workspace.Terrain
	local highlighter = {}

	highlighter.OnClicked = nil
	highlighter.mouseDown = false

	-- Store the last point used to draw.
	highlighter.lastUsedPoint = nil

	-- Will hold a part the highlighter will be attached to.  This will be moved where the mouse is.
	highlighter.selectionPart = nil

	-- Update where the highlighter is displayed.
	-- position - Where to display the highlighter, in world space.
	local function UpdatePosition(position: Vector3)
		if not position then
			return
		end

		-- NOTE:
		-- Change this gui to be the one you want to use.
		highlighter.selectionBox.Parent = CoreGui

		local vectorPos = Vector3.new(position.X, position.Y, position.Z)
		local cellPos = c:WorldToCellPreferEmpty(vectorPos)
		local solidCell = c:WorldToCellPreferSolid(vectorPos)
		local success = false

		-- If nothing was hit, do the plane intersection.
		if 0 == c:GetCell(solidCell.X, solidCell.Y, solidCell.Z).Value then
			success, cellPos = PlaneIntersection(vectorPos)
			if not success then
				cellPos = solidCell
			end
		else
			highlighter.lastUsedPoint = cellPos
		end

		local regionToSelect

		local lowVec = c:CellCenterToWorld(cellPos.x, cellPos.y - 1, cellPos.z)
		local highVec = c:CellCenterToWorld(cellPos.x, cellPos.y + 1, cellPos.z)
		regionToSelect = Region3.new(lowVec, highVec)

		highlighter.selectionPart.Size = regionToSelect.Size
			- Vector3.new(-4, 4, -4)
		highlighter.selectionPart.CFrame = regionToSelect.CFrame

		if nil ~= highlighter.OnClicked and highlighter.mouseDown then
			if nil == highlighter.lastUsedPoint then
				highlighter.lastUsedPoint = c:WorldToCellPreferEmpty(
					Vector3.new(mouse.Hit.x, mouse.Hit.y, mouse.Hit.z)
				)
			else
				cellPos = c:WorldToCellPreferEmpty(
					Vector3.new(mouse.Hit.x, mouse.Hit.y, mouse.Hit.z)
				)
			end
		end
	end

	-- Function to call when the mouse has moved.  Updates where to display the highlighter.
	local function MouseMoved()
		if isOn() then
			UpdatePosition(mouse.Hit)
		end
	end

	-- Hook the mouse up to check for movement.
	mouse.Move:connect(function()
		MouseMoved()
	end)

	mouse.Button1Down:connect(function()
		highlighter.mouseDown = true
	end)
	mouse.Button1Up:connect(function()
		highlighter.mouseDown = false
	end)

	-- Create the part that the highlighter will be attached to.
	highlighter.selectionPart = New "Part" {
		Name = "SelectionPart",
		Archivable = false,
		Transparency = 1,
		Anchored = true,
		Locked = true,
		CanCollide = false,
		FormFactor = Enum.FormFactor.Custom,
	}
	highlighter.selectionBox = New "SelectionBox" {
		Archivable = false,
		Color = mouseHighlightColor,
		Adornee = highlighter.selectionPart,
	}
	mouse.TargetFilter = highlighter.selectionPart
	setmetatable(highlighter, MouseHighlighter)

	return highlighter
end

-- Hide the highlighter.
function MouseHighlighter:DisablePreview()
	self.selectionBox.Parent = nil
end

-- Show the highlighter.
function MouseHighlighter:EnablePreview()
	self.selectionBox.Parent = CoreGui -- This will make it not show up in workspace.
end

return MouseHighlighter
