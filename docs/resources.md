# Resources (MCP)

Ash currently supports a minimal MCP Resources surface over JSON-RPC 2.0:

## Registering resources

Use `server:resource(definition, handler)`:

- `definition.uri` (string, required): stable resource identifier
- `definition.name` (string, optional)
- `definition.description` (string, optional)
- `definition.mimeType` (string, optional)

The `handler(params)` should return an object compatible with MCP `resources/read` result shape, typically:

```lua
return {
  contents = {
    { uri = params.uri, mimeType = "text/plain", text = "..." },
  },
}
```

## Methods

### `resources/list`

Returns registered resources.

Request params (optional):
- `cursor` (string): continue listing after this resource `uri`
- `limit` (number): max items to return (default `100`)

Result:
- `resources` (array)
- `nextCursor` (string|nil): pass as `cursor` to fetch the next page

### `resources/read`

Reads a resource.

Request params:
- `uri` (string, required)

Result is whatever the resource handler returns (commonly `{ contents = [...] }`).

## Limits / Behavior

- Listing order is sorted by `uri`.
- Missing resource currently returns JSON-RPC `-32601` (`Method not found`).
- Oversized incoming messages are rejected with JSON-RPC `-32600` (`Invalid Request`).

