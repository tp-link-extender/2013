--!strict
while not game do
	wait()
end

local ChangeHistoryService = game:GetService "ChangeHistoryService"
local CoreGui = game:GetService "CoreGui"

local CreateStandardLabel = require "../Modules/Terrain/CreateStandardLabel"
local New = require("../Modules/New").New
local MouseHighlighter = require "../Modules/Terrain/MouseHighlighter"
local PlaneIntersection = require "../Modules/Terrain/PlaneIntersection"

---------------
--PLUGIN SETUP-
---------------
local loaded = false
-- True if the plugin is on, false if not.
local on = false

local On, Off

local plugin = PluginManager():CreatePlugin() :: Plugin
local mouse = plugin:GetMouse()

local toolbar = plugin:CreateToolbar "Terrain" :: Toolbar
local toolbarbutton =
	toolbar:CreateButton("Builder", "Builder", "builder.png") :: Button
toolbarbutton.Click:connect(function()
	if on then
		Off()
	elseif loaded then
		On()
	end
end)

game:WaitForChild "Workspace"
workspace:WaitForChild "Terrain"

local c = workspace.Terrain
local SetCell = c.SetCell
local GetCell = c.GetCell
local WorldToCellPreferSolid = c.WorldToCellPreferSolid
local AutoWedge = c.AutowedgeCells
local WorldToCellPreferEmpty = c.WorldToCellPreferEmpty
local GetWaterCell = c.GetWaterCell
local SetWaterCell = c.SetWaterCell

-----------------
--DEFAULT VALUES-
-----------------

-- Stores selection properties.
local selectionProps = {
	isWater = nil, -- True if what will be built is water.
	waterForce = nil, -- Water force.
	waterDirection = nil, -- Water direction.
	terrainMaterial = 0, -- Terrain material to use
}

-- Create the mouse movement highlighter.
local mouseHighlighter = MouseHighlighter.Create(mouse, function()
	return on
end)
mouseHighlighter:DisablePreview()

------
--GUI-
------
--screengui
local g = Instance.new "ScreenGui"
g.Name = "BuilderGui"
g.Parent = CoreGui

-- UI gui load.  Required for sliders.
local RbxGui = LoadLibrary "RbxGui"

-- Store properties here.
local properties = { autoWedgeEnabled = false }

-- Gui frame for the plugin.
local builderPropertiesDragBar, builderFrame, builderHelpFrame, builderCloseEvent =
	RbxGui.CreatePluginFrame(
		"Builder",
		UDim2.new(0, 123, 0, 40),
		UDim2.new(0, 0, 0, 0),
		false,
		g
	)
builderPropertiesDragBar.Visible = false
builderCloseEvent.Event:connect(function()
	Off()
end)

builderHelpFrame.Size = UDim2.new(0, 160, 0, 85)

local helpText = [[
Clicking terrain adds a single block into the selection box shown. The terrain material and type will be the same as the cell that was clicked on.]]

New "TextLabel" {
	Name = "HelpText",
	Font = Enum.Font.ArialBold,
	FontSize = Enum.FontSize.Size12,
	TextColor3 = Color3.new(227 / 255, 227 / 255, 227 / 255),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.new(0, 4, 0, 4),
	Size = UDim2.new(1, -8, 0, 177),
	BackgroundTransparency = 1,
	TextWrapped = true,
	Text = helpText,
	Parent = builderHelpFrame,
}

CreateStandardLabel(
	"AddText",
	UDim2.new(0, 8, 0, 10),
	UDim2.new(0, 67, 0, 14),
	"Click to add terrain.",
	builderFrame
)

-- Function to connect to the mouse button 1 down event.  This is what will run when the user clicks.
-- Adding and autowedging done here.
-- mouse 	- Mouse data.
local function onClicked()
	if not on then
		return
	end

	local cellPos = WorldToCellPreferEmpty(
		c,
		Vector3.new(mouse.Hit.X, mouse.Hit.Y, mouse.Hit.Z)
	)
	local x = cellPos.X
	local y = cellPos.Y
	local z = cellPos.Z

	local solidCellPos = WorldToCellPreferSolid(
		c,
		Vector3.new(mouse.Hit.X, mouse.Hit.Y, mouse.Hit.Z)
	)

	local celMat = GetCell(c, solidCellPos.X, solidCellPos.Y, solidCellPos.Z)
	local success = false

	if celMat.Value > 0 then
		selectionProps.terrainMaterial = celMat.Value
		selectionProps.isWater, selectionProps.waterForce, selectionProps.waterDirection =
			GetWaterCell(c, solidCellPos.X, solidCellPos.Y, solidCellPos.Z)
	else
		if 0 == selectionProps.terrainMaterial then
			-- It was nothing, give it a default type and the plane intersection.
			selectionProps.isWater = false
			selectionProps.terrainMaterial = 1
		end

		success, cellPos = PlaneIntersection(
			Vector3.new(mouse.Hit.X, mouse.Hit.Y, mouse.Hit.Z)
		)
		if not success then
			cellPos = solidCellPos
		end

		x = cellPos.X
		y = cellPos.Y
		z = cellPos.Z
	end

	if selectionProps.isWater and 17 == selectionProps.terrainMaterial then
		SetWaterCell(
			c,
			x,
			y,
			z,
			selectionProps.waterForce,
			selectionProps.waterDirection
		)
	else
		SetCell(c, x, y, z, selectionProps.terrainMaterial, 0, 0)
	end

	if properties.autoWedgeEnabled then
		AutoWedge(
			c,
			Region3int16.new(
				Vector3int16.new(x - 1, y - 1, z - 1),
				Vector3int16.new(x + 1, y + 1, z + 1)
			)
		)
	end

	-- Mark undo point.
	ChangeHistoryService:SetWaypoint "Builder"

	UpdatePosition(mouse.Hit)
end

mouse.Button1Down:connect(onClicked)

mouseHighlighter.OnClicked = onClicked

-- Run when the popup is activated.
function On()
	if not c then
		return
	end
	plugin:Activate(true)
	toolbarbutton:SetActive(true)
	builderPropertiesDragBar.Visible = true
	on = true
end

-- Run when the popup is deactivated.
function Off()
	toolbarbutton:SetActive(false)
	on = false

	-- Hide the popup gui.
	builderPropertiesDragBar.Visible = false
	mouseHighlighter:DisablePreview()
end

plugin.Deactivation:connect(function()
	Off()
end)

loaded = true
