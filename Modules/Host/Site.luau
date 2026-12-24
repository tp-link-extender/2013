--!strict
-- What the hosts need to make requests to the Site

local Site = {}

Site.url = "https://" .. _BASE_URL -- can't use the BaseUrl module because ContentProvider.BaseUrl isn't set yet

function Site.urlEncode(value: string): string
	return (
		tostring(value):gsub("[^%w_%.%-~]", function(char)
			return string.format("%%%02X", string.byte(char))
		end)
	)
end

-- Never log the raw error. The engine may include tickets in the URL.
function Site.requestFailure(response: any): string
	local message = string.lower(tostring(response))
	local status = string.match(message, "http%s*[:%s]*(%d%d%d)")
		or string.match(message, "status%s*[:%s]*(%d%d%d)")
	if status then
		return "HTTP " .. status
	elseif string.find(message, "trust check", 1, true) then
		return "HttpService trust check failed"
	elseif
		string.find(message, "enabled", 1, true)
		or string.find(message, "disabled", 1, true)
	then
		return "HttpService disabled"
	elseif
		string.find(message, "permission", 1, true)
		or string.find(message, "identity", 1, true)
	then
		return "HttpService permission denied"
	elseif
		string.find(message, "timed out", 1, true)
		or string.find(message, "timeout", 1, true)
	then
		return "HttpService timeout"
	end
	return "HttpService request failed"
end

return Site
