# Agent Instructions (Ash / Lune MCP SDK)

## Project Summary
- This repo builds **Ash**: a lightweight, high-performance **MCP (Model Context Protocol)** server/tool function library for **Luau** running on the **Lune** runtime.
- Product/design notes live in `_design.md` and should be treated as the primary reference for intent and scope.

## Development Approach (Top-Down)
- Work **top-down**: start from **MCP spec + JSON-RPC 2.0** behavior and API design, then implement components, then add unit tests.
- Prefer small, composable modules with clear boundaries (protocol/types → transport → server/tool registry → handlers).

## Technical Constraints / Principles
- Target runtime: **Lune** (Luau).
- Keep the library **zero-dependency** beyond Lune built-ins (e.g. `stdio`, `net`, `serde`, `task`).
- Primary transport: **stdio** (JSON-RPC messages over stdin/stdout). Other transports (e.g. SSE/HTTP) may be planned but should not block stdio correctness.
- Ensure robust **UTF-8** handling and strict JSON-RPC 2.0 compliance (ids, errors, notifications, etc.).

## What to Implement First
- MCP-facing API surface (server construction, tool registration, run loop).
- Protocol layer:
  - JSON-RPC request/response typing and validation
  - Error shapes + mapping internal errors to JSON-RPC errors
  - Message framing for stdio (line-delimited / content-length—match `_design.md` decisions)
- Tool system:
  - Schema definition storage (inputSchema)
  - Handler invocation + conversion to MCP `content` results
  - Deterministic error handling for invalid inputs

## Testing Guidance
- Add unit tests alongside each component as it stabilizes (protocol parsing/serialization, dispatch, tool registry, error mapping).
- Prefer deterministic tests without network access.
- If/when a test runner script exists, it should be runnable via Lune (commonly `lune run test`).

## Commands (when applicable)
- Run an entrypoint: `lune run <file>.luau`
- Run tests (if provided): `lune run test`

