--!strict
-- AZ-Prism · Json
-- Small, dependency-free JSON encoder/decoder (pure Lua → unit-testable and
-- usable in Roblox without HttpService). Follows RFC 8259 basics.
--
-- Limitations (documented, by design):
--   * decode: JSON null becomes Lua nil (keys with null values are dropped)
--   * decode: numbers use Lua doubles (integers up to 2^53 exact)
--   * encode: rejects NaN/Inf, functions, userdata, cyclic tables

local Json = {}

local ESCAPE_MAP: { [string]: string } = {
	['"'] = '\\"',
	["\\"] = "\\\\",
	["\b"] = "\\b",
	["\f"] = "\\f",
	["\n"] = "\\n",
	["\r"] = "\\r",
	["\t"] = "\\t",
}

local function escapeChar(c: string): string
	local mapped = ESCAPE_MAP[c]
	if mapped then
		return mapped
	end
	local b = string.byte(c)
	if b < 0x20 then
		return string.format("\\u%04x", b)
	end
	return c
end

local function encodeString(s: string): string
	return '"' .. s:gsub('[%z\1-\31\\"]', escapeChar) .. '"'
end

local function encodeNumber(n: number): (string?, string?)
	if n ~= n or n == math.huge or n == -math.huge then
		return nil, "cannot encode NaN/Inf"
	end
	if n % 1 == 0 and math.abs(n) < 1e14 then
		return string.format("%.0f", n), nil
	end
	return string.format("%.14g", n), nil
end

-- value -> json string, err
function Json.encode(value: any): (string?, string?)
	local visited: { [any]: boolean } = {}

	local function enc(v: any, depth: number): (string?, string?)
		if depth > 200 then
			return nil, "max depth exceeded"
		end
		local t = type(v)
		if v == nil then
			return "null", nil
		elseif t == "boolean" then
			return v and "true" or "false", nil
		elseif t == "number" then
			return encodeNumber(v)
		elseif t == "string" then
			return encodeString(v), nil
		elseif t == "table" then
			if visited[v] then
				return nil, "cyclic table"
			end
			visited[v] = true

			local parts: { string } = {}
			-- determine array vs object: arrays only when keys are 1..n dense
			local n = 0
			local isArrayLike = true
			for k in pairs(v) do
				if type(k) == "number" and k >= 1 and k % 1 == 0 then
					if k > n then
						n = k
					end
				else
					isArrayLike = false
					break
				end
			end
			if isArrayLike and n > 0 then
				for i = 1, n do
					if v[i] == nil then
						isArrayLike = false
						break
					end
				end
			elseif isArrayLike and n == 0 then
				-- empty table: encode as object (Lua has no array/object split)
				isArrayLike = false
			end

			if isArrayLike then
				for i = 1, n do
					local s, err = enc(v[i], depth + 1)
					if not s then
						visited[v] = nil
						return nil, err
					end
					parts[i] = s
				end
				visited[v] = nil
				return "[" .. table.concat(parts, ",") .. "]", nil
			else
				for k, val in pairs(v) do
					if type(k) ~= "string" then
						visited[v] = nil
						return nil, "object keys must be strings (got " .. type(k) .. ")"
					end
					local vs, err = enc(val, depth + 1)
					if not vs then
						visited[v] = nil
						return nil, err
					end
					table.insert(parts, encodeString(k) .. ":" .. vs)
				end
				visited[v] = nil
				return "{" .. table.concat(parts, ",") .. "}", nil
			end
		else
			return nil, "cannot encode " .. t
		end
	end

	return enc(value, 0)
end

--// Decoder ----------------------------------------------------------------

local function decodeError(msg: string, pos: number): (nil, string)
	return nil, string.format("%s at position %d", msg, pos)
end

