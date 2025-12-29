local Schema = {}

export type ValidationError = {
	path: string,
	message: string,
}

local function pushError(errors: { ValidationError }, path: string, message: string)
	table.insert(errors, { path = path, message = message })
end

local function isArray(t: any): boolean
	if type(t) ~= "table" then
		return false
	end
	local n = 0
	for k, _ in pairs(t) do
		if type(k) ~= "number" then
			return false
		end
		n += 1
	end
	return n == #t
end

local function joinPath(base: string, key: string): string
	if base == "" then
		return "/" .. key
	end
	return base .. "/" .. key
end

local function validateSchema(schema: any, value: any, path: string, errors: { ValidationError })
	if type(schema) ~= "table" then
		return
	end

	local schemaType = schema.type
	if schemaType ~= nil and type(schemaType) == "string" then
		if schemaType == "object" then
			if type(value) ~= "table" or isArray(value) then
				pushError(errors, path, "expected object")
				return
			end

			local required = schema.required
			if type(required) == "table" then
				for _, key in ipairs(required) do
					if type(key) == "string" then
						if value[key] == nil then
							pushError(errors, joinPath(path, key), "is required")
						end
					end
				end
			end

			local properties = schema.properties
			if type(properties) == "table" then
				for key, subschema in pairs(properties) do
					if type(key) == "string" then
						if value[key] ~= nil then
							validateSchema(subschema, value[key], joinPath(path, key), errors)
						end
					end
				end
			end
			return
		end

		if schemaType == "array" then
			if not isArray(value) then
				pushError(errors, path, "expected array")
				return
			end
			local items = schema.items
			if items ~= nil then
				for i, v in ipairs(value) do
					validateSchema(items, v, joinPath(path, tostring(i)), errors)
				end
			end
			return
		end

		if schemaType == "string" then
			if type(value) ~= "string" then
				pushError(errors, path, "expected string")
			end
			return
		end

		if schemaType == "number" then
			if type(value) ~= "number" then
				pushError(errors, path, "expected number")
			end
			return
		end

		if schemaType == "boolean" then
			if type(value) ~= "boolean" then
				pushError(errors, path, "expected boolean")
			end
			return
		end
	end
end

function Schema.validate(schema: any, value: any): (boolean, { ValidationError })
	local errors: { ValidationError } = {}
	validateSchema(schema, value, "", errors)
	return #errors == 0, errors
end

return Schema

