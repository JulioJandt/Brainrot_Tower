--!strict
-- Kit de UI (spec 015): botão, painel, rótulo e cartão no estilo cartoon do jogo.
-- Cantos arredondados, contorno grosso escuro, gradiente de cima para baixo, toque que "afunda".
-- Kit.skin(raiz) aplica o mesmo visual a telas já montadas (e a tudo que for criado depois nelas).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Theme")) :: any

local Kit = {}

local FONT = Enum.Font.GothamBlack

function Kit.color(rgb: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

function Kit.themeColor(name: string): Color3
	return Kit.color(Theme.Colors[name] or Theme.Colors.primary)
end

function Kit.rarityColor(rarity: string): Color3
	return Kit.color(Theme.Rarity[rarity] or Theme.Rarity["Comum"])
end

local function ensure(parent: Instance, class: string, name: string): any
	local found = parent:FindFirstChild(name)
	if found and found.ClassName == class then
		return found
	end
	local inst = Instance.new(class)
	inst.Name = name
	inst.Parent = parent
	return inst
end

-- Canto + contorno grosso + gradiente (o gradiente multiplica a cor de fundo: trocar a cor depois funciona).
local function decorate(obj: GuiObject, stroke: boolean)
	local corner = obj:FindFirstChildOfClass("UICorner") or ensure(obj, "UICorner", "KitCorner")
	if corner.Name == "KitCorner" then
		corner.CornerRadius = UDim.new(0, Theme.CornerRadius)
	end
	if stroke then
		local own = obj:FindFirstChildOfClass("UIStroke")
		local s = if own and own.Name ~= "KitStroke" then own else ensure(obj, "UIStroke", "KitStroke")
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Thickness = math.max(s.Thickness, Theme.StrokeThickness)
		if s.Name == "KitStroke" then
			s.Color = Kit.themeColor("stroke")
		end
		local g = ensure(obj, "UIGradient", "KitGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 200))
	end
end

local function styleText(obj: TextLabel | TextButton)
	obj.Font = FONT
	obj.TextStrokeColor3 = Kit.themeColor("stroke")
	obj.TextStrokeTransparency = 0.2
end

-- Animação de toque: escala 0,92 → 1.
function Kit.press(button: GuiButton)
	if button:GetAttribute("KitPress") == true then
		return
	end
	button:SetAttribute("KitPress", true)
	local scale = ensure(button, "UIScale", "KitScale")
	local function to(value: number)
		TweenService:Create(scale, TweenInfo.new(Theme.PressSeconds), { Scale = value }):Play()
	end
	button.MouseButton1Down:Connect(function()
		to(Theme.PressScale)
	end)
	button.MouseButton1Up:Connect(function()
		to(1)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
end

function Kit.setColor(obj: GuiObject, name: string)
	obj.BackgroundColor3 = Kit.themeColor(name)
end

function Kit.button(parent: Instance, text: string, colorName: string?, size: UDim2?): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.Size = size or UDim2.new(1, 0, 0, Theme.MinButtonHeight)
	b.BackgroundColor3 = Kit.themeColor(colorName or "primary")
	b.TextColor3 = Kit.themeColor("text")
	b.TextScaled = true
	b.Text = text
	styleText(b)
	decorate(b, true)
	Kit.press(b)
	b.Parent = parent
	return b
end

function Kit.panel(parent: Instance, size: UDim2?): Frame
	local f = Instance.new("Frame")
	f.Size = size or UDim2.fromOffset(300, 200)
	f.BackgroundColor3 = Kit.themeColor("background")
	decorate(f, true)
	f.Parent = parent
	return f
end

function Kit.label(parent: Instance, text: string, size: UDim2?): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size or UDim2.new(1, 0, 0, 32)
	l.BackgroundTransparency = 1
	l.TextColor3 = Kit.themeColor("text")
	l.TextScaled = true
	l.Text = text
	styleText(l)
	l.Parent = parent
	return l
end

-- Cartão com borda na cor da raridade (Secreto brilha: o contorno ganha cor viva).
function Kit.card(parent: Instance, rarity: string?, size: UDim2?): Frame
	local f = Kit.panel(parent, size)
	local s = f:FindFirstChildOfClass("UIStroke") :: UIStroke
	if rarity then
		s.Color = Kit.rarityColor(rarity)
	end
	return f
end

local function brightText(c: Color3): boolean
	return (c.R + c.G + c.B) / 3 > 0.6
end

local function skinOne(obj: Instance)
	if obj:GetAttribute("KitSkip") == true then
		return
	end
	if obj:IsA("TextButton") then
		obj.AutoButtonColor = false
		styleText(obj)
		decorate(obj, true)
		if
			UserInputService.TouchEnabled
			and obj.Size.Y.Scale == 0
			and obj.Size.Y.Offset < Theme.MinButtonHeight
		then
			obj.Size = UDim2.new(obj.Size.X.Scale, obj.Size.X.Offset, 0, Theme.MinButtonHeight)
		end
		Kit.press(obj)
	elseif obj:IsA("TextLabel") then
		if brightText(obj.TextColor3) then
			styleText(obj)
		else
			obj.Font = FONT
		end
	elseif obj:IsA("Frame") then
		if obj.BackgroundTransparency < 0.95 then
			local big = obj.Parent ~= nil and obj.Parent:IsA("ScreenGui") or obj.Size.Y.Offset >= 48
			decorate(obj, big)
		end
	end
end

-- Retrato do brainrot: ViewportFrame com o modelo (frente −Z, pé no PrimaryPart). Sem modelo, um
-- quadro liso da cor `fallback`. O chamador define Position/Size.
function Kit.portrait(parent: Instance, template: Instance?, fallback: Color3): GuiObject
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	if template == nil or not template:IsA("Model") or template.PrimaryPart == nil then
		local f = Instance.new("Frame")
		f.BackgroundColor3 = fallback
		f.BorderSizePixel = 0
		f:SetAttribute("KitSkip", true)
		corner.Parent = f
		f.Parent = parent
		return f
	end
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundColor3 = fallback:Lerp(Color3.new(1, 1, 1), 0.35)
	vp.BorderSizePixel = 0
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	corner.Parent = vp
	local model = template:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Parent = vp
	local center, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 50
	local dist = math.max(size.X, size.Y, size.Z) * 1.1 / math.tan(math.rad(cam.FieldOfView / 2)) / 2
		+ size.Z / 2
	cam.CFrame = CFrame.lookAt(center.Position + Vector3.new(0, size.Y * 0.1, -dist), center.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = parent
	return vp
end

-- Aplica o kit a uma tela inteira e a tudo que entrar nela depois. Use atributo KitSkip=true para excluir.
-- Devolve a conexão (também é desfeita quando a tela é destruída).
function Kit.skin(root: Instance): RBXScriptConnection
	for _, d in root:GetDescendants() do
		skinOne(d)
	end
	local conn = root.DescendantAdded:Connect(function(d)
		task.defer(skinOne, d)
	end)
	root.Destroying:Connect(function()
		conn:Disconnect()
	end)
	return conn
end

return Kit
