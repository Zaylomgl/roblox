-- Adaptation du noyau de la Fabrique. Une seule instance par serveur et par DataStore.
-- Utilisation : service:charger(cle, Profil.migrer) suit le profil rendu par référence.
-- Au départ : service:sauvegarder(cle, profil, true). Le serveur arrête les actions avant le départ.
-- Sans migrateur, charger conserve le contrat historique (nil, nil pour un nouveau joueur).
-- En Studio sans JobId, injecter un identifiant unique de session serveur.
local Sauvegarde = {}
Sauvegarde.__index = Sauvegarde

export type Options = {
	jobId: string,
	maintenant: () -> number,
	attendre: (number) -> (),
	dureeVerrou: number?,
	essaisChargement: number?,
	attenteVerrou: number?,
	essaisSauvegarde: number?,
	periode: number?,
	journal: ((string) -> ())?,
	lancer: ((() -> ()) -> ())?,
	aLaFermeture: ((() -> ()) -> ())?,
	perteVerrou: ((string) -> ())?,
}

-- Ne pas conserver les données de vol ou les paliers d'une session précédente.
local function instantane(source)
	if type(source) ~= "table" then
		return source
	end
	local copie = {}
	for cle, v in pairs(source) do
		if cle ~= "vol" and cle ~= "paliers" then
			copie[cle] = instantane(v)
		end
	end
	return copie
end

local function ignorer() end
-- selene: allow(undefined_variable)
local function lier(fermer)
	game:BindToClose(fermer)
end

