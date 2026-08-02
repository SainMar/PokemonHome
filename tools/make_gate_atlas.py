#!/usr/bin/env python3
"""Génère l'atlas de tuiles unies de la gate PR-00.

Quatre tuiles 16x16 en aplat, aux couleurs de substrat de GAME_DESIGN.md.
Leur seul rôle est de juger la netteté du pixel art sur l'écran de l'iPhone :
des aplats à bords francs rendent tout filtrage bilinéaire immédiatement visible.

Usage : python3 tools/make_gate_atlas.py
Sortie : assets/tiles/gate_atlas.png (64x16, RGBA, sans compression avec perte)
"""

import pathlib
import struct
import zlib

TUILE = 16
COULEURS = [
    (0x48, 0xA8, 0xD8),  # Signal
    (0x88, 0x68, 0xC8),  # Calcul
    (0xD0, 0xA0, 0x40),  # Corpus
    (0xD0, 0x68, 0x58),  # Chair
]
SORTIE = pathlib.Path(__file__).resolve().parent.parent / "assets/tiles/gate_atlas.png"


def morceau(tag: bytes, donnees: bytes) -> bytes:
    """Assemble un chunk PNG : longueur, tag, données, CRC32."""
    return (
        struct.pack(">I", len(donnees))
        + tag
        + donnees
        + struct.pack(">I", zlib.crc32(tag + donnees) & 0xFFFFFFFF)
    )


def construire_atlas() -> bytes:
    largeur = TUILE * len(COULEURS)
    hauteur = TUILE

    lignes = bytearray()
    for _ in range(hauteur):
        lignes.append(0)  # filtre PNG « None » : aucun encodage différentiel
        for rouge, vert, bleu in COULEURS:
            lignes.extend(bytes((rouge, vert, bleu, 255)) * TUILE)

    entete = struct.pack(">IIBBBBB", largeur, hauteur, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + morceau(b"IHDR", entete)
        + morceau(b"IDAT", zlib.compress(bytes(lignes), 9))
        + morceau(b"IEND", b"")
    )


def main() -> None:
    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    SORTIE.write_bytes(construire_atlas())
    print(f"écrit : {SORTIE} ({SORTIE.stat().st_size} octets)")


if __name__ == "__main__":
    main()
