--[[
	Les effets du jeu : tout ce qui rend une action visible et satisfaisante.
	Demande de Théo du 27/12/2026 : « les effets, c'est très important ».

	- Monde : éclats de particules, onde de choc, colonne de lumière.
	- Écran : éclair de couleur, texte qui claque, pièces qui volent vers le
	  compteur, lignes de vitesse, rayons tournants derrière une créature rare.
	- Caméra : secousse et coup de zoom, lus par les modules qui tiennent la caméra.
	- Compteurs : nombre qui défile et rebondit.

	Effets.reduit = true divise les quantités par deux (appareils modestes).
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)

local Effets = {}

Effets.reduit = false

local PARTICULE = "rbxasset://textures/particles/sparkles_main.dds"
local FUMEE = "rbxasset://textures/particles/smoke_main.dds"

local couche: Frame -- au-dessus de l'interface, ne capte aucun clic
local lignes: Frame
local dossier: Folder

local function quantite(n: number): number
	return if Effets.reduit then math.ceil(n / 2) else n
end

function Effets.demarrer()
	local racine = UI.racine()
	couche = UI.creer("Frame", {
		Name = "Effets",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 40,
		Active = false,
		Parent = racine,
	})
	lignes = UI.creer("Frame", {
		Name = "LignesDeVitesse",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 8,
		Visible = false,
		ClipsDescendants = true,
		Parent = racine,
	})
	for i = 1, 18 do
		local ligne = UI.creer("Frame", {
			Name = tostring(i),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.fromOffset(120, 3),
			Rotation = i * 20 + (i % 3) * 7,
			Parent = lignes,
		})
		UI.creer("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.6, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = ligne,
		})
	end
	dossier = Instance.new("Folder")
	dossier.Name = "EffetsLocaux"
	dossier.Parent = workspace
	RunService.RenderStepped:Connect(Effets._image)
end

-- Caméra ---------------------------------------------------------------------------------

local secousse = { force = 0, fin = 0, duree = 1 }
local zoom = { force = 0, fin = 0, duree = 1 }

function Effets.secouer(force: number, duree: number?)
	local d = duree or 0.35
	if force >= secousse.force * math.max(0, (secousse.fin - os.clock()) / secousse.duree) then
		secousse = { force = force, fin = os.clock() + d, duree = d }
	end
end

function Effets.coupDeZoom(force: number, duree: number?)
	local d = duree or 0.3
	zoom = { force = force, fin = os.clock() + d, duree = d }
end

-- Décalage à appliquer à la caméra par celui qui la tient, et degrés à ajouter au champ de vision.
function Effets.camera(): (CFrame, number)
	local t = os.clock()
	local decalage = CFrame.new()
	local reste = (secousse.fin - t) / secousse.duree
	if reste > 0 then
		local f = secousse.force * reste * reste
		decalage = CFrame.new(math.noise(t * 31, 0.3) * f, math.noise(0.7, t * 29) * f, 0)
			* CFrame.Angles(0, 0, math.noise(t * 23, 5.1) * f * 0.02)
	end
	local resteZoom = (zoom.fin - t) / zoom.duree
	return decalage, if resteZoom > 0 then zoom.force * resteZoom else 0
end

-- Monde ------------------------------------------------------------------------------------

local function ancre(position: Vector3, vie: number): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.new(position)
	p.Parent = dossier
	task.delay(vie, function()
		p:Destroy()
	end)
	return p
end

-- Gerbe de particules dans toutes les directions.
function Effets.eclat(position: Vector3, couleur: Color3, nombre: number?, vitesse: number?, taille: number?)
	local p = ancre(position, 2.5)
	local e = Instance.new("ParticleEmitter")
	e.Texture = PARTICULE
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.3, couleur),
		ColorSequenceKeypoint.new(1, couleur),
	})
	e.LightEmission = 0.9
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, taille or 1.2), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(0.5, 1.1)
	e.Speed = NumberRange.new((vitesse or 26) * 0.4, vitesse or 26)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Acceleration = Vector3.new(0, -18, 0)
	e.RotSpeed = NumberRange.new(-200, 200)
	e.Rate = 0
	e.Parent = p
	e:Emit(quantite(nombre or 24))
	local lampe = Instance.new("PointLight")
	lampe.Color = couleur
	lampe.Range = 18
	lampe.Brightness = 3
	lampe.Parent = p
	TweenService:Create(lampe, TweenInfo.new(0.5), { Brightness = 0 }):Play()
end

