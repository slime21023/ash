local task = require("@lune/task")
local stdio = require("@lune/stdio")
local serde = require("@lune/serde")

local StdioTransport = {}
StdioTransport.__index = StdioTransport

export type Framing = "line" | "content-length" | "auto"

export type StdioTransportOptions = {
	framing: Framing?,
	concurrentWrites: boolean?,
	maxMessageBytes: number?,
	maxPendingWrites: number?,
	maxPendingBytes: number?,
	writeBackpressure: "error"?,
}

type WriterQueueItem = {
	text: string,
	bytes: number,
}

local function readLineIo(): string?
	-- io.read("*l") returns a line without the newline, or nil on EOF.
	return io.stdin:read("*l")
end

local function readBytesIo(n: number): string?
	return io.stdin:read(n)
end

local function parseContentLengthHeader(line: string): number?
	local n = line:match("^Content%-Length:%s*(%d+)%s*$")
	if n == nil then
		return nil
	end
	local length = tonumber(n)
	if length == nil then
		return nil
	end
	return length
end

local function discardBytes(readBytes: (number) -> string?, total: number)
	local remaining = total
	while remaining > 0 do
		local toRead = math.min(8192, remaining)
		local chunk = readBytes(toRead)
		if chunk == nil then
			break
		end
		remaining -= #chunk
		if #chunk == 0 then
			break
		end
	end
end

local function readExact(readBytes: (number) -> string?, total: number): string?
	if total == 0 then
		return ""
	end
	local parts = {}
	local received = 0
	while received < total do
		local chunk = readBytes(total - received)
		if chunk == nil then
			return nil
		end
		if #chunk == 0 then
			return nil
		end
		table.insert(parts, chunk)
		received += #chunk
	end
	return table.concat(parts)
end

type ReadError = {
	code: number,
	message: string,
	data: any?,
	id: any?,
}

local function tryExtractIdFromJsonPrefix(prefix: string): any?
	-- Best-effort extraction for oversized messages; avoids full JSON parsing.
	local s = prefix:match('%"id%"%s*:%s*%"([^"]*)%"')
	if s ~= nil then
		return s
	end
	local n = prefix:match('%"id%"%s*:%s*(%-?%d+%.?%d*)')
	if n ~= nil then
		local v = tonumber(n)
		if v ~= nil then
			return v
		end
	end
	return nil
end

local function tryDecodeIdFromJson(jsonText: string): any?
	local ok, decoded = pcall(function()
		return serde.decode("json", jsonText)
	end)
	if not ok or type(decoded) ~= "table" then
		return nil
	end
	local id = (decoded :: any).id
	if type(id) == "string" or type(id) == "number" then
		return id
	end
	return nil
end

local function readContentLengthMessageWithLimit(
	firstHeaderLine: string,
	readLine: () -> string?,
	readBytes: (number) -> string?,
	maxMessageBytes: number
): (string?, ReadError?)
	local contentLength = parseContentLengthHeader(firstHeaderLine)
	if contentLength == nil then
		return nil, { code = -32600, message = "Invalid Request", data = "invalid Content-Length header" }
	end

	while true do
		local headerLine = readLine()
		if headerLine == nil then
			return nil, nil
		end
		if headerLine == "" then
			break
		end
	end

	if contentLength > maxMessageBytes then
		local prefixSize = math.min(8192, contentLength)
		local prefix = readBytes(prefixSize) or ""
		local remaining = contentLength - #prefix
		if remaining > 0 then
			discardBytes(readBytes, remaining)
		end
		return nil, {
			code = -32600,
			message = "Invalid Request",
			data = { reason = "message too large", limit = maxMessageBytes, actual = contentLength },
			id = tryExtractIdFromJsonPrefix(prefix),
		}
	end

	if contentLength == 0 then
		return "", nil
	end

	local body = readExact(readBytes, contentLength)
	return body, nil
end

function StdioTransport.new(options: StdioTransportOptions?)
	local opts = options or {}

	local self = setmetatable({}, StdioTransport)
	self._framing = (opts.framing or "line") :: Framing
	self._concurrentWrites = opts.concurrentWrites == true
	self._maxMessageBytes = opts.maxMessageBytes or (1024 * 1024)
	self._maxPendingWrites = opts.maxPendingWrites or 256
	self._maxPendingBytes = opts.maxPendingBytes or (2 * 1024 * 1024)
	self._writeBackpressure = opts.writeBackpressure or "error"

	self._queue = {} :: { WriterQueueItem }
	self._writerRunning = false
	self._stopWriter = false
	self._pendingWriteBytes = 0

	return self
