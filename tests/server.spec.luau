local Harness = require("./_harness")

local Ash = require("../ash")

return function()
	Harness.test("tools/list returns registered tools", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:tool({
			name = "add",
			description = "add numbers",
			inputSchema = { type = "object" },
		}, function(args)
			return { content = { { type = "text", text = tostring(args.a + args.b) } } }
		end)

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({ jsonrpc = "2.0", id = 1, method = "tools/list" } :: any)
		Harness.equal(response.jsonrpc, "2.0")
		Harness.equal(response.id, 1)
		Harness.equal(type(response.result), "table")
		Harness.equal(type(response.result.tools), "table")
		Harness.equal(response.result.tools[1].name, "add")
	end)

	Harness.test("tools/call dispatches handler", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:tool({ name = "add" }, function(args)
			return { content = { { type = "text", text = tostring(args.a + args.b) } } }
		end)

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 2,
			method = "tools/call",
			params = { name = "add", arguments = { a = 2, b = 3 } },
		} :: any)

		Harness.equal(response.id, 2)
		Harness.equal(response.result.content[1].text, "5")
	end)

	Harness.test("tools/call validates inputSchema", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:tool({
			name = "add",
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

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 3,
			method = "tools/call",
			params = { name = "add", arguments = { a = 2 } },
		} :: any)

		Harness.equal(response.id, 3)
		Harness.equal(type(response.error), "table")
		Harness.equal(type(response.error.data), "table")
		Harness.equal(response.error.data[1].path, "/b")
	end)

	Harness.test("tools/call missing tool returns method not found", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 4,
			method = "tools/call",
			params = { name = "missing", arguments = {} },
		} :: any)

		Harness.equal(response.id, 4)
		Harness.equal(response.error.code, -32601)
	end)

	Harness.test("server not initialized blocks other methods", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		local response = server:_handleRequest({ jsonrpc = "2.0", id = 5, method = "tools/list" } :: any)
		Harness.equal(response.id, 5)
		Harness.equal(response.error.code, -32002)
	end)

	Harness.test("cancel request returns ok result", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)

		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 6,
			method = "$/cancelRequest",
			params = { id = 123 },
		} :: any)

		Harness.equal(response.id, 6)
		Harness.equal(type(response.result), "table")
	end)

	Harness.test("cancel request invalid params returns invalid params", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)

		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 7,
			method = "$/cancelRequest",
			params = { id = {} },
		} :: any)

		Harness.equal(response.id, 7)
		Harness.equal(response.error.code, -32602)
	end)

	Harness.test("resources/list returns registered resources", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:resource({ uri = "file:///a.txt", name = "a" }, function(_params)
			return {
				contents = {
					{ uri = "file:///a.txt", mimeType = "text/plain", text = "hello" },
				},
			}
		end)

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({ jsonrpc = "2.0", id = 8, method = "resources/list" } :: any)
		Harness.equal(response.id, 8)
		Harness.equal(type(response.result.resources), "table")
		Harness.equal(response.result.resources[1].uri, "file:///a.txt")
		Harness.equal(response.result.nextCursor, nil)
	end)

	Harness.test("resources/read dispatches handler", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:resource({ uri = "file:///a.txt", name = "a" }, function(params)
			return {
				contents = {
					{ uri = params.uri, mimeType = "text/plain", text = "hello" },
				},
			}
		end)

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 9,
			method = "resources/read",
			params = { uri = "file:///a.txt" },
		} :: any)
		Harness.equal(response.id, 9)
		Harness.equal(response.result.contents[1].text, "hello")
	end)

	Harness.test("resources/list supports cursor+limit pagination", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:resource({ uri = "file:///a.txt" }, function() return { contents = {} } end)
		server:resource({ uri = "file:///b.txt" }, function() return { contents = {} } end)
		server:resource({ uri = "file:///c.txt" }, function() return { contents = {} } end)

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)

		local first = server:_handleRequest({
			jsonrpc = "2.0",
			id = 10,
			method = "resources/list",
			params = { limit = 2 },
		} :: any)
		Harness.equal(#first.result.resources, 2)
		Harness.equal(first.result.resources[1].uri, "file:///a.txt")
		Harness.equal(first.result.nextCursor, "file:///b.txt")

		local second = server:_handleRequest({
			jsonrpc = "2.0",
			id = 11,
			method = "resources/list",
			params = { cursor = first.result.nextCursor, limit = 2 },
		} :: any)
		Harness.equal(#second.result.resources, 1)
		Harness.equal(second.result.resources[1].uri, "file:///c.txt")
		Harness.equal(second.result.nextCursor, nil)
	end)

	Harness.test("resources/list invalid params returns invalid params", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 12,
			method = "resources/list",
			params = { limit = 0 },
		} :: any)
		Harness.equal(response.id, 12)
		Harness.equal(response.error.code, -32602)
	end)

	Harness.test("resources/read missing resource returns method not found", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 13,
			method = "resources/read",
			params = { uri = "file:///missing.txt" },
		} :: any)
		Harness.equal(response.id, 13)
		Harness.equal(response.error.code, -32601)
	end)

	Harness.test("prompts/list and prompts/get", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:prompt({ name = "hello", description = "say hi" }, function(params)
			return {
				description = "hello prompt",
				messages = {
					{ role = "user", content = { { type = "text", text = "hi " .. tostring(params.arguments and params.arguments.name) } } },
				},
			}
		end)

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)

		local list = server:_handleRequest({ jsonrpc = "2.0", id = 14, method = "prompts/list" } :: any)
		Harness.equal(list.id, 14)
		Harness.equal(list.result.prompts[1].name, "hello")

		local get = server:_handleRequest({
			jsonrpc = "2.0",
			id = 15,
			method = "prompts/get",
			params = { name = "hello", arguments = { name = "bob" } },
		} :: any)
		Harness.equal(get.id, 15)
		Harness.equal(get.result.messages[1].content[1].text, "hi bob")
	end)

	Harness.test("prompts/get missing prompt returns method not found", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 18,
			method = "prompts/get",
			params = { name = "missing" },
		} :: any)
		Harness.equal(response.id, 18)
		Harness.equal(response.error.code, -32601)
	end)

	Harness.test("resources/read invalid params returns invalid params", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 19,
			method = "resources/read",
			params = { uri = "" },
		} :: any)
		Harness.equal(response.id, 19)
		Harness.equal(response.error.code, -32602)
	end)

	Harness.test("method not found returns method not found", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({ jsonrpc = "2.0", id = 20, method = "nope" } :: any)
		Harness.equal(response.id, 20)
		Harness.equal(response.error.code, -32601)
	end)

	Harness.test("middleware can wrap request", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:tool({ name = "add" }, function(args)
			return { content = { { type = "text", text = tostring(args.a + args.b) } } }
		end)
		server:use(function(ctx, next)
			local result = next()
			if ctx.method == "tools/call" and result ~= nil and result.result ~= nil then
				result.result._mw = true
			end
			return result
		end)

		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local resp = server:_handleRequest({
			jsonrpc = "2.0",
			id = 16,
			method = "tools/call",
			params = { name = "add", arguments = { a = 1, b = 2 } },
		} :: any)
		Harness.equal(resp.id, 16)
		Harness.equal(resp.result._mw, true)
	end)

	Harness.test("utf-8 content preserved", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:tool({ name = "echo" }, function(args)
			return { content = { { type = "text", text = tostring(args.text) } } }
		end)
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({
			jsonrpc = "2.0",
			id = 17,
			method = "tools/call",
			params = { name = "echo", arguments = { text = "中文テスト✓" } },
		} :: any)
		Harness.equal(response.id, 17)
		Harness.equal(response.result.content[1].text, "中文テスト✓")
	end)

	Harness.test("string id preserved in response", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({ jsonrpc = "2.0", id = "abc", method = "tools/list" } :: any)
		Harness.equal(response.id, "abc")
	end)

	Harness.test("initialized notification returns nil", function()
		local server = Ash.new({ name = "test", version = "0.0.0" })
		server:_handleRequest({ jsonrpc = "2.0", id = 99, method = "initialize" } :: any)
		local response = server:_handleRequest({ jsonrpc = "2.0", method = "initialized" } :: any)
		Harness.equal(response, nil)
	end)
end
