# HTTP / SSE Transport

Ash supports a minimal HTTP transport using `@lune/net`.

## Serve HTTP

Use `server:serveHttp({ port = 8080 })` (blocking).

Endpoints:
- `POST /rpc` (default): JSON body containing a single JSON-RPC 2.0 request
- `GET /sse` (default): minimal SSE response (single `ready` event, then closes)

Notes:
- Notifications return HTTP `204`.
- This transport currently expects `req.body` to be a string.
- SSE is minimal (non-streaming); it exists as a placeholder for a full streaming SSE implementation.