-- Nuage de poussière au ras du sol (atterrissage).
function Effets.poussiere(position: Vector3, couleur: Color3)
	local p = ancre(position + Vector3.new(0, 0.6, 0), 3)
	local e = Instance.new("ParticleEmitter")
	e.Texture = FUMEE
	e.Color = ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.5))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.7, 1.3)
	e.Speed = NumberRange.new(8, 18)
	e.SpreadAngle = Vector2.new(180, 12)
	e.EmissionDirection = Enum.NormalId.Front
	e.Drag = 4
	e.Rate = 0
	e.Parent = p
	e:Emit(quantite(20))
end

-- Anneau lumineux qui s'élargit au sol.
function Effets.onde(position: Vector3, couleur: Color3, rayon: number?, duree: number?)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = couleur
	p.Transparency = 0.25
	p.Size = Vector3.new(0.3, 2, 2)
	p.CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = dossier
	local r = (rayon or 24) * 2
	local tween = TweenService:Create(
		p,
		TweenInfo.new(duree or 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.3, r, r), Transparency = 1 }
	)
	tween:Play()
	tween.Completed:Once(function()
		p:Destroy()
	end)
end

-- Colonne de lumière vers le ciel (éclosions rares, renaissance).
function Effets.colonne(position: Vector3, couleur: Color3, largeur: number?, duree: number?)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = couleur
	p.Transparency = 0.4
	local l = largeur or 7
	p.Size = Vector3.new(500, l, l)
	p.CFrame = CFrame.new(position + Vector3.new(0, 250, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = dossier
	local tween = TweenService:Create(
		p,
		TweenInfo.new(duree or 1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Size = Vector3.new(500, 0.5, 0.5), Transparency = 1 }
	)
	tween:Play()
	tween.Completed:Once(function()
		p:Destroy()
	end)
end

-- Pluie de confettis de plusieurs couleurs.
function Effets.confettis(position: Vector3, nombre: number?)
	local teintes = { UI.C.rouge, UI.C.jaune, UI.C.vert, UI.C.bleu, UI.C.violet, UI.C.rose }
	for i, teinte in teintes do
		local p = ancre(position + Vector3.new(0, 1, 0), 3.5)
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(teinte)
		e.Size = NumberSequence.new(0.45)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.8, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Lifetime = NumberRange.new(1.4, 2.4)
		e.Speed = NumberRange.new(26, 46)
		e.SpreadAngle = Vector2.new(35, 35)
		e.EmissionDirection = Enum.NormalId.Top
		e.Acceleration = Vector3.new(0, -46, 0)
		e.Drag = 1.5
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-400, 400)
		e.Rate = 0
		e.Parent = p
		e:Emit(quantite(math.ceil((nombre or 60) / #teintes)) + i % 2)
	end
end

-- Écran ------------------------------------------------------------------------------------

function Effets.eclair(couleur: Color3, opacite: number?, duree: number?)
	local voile = UI.creer("Frame", {
		BackgroundColor3 = couleur,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1 - (opacite or 0.5),
		ZIndex = 41,
		Parent = couche,
	})
	local tween = TweenService:Create(voile, TweenInfo.new(duree or 0.5), { BackgroundTransparency = 1 })
	tween:Play()
	tween.Completed:Once(function()
		voile:Destroy()
	end)
end

-- Texte qui surgit, grossit, monte et s'efface. position en échelle d'écran (0..1).
function Effets.texte(texte: string, couleur: Color3, position: Vector2?, taille: number?, duree: number?)
	local pos = position or Vector2.new(0.5, 0.36)
	local label = UI.texte({
		Text = texte,
		TextColor3 = couleur,
		TextSize = taille or 54,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(pos.X, pos.Y),
		Size = UDim2.fromOffset(700, (taille or 54) + 16),
		Rotation = -4,
		ZIndex = 42,
		Parent = couche,
	})
	local echelle = UI.creer("UIScale", { Scale = 0.2, Parent = label })
	local d = duree or 1.1
	TweenService:Create(echelle, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	TweenService:Create(label, TweenInfo.new(0.22), { Rotation = 0 }):Play()
	task.delay(d * 0.55, function()
		local sortie = TweenService:Create(
			label,
			TweenInfo.new(d * 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(pos.X, pos.Y - 0.08), TextTransparency = 1 }
		)
		local contour = label:FindFirstChildOfClass("UIStroke")
		if contour then
			TweenService:Create(contour, TweenInfo.new(d * 0.45), { Transparency = 1 }):Play()
		end
		sortie:Play()
		sortie.Completed:Once(function()
			label:Destroy()
		end)
	end)
end

-- Des pièces partent d'un point de l'écran et volent vers un objet d'interface (le compteur d'argent).
function Effets.pieces(depuis: Vector2, vers: GuiObject, nombre: number?)
	local cible = vers.AbsolutePosition + vers.AbsoluteSize / 2
	local e = UI.echelle()
	local origine = couche.AbsolutePosition
	for i = 1, quantite(nombre or 10) do
		local piece = UI.creer("Frame", {
			BackgroundColor3 = UI.C.jaune,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.fromOffset((depuis.X - origine.X) / e, (depuis.Y - origine.Y) / e),
			ZIndex = 43,
			Parent = couche,
		})
		UI.coin(piece, 11)
		UI.trait(piece, 2, Color3.fromRGB(150, 95, 0))
		local ecart = Vector2.new(math.random(-90, 90), math.random(-70, 40))
		local etape = TweenService:Create(
			piece,
			TweenInfo.new(0.22 + i * 0.015, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset((depuis.X - origine.X) / e + ecart.X, (depuis.Y - origine.Y) / e + ecart.Y) }
		)
		etape:Play()
		etape.Completed:Once(function()
			local vol =
				TweenService:Create(piece, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromOffset((cible.X - origine.X) / e, (cible.Y - origine.Y) / e),
					Size = UDim2.fromOffset(10, 10),
				})
			vol:Play()
			vol.Completed:Once(function()
				piece:Destroy()
				if i == 1 then
					Effets.rebond(vers)
				end
			end)
		end)
	end
end

-- Petit rebond d'un objet d'interface (compteur qui vient de changer, bouton à remarquer).
function Effets.rebond(objet: GuiObject, force: number?)
	local echelle = objet:FindFirstChild("Rebond") :: UIScale?
	if not echelle then
		echelle = UI.creer("UIScale", { Name = "Rebond", Parent = objet })
	end
	local e = echelle :: UIScale
	e.Scale = 1 + (force or 0.22)
	TweenService:Create(e, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

-- Rayons qui tournent derrière un objet d'interface (créature rare). Rend le cadre à détruire.
function Effets.rayons(parent: Instance, couleur: Color3, taille: number): Frame
	local cadre = UI.creer("Frame", {
		Name = "Rayons",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(taille, taille),
		ZIndex = 30,
		Parent = parent,
	})
	for i = 1, 12 do
		local rayon = UI.creer("Frame", {
			BackgroundColor3 = couleur,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, taille * 0.09, 0.5, 0),
			Rotation = i * 30,
			BackgroundTransparency = 0.35,
			ZIndex = 30,
			Parent = cadre,
		})
		UI.creer("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0.2),
			}),
			Parent = rayon,
		})
	end
	task.spawn(function()
		while cadre.Parent do
			cadre.Rotation = (os.clock() * 40) % 360
			RunService.RenderStepped:Wait()
		end
	end)
	return cadre
