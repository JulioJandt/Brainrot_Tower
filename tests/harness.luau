--!strict
-- Mini framework de testes para Lune. API: describe, it, expect(v).toBe/toEqual/toBeCloseTo/toBeTruthy/toBeNil/toThrow

local H = { passed = 0, failed = 0, failures = {} :: { string } }
local prefix = ""

function H.describe(name: string, fn: () -> ())
	local previous = prefix
	prefix = previous .. name .. " › "
	fn()
	prefix = previous
end

function H.it(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		H.passed += 1
	else
		H.failed += 1
		table.insert(H.failures, prefix .. name .. "\n    " .. tostring(err))
	end
end

local function show(v: any): string
	if type(v) == "string" then
		return string.format("%q", v)
	end
	return tostring(v)
end

local function deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

function H.expect(actual: any)
	local e = {}
	function e.toBe(expected: any)
		if actual ~= expected then
			error(`esperado {show(expected)}, obtido {show(actual)}`, 2)
		end
	end
	function e.toEqual(expected: any)
		if not deepEqual(actual, expected) then
			error("tabelas diferentes", 2)
		end
	end
	function e.toBeCloseTo(expected: number, tolerance: number?)
		if math.abs(actual - expected) > (tolerance or 1e-6) then
			error(`esperado ≈{expected}, obtido {actual}`, 2)
		end
	end
	function e.toBeTruthy()
		if not actual then
			error(`esperado verdadeiro, obtido {show(actual)}`, 2)
		end
	end
	function e.toBeNil()
		if actual ~= nil then
			error(`esperado nil, obtido {show(actual)}`, 2)
		end
	end
	function e.toThrow()
		if pcall(actual) then
			error("esperado erro, mas a função não falhou", 2)
		end
	end
	return e
end

return H
