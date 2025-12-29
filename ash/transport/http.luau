local net = require("@lune/net")
local serde = require("@lune/serde")

local HttpTransport = {}

export type HttpOptions = {
	port: number,
	path: string?,
	ssePath: string?,
}

local function decodeJson(body: any): (boolean, any)
	if type(body) ~= "string" then
		return false, "body must be a string"
	end
	local ok, decoded = pcall(function()
		return serde.decode("json", body)
	end)
	return ok, decoded
end

local function encodeJson(value: any): string
	return serde.encode("json", value)
end

function HttpTransport.serve(options: HttpOptions, onRpc: (any) -> (any?))
	local path = options.path or "/rpc"
	local ssePath = options.ssePath or "/sse"

	-- NOTE: net.http.serve is a blocking call in Lune 0.10.x.
	return net.http.serve(options.port, function(req)
		local method = (req.method or "GET") :: any
		local url = (req.url or "") :: any

		if method == "GET" and url == ssePath then
			-- Minimal SSE: sends a single event then closes (no streaming loop).
			return {
				status = 200,
				headers = {
					["content-type"] = "text/event-stream; charset=utf-8",
					["cache-control"] = "no-cache",
					["connection"] = "close",
				},
				body = "event: ready\ndata: {}\n\n",
			}
		end

		if method ~= "POST" or url ~= path then
			return { status = 404, body = "not found" }
		end

		local ok, decodedOrErr = decodeJson(req.body)
		if not ok then
			return { status = 400, body = "invalid json" }
		end

		local response = onRpc(decodedOrErr)
		if response == nil then
			return { status = 204, body = "" }
		end

		return {
			status = 200,
			headers = { ["content-type"] = "application/json; charset=utf-8" },
			body = encodeJson(response),
		}
	end)
end

return HttpTransport

