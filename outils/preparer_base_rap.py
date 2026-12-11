#!/usr/bin/env python3
"""
preparer_base_rap.py : construit la base de morceaux du projet a partir de FMA
(https://github.com/mdeff/fma), musique libre de droits.

  - base/      : 100 morceaux (les references indexees)
  - negatifs/  : 100 autres morceaux, absents de l'index
                 (50 pour calibrer le seuil, 50 pour le tester)
  - liste_morceaux.csv : titre, artiste, album, ecoutes, genre (livrable
                 "liste des morceaux")

Par defaut ("--genre varie") : 5 genres (Hip-Hop, Electronic, Rock, Pop, Folk) a
parts egales, comme le demande le sujet ("genres varies"). Dans chaque genre on
garde les 300 morceaux les plus ecoutes de fma_small puis on tire au hasard
(graine fixe).

On ne telecharge PAS les 7,2 Go de fma_small : avec `remotezip`, on ne recupere
que les fichiers choisis (~30 Mo par tranche de 100 morceaux) + tracks.csv.

Installation :  pip install pandas remotezip
Utilisation  :  python preparer_base_rap.py                    # genres varies
                python preparer_base_rap.py --genre Hip-Hop    # un seul genre
                python preparer_base_rap.py --local DOSSIER_fma_small --meta tracks.csv
                    (si vous avez deja telecharge fma_small et fma_metadata)

ATTENTION : les fichiers deja presents dans base/ et negatifs/ ne sont pas
effaces. Videz ces deux dossiers (et resultats/signaux.mat) avant de changer
de base.
"""
import argparse, csv, os, shutil, sys, zipfile

import pandas as pd

URL_META  = "https://os.unil.cloud.switch.ch/fma/fma_metadata.zip"
URL_SMALL = "https://os.unil.cloud.switch.ch/fma/fma_small.zip"

GENRES_VARIES = ["Hip-Hop", "Electronic", "Rock", "Pop", "Folk"]

def chemin_fma(tid):
    s = f"{tid:06d}"
    return f"fma_small/{s[:3]}/{s}.mp3"

def charger_tracks(args):
    if args.meta and os.path.exists(args.meta):
        csv_path = args.meta
    else:
        from remotezip import RemoteZip
        os.makedirs("tmp_fma", exist_ok=True)
        csv_path = os.path.join("tmp_fma", "fma_metadata", "tracks.csv")
        if not os.path.exists(csv_path):
            print("Telechargement de tracks.csv (partie de fma_metadata.zip)...")
            with RemoteZip(URL_META) as z:
                z.extract("fma_metadata/tracks.csv", "tmp_fma")
    # tracks.csv a un en-tete a 2 niveaux
    return pd.read_csv(csv_path, index_col=0, header=[0, 1])

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--local", help="dossier contenant deja fma_small/ (sinon telechargement partiel)")
    ap.add_argument("--meta", help="chemin d'un tracks.csv deja telecharge")
    ap.add_argument("--nbase", type=int, default=100)
    ap.add_argument("--nneg", type=int, default=100)
    ap.add_argument("--graine", type=int, default=42)
    ap.add_argument("--sortie", default="..")
    ap.add_argument("--genre", default="varie",
                    help='"varie" (defaut : Hip-Hop, Electronic, Rock, Pop, Folk a parts egales), '
                         'un genre FMA (Hip-Hop, Electronic, Rock, Pop, Folk, Experimental, '
                         'Instrumental, International) ou "tous"')
    args = ap.parse_args()

    tracks = charger_tracks(args)
    petit = tracks[tracks[("set", "subset")] == "small"].copy()
    petit["listens"] = petit[("track", "listens")]

    def plus_ecoutes(df, n):
        # les n morceaux les plus ecoutes, puis melange a graine fixe
        df = df.sort_values("listens", ascending=False).head(n)
        return df.sample(frac=1.0, random_state=args.graine)

    if args.genre.lower() == "varie":
        # genres varies : meme nombre de morceaux de chaque genre, dans la base
        # comme dans les negatifs
        pb = -(-args.nbase // len(GENRES_VARIES))
        pn = -(-args.nneg // len(GENRES_VARIES))
        lb, ln = [], []
        for g in GENRES_VARIES:
            sel = plus_ecoutes(petit[petit[("track", "genre_top")] == g], 300)
            if len(sel) < pb + pn:
                sys.exit(f"Pas assez de morceaux {g} pour base + negatifs.")
            lb.append(sel.iloc[:pb])
            ln.append(sel.iloc[pb:pb + pn])
        base = pd.concat(lb)
        neg = pd.concat(ln)
        print(f"genres varies : {', '.join(GENRES_VARIES)} ({pb} en base et {pn} en negatifs par genre)")
    else:
        if args.genre.lower() == "tous":
            rap = petit
        else:
            rap = petit[petit[("track", "genre_top")] == args.genre]
        print(f"{len(rap)} morceaux ({args.genre}) dans fma_small")
        rap = plus_ecoutes(rap, max(300, 2 * (args.nbase + args.nneg)))
        if len(rap) < args.nbase + args.nneg:
            sys.exit("Pas assez de morceaux pour base + negatifs.")
        base = rap.iloc[: args.nbase]
        neg = rap.iloc[args.nbase : args.nbase + args.nneg]

    for nom in ("base", "negatifs"):
        os.makedirs(os.path.join(args.sortie, nom), exist_ok=True)

    lignes = []
    def recuperer(df, dossier, role):
        zf = None
        if not args.local:
            from remotezip import RemoteZip
            zf = RemoteZip(URL_SMALL)
        for tid, row in df.iterrows():
            nom_mp3 = f"{tid:06d}.mp3"
            dest = os.path.join(args.sortie, dossier, nom_mp3)
            if not os.path.exists(dest):
                src = chemin_fma(tid)
                if args.local:
                    shutil.copy(os.path.join(args.local, src), dest)
                else:
                    zf.extract(src, "tmp_fma")
                    shutil.move(os.path.join("tmp_fma", src), dest)
            lignes.append([role, nom_mp3, row[("track", "title")],
                           row[("artist", "name")], row[("album", "title")],
                           int(row[("track", "listens")]), row[("track", "genre_top")]])
            print(f"[{role}] {nom_mp3}  {row[('artist','name')]} - {row[('track','title')]}")
        if zf: zf.close()

    recuperer(base, "base", "base")
    recuperer(neg,  "negatifs", "negatif")

    with open(os.path.join(args.sortie, "liste_morceaux.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["role", "fichier", "titre", "artiste", "album", "ecoutes", "genre"])
        w.writerows(lignes)
    shutil.rmtree("tmp_fma", ignore_errors=True)
    print("\nTermine : base/, negatifs/ et liste_morceaux.csv crees.")

if __name__ == "__main__":
    main()