function Sauvegarde.nouveau(store, options: Options)
	assert(type(options.jobId) == "string" and #options.jobId > 0, "Identifiant serveur requis")
	local bail = options.dureeVerrou or 1800
	local periode = options.periode or math.min(60, bail / 3)
	assert(periode > 0 and periode < bail, "Période incompatible avec le verrou")
	-- selene: allow(undefined_variable)
	local lancer = options.lancer or (if script then task.spawn else nil)
	-- selene: allow(undefined_variable)
	local fermeture = options.aLaFermeture or (if script then lier else nil)
	local self = setmetatable({
		_store = store,
		_jobId = options.jobId,
		_maintenant = options.maintenant,
		_attendre = options.attendre,
		_dureeVerrou = bail,
		_periode = periode,
		_essaisChargement = options.essaisChargement or 6,
		_attenteVerrou = options.attenteVerrou or 5,
		_essaisSauvegarde = options.essaisSauvegarde or 3,
		_journal = options.journal or ignorer,
		_perteVerrou = options.perteVerrou or ignorer,
		_lancer = lancer,
		_sessions = {},
		_ferme = false,
		_numero = 0,
	}, Sauvegarde)
	if fermeture then
		fermeture(function()
			self:fermer()
		end)
	end
	if lancer then
		lancer(function()
			while not self._ferme do
				self._attendre(self._periode)
				if not self._ferme then
					self:periodique()
				end
			end
		end)
	end
	return self
end

local function prendre(self, cle, session)
	local raison = "erreur"
	for essai = 1, self._essaisChargement do
		if self._ferme then
			return nil, "ferme"
		end
		local donnees
		local ok = pcall(function()
			self._store:UpdateAsync(cle, function(ancien)
				-- Une concurrence peut relancer cette transformation sur une autre version.
				donnees = nil
				raison = nil
				if ancien ~= nil and type(ancien) ~= "table" then
					raison = "format_inconnu"
					return nil
				end
				local valeur = ancien or {}
				local verrou = valeur.verrou
				if verrou and (type(verrou) ~= "table" or type(verrou.heure) ~= "number") then
					raison = "format_inconnu"
					return nil
				end
				local maintenant = self._maintenant()
				if verrou and verrou.session ~= session.id and maintenant - verrou.heure < self._dureeVerrou then
					raison = "verrouille"
					return nil
				end
				donnees = valeur.donnees
				if type(donnees) == "table" and type(donnees.version) == "number" and donnees.version > 1 then
					raison = "version_inconnue"
					return nil
				end
				return { donnees = donnees, verrou = { jobId = self._jobId, session = session.id, heure = maintenant } }
			end)
		end)
		if ok and not raison then
			return instantane(donnees), nil
		end
		if not ok then
			raison = "erreur"
		end
		if raison == "format_inconnu" or raison == "version_inconnue" then
			break
		end
		self._journal(`Chargement refusé, essai {essai} ({raison})`)
		if essai < self._essaisChargement then
			self._attendre(if raison == "verrouille" then self._attenteVerrou else essai)
		end
	end
	return nil, raison
end

function Sauvegarde:charger(cle, migrer)
	if self._ferme then
		return nil, "ferme"
	end
	if self._sessions[cle] then
		return nil, "verrouille"
	end
	self._numero += 1
	local session = { id = self._jobId .. "/" .. tostring(self._numero), occupe = true }
	self._sessions[cle] = session
	local donnees, raison = prendre(self, cle, session)
	if raison then
		self._sessions[cle] = nil
		return nil, raison
	end
	session.donnees = donnees
	if migrer then
		local ok, profil = pcall(migrer, instantane(donnees), self._maintenant())
		if ok and type(profil) == "table" then
			session.donnees = profil
		else
			raison = "migration_impossible"
		end
	end
	session.occupe = false
	if raison or self._ferme then
		self:sauvegarder(cle, session.donnees, true)
		return nil, raison or "ferme"
	end
	return session.donnees, nil
end

local function ecrire(self, cle, session, liberer)
	local donnees = instantane(session.donnees)
	for essai = 1, self._essaisSauvegarde do
		local perdu = false
		local ok = pcall(function()
			self._store:UpdateAsync(cle, function(ancien)
				-- Si le service a validé le départ avant une perte de réponse,
				-- reconnaître l'écriture déjà acquittée sans réécrire les données.
				if liberer and type(ancien) == "table" and not ancien.verrou and ancien.libereePar == session.id then
					perdu = false
					return nil
				end
				local verrou = type(ancien) == "table" and ancien.verrou
				-- Même un verrou absent interdit l'écriture tardive d'un serveur déchu.
				perdu = type(verrou) ~= "table" or verrou.jobId ~= self._jobId or verrou.session ~= session.id
				if perdu then
					return nil
				end
				return {
					donnees = donnees,
					libereePar = if liberer then session.id else nil,
					verrou = if liberer
						then nil
						else { jobId = self._jobId, session = session.id, heure = self._maintenant() },
				}
			end)
		end)
		if ok then
			return not perdu, perdu
		end
		self._journal(`Échec d'écriture, essai {essai}`)
		if essai < self._essaisSauvegarde then
			self._attendre(essai)
		end
	end
	return false, false
end

function Sauvegarde:sauvegarder(cle, donnees, liberer)
	local session = self._sessions[cle]
	if not session or (self._ferme and not liberer) then
		return false
	end
	-- Le départ attend une écriture en cours avant de prendre un nouvel instantané.
	while session.occupe and self._sessions[cle] == session do
		if not liberer then
			return false
		end
		self._attendre(0.05)
	end
	if self._sessions[cle] ~= session then
		return session.liberee == true
	end
	session.occupe = true
	if donnees ~= nil then
		session.donnees = donnees
	end
	-- Un départ en panne doit libérer le verrou à la prochaine tentative,
	-- sans le prolonger indéfiniment par les sauvegardes périodiques.
	session.depart = liberer or session.depart or false
	local ok, perdu = ecrire(self, cle, session, session.depart)
	session.occupe = false
	if perdu or (ok and session.depart) then
		self._sessions[cle] = nil
		session.liberee = ok
		if perdu then
			self._journal("Verrou de sauvegarde perdu")
			self._perteVerrou(cle)
		end
	end
	return ok
end

function Sauvegarde:periodique()
	if self._ferme then
		return false
	end
	local succes = true
	for cle, session in pairs(table.clone(self._sessions)) do
		if self._sessions[cle] == session and not session.occupe then
			if not self:sauvegarder(cle, session.donnees, false) then
				succes = false
			end
		end
	end
	return succes
end

function Sauvegarde:fermer()
	self._ferme = true
	local enCours = 0
	local succes = true
	for cle, session in pairs(table.clone(self._sessions)) do
		enCours += 1
		local function terminer()
			-- Si un chargement est en vol, charger se charge aussi de libérer à son retour.
			while session.occupe and self._sessions[cle] == session do
				self._attendre(0.05)
			end
			if self._sessions[cle] == session and not self:sauvegarder(cle, session.donnees, true) then
				succes = false
				self._journal("Échec de la sauvegarde finale")
			end
			enCours -= 1
		end
		if self._lancer then
			self._lancer(terminer)
		else
			terminer()
		end
	end
	while enCours > 0 do
		self._attendre(0.05)
	end
	return succes
end

return Sauvegarde
