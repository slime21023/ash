local specs = {
	require("../tests/jsonrpc.spec"),
	require("../tests/server.spec"),
	require("../tests/transport_stdio.spec"),
	require("../tests/schema.spec"),
	require("../tests/middleware.spec"),
}

local failures = 0

for _, spec in ipairs(specs) do
	local ok, err = pcall(spec)
	if not ok then
		failures += 1
		print("spec failed:")
		print(tostring(err))
	end
end

if failures > 0 then
	error(("%d spec(s) failed"):format(failures))
end

print("all specs passed")
