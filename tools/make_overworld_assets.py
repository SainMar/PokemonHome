#!/usr/bin/env python3
"""Génère le sprite provisoire du joueur.

Peint selon la routine `paintChar` du prototype — mêmes couleurs, même grain —
dans ses quatre orientations, sur fond transparent.

Les tuiles de décor ne sont plus produites ici : elles viennent du pack CC0
« 16x16 Puny World » de Shade, qu'aucun tracé au rectangle n'égalera. Ce qui
reste ici est ce que le pack ne fournit pas.

Provisoire. `AssetRegistry` préférera un vrai fichier déposé dans `assets/`.

Usage : python3 tools/make_overworld_assets.py
"""

import pathlib
import struct
import zlib

TUILE = 16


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
    ecrire(
        SORTIE_JOUEUR,
        [peindre_personnage(orientation, PALETTE_HEROS) for orientation in ORIENTATIONS],
        "orientations",
    )


if __name__ == "__main__":
    main()
