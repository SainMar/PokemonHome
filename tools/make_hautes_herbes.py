#!/usr/bin/env python3
"""Dérive les tuiles de hautes herbes de l'atlas Puny World.

Le pack de Shade est complet sauf sur un point : il n'a pas de hautes herbes,
c'est-à-dire la tuile qui dit au joueur « ici, il y a des rencontres ». Sans
elle, les rangées de la Ferme sont indiscernables du chemin qui les traverse —
un défaut de lisibilité de jeu, pas d'esthétique.

On la dérive donc de l'herbe du pack plutôt que de l'inventer : mêmes teintes
assombries, touffes dessinées par-dessus. Le résultat reste dans la palette, ce
qu'un tuile prise ailleurs ne garantirait pas. La licence CC0 autorise
explicitement la modification.

Trois teintes, une par zone, pour que chacune garde son identité sans que le
joueur ait trois signaux à apprendre : la forme dit « créatures sauvages ici », la
couleur dit seulement où l'on est.

Usage : python3 tools/make_hautes_herbes.py
Sortie : assets/tiles/hautes_herbes.png (144x16, 3 teintes x 3 variantes)
"""

import pathlib
import random
import struct
import zlib

TUILE = 16
VARIANTES = 3
GRAINE = 20260802

# Une teinte par zone, dans l'ordre où `tuilerie.gd` les attend. La couleur tire
# vers le substrat dominant du lieu — Signal aux Faubourgs, Calcul à la Ferme,
# Vide à la Faille — sans jamais cesser de ressembler à de la végétation.
TEINTES = [
    ("faubourgs", (0.42, 0.58, 0.36), 0.00),
    ("ferme", (0.53, 0.41, 0.78), 0.34),
    ("faille", (0.66, 0.69, 0.75), 0.42),
]

# Tuile d'herbe de référence dans l'atlas du pack, en cases.
SOURCE = (0, 0)

RACINE = pathlib.Path(__file__).resolve().parent.parent
ATLAS = RACINE / "assets/tiles/punyworld_atlas.png"
SORTIE = RACINE / "assets/tiles/hautes_herbes.png"

# Assombrissement de l'herbe de base, et teintes des touffes.
ASSOMBRISSEMENT = 0.42
TOUFFE_CLAIRE = (0.62, 0.78, 0.42)
TOUFFE_FONCEE = (0.22, 0.38, 0.20)


def melanger(couleur, vers, part):
    """Rapproche une couleur d'une autre, part par part."""
    r, v, b = couleur[0], couleur[1], couleur[2]
    cible = (vers[0] * 255, vers[1] * 255, vers[2] * 255)
    a = couleur[3] if len(couleur) > 3 else 255
    return (
        int(r + (cible[0] - r) * part),
        int(v + (cible[1] - v) * part),
        int(b + (cible[2] - b) * part),
        a,
    )


def lire_png(chemin):
    donnees = chemin.read_bytes()
    assert donnees[:8] == b"\x89PNG\r\n\x1a\n"
    i, brut = 8, bytearray()
    largeur = hauteur = canaux = None
    while i < len(donnees):
        n = struct.unpack(">I", donnees[i:i + 4])[0]
        tag = donnees[i + 4:i + 8]
        corps = donnees[i + 8:i + 8 + n]
        if tag == b"IHDR":
            largeur, hauteur, _, couleur = struct.unpack(">IIBB", corps[:10])
            canaux = {0: 1, 2: 3, 4: 2, 6: 4}[couleur]
        elif tag == b"IDAT":
            brut += corps
        elif tag == b"IEND":
            break
        i += 12 + n

    flux = zlib.decompress(bytes(brut))
    pas = largeur * canaux
    lignes, precedente, p = [], bytearray(pas), 0
    for _ in range(hauteur):
        filtre, p = flux[p], p + 1
        ligne = bytearray(flux[p:p + pas])
        p += pas
        for x in range(pas):
            a = ligne[x - canaux] if x >= canaux else 0
            b = precedente[x]
            c = precedente[x - canaux] if x >= canaux else 0
            if filtre == 1:
                ligne[x] = (ligne[x] + a) & 255
            elif filtre == 2:
                ligne[x] = (ligne[x] + b) & 255
            elif filtre == 3:
                ligne[x] = (ligne[x] + (a + b) // 2) & 255
            elif filtre == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                pred = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                ligne[x] = (ligne[x] + pred) & 255
        lignes.append(ligne)
        precedente = ligne

    return largeur, hauteur, canaux, lignes


def pixel(lignes, canaux, x, y):
    v = lignes[y][x * canaux:(x + 1) * canaux]
    return (v[0], v[1], v[2], v[3] if canaux == 4 else 255)


def assombrir(couleur, part):
    r, v, b, a = couleur
    return (int(r * (1 - part)), int(v * (1 - part)), int(b * (1 - part)), a)


def teinte(base):
    return (int(base[0] * 255), int(base[1] * 255), int(base[2] * 255), 255)


def morceau(tag, corps):
    return (struct.pack(">I", len(corps)) + tag + corps
            + struct.pack(">I", zlib.crc32(tag + corps) & 0xFFFFFFFF))


def main():
    _, _, canaux, lignes = lire_png(ATLAS)
    hasard = random.Random(GRAINE)

    tuiles = []
    for _nom, vers, part in TEINTES:
      for _ in range(VARIANTES):
        toile = [[melanger(assombrir(pixel(lignes, canaux, SOURCE[0] * TUILE + x, SOURCE[1] * TUILE + y),
                                     ASSOMBRISSEMENT), vers, part)
                  for x in range(TUILE)] for y in range(TUILE)]

        # Touffes : un trait montant de trois pixels, coiffé d'une pointe claire.
        # C'est la silhouette qui dit « hautes herbes » d'un seul coup d'œil.
        for _ in range(14):
            bx = hasard.randrange(1, TUILE - 2)
            by = hasard.randrange(3, TUILE - 3)
            hauteur_touffe = min(hasard.randrange(4, 7), TUILE - 1 - by)
            sombre = melanger(teinte(TOUFFE_FONCEE), vers, part)
            claire = melanger(teinte(TOUFFE_CLAIRE), vers, part)
            for j in range(hauteur_touffe):
                toile[by + j][bx] = sombre
            toile[by][bx] = claire
            if bx + 1 < TUILE:
                toile[by + 1][bx + 1] = sombre
            if bx - 1 >= 0:
                toile[by + 1][bx - 1] = sombre

        tuiles.append(toile)

    largeur = TUILE * len(tuiles)
    flux = bytearray()
    for y in range(TUILE):
        flux.append(0)
        for toile in tuiles:
            for p in toile[y]:
                flux.extend(bytes(p))

    entete = struct.pack(">IIBBBBB", largeur, TUILE, 8, 6, 0, 0, 0)
    SORTIE.write_bytes(
        b"\x89PNG\r\n\x1a\n" + morceau(b"IHDR", entete)
        + morceau(b"IDAT", zlib.compress(bytes(flux), 9)) + morceau(b"IEND", b"")
    )
    print(f"écrit : {SORTIE.name} ({len(TEINTES)} teintes x {VARIANTES} variantes)")


if __name__ == "__main__":
    main()
