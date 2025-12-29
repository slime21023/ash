local Server = require("./ash/server")

local Ash = {}

export type ServerOptions = Server.ServerOptions
export type ToolDefinition = Server.ToolDefinition
export type ToolHandler = Server.ToolHandler
export type ResourceDefinition = Server.ResourceDefinition
export type ResourceHandler = Server.ResourceHandler
export type PromptDefinition = Server.PromptDefinition
export type PromptHandler = Server.PromptHandler

function Ash.new(options: ServerOptions)
	return Server.new(options)
end

return Ash
