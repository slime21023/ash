local Ash = require("../ash")

local server = Ash.new({
	name = "ash-calculator",
	version = "0.1.0",
})

server:tool({
	name = "add",
	description = "Add two numbers",
	inputSchema = {
		type = "object",
		properties = {
			a = { type = "number" },
			b = { type = "number" },
		},
		required = { "a", "b" },
	},
}, function(args)
	return {
		content = {
			{ type = "text", text = tostring(args.a + args.b) },
		},
	}
end)

server:run()

