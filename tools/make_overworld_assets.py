#!/usr/bin/env python3
"""Génère les visuels provisoires de l'overworld.

Deux sorties, peintes selon les routines `paintTile` et `paintChar` du prototype
— mêmes couleurs, même grain :

- `overworld_atlas.png` : huit tuiles 16x16, une par symbole des cartes ASCII.
- `player_atlas.png` : le personnage 16x16 dans ses quatre orientations.

Le motif aléatoire des tuiles est tiré d'une graine fixe : deux exécutions
donnent le même fichier au bit près, sans quoi le diff git serait illisible à
chaque régénération.

Provisoire par nature. PR-05 fait passer ces visuels par `AssetRegistry`, qui
préférera un vrai fichier déposé dans `assets/` s'il en trouve un.

Usage : python3 tools/make_overworld_assets.py
"""

import pathlib
import random
import struct
import zlib

TUILE = 16
GRAINE = 20260802

# Ordre des tuiles dans l'atlas. L'index sert de coordonnée d'atlas côté Godot :
# le TileSet et `map_data.gd` doivent lire la même liste.
SYMBOLES = [".", ":", "c", "v", "B", "T", "H", "W"]

# Orientations du personnage, dans l'ordre de l'atlas. `overworld/player.gd` lit
# la même liste : les deux doivent rester alignées.
ORIENTATIONS = ["down", "up", "left", "right"]

# Palette du héros, reprise de `PALS.hero` du prototype.
PALETTE_HEROS = {
    "hair": "#3A2E28",
    "skin": "#E8C0A0",
    "body": "#C85450",
    "trim": "#E87870",
    "legs": "#38445C",
}

RACINE = pathlib.Path(__file__).resolve().parent.parent
SORTIE_TUILES = RACINE / "assets/tiles/overworld_atlas.png"
SORTIE_JOUEUR = RACINE / "assets/creatures/player_atlas.png"


def hexa(couleur: str) -> tuple:
    return tuple(int(couleur[i : i + 2], 16) for i in (1, 3, 5))


class Toile:
    """Une tuile 16x16 en RGBA, peinte par rectangles comme dans le prototype."""

    def __init__(self, transparent=False):
        vide = (0, 0, 0, 0) if transparent else (0, 0, 0, 255)
        self.pixels = [[vide] * TUILE for _ in range(TUILE)]

    def rect(self, x, y, largeur, hauteur, couleur):
        rouge, vert, bleu = hexa(couleur)
        for ligne in range(y, min(y + hauteur, TUILE)):
            for colonne in range(x, min(x + largeur, TUILE)):
                if ligne >= 0 and colonne >= 0:
                    self.pixels[ligne][colonne] = (rouge, vert, bleu, 255)


def peindre(symbole: str, hasard: random.Random) -> Toile:
    toile = Toile()

    if symbole == ".":  # sol
        toile.rect(0, 0, TUILE, TUILE, "#6F9A5E")
        for _ in range(7):
            toile.rect(hasard.randrange(TUILE), hasard.randrange(TUILE), 1, 1, "#84B06E")
        for _ in range(3):
            toile.rect(hasard.randrange(TUILE), hasard.randrange(TUILE), 1, 1, "#5C8450")

    elif symbole == ":":  # gravats — rencontres des Faubourgs
        toile.rect(0, 0, TUILE, TUILE, "#4A6A52")
        for _ in range(5):
            x = 1 + hasard.randrange(TUILE - 4)
            y = 1 + hasard.randrange(TUILE - 4)
            toile.rect(x, y, 3, 2, "#3B5744")
            toile.rect(x, y, 3, 1, "#5C7E62")
        for _ in range(6):
            toile.rect(hasard.randrange(TUILE), hasard.randrange(TUILE), 1, 1, "#688C6E")

    elif symbole == "c":  # rangées — rencontres de la Ferme
        toile.rect(0, 0, TUILE, TUILE, "#3C3358")
        for y in range(1, TUILE, 4):
            toile.rect(0, y, TUILE, 2, "#4E4272")
            toile.rect(0, y, TUILE, 1, "#63548C")
        for _ in range(4):
            toile.rect(hasard.randrange(TUILE), hasard.randrange(TUILE), 1, 1, "#8868C8")

    elif symbole == "v":  # statique — rencontres de la Faille
        toile.rect(0, 0, TUILE, TUILE, "#22222C")
        for _ in range(10):
            couleur = "#333344" if hasard.random() < 0.5 else "#454558"
            toile.rect(hasard.randrange(TUILE), hasard.randrange(TUILE), 1, 1, couleur)
        for _ in range(2):
            toile.rect(hasard.randrange(TUILE), hasard.randrange(TUILE), 1, 1, "#A8B0C0")

    elif symbole == "B":  # bâtiment — bloquant
        toile.rect(0, 0, TUILE, TUILE, "#4A4450")
        toile.rect(0, 0, TUILE, 2, "#5E5768")
        toile.rect(0, TUILE - 2, TUILE, 2, "#332F3A")
        for y in range(3, TUILE - 2, 5):
            for x in range(1, TUILE - 2, 6):
                toile.rect(x, y, 4, 3, "#2A2733")

    elif symbole == "T":  # pylône — bloquant
        toile.rect(0, 0, TUILE, TUILE, "#5C8450")
        toile.rect(5, 0, 6, TUILE, "#6A6A78")
        toile.rect(5, 0, 2, TUILE, "#8A8A98")
        toile.rect(9, 0, 2, TUILE, "#43434E")
        toile.rect(2, 3, 12, 2, "#7A7A88")
        toile.rect(2, 9, 12, 2, "#7A7A88")

    elif symbole == "H":  # ancre — soin complet
        toile.rect(0, 0, TUILE, TUILE, "#2E5C6A")
        toile.rect(1, 1, TUILE - 2, TUILE - 2, "#3E7C8E")
        toile.rect(7, 3, 2, 2, "#BFEAF5")
        toile.rect(5, 5, 6, 2, "#BFEAF5")
        toile.rect(3, 7, 10, 2, "#8FD6E8")
        toile.rect(5, 9, 6, 2, "#BFEAF5")
        toile.rect(7, 11, 2, 2, "#BFEAF5")

    elif symbole == "W":  # passage entre zones
        toile.rect(0, 0, TUILE, TUILE, "#5C4A32")
        for y in range(2, TUILE, 4):
            toile.rect(1, y, TUILE - 2, 3, "#7A6242")
            toile.rect(1, y, TUILE - 2, 1, "#96794F")

    else:  # bord de carte, et tout symbole inconnu
        toile.rect(0, 0, TUILE, TUILE, "#1B1B22")
        toile.rect(0, 0, TUILE, 3, "#2A2A34")

    return toile


