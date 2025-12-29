local Harness = require("./_harness")

local Schema = require("../ash/schema")

return function()
	Harness.test("object required fields", function()
		local ok, errors = Schema.validate({
			type = "object",
			required = { "a", "b" },
			properties = {
				a = { type = "number" },
				b = { type = "string" },
			},
		}, { a = 1 })

		Harness.equal(ok, false)
		Harness.equal(errors[1].path, "/b")
		Harness.equal(errors[1].message, "is required")
	end)

	Harness.test("object property type mismatch", function()
		local ok, errors = Schema.validate({
			type = "object",
			properties = {
				a = { type = "number" },
			},
		}, { a = "x" })

		Harness.equal(ok, false)
		Harness.equal(errors[1].path, "/a")
		Harness.equal(errors[1].message, "expected number")
	end)

	Harness.test("array items validation", function()
		local ok, errors = Schema.validate({
			type = "array",
			items = { type = "boolean" },
		}, { true, "nope", false })

		Harness.equal(ok, false)
		Harness.equal(errors[1].path, "/2")
		Harness.equal(errors[1].message, "expected boolean")
	end)

	Harness.test("array vs object distinction", function()
		local ok1 = Schema.validate({ type = "array" }, { a = 1 })
		Harness.equal(ok1, false)

		local ok2 = Schema.validate({ type = "object" }, { 1, 2 })
		Harness.equal(ok2, false)
	end)
end