end

function StdioTransport:_startWriter()
	if self._writerRunning then
		return
	end
	self._writerRunning = true
	self._stopWriter = false

	task.spawn(function()
		while true do
			local item = table.remove(self._queue, 1)
			if item ~= nil then
				stdio.write(item.text .. "\n")
				self._pendingWriteBytes -= item.bytes
			else
				if self._stopWriter then
					break
				end
				task.wait()
			end
		end
		self._writerRunning = false
	end)
end

function StdioTransport:stop()
	self._stopWriter = true
end

function StdioTransport:getPendingWriteCount(): number
	return #self._queue
end

function StdioTransport:getPendingWriteBytes(): number
	return self._pendingWriteBytes
end

function StdioTransport:_canEnqueue(bytes: number): (boolean, string?)
	if self._maxPendingWrites <= 0 or self._maxPendingBytes <= 0 then
		return false, "write queue full"
	end
	if #self._queue + 1 > self._maxPendingWrites then
		return false, "write queue full"
	end
	if self._pendingWriteBytes + bytes > self._maxPendingBytes then
		return false, "write queue full"
	end
	return true, nil
end

function StdioTransport:writeLine(text: string): (boolean, string?)
	if not self._concurrentWrites then
		stdio.write(text .. "\n")
		return true
	end

	local bytes = #text + 1
	local ok, reason = self:_canEnqueue(bytes)
	if not ok then
		return false, reason
	end

	self:_startWriter()
	table.insert(self._queue, { text = text, bytes = bytes })
	self._pendingWriteBytes += bytes
	return true
end

function StdioTransport:readMessage(): (string?, ReadError?)
	local framing = self._framing

	while true do
		local line = readLineIo()
		if line == nil then
			return nil, nil
		end
		if line == "" then
			-- ignore blank lines between messages
			if framing == "line" then
				continue
			end
		end

		if framing == "content-length" then
			return readContentLengthMessageWithLimit(line, readLineIo, readBytesIo, self._maxMessageBytes)
		end

		if framing == "auto" then
			local contentLength = parseContentLengthHeader(line)
			if contentLength ~= nil then
				return readContentLengthMessageWithLimit(line, readLineIo, readBytesIo, self._maxMessageBytes)
			end
			if #line > self._maxMessageBytes then
				local id = tryDecodeIdFromJson(line)
				return nil, {
					code = -32600,
					message = "Invalid Request",
					data = { reason = "message too large", limit = self._maxMessageBytes, actual = #line },
					id = id,
				}
			end
			return line
		end

		-- "line"
		if #line > self._maxMessageBytes then
			local id = tryDecodeIdFromJson(line)
			return nil, {
				code = -32600,
				message = "Invalid Request",
				data = { reason = "message too large", limit = self._maxMessageBytes, actual = #line },
				id = id,
			}
		end
		return line
	end
end

-- Exposed for unit tests (pure framing logic).
function StdioTransport._readContentLengthMessageWithLimit(
	firstHeaderLine: string,
	readLine: () -> string?,
	readBytes: (number) -> string?,
	maxMessageBytes: number
): (string?, ReadError?)
	return readContentLengthMessageWithLimit(firstHeaderLine, readLine, readBytes, maxMessageBytes)
end

function StdioTransport._parseContentLengthHeader(line: string): number?
	return parseContentLengthHeader(line)
end

function StdioTransport._canEnqueue(
	pendingCount: number,
	pendingBytes: number,
	bytes: number,
	maxPendingWrites: number,
	maxPendingBytes: number
): boolean
	if maxPendingWrites <= 0 or maxPendingBytes <= 0 then
		return false
	end
	if pendingCount + 1 > maxPendingWrites then
		return false
	end
	if pendingBytes + bytes > maxPendingBytes then
		return false
	end
	return true
end

function StdioTransport._tryExtractIdFromJsonPrefix(prefix: string): any?
	return tryExtractIdFromJsonPrefix(prefix)
end

return StdioTransport
