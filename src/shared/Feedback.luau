--!strict
-- Retorno visual puro (spec 015): estilo do número de dano e cor da barra de vida.
local Theme = require("./Config/Theme")

local Feedback = {}

export type DamageStyle = { text: string, size: number, color: Theme.Rgb, big: boolean }

local WHITE = { r = 255, g = 255, b = 255 }
local YELLOW = { r = 255, g = 220, b = 40 }

-- Dano arredondado; "crit" e "area" ficam amarelos e maiores. Outro tipo = normal.
function Feedback.damageStyle(damage: number, kind: string?): DamageStyle
	local value = math.max(0, math.floor(damage + 0.5))
	local big = kind == "crit" or kind == "area"
	return {
		text = if big then `{value}!` else tostring(value),
		size = if big then 30 else 20,
		color = if big then YELLOW else WHITE,
		big = big,
	}
end

-- Verde (cheia) → amarelo → vermelho (vazia). frac é limitado a 0–1.
function Feedback.hpColor(frac: number): Theme.Rgb
	local f = math.clamp(frac, 0, 1)
	local r, g
	if f >= 0.5 then
		r = 255 * (1 - f) * 2
		g = 200
	else
		r = 255
		g = 200 * f * 2
	end
	return { r = math.floor(r + 0.5), g = math.floor(g + 0.5), b = 40 }
end

Feedback.contrast = Theme.contrast

return Feedback
