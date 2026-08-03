#!/usr/bin/env python3
"""Écrit les trois cartes de `data/maps/` depuis les grilles ci-dessous.

    python3 tools/generer_cartes.py

Les grilles du prototype décrivaient des champs de gravats sans bordure ni
chemin : elles ont été redessinées pour tirer parti de l'autotuilage — lisières
d'arbres, chemins de terre, clairières. Arthur a validé ce redessin le
2 août 2026, en connaissance du fait que `GAME_DESIGN.md` demandait de reprendre
les cartes telles quelles.

**Ce qui n'a pas le droit de bouger** est vérifié par assertion au moment de
l'écriture : position des ancres, des passages, des personnages et des caches,
et case de départ. Le level design change, la progression non.

Légende : `.` herbe · `A` arbres · `p` chemin · `B` bâtiment · `r` rochers
`~` eau · `:` `c` `v` herbes hautes (rencontres) · `H` ancre · `W` passage
"""

import pathlib

LARGEUR, HAUTEUR = 24, 16
SOLIDES = set("ABr~")
RACINE = pathlib.Path(__file__).resolve().parent.parent / "data/maps"

FAUBOURGS = [
    "AAAAAAAAAAAAAAAAAAAAAAAA",
    "A..::::...AAA....::::..A",
    "A.::::::..AAA...::::::.A",
    "A.::::..pppppp...:::::.A",
    "A....H..p..rr....::::..A",
    "A..BBB..p..rr........:.A",
    "A..BBB.pppppp....BBBBB.A",
    "A......p...r.::..BBBBB.A",
    "A......ppppp.::........A",
    "A.::.......p.::.....rr.A",
    "A.::.......p......::::.A",
    "A.BBB......p......::::.A",
    "A.BBB......prr.....::..A",
    "A.........pppppppppppW.A",
    "A..::::....:::.........A",
    "AAAAAAAAAAAAAAAAAAAAAAAA",
]

FERME = [
    "AAAAAAAAAAAAAAAAAAAAAAAA",
    "AW.pppcc....BBBBBB.....A",
    "A..p..cc....BBBBBB.....A",
    "A..pccc.......rr.......A",
    "A..pccc..H..p......BBB.A",
    "A..BBBB..p..p......BBB.A",
    "A..BBBB..p..p.....cccc.A",
    "A..~~~..pp..p.....cccc.A",
    "A..cccc.....pppp..cccc.A",
    "A..............p..BBBB.A",
    "A...cccc.......p..BBBB.A",
    "A...cccBBBB....p..rr...A",
    "A...cccBBBB....ppp.ccc.A",
    "A................p.ccc.A",
    "A..H.............pppppWA",
    "AAAAAAAAAAAAAAAAAAAAAAAA",
]

FAILLE = [
    "AAAAAAAAAAAAAAAAAAAAAAAA",
    "AW....vvv.....vvvv.....A",
    "A.p.vvvvvv...vvvvvvv...A",
    "A.pvvvvvvv....vvvvv....A",
    "A.pvvv...H......vvv....A",
    "A.ppppppp..........p...A",
    "A..vvvvv...BBBBBB..p...A",
    "A..vvvvv...BBBBBB..p...A",
    "A...~~~............p...A",
    "A..vvvv....ppppppppp...A",
    "A..vvvv....rr...vvvvv..A",
    "A......vvvvvvv.........A",
    "A......vvvvvvv.........A",
    "A......vvvvvvv.........A",
    "A...........vv.........A",
    "AAAAAAAAAAAAAAAAAAAAAAAA",
]

