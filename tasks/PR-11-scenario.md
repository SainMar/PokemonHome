# PR-11 — PNJ, dialogues et quête du chapitre I

## Objectif

Transformer trois zones traversables en une histoire qui a un début et une fin.

## Contenu

**Système de dialogue data-driven** — un fichier JSON par personnage dans
`data/dialogue/`. Structure : une liste de blocs, chacun avec ses conditions sur
les flags, ses lignes, et ses effets (`donner`, `poser_flag`, `combattre`).
Le code lit et exécute ; il ne contient aucune réplique en dur.

**Gestionnaire de flags** dans `GameState` : `ch1_intro`, `beat_ferrant`, `beat_sole`,
`beat_nyre`, `acces_faille`, `warned`, `beat_vekt_boss`, `got_cache1..3`.

**Les PNJ** — CASSIANE, FERRANT, SOLE, NYRE, VEKT (deux apparitions), et les trois
caches d'objets. Textes exacts repris du prototype, **avec les accents rétablis**.

**Interaction** — avancer vers un PNJ déclenche le dialogue au lieu du déplacement.
Les PNJ bloquent le passage.

**Combats de dresseur** — déclenchés depuis un bloc de dialogue, récompense à la
victoire, dialogue d'après-combat distinct.

**Verrou de la Faille** — le warp teste `acces_faille`, message de refus mentionnant
le jeton de Nyre.

**Fin du chapitre** — après la victoire sur VEKT dans la Faille, dialogue de clôture
puis carte de fin. Vekt n'est pas convaincu, il est suspendu : c'est délibéré, ne pas
« résoudre » le conflit.

## Comment Arthur teste

Une partie complète depuis le début :

1. Parler à Cassiane : reçoit 8 prismes et 4 baumes, une seule fois.
2. Lui reparler : dialogue différent, aucun objet en double.
3. Battre Ferrant, lui reparler : il explique le cycle des types.
4. Aller à la Faille sans le jeton : refus.
5. Battre Nyre : obtient l'accès, le warp s'ouvre.
6. Battre Vekt : dialogue de fin, chapitre marqué terminé dans le carnet.
7. Ramasser les 3 caches : chacune disparaît après ramassage et ne revient pas
   après un rechargement de sauvegarde.

## Piège à éviter

Ne pas déclencher un combat de dresseur si toute l'équipe du joueur est KO.
Vérifier avant, afficher un message.
