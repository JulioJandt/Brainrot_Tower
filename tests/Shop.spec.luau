--!strict
local H = require("./harness")
local Shop = require("../src/shared/Shop")

-- Config de teste: ids diferentes de 0
local Config = {
	DiamondPacks = {
		{ key = "t100", id = 9001, diamonds = 100, robux = 49, bonus = 0 },
		{ key = "t550", id = 9002, diamonds = 550, robux = 249, bonus = 10 },
	},
	GamePasses = {
		{ key = "skipAnimation", id = 9101, robux = 199 },
		{ key = "autoSpin", id = 9102, robux = 299 },
	},
}

local OPEN = { ArePaidRandomItemsRestricted = false }
local RESTRICTED = { ArePaidRandomItemsRestricted = true }

local function countKind(items: { any }, kind: string): number
	local n = 0
	for _, item in items do
		if item.kind == kind then
			n += 1
		end
	end
	return n
end

H.describe("Shop", function()
	H.it("AC-2 política liberada mostra pacotes de diamantes e gamepasses", function()
		local items = Shop.visibleItems(OPEN, Config)
		H.expect(#items).toBe(4)
		H.expect(countKind(items, "diamonds")).toBe(2)
		H.expect(countKind(items, "pass")).toBe(2)
	end)

	H.it("AC-2 restrito esconde os pacotes de diamantes e mantém os passes", function()
		local items = Shop.visibleItems(RESTRICTED, Config)
		H.expect(#items).toBe(2)
		H.expect(countKind(items, "diamonds")).toBe(0)
		H.expect(countKind(items, "pass")).toBe(2)
	end)

	H.it("AC-2 política nil conta como restrita", function()
		local items = Shop.visibleItems(nil, Config)
		H.expect(countKind(items, "diamonds")).toBe(0)
		H.expect(countKind(items, "pass")).toBe(2)
	end)

	H.it("AC-2 política com erro (não-tabela ou campo ausente) conta como restrita", function()
		H.expect(countKind(Shop.visibleItems("erro", Config), "diamonds")).toBe(0)
		H.expect(countKind(Shop.visibleItems({}, Config), "diamonds")).toBe(0)
		H.expect(Shop.isRestricted({})).toBe(true)
		H.expect(Shop.isRestricted(nil)).toBe(true)
	end)

	H.it("AC-2 política liberada só com ArePaidRandomItemsRestricted = false", function()
		H.expect(Shop.isRestricted(OPEN)).toBe(false)
		H.expect(Shop.isRestricted(RESTRICTED)).toBe(true)
	end)

	H.it("AC-2 restrito: Shop.find não encontra pacote de diamantes", function()
		H.expect(Shop.find(RESTRICTED, 9001, Config)).toBeNil()
		H.expect(Shop.find(RESTRICTED, 9002, Config)).toBeNil()
	end)

	H.it("AC-2 restrito: Shop.find ainda encontra os passes", function()
		local item = Shop.find(RESTRICTED, 9101, Config)
		H.expect(item).toBeTruthy()
		H.expect(item.kind).toBe("pass")
		H.expect(item.robux).toBe(199)
	end)

	H.it("AC-2 liberado: Shop.find devolve o pacote com diamantes e bônus", function()
		local item = Shop.find(OPEN, 9002, Config)
		H.expect(item).toBeTruthy()
		H.expect(item.kind).toBe("diamonds")
		H.expect(item.diamonds).toBe(550)
		H.expect(item.bonus).toBe(10)
		H.expect(item.robux).toBe(249)
	end)

	H.it("AC-2 Shop.find recusa id 0, nil, negativo e id desconhecido", function()
		H.expect(Shop.find(OPEN, 0, Config)).toBeNil()
		H.expect(Shop.find(OPEN, nil, Config)).toBeNil()
		H.expect(Shop.find(OPEN, -5, Config)).toBeNil()
		H.expect(Shop.find(OPEN, 99999, Config)).toBeNil()
		H.expect(Shop.find(OPEN, "9001", Config)).toBeNil()
	end)

	H.it("AC-2 política nil: Shop.find não devolve pacote de diamantes", function()
		H.expect(Shop.find(nil, 9001, Config)).toBeNil()
	end)
end)

return nil