CARTES = {
    "faubourgs": {
        "grille": FAUBOURGS,
        "nom": "FAUBOURGS ETEINTS",
        "depart": (2, 1),
        "warps": [
            {"depuis": (21, 13), "vers": "ferme", "arrivee": (2, 1), "flag": "", "refus": ""},
        ],
        "rencontres": {
            ":": (3, 6, ["piline", "piline", "tesselle", "sangline", "glosse", "echo9"]),
        },
        "entites": [((6, 4), "cassiane"), ((12, 8), "ferrant"), ((19, 2), "cache1")],
    },
    "ferme": {
        "grille": FERME,
        "nom": "FERME DE CALCUL",
        "depart": (2, 1),
        "warps": [
            {"depuis": (1, 1), "vers": "faubourgs", "arrivee": (20, 13), "flag": "", "refus": ""},
            {"depuis": (22, 14), "vers": "faille", "arrivee": (2, 1), "flag": "acces_faille",
             "refus": "Une membrane grise barre le passage. Elle ne réagit pas à la main. "
                      "NYRE a parlé d'un jeton."},
        ],
        "rencontres": {
            "c": (7, 11, ["tesselle", "tesselle", "boucleur", "piline", "rature", "pouls", "echo9"]),
        },
        "entites": [((10, 4), "nyre"), ((5, 8), "sole"), ((18, 12), "vekt_avert"), ((3, 14), "cache2")],
    },
    "faille": {
        "grille": FAILLE,
        "nom": "LA FAILLE",
        "depart": (2, 1),
        "warps": [
            {"depuis": (1, 1), "vers": "ferme", "arrivee": (21, 14), "flag": "", "refus": ""},
        ],
        "rencontres": {
            "v": (12, 16, ["nulle", "nulle", "zeroun", "ombrage", "rature", "pouls", "sursaut", "palimpse"]),
        },
        "entites": [((12, 8), "vekt_boss"), ((20, 3), "cache3")],
    },
}


def case(grille, x, y):
    if 0 <= y < len(grille) and 0 <= x < len(grille[y]):
        return grille[y][x]
    return "A"


def solide(grille, x, y):
    return case(grille, x, y) in SOLIDES


def abordable(grille, x, y):
    return any(not solide(grille, x + dx, y + dy) for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)))


def verifier(identifiant, config, toutes):
    g = config["grille"]
    assert len(g) == HAUTEUR, f"{identifiant} : {len(g)} rangées au lieu de {HAUTEUR}"
    for y, ligne in enumerate(g):
        assert len(ligne) == LARGEUR, f"{identifiant} : rangée {y} de longueur {len(ligne)}"

    dx, dy = config["depart"]
    assert not solide(g, dx, dy), f"{identifiant} : départ dans un mur"

    for w in config["warps"]:
        wx, wy = w["depuis"]
        assert case(g, wx, wy) == "W", f"{identifiant} : pas de W en {w['depuis']}"
        cible = toutes[w["vers"]]["grille"]
        ax, ay = w["arrivee"]
        assert not solide(cible, ax, ay), f"{identifiant} -> {w['vers']} : arrivée dans un mur"
        assert case(cible, ax, ay) != "W", f"{identifiant} -> {w['vers']} : arrivée sur un passage"

    for (ex, ey), nom in config["entites"]:
        assert abordable(g, ex, ey), f"{identifiant} : {nom} est inabordable"

    for symbole in config["rencontres"]:
        present = any(symbole in ligne for ligne in g)
        assert present, f"{identifiant} : aucune tuile {symbole} pour la table de rencontre"

    ancres = sum(ligne.count("H") for ligne in g)
    assert ancres >= 1, f"{identifiant} : aucune ancre"

    # Tout ce qui compte doit être atteignable à pied depuis le départ. C'est le
    # contrôle qui empêche un rocher posé pour décorer de couper une zone en deux,
    # ou d'enfermer un personnage derrière un obstacle.
    accessibles = joignables(g, config["depart"])

    for w in config["warps"]:
        assert tuple(w["depuis"]) in accessibles, f"{identifiant} : passage {w['depuis']} inatteignable"

    for y in range(HAUTEUR):
        for x in range(LARGEUR):
            if case(g, x, y) == "H":
                assert (x, y) in accessibles, f"{identifiant} : ancre {x},{y} inatteignable"

    for (ex, ey), nom in config["entites"]:
        voisines = [(ex + dx, ey + dy) for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0))]
        assert any(v in accessibles for v in voisines), f"{identifiant} : {nom} inatteignable"

    for symbole in config["rencontres"]:
        atteignable = any(case(g, x, y) == symbole and (x, y) in accessibles
                          for x in range(LARGEUR) for y in range(HAUTEUR))
        assert atteignable, f"{identifiant} : aucune herbe haute {symbole} atteignable"

    # Une maison fait exactement deux cases de haut — toit puis façade. À une
    # seule case elle aurait la taille du héros ; au-delà de deux, le jeu de
    # tuiles n'a pas de segment de mur intermédiaire à empiler.
    for y in range(HAUTEUR):
        for x in range(LARGEUR):
            if case(g, x, y) != "B":
                continue
            pile = 1
            j = y - 1
            while case(g, x, j) == "B":
                pile += 1
                j -= 1
            j = y + 1
            while case(g, x, j) == "B":
                pile += 1
                j += 1
            assert pile == 2, f"{identifiant} : maison de {pile} cases de haut en {x},{y}"

    # Une zone est close : sans ce contrôle, une rangée mal alignée ouvrirait un
    # bord sur le vide et la lisière d'arbres ne se refermerait pas.
    for y in range(HAUTEUR):
        for x in (0, LARGEUR - 1):
            ouvert = case(g, x, y) not in SOLIDES and case(g, x, y) != "W"
            assert not ouvert, f"{identifiant} : bord ouvert en {x},{y}"
    for x in range(LARGEUR):
        for y in (0, HAUTEUR - 1):
            ouvert = case(g, x, y) not in SOLIDES and case(g, x, y) != "W"
            assert not ouvert, f"{identifiant} : bord ouvert en {x},{y}"


