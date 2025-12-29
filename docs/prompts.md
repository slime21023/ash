# Prompts (MCP)

Ash supports a minimal MCP Prompts surface over JSON-RPC 2.0.

## Registering prompts

Use `server:prompt(definition, handler)`:

- `definition.name` (string, required)
- `definition.description` (string, optional)
- `definition.arguments` (any, optional): metadata for prompt arguments (library does not enforce a schema yet)

`handler(params)` receives the `prompts/get` params and should return an object like:

```lua
return {
  description = "optional",
  messages = {
    { role = "user", content = { { type = "text", text = "..." } } },
  },
}
```

## Methods

### `prompts/list`

Returns registered prompts:

```json
{ "prompts": [ { "name": "...", "description": "...", "arguments": ... } ] }
```

### `prompts/get`

Params:
- `name` (string, required)
- `arguments` (any, optional)

Returns whatever the prompt handler returns (commonly `{ description, messages }`).

