# API Overview

## Create a server

`Ash.new(options)`:
- `name` (string, required)
- `version` (string, required)
- `concurrent` (boolean, optional): enable per-request `task.spawn` (default `false`)
- `framing` (`"line" | "content-length" | "auto"`, optional): stdio framing (default `"line"`)
- `maxInFlight` (number, optional): in-flight request cap when `concurrent=true` (default `64`)
- `maxMessageBytes` (number, optional): inbound message limit
- `maxPendingWrites` (number, optional): write queue item cap when `concurrent=true`
- `maxPendingBytes` (number, optional): write queue byte cap when `concurrent=true`

## Register handlers

- `server:tool(definition, handler)`
- `server:resource(definition, handler)`
- `server:prompt(definition, handler)`
- `server:use(middleware)`

## Run

- `server:run()` stdio (blocking)
- `server:serveHttp({ port, path?, ssePath? })` HTTP JSON-RPC (blocking)

