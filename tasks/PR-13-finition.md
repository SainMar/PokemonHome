# PR-13 — Finition, audio et build de production

## Objectif

Passer d'« ça marche » à « c'est fini ». Version v1.0.0-beta.

## Contenu

**Audio** — musiques et effets **CC0 uniquement** (OpenGameArt, freesound en CC0),
attribution dans `assets/LICENSES.md`. Trois thèmes : overworld, combat sauvage,
combat de dresseur. Effets : coup, coup super-efficace, capture, montée de niveau,
ouverture de menu.

**Piège iOS documenté** : sur iOS, l'audio ne démarre pas si l'initialisation a lieu
avant une interaction utilisateur. L'écran-titre doit exiger un appui avant toute
lecture audio. Ce n'est pas optionnel.

**Réglages** — volume musique et effets, vitesse du texte, réinitialisation de la partie.

**Équilibrage** — relire les retours d'Arthur sur PR-08 et ajuster le seuil de dérive
et le gain de réancrage. Vérifier que le chapitre est finissable sans farm excessif :
viser 1 h 30 à 2 h.

**Performance** — profiler sur l'appareil réel, pas dans l'éditeur. Cible 60 fps stable.
Surveiller la consommation mémoire sur une session longue : les sessions web longues
peuvent accumuler de la mémoire côté WASM.

**Build** — export dans `docs/` pour GitHub Pages (ou `.ipa` selon la décision de PR-00),
release `v1.0.0-beta` avec notes en français orientées joueur.

**Documentation** — `README.md` du dépôt : pitch, comment jouer, comment contribuer
une créature (ajouter un `.tres`), crédits des assets.

## Comment Arthur teste

Une partie complète du début à la fin sur iPhone, chronométrée, sans passer par
l'éditeur une seule fois. C'est le seul test qui compte vraiment.
