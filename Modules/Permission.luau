--!strict
-- Reads the client-side permission level written by the join loadscript, for display gating only and never server authority.
return function(): number
	local flag = game:FindFirstChild("MercuryPermissionLevel")
	if not flag or not flag:IsA("IntValue") then
		return 0
	end

	return (flag :: IntValue).Value
end
