# Compatibility

## Supported JSON-RPC 2.0

- Single request objects only (batch is rejected)
- Notifications (`id` missing) are accepted and produce no response
- `id` supports `string | number` (JSON `null` is treated as missing by Lune JSON decoding)

## Supported MCP methods

- `initialize`, `initialized`
- `tools/list`, `tools/call`
- `resources/list` (cursor/limit), `resources/read`
- `prompts/list`, `prompts/get`
- `$/cancelRequest` (best-effort cancellation for in-flight requests when `concurrent=true`)

## Transports

- `stdio` (line-delimited JSON, or `Content-Length` when enabled)
- `HTTP` JSON-RPC via `POST /rpc` (configurable path)
- `SSE` placeholder via `GET /sse` (single event, non-streaming)