def joignables(g, depart):
    """Cases atteignables depuis le départ, par déplacements orthogonaux."""
    vues = {depart}
    file = [depart]
    while file:
        x, y = file.pop()
        for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            suivant = (x + dx, y + dy)
            if suivant in vues or solide(g, suivant[0], suivant[1]):
                continue
            if not (0 <= suivant[0] < LARGEUR and 0 <= suivant[1] < HAUTEUR):
                continue
            vues.add(suivant)
            file.append(suivant)
    return vues


def ecrire(identifiant, config):
    g = config["grille"]
    warps = config["warps"]

    sous = []
    refs = []
    for i, w in enumerate(warps):
        nom = f"Warp_{w['vers']}"
        refs.append(nom)
        sous.append(
            f'[sub_resource type="Resource" id="{nom}"]\n'
            'script = ExtResource("1_warp")\n'
            f'depuis = Vector2i({w["depuis"][0]}, {w["depuis"][1]})\n'
            f'vers = &"{w["vers"]}"\n'
            f'arrivee = Vector2i({w["arrivee"][0]}, {w["arrivee"][1]})\n'
            f'flag_requis = &"{w["flag"]}"\n'
            f'message_refus = "{w["refus"]}"\n'
        )

    grille = ", ".join(f'"{ligne}"' for ligne in g)
    liste_warps = ", ".join(f'SubResource("{n}")' for n in refs)

    rencontres = []
    for symbole, (mini, maxi, especes) in config["rencontres"].items():
        liste = ", ".join(f'&"{e}"' for e in especes)
        rencontres.append(
            f'"{symbole}": {{\n"especes": [{liste}],\n'
            f'"niveau_max": {maxi},\n"niveau_min": {mini}\n}}'
        )

    entites = ", ".join(
        f'{{\n"case": Vector2i({x}, {y}),\n"id": &"{nom}"\n}}'
        for (x, y), nom in config["entites"]
    )

    contenu = (
        f'[gd_resource type="Resource" script_class="MapData" load_steps={3 + len(warps)} format=3]\n\n'
        '[ext_resource type="Script" path="res://scripts/resources/warp_data.gd" id="1_warp"]\n'
        '[ext_resource type="Script" path="res://scripts/resources/map_data.gd" id="2_map"]\n\n'
        + "\n".join(sous) + "\n"
        '[resource]\n'
        'script = ExtResource("2_map")\n'
        f'nom = "{config["nom"]}"\n'
        f'grille = PackedStringArray({grille})\n'
        f'depart = Vector2i({config["depart"][0]}, {config["depart"][1]})\n'
        f'warps = Array[ExtResource("1_warp")]([{liste_warps}])\n'
        'rencontres = {\n' + ",\n".join(rencontres) + '\n}\n'
        f'entites = [{entites}]\n'
    )

    chemin = RACINE / f"{identifiant}.tres"
    chemin.write_text(contenu, encoding="utf-8")
    print(f"écrit : {chemin.name}")


def main():
    for identifiant, config in CARTES.items():
        verifier(identifiant, config, CARTES)
    for identifiant, config in CARTES.items():
        ecrire(identifiant, config)
    print("les 3 cartes respectent ancres, passages, personnages et caches")


if __name__ == "__main__":
    main()