function Json.decode(input: string): (any?, string?)
	if type(input) ~= "string" then
		return nil, "input must be a string"
	end
	local i = 1
	local n = #input

	local function skipWs()
		while i <= n do
			local b = input:byte(i)
			if b == 0x20 or b == 0x09 or b == 0x0A or b == 0x0D then
				i += 1
			else
				break
			end
		end
	end

	local parseValue: (any?) -> (any?, string?)

	local function parseString(): (string?, string?)
		if input:sub(i, i) ~= '"' then
			return decodeError("expected string", i)
		end
		i += 1
		local out = {}
		while i <= n do
			local c = input:sub(i, i)
			if c == '"' then
				i += 1
				return table.concat(out), nil
			elseif c == "\\" then
				i += 1
				local esc = input:sub(i, i)
				if esc == '"' then
					table.insert(out, '"')
				elseif esc == "\\" then
					table.insert(out, "\\")
				elseif esc == "/" then
					table.insert(out, "/")
				elseif esc == "b" then
					table.insert(out, "\b")
				elseif esc == "f" then
					table.insert(out, "\f")
				elseif esc == "n" then
					table.insert(out, "\n")
				elseif esc == "r" then
					table.insert(out, "\r")
				elseif esc == "t" then
					table.insert(out, "\t")
				elseif esc == "u" then
					local hex = input:sub(i + 1, i + 4)
					if #hex ~= 4 or not hex:match("^%x%x%x%x$") then
						return decodeError("invalid \\u escape", i)
					end
					local code = tonumber(hex, 16) :: number
					i += 4
					-- combine surrogate pairs
					if code >= 0xD800 and code <= 0xDBFF and input:sub(i + 1, i + 1) == "\\" and input:sub(i + 2, i + 2) == "u" then
						local hex2 = input:sub(i + 3, i + 6)
						if #hex2 == 4 and hex2:match("^%x%x%x%x$") then
							local lo = tonumber(hex2, 16) :: number
							if lo >= 0xDC00 and lo <= 0xDFFF then
								code = 0x10000 + (code - 0xD800) * 0x400 + (lo - 0xDC00)
								i += 6
							end
						end
					end
					if code < 0x80 then
						table.insert(out, string.char(code))
					elseif code < 0x800 then
						table.insert(out, string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40))
					elseif code < 0x10000 then
						table.insert(
							out,
							string.char(0xE0 + math.floor(code / 0x1000), 0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
						)
					else
						table.insert(
							out,
							string.char(
								0xF0 + math.floor(code / 0x40000),
								0x80 + math.floor(code / 0x1000) % 0x40,
								0x80 + math.floor(code / 0x40) % 0x40,
								0x80 + code % 0x40
							)
						)
					end
				else
					return decodeError("invalid escape", i)
				end
				i += 1
			else
				table.insert(out, c)
				i += 1
			end
		end
		return decodeError("unterminated string", i)
	end

	local function parseNumber(): (number?, string?)
		local start = i
		if input:sub(i, i) == "-" then
			i += 1
		end
		while i <= n and input:sub(i, i):match("%d") do
			i += 1
		end
		if input:sub(i, i) == "." then
			i += 1
			while i <= n and input:sub(i, i):match("%d") do
				i += 1
			end
		end
		local exp = input:sub(i, i)
		if exp == "e" or exp == "E" then
			i += 1
			local sign = input:sub(i, i)
			if sign == "+" or sign == "-" then
				i += 1
			end
			while i <= n and input:sub(i, i):match("%d") do
				i += 1
			end
		end
		local text = input:sub(start, i - 1)
		local num = tonumber(text)
		if num == nil then
			return decodeError("invalid number", start)
		end
		return num, nil
	end

	local function parseObject(): (any?, string?)
		i += 1 -- consume {
		local obj = {}
		skipWs()
		if input:sub(i, i) == "}" then
			i += 1
			return obj, nil
		end
		while true do
			skipWs()
			local key, err = parseString()
			if not key then
				return nil, err
			end
			skipWs()
			if input:sub(i, i) ~= ":" then
				return decodeError("expected ':'", i)
			end
			i += 1
			local val, verr = parseValue()
			if verr then
				return nil, verr
			end
			obj[key] = val
			skipWs()
			local c = input:sub(i, i)
			if c == "," then
				i += 1
			elseif c == "}" then
				i += 1
				return obj, nil
			else
				return decodeError("expected ',' or '}'", i)
			end
		end
	end

	local function parseArray(): (any?, string?)
		i += 1 -- consume [
		local arr = {}
		skipWs()
		if input:sub(i, i) == "]" then
			i += 1
			return arr, nil
		end
		local idx = 1
		while true do
			local val, err = parseValue()
			if err then
				return nil, err
			end
			arr[idx] = val
			idx += 1
			skipWs()
			local c = input:sub(i, i)
			if c == "," then
				i += 1
			elseif c == "]" then
				i += 1
				return arr, nil
			else
				return decodeError("expected ',' or ']'", i)
			end
		end
	end

	parseValue = function(): (any?, string?)
		skipWs()
		if i > n then
			return decodeError("unexpected end of input", i)
		end
		local c = input:sub(i, i)
		if c == '"' then
			return parseString()
		elseif c == "{" then
			return parseObject()
		elseif c == "[" then
			return parseArray()
		elseif c == "t" and input:sub(i, i + 3) == "true" then
			i += 4
			return true, nil
		elseif c == "f" and input:sub(i, i + 4) == "false" then
			i += 5
			return false, nil
		elseif c == "n" and input:sub(i, i + 3) == "null" then
			i += 4
			return nil, nil
		elseif c == "-" or c:match("%d") then
			return parseNumber()
		else
			return decodeError("unexpected character '" .. c .. "'", i)
		end
	end

	local value, err = parseValue()
	if err then
		return nil, err
	end
	skipWs()
	if i <= n then
		return decodeError("trailing characters", i)
	end
	return value, nil
end

return Json
