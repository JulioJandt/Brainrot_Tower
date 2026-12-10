--!strict
-- Roda todos os tests/*.spec.luau (ou só os que contêm o filtro). Imprime só falhas + resumo.
-- Uso (na raiz do projeto): lune run tests/run [filtro]
local fs = require("@lune/fs")
local process = require("@lune/process")
local H = require("./harness")

local filter = process.args[1]
local files = 0

for _, name in fs.readDir("tests") do
	if name:match("%.spec%.luau$") and (filter == nil or name:find(filter, 1, true)) then
		files += 1
		local modulePath = "./" .. name:gsub("%.luau$", "")
		local ok, err = pcall(require, modulePath)
		if not ok then
			H.failed += 1
			table.insert(H.failures, name .. " (erro ao carregar)\n    " .. tostring(err))
		end
	end
end

for _, failure in H.failures do
	print("✗ " .. failure)
end
print(`{files} arquivo(s) · {H.passed} ok · {H.failed} falha(s)`)
process.exit(if H.failed > 0 then 1 else 0)
