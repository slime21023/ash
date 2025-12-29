local Harness = {}

local function formatValue(value: any): string
	local t = type(value)
	if t == "string" then
		return ("%q"):format(value)
	end
	if t == "number" or t == "boolean" or t == "nil" then
		return tostring(value)
	end
	return ("<%s>"):format(t)
end

function Harness.equal(actual: any, expected: any, message: string?)
	if actual ~= expected then
		error((message or "assertion failed") .. (": expected %s, got %s"):format(formatValue(expected), formatValue(actual)), 2)
	end
end

function Harness.ok(value: any, message: string?)
	if not value then
		error(message or "assertion failed: expected truthy", 2)
	end
end

function Harness.test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		print(("ok - %s"):format(name))
		return true
	end
	print(("not ok - %s"):format(name))
	print(tostring(err))
	return false
end

return Harness

