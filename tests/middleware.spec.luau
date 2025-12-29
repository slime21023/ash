local Harness = require("./_harness")

local Middleware = require("../ash/middleware")

return function()
	Harness.test("middleware order + terminal called", function()
		local calls = {}

		local composed = Middleware.compose({
			function(ctx, next)
				table.insert(calls, "a:" .. ctx.method)
				local result = next()
				table.insert(calls, "a:after")
				return result
			end,
			function(_ctx, next)
				table.insert(calls, "b")
				return next()
			end,
		})

		local value = composed({ method = "m" }, function()
			table.insert(calls, "t")
			return 123
		end)

		Harness.equal(value, 123)
		Harness.equal(table.concat(calls, ","), "a:m,b,t,a:after")
	end)

	Harness.test("next called twice errors", function()
		local composed = Middleware.compose({
			function(_ctx, next)
				next()
				next()
			end,
		})

		local ok = pcall(function()
			composed({ method = "m" }, function() end)
		end)
		Harness.equal(ok, false)
	end)
end

