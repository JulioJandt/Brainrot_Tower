--!strict
-- Todos os sons do jogo. Só sons embutidos do Roblox (rbxasset://sounds/), que sempre existem.
-- Trocar por ids de áudio próprios (rbxassetid://) quando houver; nenhum id fica fora daqui.
local Sounds = {
	Place = "rbxasset://sounds/button.wav",
	Upgrade = "rbxasset://sounds/electronicpingshort.wav",
	Sell = "rbxasset://sounds/snap.mp3",
	Kill = "rbxasset://sounds/clickfast.wav",
	Victory = "rbxasset://sounds/victory.wav",
	Defeat = "rbxasset://sounds/uuhhh.mp3", -- "uhhh" engraçado; dá para trocar por outro
	BossAlert = "rbxasset://sounds/bass.mp3",
	-- Ataques (spec 012): um som curto por categoria, tocados com limite de frequência
	Attack = "rbxasset://sounds/button.wav",
	AttackArea = "rbxasset://sounds/button.wav",
	AttackSpecial = "rbxasset://sounds/electronicpingshort.wav",
	AttackVolume = 0.25,
	AttackMinInterval = 0.12,
	Volume = 0.5,
}

return Sounds
