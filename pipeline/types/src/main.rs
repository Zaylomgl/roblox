//! Contrôle de types des scripts du jeu avec le vérificateur de Luau lui-même.
//! Usage : controle-types <définitions> <script>...
//! Écrit une ligne « fichier:ligne : message » par erreur ; code 1 s'il y en a.
//! Seules comptent les contradictions sur de vrais types de Roblox (voir `certaine`).
use luau_analyze::{Checker, CheckerOptions};
use std::{collections::HashSet, env, fs, process::exit, time::Duration};

// Option encore éteinte par défaut dans Luau 0.710 : comprendre « read » (lecture seule) dans les
// définitions. Le premier champ de l'option est sa valeur (Luau/Common.h, FValue<bool>).
unsafe extern "C" {
    #[link_name = "_ZN5FFlag29LuauExternReadWriteAttributesE"]
    static mut LECTURE_SEULE: bool;
    // Nombre de types suivis à la fois ; 0 : sans limite, car l'API de Roblox en compte des milliers.
    #[link_name = "_ZN4FInt20LuauTarjanChildLimitE"]
    static mut LIMITE_TYPES: i32;
}

fn lire(chemin: &str) -> String {
    fs::read_to_string(chemin).unwrap_or_else(|e| {
        eprintln!("{chemin} : {e}");
        exit(2)
    })
}

/// Remplace « avant"Nom"après » par « neuf.Nom + fin » : le type dépend alors du nom écrit.
fn nommer(source: &str, avant: &str, apres: &[(&str, &str)], neuf: &str) -> String {
    let mut morceaux = source.split(avant);
    let mut sortie = morceaux.next().unwrap_or_default().to_owned();
    for morceau in morceaux {
        let trouve = morceau.split_once('"').and_then(|(nom, suite)| {
            apres.iter().find_map(|(fin, par)| {
                Some(format!("{neuf}.{nom}{par}{}", suite.strip_prefix(fin)?))
            })
        });
        sortie += &trouve.unwrap_or_else(|| format!("{avant}{morceau}"));
    }
    sortie
}

/// Déclare libre (`any`) tout paramètre sans type : le vérificateur ne devine alors rien, il suit
/// seulement ce qui vient de Roblox. Les fonctions branchées sur un événement gardent le type reçu.
fn liberer(source: &str) -> String {
    let mut sortie = String::with_capacity(source.len() * 2);
    let mut reste = source;
    while let Some(i) = reste.find("function") {
        let (avant, suite) = reste.split_at(i);
        sortie += avant;
        let branchee = [":Connect(", ":Once("].iter().any(|e| avant.ends_with(e));
        let mot = avant.ends_with(|c: char| c.is_alphanumeric() || c == '_');
        let bornes = suite.find('(').zip(suite.find(')')).filter(|(o, f)| {
            let nom = &suite[8..*o.min(f)];
            o < f
                && nom
                    .chars()
                    .all(|c| c.is_alphanumeric() || " _.:".contains(c))
        });
        let Some((o, f)) = bornes.filter(|_| !branchee && !mot) else {
            sortie += "function";
            reste = &suite[8..];
            continue;
        };
        let parametres: Vec<String> = suite[o + 1..f]
            .split(',')
            .map(|p| match p.trim() {
                "" => p.to_owned(),
                n if n.contains(':') || p.contains("--") => p.to_owned(),
                _ => format!("{}: any", p.trim_end()),
            })
            .collect();
        sortie += &suite[..=o];
        sortie += &parametres.join(",");
        reste = &suite[f..];
    }
    sortie + reste
}

fn preparer(source: &str) -> String {
    let source = nommer(
        source,
        "Instance.new(\"",
        &[(")", "()"), (", ", "(")],
        "_creer",
    );
    let source = nommer(&source, "game:GetService(\"", &[(")", "")], "_services");
    liberer(&source.replace(": Enum.", ": Enum"))
}

/// L'erreur porte-t-elle sur des types connus des deux côtés ? Le reste vient de nos propres tables,
/// que le vérificateur connaît mal faute d'annotations : ce n'est pas l'affaire de ce contrôle.
fn certaine(message: &str, ligne: &str, classes: &HashSet<&str>) -> bool {
    let connu = |t: &str| {
        let t = t.trim();
        classes.contains(t) || ["number", "string", "boolean", "Vector3"].contains(&t)
    };
    let cites: Vec<&str> = message.split('\'').skip(1).step_by(2).collect();
    let dernier = cites.last().is_some_and(|t| connu(t));
    if message.contains("not found in class") {
        true
    } else if message.starts_with("Property ") || message.contains("does not have key") {
        cites.iter().any(|t| classes.contains(t))
    } else if message.starts_with("Expected this to be") {
        // « peut-être rien » (?) n'est pas une contradiction : seul le type compte
        cites.len() >= 2
            && connu(cites[0].trim_end_matches('?'))
            && connu(cites[1])
            && !ligne.trim_start().starts_with("return")
    } else if message.starts_with("Argument count mismatch") {
        // Appels « objet:Methode( » seulement ; un pcall cache les arguments facultatifs.
        ligne.contains(':') && !ligne.contains("pcall(")
    } else if let Some((_, types)) = message.split_once("operands of types ") {
        types.split(';').next().is_some_and(|t| {
            let mut deux = t.split(" and ").map(str::trim);
            deux.clone().all(connu) && deux.any(|t| classes.contains(t))
        })
    } else {
        dernier && message.starts_with("Cannot add property")
    }
}

fn main() {
    let arguments: Vec<String> = env::args().skip(1).collect();
    let (definitions, scripts) = arguments.split_first().expect("définitions manquantes");
    // Sûr : un seul fil, avant toute création de vérificateur.
    unsafe {
        LECTURE_SEULE = true;
        LIMITE_TYPES = 0;
    }
    let options = CheckerOptions {
        default_timeout: Some(Duration::from_secs(120)),
        ..Default::default()
    };
    let mut controle = Checker::with_options(options).expect("vérificateur");
    let api = lire(definitions);
    let classes: HashSet<&str> = api
        .lines()
        .filter_map(|l| l.strip_prefix("declare extern type ")?.split(' ').next())
        .collect();
    if let Err(e) = controle.add_definitions(&api) {
        eprintln!("définitions refusées : {e:?}");
        exit(2)
    }
    let mut fautes = 0;
    for chemin in scripts {
        let source = lire(chemin);
        let lignes: Vec<&str> = source.lines().collect();
        let r = controle.check(&preparer(&source)).expect("contrôle");
        if r.timed_out {
            println!("{chemin}:0 : contrôle trop long, abandonné");
            fautes += 1;
        }
        for d in r.errors() {
            let ligne = lignes.get(d.line as usize).unwrap_or(&"");
            if env::var_os("TOUT").is_some() || certaine(&d.message, ligne, &classes) {
                println!("{chemin}:{} : {}", d.line + 1, d.message.replace('\n', " "));
                fautes += 1;
            }
        }
    }
    exit(i32::from(fautes > 0))
}
