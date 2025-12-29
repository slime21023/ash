local Ash = require("../ash")

local server = Ash.new({
	name = "ash-resources-demo",
	version = "0.1.0",
})

server:resource({
	uri = "file:///hello.txt",
	name = "hello",
	description = "A demo in-memory resource",
	mimeType = "text/plain",
}, function(params)
	return {
		contents = {
			{
				uri = params.uri,
				mimeType = "text/plain",
				text = "Hello from Ash resources!",
			},
		},
	}
end)

server:run()

