# Déploiement de SEUIL sur iPhone

Procédure complète, à refaire à chaque build. Compter 20 minutes la première fois,
3 minutes ensuite.

> **État de validation, au 2 août 2026.**
>
> - Étapes 0 à 2 : **exécutées et vérifiées**. Modèles d'exportation installés
>   (1,22 Go, archive vérifiée), `ios.zip` présent.
> - Étape 3, cible **macOS** : **exécutée et vérifiée**, produit un `builds/seuil.app`.
>   La chaîne d'export fonctionne donc réellement sur au moins une plateforme.
> - Étape 3, cible **iOS** : **échoue encore**, sur l'unique motif « L'identifiant
>   de l'équipe de l'App Store n'est pas spécifiée ». Voir § 3 bis — il manque une
>   seule valeur, à récupérer par Arthur.
> - Étapes 4 à 7 (Xcode, signature, appareil) : **non vérifiées**, elles exigent un
>   iPhone physique. Écrites d'après la documentation officielle Godot et Apple.

---

## 0. Prérequis, une fois pour toutes

| Élément | Comment vérifier | Coût |
|---|---|---|
| Godot 4.7.1 standard (pas .NET) | `godot --version` → `4.7.1.stable.official` | — |
| Modèles d'exportation 4.7.1 | voir § 1 | ~1 Go |
| Xcode (l'app complète, pas les Command Line Tools) | `ls /Applications/Xcode.app` | ~10 Go |
| Licence Xcode acceptée | `sudo xcodebuild -license accept` | — |
| Apple ID dans Xcode | Xcode → Settings → Accounts | gratuit |
| Mode développeur sur l'iPhone | Réglages → Confidentialité et sécurité → Mode développeur | — |

Un **compte Apple gratuit suffit** pour installer sur son propre appareil. Sa
contrepartie est l'expiration à 7 jours (§ 7).

## 1. Installer les modèles d'exportation

Sans eux, Godot ne peut produire aucun binaire — il n'a que l'éditeur.

**Depuis l'éditeur** : `Éditeur → Gérer les modèles d'exportation → Télécharger et installer`.

**Depuis le terminal** (plus rapide, et c'est ce qui a été fait ici) :

```bash
VERSION=4.7.1
curl -L -o /tmp/tpl.tpz \
  "https://github.com/godotengine/godot/releases/download/${VERSION}-stable/Godot_v${VERSION}-stable_export_templates.tpz"
DEST=~/Library/Application\ Support/Godot/export_templates/${VERSION}.stable
mkdir -p "$DEST"
unzip -q -j /tmp/tpl.tpz -d "$DEST"
```

Vérifier : `ls ~/Library/Application\ Support/Godot/export_templates/4.7.1.stable/ios.zip`

## 2. Vérifier le projet avant d'exporter

Toujours faire ça d'abord : une erreur de script coûte moins cher à trouver ici
qu'après un cycle Xcode complet.

```bash
cd seuil-godot
godot --headless --import                 # doit finir sans « SCRIPT ERROR »
godot --headless --quit-after 120         # doit finir sans aucune erreur
```

## 3. Exporter depuis Godot

Le preset `iOS` est déjà configuré dans `export_presets.cfg` :
identifiant de bundle `com.sainmar.seuil`, orientation portrait verrouillée,
écran de lancement en storyboard sur fond sombre.

```bash
mkdir -p builds/ios
godot --headless --export-debug "iOS" builds/ios/seuil.ipa
```

Godot produit un **projet Xcode** dans `builds/ios/`, pas un `.ipa` directement :
la signature appartient à Xcode. C'est normal.

> **Debug ou release ?** Utiliser `--export-debug` tant qu'on développe : il embarque
> le débogueur distant et les messages d'erreur. `--export-release` seulement pour
> un build destiné à durer.

## 3 bis. Renseigner l'identifiant d'équipe — le point de blocage actuel

Godot refuse l'export iOS tant que `application/app_store_team_id` est vide dans
`export_presets.cfg`. C'est une chaîne de 10 caractères, propre au compte Apple.

Elle **n'existe pas encore localement** : un Apple ID connecté dans Xcode ne suffit
pas, il faut avoir créé au moins un certificat de développement. Le plus court :

1. Xcode → Settings → **Accounts** → sélectionner l'Apple ID.
2. **Manage Certificates…** → bouton **+** → **Apple Development**.
3. Fermer. Vérifier au terminal :

```bash
security find-identity -v -p codesigning
# -> 1) XXXX "Apple Development: prenom.nom@exemple.com (ABCD123456)"
#                                                        ^^^^^^^^^^ l'identifiant d'équipe
```

Alternative sans Xcode : https://developer.apple.com/account → **Membership details**
→ champ *Team ID*.

Reporter ensuite la valeur dans `export_presets.cfg` :

```
application/app_store_team_id="ABCD123456"
```

> Ce fichier est versionné et l'identifiant d'équipe n'est pas un secret — il
> apparaît dans tout binaire signé. Le committer est sans risque et évite d'avoir
> à le ressaisir à chaque poste.

## 4. Ouvrir dans Xcode et signer

1. Ouvrir `builds/ios/seuil.xcodeproj`.
2. Sélectionner la cible `seuil` → onglet **Signing & Capabilities**.
3. Cocher **Automatically manage signing**.
4. Dans **Team**, choisir son Apple ID personnel (« Arthur Saint-Martin (Personal Team) »).
5. Si Xcode signale que l'identifiant de bundle est déjà pris, en changer :
   `com.sainmar.seuil2`. Le nom exact n'a aucune importance sur un compte gratuit.

## 5. Préparer l'iPhone

1. Brancher l'iPhone en USB. Répondre **Se fier** à l'invite sur le téléphone.
2. Réglages → Confidentialité et sécurité → **Mode développeur** → activer, puis redémarrer.
3. Dans Xcode, choisir l'iPhone dans le sélecteur d'appareil en haut de la fenêtre.

## 6. Compiler et lancer

Appuyer sur **▶ Run** (`Cmd+R`).

Au premier lancement, iOS refusera d'ouvrir l'app : le certificat de développeur
n'est pas encore approuvé. Sur le téléphone :
**Réglages → Général → VPN et gestion de l'appareil → Apple Development: <ton email> → Se fier.**

Relancer l'app depuis l'écran d'accueil.

## 7. L'expiration à 7 jours

Avec un compte Apple gratuit, le profil de provisionnement dure **7 jours**. Passé ce
délai, l'app refuse de s'ouvrir. Il faut rebrancher l'iPhone et refaire `Cmd+R`.

Deux options :

- **Vivre avec** : gratuit, 3 minutes par semaine.
- **Compte développeur Apple** : 99 €/an, validité portée à un an.

C'est une décision à prendre après avoir mesuré à quel point c'est pénible en
pratique — pas avant.

---

## Pannes connues

| Symptôme | Cause | Remède |
|---|---|---|
| `No export template found` | Modèles absents ou version différente de Godot | § 1, et vérifier que le nom du dossier correspond exactement à `godot --version` |
| `Impossible d'exporter pour universal ou x86_64 si le format de texture ETC2 ASTC est désactivé` | `import_etc2_astc` à faux : le renderer Compatibility s'en sert sur mobile | Corrigé dans `project.godot`. Le message n'apparaît qu'à l'export, jamais au lancement |
| `L'identifiant de l'équipe de l'App Store n'est pas spécifiée` | `app_store_team_id` vide | § 3 bis |
| `Signing for "seuil" requires a development team` | Aucune Team sélectionnée | § 4.4 |
| `Failed to register bundle identifier` | Identifiant déjà utilisé par un autre compte | § 4.5, en changer |
| L'app se lance puis se ferme aussitôt | Certificat non approuvé sur l'appareil | § 6 |
| `Untrusted Developer` | Idem | § 6 |
| Écran noir, l'app ne démarre pas | Scène principale absente du build | Vérifier `run/main_scene` dans `project.godot`, réexporter |
| Tuiles floues | Filtrage de texture | `textures/canvas_textures/default_texture_filter=0` dans `project.godot` |
| Le contenu passe sous l'encoche | Zone sûre non prise en compte | Traité en PR-04, pas en PR-00 |
| Xcode : `xcodebuild requires Xcode` | Seuls les Command Line Tools sont installés | Installer Xcode.app, puis `sudo xcode-select -s /Applications/Xcode.app` |

## Jouer sur le Mac, sans Xcode

Pour voir le jeu tourner immédiatement, sans toute la chaîne iOS :

```bash
godot                                     # ouvre l'éditeur, F5 pour lancer
godot --path . scenes/gate.tscn           # lance directement une scène
```

Un preset `macOS` existe aussi dans `export_presets.cfg` pour produire une app
autonome (`godot --headless --export-debug "macOS" builds/macos/seuil.zip`).
