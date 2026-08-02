# PR-12 — Sauvegarde persistante

## Objectif

Fermer l'app et retrouver sa partie. Sur mobile, l'app est tuée en arrière-plan
sans prévenir : la sauvegarde doit être fréquente et robuste.

## Contenu

**`autoload/save_manager.gd`** — sérialisation JSON dans `user://seuil_save.json`.

Contenu sauvegardé : zone et position courantes, orientation, équipe complète
(espèce, niveau, xp, PV, ancrage, capacités et PP), réserve, sac, tous les flags,
carnet (observées / stabilisées), point de réapparition.

**Déclencheurs** : après chaque combat, à chaque changement de zone, sur chaque
tuile Ancre, sur `NOTIFICATION_APPLICATION_PAUSED` (essentiel sur iOS), et toutes
les 30 secondes en overworld.

**Écriture atomique** — écrire dans un fichier temporaire puis renommer. Sans cela,
une interruption pendant l'écriture détruit la sauvegarde.

**Numéro de version de schéma** dans le fichier, avec migration ou refus explicite
en cas d'incompatibilité. Ne jamais planter sur une sauvegarde ancienne.

**Écran-titre** — bouton CONTINUER si une sauvegarde existe, avec zone, nombre
d'instances et progression du carnet. NOUVELLE PARTIE demande confirmation.

## Comment Arthur teste

1. Jouer, fermer l'app depuis le sélecteur, rouvrir : tout est restauré.
2. Sauvegarder, capturer une créature, forcer la fermeture sans nouvelle sauvegarde :
   perte limitée au dernier combat, jamais de fichier corrompu.
3. Éditer manuellement le JSON pour le rendre invalide : message clair, pas de crash.
4. Vérifier que les caches ramassées ne réapparaissent pas.
