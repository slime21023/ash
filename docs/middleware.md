# Middleware / Interceptors

Ash provides a minimal middleware chain that wraps JSON-RPC method handling.

## Registering middleware

Use `server:use(middleware)` where:

- `middleware(ctx, next)` is a function
- `ctx.method` is the JSON-RPC method name (e.g. `tools/call`)
- `ctx.id` is the request id (string|number|nil)
- `ctx.params` is the request params
- `next()` calls the next middleware (or the terminal handler) and returns the response object (or `nil` for notifications)

Middleware can:
- short-circuit by returning a response without calling `next()`
- mutate the response after calling `next()`

## Notes

- Middleware runs for all methods, including `initialize`.
- Calling `next()` multiple times raises an error.