end

-- Lignes de vitesse : intensité de 0 (cachées) à 1.
local vitesse = 0
function Effets.vitesse(intensite: number)
	vitesse = math.clamp(intensite, 0, 1)
end

function Effets._image()
	if vitesse <= 0.05 then
		if lignes.Visible then
			lignes.Visible = false
		end
		return
	end
	lignes.Visible = true
	local taille = lignes.AbsoluteSize / UI.echelle()
	local centre = taille / 2
	local t = os.clock()
	for i, ligne in lignes:GetChildren() do
		if ligne:IsA("Frame") then
			local phase = (t * (1.6 + vitesse * 2.2) + i * 0.37) % 1
			local angle = math.rad(ligne.Rotation)
			local rayon = (0.28 + phase * 0.55) * taille.Y
			ligne.Position = UDim2.fromOffset(centre.X + math.cos(angle) * rayon, centre.Y + math.sin(angle) * rayon)
			ligne.Size = UDim2.fromOffset(60 + vitesse * 220 * phase, 2 + vitesse * 2)
			ligne.BackgroundTransparency = 1 - vitesse * (0.25 + 0.6 * phase)
		end
	end
end

-- Compteurs ----------------------------------------------------------------------------------

local defilements = {}

-- Fait défiler un nombre de son ancienne valeur vers la nouvelle, avec un rebond si elle monte.
function Effets.compter(label: TextLabel, valeur: number, formater: (number) -> string)
	local etat = defilements[label]
	if not etat then
		etat = { affiche = valeur, cible = valeur }
		defilements[label] = etat
		label.Text = formater(valeur)
		return
	end
	if valeur == etat.cible then
		return
	end
	local monte = valeur > etat.cible
	etat.cible = valeur
	etat.jeton = (etat.jeton or 0) + 1
	local jeton = etat.jeton
	local depart = etat.affiche
	if monte and (valeur - depart) / math.max(1, math.abs(depart)) > 0.02 then
		Effets.rebond(label, 0.14)
	end
	task.spawn(function()
		local debut = os.clock()
		while etat.jeton == jeton and label.Parent do
			local k = math.min(1, (os.clock() - debut) / 0.45)
			etat.affiche = depart + (valeur - depart) * (1 - (1 - k) ^ 3)
			label.Text = formater(if k >= 1 then valeur else math.floor(etat.affiche))
			if k >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

return Effets
