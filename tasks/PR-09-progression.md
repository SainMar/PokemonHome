# PR-09 — Capture, équipe, expérience, évolution

## Contenu

**Capture** — formule de `GAME_DESIGN.md`, incluant le bonus d'ancrage de PR-08.
Animation en trois secousses avant le verdict. Équipe pleine (4) → l'instance part
en réserve, avec message explicite.

**Expérience** — `xp_gagne = floor(xp_base * niveau_adverse / 6)`, attribuée à
l'instance active uniquement. Montées de niveau en cascade si le gain est important.

**Apprentissage** — à chaque niveau, consultation de la table d'apprentissage.
Si 4 capacités sont déjà connues, la plus ancienne est remplacée, avec message
nommant celle qui est oubliée.

**Évolution** — au niveau seuil, changement d'espèce, recalcul des stats, PV
augmentés du différentiel, et coût d'ancrage de −25. Séquence visuelle : le sprite
se dissout, le nouveau apparaît.

**Menu d'équipe** — 4 emplacements, réordonnancement, échange avec la réserve,
détail d'une instance (stats, capacités avec PP, ancrage, texte de carnet).

**Carnet** — 18 entrées, trois états : inconnue, observée (silhouette et nom),
stabilisée (texte complet). Compteur en tête.

## Comment Arthur teste

1. Capturer à pleins PV puis à PV très bas : nette différence de réussite.
2. Remplir l'équipe puis capturer : passage en réserve annoncé.
3. Battre une instance de haut niveau avec une créature de bas niveau : montée
   de plusieurs niveaux d'un coup, messages dans le bon ordre.
4. Amener PILINE au niveau 16 : évolution en RELAIX, stats recalculées, ancrage −25.
5. Apprendre une 5e capacité : le message nomme correctement l'oubliée.
6. Croiser une espèce sans la capturer : elle apparaît « observée » dans le carnet.
