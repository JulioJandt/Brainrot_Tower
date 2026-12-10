--!strict
-- Sorteio e giro da máquina (puro). rng só precisa de :NextNumber() em [0,1) (Random serve).
local Brainrots = require("./Brainrots")
local Config = require("./Config/Gacha")
local Profile = require("./Profile")

export type Rng = { NextNumber: (self: any) -> number }
export type Result = { id: string, rarity: string, isNew: boolean, level: number }

local Gacha = {}

local function pickRarity(rng: Rng, only: { string }?): string
	local rarities = only or Config.Rarities
	local total = 0
	for _, r in rarities do
		total += Config.Probabilities[r]
	end
	local x = rng:NextNumber() * total
	local acc = 0
	for _, r in rarities do
		acc += Config.Probabilities[r]
		if x < acc then
			return r
		end
	end
	return rarities[#rarities]
end

local function isTop(rarity: string): boolean
	return rarity == "Lendário" or rarity == "Secreto"
end

-- Devolve (brainrotId, novoPity). pity >= PityThreshold-1 garante Lendário ou melhor.
function Gacha.roll(rng: Rng, pity: number): (string, number)
	local rarity: string
	if pity >= Config.PityThreshold - 1 then
		rarity = pickRarity(rng, { "Lendário", "Secreto" })
	else
		rarity = pickRarity(rng, nil)
	end
	local pool = Brainrots.byRarity(rarity)
	local idx = math.min(#pool, math.floor(rng:NextNumber() * #pool) + 1)
	return pool[idx].id, if isTop(rarity) then 0 else pity + 1
end

-- Devolve (ok, resultados | motivo). Recusado = perfil intacto.
function Gacha.spin(profile: Profile.Profile, quantity: any, rng: Rng): (boolean, any)
	local price = if type(quantity) == "number" then Config.SpinPrices[quantity] else nil
	if price == nil then
		return false, "quantidade-invalida"
	end
	if profile.diamonds < price then
		return false, "sem-diamantes"
	end
	Profile.spendDiamonds(profile, price)
	local results: { Result } = {}
	for _ = 1, quantity :: number do
		local id, pity = Gacha.roll(rng, profile.pity)
		profile.pity = pity
		local owned: Profile.Brainrot? = nil
		for _, b in profile.brainrots do
			if b.id == id then
				owned = b
				break
			end
		end
		local isNew = owned == nil
		if owned == nil then
			owned = { id = id, level = 1 }
			table.insert(profile.brainrots, owned :: Profile.Brainrot)
		elseif owned.level < Config.MaxLevel then
			owned.level += 1
		end
		table.insert(results, {
			id = id,
			rarity = (Brainrots.get(id) :: any).rarity,
			isNew = isNew,
			level = (owned :: Profile.Brainrot).level,
		})
	end
	return true, results
end

return Gacha
