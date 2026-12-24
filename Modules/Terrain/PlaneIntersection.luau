-- Do a line/plane intersection.  The line starts at the camera.  The plane is at y == 0, normal(0, 1, 0)
--
-- vectorPos - End point of the line.
--
-- Return:
-- success - Value is true if there was a plane intersection, false if not.
-- cellPos - Value is the terrain cell intersection point if there is one, vectorPos if there isn't.
return function(vectorPos: Vector3): (boolean, Vector3)
	local currCamera = workspace.CurrentCamera :: Camera
	local startPos = Vector3.new(
		currCamera.CoordinateFrame.p.X,
		currCamera.CoordinateFrame.p.Y,
		currCamera.CoordinateFrame.p.Z
	)
	local endPos = Vector3.new(vectorPos.X, vectorPos.Y, vectorPos.Z)
	local normal = Vector3.new(0, 1, 0)
	local p3 = Vector3.new(0, 0, 0)
	local startEndDot = normal:Dot(endPos - startPos)
	local cellPos = vectorPos
	local success = false

	if startEndDot ~= 0 then
		local t = normal:Dot(p3 - startPos) / startEndDot
		if t >= 0 and t <= 1 then
			local intersection = ((endPos - startPos) * t) + startPos
			cellPos = workspace.Terrain:WorldToCell(intersection)
			success = true
		end
	end

	return success, cellPos
end
