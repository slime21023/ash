local Ash = require("../ash")

local server = Ash.new({
	name = "ash-http-demo",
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
	return { content = { { type = "text", text = tostring(args.a + args.b) } } }
end)

server:resource({ uri = "file:///hello.txt", mimeType = "text/plain" }, function(params)
	return { contents = { { uri = params.uri, mimeType = "text/plain", text = "hello" } } }
end)

server:prompt({ name = "hello" }, function(params)
	return { messages = { { role = "user", content = { { type = "text", text = "hi " .. tostring(params.arguments and params.arguments.name) } } } } }
end)

server:serveHttp({ port = 8080 })

