-- Depuis la racine : lune run avion-papier/tests/tout
local essais = require("./Essais")
require("./Donnees")
require("./Jeu")
require("./Calendrier")
require("./Stockage")
print(`{essais.total} tests, {essais.total - essais.echecs} réussis, {essais.echecs} échec(s)`)
assert(essais.echecs == 0, "Des tests ont échoué")
