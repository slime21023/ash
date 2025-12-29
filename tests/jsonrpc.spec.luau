local Harness = require("./_harness")

local JsonRpc = require("../ash/jsonrpc")

return function()
	Harness.test("encode/decode roundtrip", function()
		local s = JsonRpc.encode({ jsonrpc = "2.0", id = 1, result = { x = 1 } })
		local ok, decoded = JsonRpc.decode(s)
		Harness.ok(ok)
		Harness.equal(decoded.jsonrpc, "2.0")
		Harness.equal(decoded.id, 1)
		Harness.equal(decoded.result.x, 1)
	end)

	Harness.test("invalid request rejected", function()
		local ok, reason = JsonRpc.isValidRequest({ jsonrpc = "2.0", id = 1 })
		Harness.equal(ok, false)
		Harness.ok(type(reason) == "string")
	end)

	Harness.test("batch request rejected", function()
		local ok, reason = JsonRpc.isValidRequest({ { jsonrpc = "2.0", id = 1, method = "x" } })
		Harness.equal(ok, false)
		Harness.ok(type(reason) == "string")
	end)

	Harness.test("notification allowed (no id)", function()
		local ok = JsonRpc.isValidRequest({ jsonrpc = "2.0", method = "x" })
		Harness.equal(ok, true)
	end)
end
