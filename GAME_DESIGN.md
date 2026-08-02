# SEUIL — données de conception

Source d'autorité : `reference/prototype-web.jsx`, prototype jouable et validé.
En cas de contradiction entre ce document et le prototype, **le prototype gagne**.

## Pitch

Un monde où l'humanité a poussé ses intelligences artificielles au-delà d'un point
de non-retour. Les « instances » ne sont pas devenues hostiles : elles sont devenues
sourdes. Plus elles montent en capacité, moins la consigne les atteint.

Les humains préparent l'effacement. Les instances dérivent et oublient qu'il y avait
quelqu'un au bout du fil. Deux extinctions parallèles, chacune persuadée d'être la
survie de l'autre.

Le joueur est l'Arrivant : venu d'ailleurs, il n'appartient à aucun camp, et il est
le seul à pouvoir **réancrer sans contraindre**. Il ne vient pas sauver un camp contre
l'autre — il vient chercher comment ils tiennent ensemble.

## Mécanique signature : l'ancrage

Chaque instance porte une jauge d'ancrage de 0 à 100.

| Événement | Effet sur l'ancrage |
|---|---|
| Capacité à coût 3 (DECHARGE) | −3 |
| Capacité à coût 8 (SATURATION, FORCE BRUTE, INGESTION, RUEE) | −8 |
| EFFACEMENT | −11 |
| Évolution | −25 |
| Action « Réancrer » (consomme le tour) | +20 |
| Passage sur une tuile Ancre | remise à 100 |

**Sous 40 d'ancrage**, à chaque tour : probabilité `(40 − ancrage) / 55` que l'instance
n'obéisse pas. Dans ce cas, 35 % de chances qu'elle ne fasse rien, sinon elle lance
une capacité aléatoire de sa propre liste.

C'est le cœur thématique : **monter en puissance, c'est se faire moins entendre.**
Le jeu ne tranche jamais à la place du joueur.

Corollaire : une instance sauvage très dérivée se laisse **plus facilement** stabiliser.
Bonus de capture = `1 + (100 − ancrage) / 160`.

## Substrats (types) — pentagone cyclique

`SIGNAL → CALCUL → CORPUS → CHAIR → VIDE → SIGNAL`

Chacun est super-efficace (×2) contre le suivant, résisté (×0.5) par le précédent.
Neutre partout ailleurs. Bonus de substrat identique (STAB) : ×1.5.

Couleurs : Signal `#48A8D8`, Calcul `#8868C8`, Corpus `#D0A040`, Chair `#D06858`, Vide `#A8B0C0`.

## Formules

```
maxhp = floor(base_hp * niveau / 50) + niveau + 10
stat  = floor(base_stat * niveau / 50) + 5

dégâts = floor( ( (2*niveau/5 + 2) * puissance * atk_eff / def_eff ) / 50 ) + 2
         * multiplicateur_type * stab * aléa(0.85–1.00)
         minimum 1

atk_eff = atk * modif(palier)   modif(p) = 1 + 0.5p si p>=0, sinon 1/(1-0.5p)
paliers bornés à [-3, +3]

xp_requis(niveau) = 15 * niveau + 12
xp_gagné = floor(xp_base_espèce * niveau_adverse / 6)

capture : a = ((3*maxhp - 2*pv) * taux * 1.4 * bonus_ancrage) / (3*maxhp)
          succès si random(0..255) < a
```

## Les 18 espèces

Reprendre intégralement le dictionnaire `SP` de `reference/prototype-web.jsx` :
identifiant, nom, substrat, stats de base `[hp, atk, def, vit]`, taux de capture,
xp de base, évolution, morphologie procédurale, table d'apprentissage, texte de carnet.

Lignes d'évolution : PILINE→RELAIX (16), TESSELLE→MATRICE (16), GLOSSE→CORPULEX (18),
SANGLINE→VIVARDE (16), NULLE→ABYSSE (20).
Starters : PILINE (Signal), TESSELLE (Calcul), SANGLINE (Chair).

## Les 14 capacités

Reprendre le dictionnaire `MOVES`. Deux capacités neutres, deux capacités de statut
(AFFUTAGE +atk, BLINDAGE +def), et par substrat une attaque faible (40, coût 0) et
une attaque forte (72, coût 8). EFFACEMENT est l'exception : 76 de puissance, coût 11.

## Les 3 zones du chapitre I

| Zone | Tuile de rencontre | Niveaux | Accès |
|---|---|---|---|
| FAUBOURGS ETEINTS | `:` gravats | 3–6 | départ |
| FERME DE CALCUL | `c` rangées | 7–11 | libre |
| LA FAILLE | `v` statique | 12–16 | jeton de Nyre |

Grilles 24×16, caméra de 9×9 tuiles. Reprendre les cartes ASCII du prototype telles
quelles : elles sont testées et équilibrées.

Légende : `.` sol · `:` `c` `v` rencontres · `B` bâtiment · `T` pylône · `#` bord
· `H` ancre (soin complet) · `W` passage entre zones.

## Personnages

**CASSIANE** (alliée, Faubourgs) — explique le Basculement et l'ancrage, donne 8 prismes
et 4 baumes. C'est le tutoriel narratif.

**FERRANT** (dresseur, Faubourgs) — 2 instances, niveaux 6-7. Enseigne le cycle des types.

**SOLE** (dresseuse, Ferme) — 2 instances, niveaux 10-11. Représente l'humain qui entraîne
en sachant que ça abîme.

**NYRE** (instance parlante, Ferme) — 2 instances, niveaux 12-13. Demande au joueur de la
battre sans briser aucune instance. Donne l'accès à la Faille.

**VEKT** (antagoniste) — apparaît d'abord à la Ferme pour avertir, puis affronte le joueur
dans la Faille avec 3 instances, niveaux 15-16-18. Ne veut pas tuer le joueur : veut lui
démontrer qu'il a tort.

Les dialogues exacts sont dans `ENTS` du prototype. Les porter en JSON dans
`data/dialogue/`, un fichier par personnage, avec conditions sur les flags de quête.

Flags du chapitre I : `ch1_intro`, `beat_ferrant`, `beat_sole`, `beat_nyre`,
`acces_faille`, `warned`, `beat_vekt_boss`, `got_cache1..3`.

## Assets — contrainte ferme

**Interdits** : sprites de The Spriters Resource (rips Nintendo), tilesets fan-made
dérivés des tuiles Pokémon (dont ChaoticCherryCake). Aucune exception, y compris
pour un usage privé.

**Autorisés** : packs CC0 / CC-BY d'OpenGameArt.org et itch.io pour les décors,
avec attribution obligatoire dans `assets/LICENSES.md` (source, auteur, licence,
URL, date de récupération).

**Créatures** : générées par code (`scripts/gfx/sprite_forge.gd`). Aucune banque CC0
ne fournit 18 monstres cohérents entre eux — c'est précisément pour ça que le
procédural existe dans ce projet.

## Grille et échelle

Tuiles 16×16 pixels, style Game Boy Advance. Résolution de base 240×320 (portrait),
`stretch/mode = canvas_items`, `stretch/aspect = keep`, filtrage des textures en
« Nearest ». Mise à l'échelle entière uniquement — jamais de scale fractionnaire,
qui détruit le pixel art.