def peindre_personnage(orientation: str, palette: dict) -> Toile:
    """Le personnage 16x16 de `paintChar`, sur fond transparent."""
    toile = Toile(transparent=True)

    toile.rect(5, 1, 6, 4, palette["hair"])
    toile.rect(4, 2, 1, 3, palette["hair"])
    toile.rect(11, 2, 1, 3, palette["hair"])
    toile.rect(5, 5, 6, 3, palette["skin"])

    if orientation == "down":
        toile.rect(6, 6, 1, 1, "#20202A")
        toile.rect(9, 6, 1, 1, "#20202A")
    elif orientation == "left":
        toile.rect(6, 6, 1, 1, "#20202A")
    elif orientation == "right":
        toile.rect(9, 6, 1, 1, "#20202A")
    elif orientation == "up":
        # De dos, la nuque couvre le visage.
        toile.rect(5, 4, 6, 4, palette["hair"])

    toile.rect(4, 8, 8, 5, palette["body"])
    toile.rect(4, 8, 8, 1, palette["trim"])
    toile.rect(3, 9, 1, 3, palette["skin"])
    toile.rect(12, 9, 1, 3, palette["skin"])
    toile.rect(5, 13, 2, 2, palette["legs"])
    toile.rect(9, 13, 2, 2, palette["legs"])
    toile.rect(4, 15, 3, 1, "#20202A")
    toile.rect(9, 15, 3, 1, "#20202A")

    return toile


def morceau(tag: bytes, donnees: bytes) -> bytes:
    """Assemble un chunk PNG : longueur, tag, données, CRC32."""
    return (
        struct.pack(">I", len(donnees))
        + tag
        + donnees
        + struct.pack(">I", zlib.crc32(tag + donnees) & 0xFFFFFFFF)
    )


def encoder(toiles: list) -> bytes:
    """Assemble des toiles côte à côte en un PNG RGBA sur une seule rangée."""
    largeur = TUILE * len(toiles)
    lignes = bytearray()
    for y in range(TUILE):
        lignes.append(0)  # filtre PNG « None » : aucun encodage différentiel
        for toile in toiles:
            for pixel in toile.pixels[y]:
                lignes.extend(bytes(pixel))

    entete = struct.pack(">IIBBBBB", largeur, TUILE, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + morceau(b"IHDR", entete)
        + morceau(b"IDAT", zlib.compress(bytes(lignes), 9))
        + morceau(b"IEND", b"")
    )


def ecrire(chemin: pathlib.Path, toiles: list, quoi: str) -> None:
    chemin.parent.mkdir(parents=True, exist_ok=True)
    chemin.write_bytes(encoder(toiles))
    print(f"écrit : {chemin} ({chemin.stat().st_size} octets), {len(toiles)} {quoi}")


def main() -> None:
    hasard = random.Random(GRAINE)
    ecrire(SORTIE_TUILES, [peindre(symbole, hasard) for symbole in SYMBOLES], "tuiles")
    ecrire(
        SORTIE_JOUEUR,
        [peindre_personnage(orientation, PALETTE_HEROS) for orientation in ORIENTATIONS],
        "orientations",
    )


if __name__ == "__main__":
    main()
