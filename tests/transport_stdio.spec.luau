local Harness = require("./_harness")

local StdioTransport = require("../ash/transport/stdio")
local serde = require("@lune/serde")

return function()
	Harness.test("parse Content-Length header", function()
		Harness.equal(StdioTransport._parseContentLengthHeader("Content-Length: 3"), 3)
		Harness.equal(StdioTransport._parseContentLengthHeader("Content-Length: 0"), 0)
		Harness.equal(StdioTransport._parseContentLengthHeader("Content-length: 3"), nil)
	end)

	Harness.test("read Content-Length framed message", function()
		local lines = { "", "X-Header: y", "" }
		local lineIndex = 0
		local function readLine()
			lineIndex += 1
			return lines[lineIndex]
		end

		local calls = 0
		local function readBytes(n)
			calls += 1
			if calls == 1 then
				Harness.equal(n, 5)
				return "he"
			end
			Harness.equal(n, 3)
			return "llo"
		end

		local body = StdioTransport._readContentLengthMessageWithLimit("Content-Length: 5", readLine, readBytes, 10)
		Harness.equal(body, "hello")
	end)

	Harness.test("Content-Length framing preserves UTF-8 across chunk boundaries", function()
		local lines = { "" }
		local lineIndex = 0
		local function readLine()
			lineIndex += 1
			return lines[lineIndex]
		end

		local json = serde.encode("json", {
			jsonrpc = "2.0",
			id = 1,
			method = "tools/call",
			params = { name = "echo", arguments = { text = "中文テスト✓" } },
		})

		local length = #json
		local split = length - 1
		while split > 1 do
			-- split in the middle of a multibyte sequence to stress the reader
			local b = string.byte(json, split)
			-- UTF-8 continuation bytes are 0x80..0xBF
			if b ~= nil and b >= 0x80 and b <= 0xBF then
				break
			end
			split -= 1
		end
		Harness.ok(split > 1, "failed to find a multibyte boundary to split")

		local calls = 0
		local function readBytes(n)
			calls += 1
			if calls == 1 then
				Harness.equal(n, length)
				return string.sub(json, 1, split)
			end
			Harness.equal(n, length - split)
			return string.sub(json, split + 1)
		end

		local body, err = StdioTransport._readContentLengthMessageWithLimit(
			("Content-Length: %d"):format(length),
			readLine,
			readBytes,
			length
		)
		Harness.equal(err, nil)
		Harness.equal(body, json)

		local decoded = serde.decode("json", body)
		Harness.equal(decoded.params.arguments.text, "中文テスト✓")
	end)

	Harness.test("Content-Length oversize returns error", function()
		local lines = { "" }
		local lineIndex = 0
		local function readLine()
			lineIndex += 1
			return lines[lineIndex]
		end

		local totalDiscarded = 0
		local first = true
		local function readBytes(n)
			totalDiscarded += n
			if first then
				first = false
				return '{"jsonrpc":"2.0","id":123,"method":"x"}' .. string.rep("x", n)
			end
			return string.rep("x", n)
		end

		local body, err = StdioTransport._readContentLengthMessageWithLimit("Content-Length: 20", readLine, readBytes, 3)
		Harness.equal(body, nil)
		Harness.equal(type(err), "table")
		Harness.equal(err.code, -32600)
		Harness.equal(err.id, 123)
		Harness.equal(totalDiscarded, 20)
	end)

	Harness.test("write queue canEnqueue helper", function()
		Harness.equal(StdioTransport._canEnqueue(0, 0, 1, 0, 10), false)
		Harness.equal(StdioTransport._canEnqueue(0, 0, 1, 1, 0), false)
		Harness.equal(StdioTransport._canEnqueue(0, 0, 2, 1, 1), false)
		Harness.equal(StdioTransport._canEnqueue(1, 0, 1, 1, 10), false)
		Harness.equal(StdioTransport._canEnqueue(0, 9, 2, 10, 10), false)
		Harness.equal(StdioTransport._canEnqueue(0, 0, 2, 10, 10), true)
	end)

	Harness.test("extract id from json prefix", function()
		Harness.equal(StdioTransport._tryExtractIdFromJsonPrefix('{"id":1,"x":2}'), 1)
		Harness.equal(StdioTransport._tryExtractIdFromJsonPrefix('{"id":"abc","x":2}'), "abc")
		Harness.equal(StdioTransport._tryExtractIdFromJsonPrefix('{"x":2}'), nil)
	end)
end
