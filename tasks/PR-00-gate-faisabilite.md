# PR-00 — GATE : chaîne d'export vers l'iPhone

Arthur a un Mac. La cible retenue est l'**application iOS native (`.ipa`)**, installée
sur son iPhone, fonctionnant hors ligne, en plein écran. La route web est abandonnée :
elle n'apportait qu'un contournement de l'absence de Mac.

## Objectif

Valider la chaîne complète **Godot → Xcode → iPhone** avant d'écrire une seule ligne
de gameplay. Cette chaîne a beaucoup de points de rupture (templates d'export, identifiant
de bundle, certificat de signature, provisioning, confiance de l'appareil) et chacun
peut coûter une soirée. Les découvrir maintenant coûte une soirée ; les découvrir au
mois trois coûte le projet.

## Prérequis à vérifier avant de commencer

- Xcode installé, ouvert au moins une fois, licence acceptée (`sudo xcodebuild -license`).
- Godot 4.6 **standard** avec les modèles d'exportation téléchargés.
- Identifiant Apple connecté dans Xcode (compte gratuit accepté).
- iPhone connecté en USB, mode développeur activé dans Réglages → Confidentialité.

## Contenu

1. Projet Godot minimal, portrait, renderer Compatibility ou Mobile.
2. Une scène : un sprite 16×16 qui se déplace vers le point touché, plus un label
   affichant les FPS, la résolution et la zone sûre détectée.
3. Un `TileMapLayer` 9×9 en couleurs unies pour juger la netteté du pixel art.
4. Preset d'export iOS configuré : identifiant de bundle, icônes, écran de lancement,
   orientation portrait verrouillée.
5. `docs/DEPLOIEMENT.md` — la procédure exacte, étape par étape, telle qu'Arthur devra
   la refaire à chaque build. C'est le vrai livrable de cette PR.

## Ce qu'Arthur doit tester

| # | Test | Attendu |
|---|---|---|
| 1 | Export iOS depuis Godot | Projet Xcode généré sans erreur |
| 2 | Build et run depuis Xcode sur l'iPhone | L'app s'installe et se lance |
| 3 | Toucher, glisser | Le sprite suit le doigt sans latence |
| 4 | Regarder les tuiles de près | Bords nets, aucun flou |
| 5 | Encoche et barre d'accueil | Rien n'est masqué |
| 6 | Mode avion | L'app fonctionne intégralement |
| 7 | Fermer, rouvrir 3 jours plus tard | Noter si l'app a expiré (compte gratuit) |

## Critère de sortie

- **1 à 6 validés** → route native confirmée, on continue sur PR-01.
- **Échec sur 1 ou 2** → problème de chaîne d'outils. Documenter l'erreur exacte
  dans `docs/DEPLOIEMENT.md` et escalader à Arthur avant tout contournement.
- **Test 7 échoue au bout de 7 jours** → normal en compte gratuit. Décision à prendre
  avec Arthur : vivre avec la réinstallation hebdomadaire, ou compte développeur payant
  qui porte la validité à un an.

## Interdits

Zéro gameplay. Cette PR reste sous 150 lignes de GDScript. Le livrable de valeur
n'est pas le code, c'est `docs/DEPLOIEMENT.md`.
