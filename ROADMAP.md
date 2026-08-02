# ROADMAP — SEUIL

Une ligne = une Pull Request. Cocher après merge dans `main`.
Ne jamais entamer une PR sans avoir terminé la précédente.

| # | PR | Fichier de tâche | Statut | Release |
|---|----|------------------|--------|---------|
| — | Installation de l'environnement | `SETUP.md` | ☐ | — |
| 00 | **GATE** Export desktop + faisabilité iPhone | `tasks/PR-00-gate-faisabilite.md` | ☐ | — |
| 01 | Socle projet & configuration mobile | `tasks/PR-01-socle.md` | ☐ | v0.1.0-alpha |
| 02 | Couche de données (data-driven) | `tasks/PR-02-donnees.md` | ☐ | v0.2.0-alpha |
| 03 | Overworld : tilemap, grille, collisions | `tasks/PR-03-overworld.md` | ☐ | v0.3.0-alpha |
| 04 | Contrôles tactiles & cadrage portrait | `tasks/PR-04-tactile.md` | ☐ | v0.4.0-alpha |
| 05 | Générateur de sprites procédural | `tasks/PR-05-sprites.md` | ☐ | v0.5.0-alpha |
| 06 | Rencontres aléatoires & transition | `tasks/PR-06-rencontres.md` | ☐ | v0.6.0-alpha |
| 07 | Moteur de combat au tour par tour | `tasks/PR-07-combat.md` | ☐ | v0.7.0-alpha |
| 08 | Mécanique d'ancrage & dérive | `tasks/PR-08-ancrage.md` | ☐ | v0.8.0-alpha |
| 09 | Capture, équipe, évolution, XP | `tasks/PR-09-progression.md` | ☐ | v0.9.0-alpha |
| 10 | Interface rétro (boîtes, dialogues, menus) | `tasks/PR-10-ui.md` | ☐ | v0.10.0-alpha |
| 11 | PNJ, dialogues, quête du chapitre I | `tasks/PR-11-scenario.md` | ☐ | v0.11.0-alpha |
| 12 | Sauvegarde persistante | `tasks/PR-12-sauvegarde.md` | ☐ | v0.12.0-alpha |
| 13 | Finition, audio, build de production | `tasks/PR-13-finition.md` | ☐ | v1.0.0-beta |

## Ordonnancement — pourquoi cet ordre

PR-00 valide deux choses : que l'export desktop fonctionne (bloquant), et que le
web sur iPhone est viable (non bloquant, confort uniquement).

PR-01 à 05 construisent de quoi **voir quelque chose bouger à l'écran** le plus tôt
possible. PR-05 arrive avant le combat parce que sans sprites, impossible de juger
visuellement quoi que ce soit.

PR-06 à 09 sont le cœur du jeu. PR-08 (l'ancrage) est le différenciateur du projet :
elle ne peut pas être coupée pour gagner du temps.

PR-10 à 13 habillent et ferment le chapitre.

## Appétit

Chaque PR vise 1 à 3 sessions de travail. Si une PR déborde, c'est qu'elle doit
être scindée : proposer le découpage à Arthur avant de continuer.
