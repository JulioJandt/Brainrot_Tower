--!strict
-- Tema visual (spec 015): paleta, tamanhos e limites. Cores em {r,g,b} 0–255 (puro, sem Color3).
export type Rgb = { r: number, g: number, b: number }

local function c(r: number, g: number, b: number): Rgb
	return { r = r, g = g, b = b }
end

local Theme = {
	Colors = {
		primary = c(40, 110, 220),
		success = c(30, 140, 70),
		danger = c(205, 50, 60),
		gold = c(190, 120, 0),
		diamond = c(0, 130, 190),
		disabled = c(105, 105, 115),
		background = c(35, 30, 70),
		text = c(255, 255, 255),
		stroke = c(20, 15, 40),
	} :: { [string]: Rgb },
	-- cores de fundo de botão que levam texto branco com contorno escuro
	ButtonColors = { "primary", "success", "danger", "gold", "diamond", "disabled" } :: { string },
	Rarity = {
		["Comum"] = c(170, 170, 170),
		["Raro"] = c(70, 130, 255),
		["Épico"] = c(170, 80, 230),
		["Lendário"] = c(255, 200, 40),
		["Secreto"] = c(255, 100, 255),
	} :: { [string]: Rgb },
	CornerRadius = 12, -- px
	StrokeThickness = 3, -- px
	MinButtonHeight = 56, -- px (mobile primeiro)
	GradientLighten = 0.12, -- topo do gradiente = cor + 12% rumo ao branco
	PressScale = 0.92,
	PressSeconds = 0.08,
	MaxDamageNumbers = 30, -- números de dano ao mesmo tempo na tela
	MinContrast = 3,
	HpBarMaxDistance = 120, -- studs; mais longe a barra de vida some
	-- efeitos de ataque (AttackVfx): projétil maior, rastro e destaque do nível 3
	Vfx = {
		ProjectileScale = 1.6,
		TrailThickness = 0.45, -- fração do tamanho do projétil
		TrailSeconds = 0.25,
		Level3Scale = 1.4,
		Level3Tint = c(255, 225, 90),
		Level3TintAmount = 0.5,
	},
}

-- Luminância relativa (WCAG) de uma cor {r,g,b} 0–255.
local function luminance(col: Rgb): number
	local function lin(v: number): number
		local s = v / 255
		return if s <= 0.03928 then s / 12.92 else ((s + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * lin(col.r) + 0.7152 * lin(col.g) + 0.0722 * lin(col.b)
end

-- Razão de contraste (1–21) entre duas cores.
function Theme.contrast(a: Rgb, b: Rgb): number
	local la, lb = luminance(a), luminance(b)
	local hi, lo = math.max(la, lb), math.min(la, lb)
	return (hi + 0.05) / (lo + 0.05)
end

-- Aproxima a cor do branco (t 0–1).
function Theme.lighten(col: Rgb, t: number): Rgb
	return {
		r = math.floor(col.r + (255 - col.r) * t + 0.5),
		g = math.floor(col.g + (255 - col.g) * t + 0.5),
		b = math.floor(col.b + (255 - col.b) * t + 0.5),
	}
end

return Theme
