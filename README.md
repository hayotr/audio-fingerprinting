# OBL-4101 : RECONNAISSANCE MUSICALE PAR EMPREINTES AUDIO (MATLAB)

Projet ESIEE Paris (OBL-4101, traitement du signal) réalisé par **Alexis Guinle** et **Rani Hayot**.

> Les fichiers audio (`base/`, `negatifs/`, `micro/`, `bruit/`) ne sont pas versionnés : voir la section « Reconstituer la base ».

## Aperçu

Système de type « Shazam » : à partir d'un court extrait dégradé (bruit, MP3, etc.), retrouver le morceau d'origine dans une base de 100 morceaux, ou répondre « inconnu ».

Chaîne de traitement : prétraitement → spectrogramme → carte de constellation (pics) → paires de pics et clés → index inversé → histogramme des décalages delta → décision par seuil.

## 1. Contenu du dossier

```text
  matlab/                 tout le code Matlab (voir section 6)
  base/                   100 morceaux de reference (indexes), 5 genres :
                          Hip-Hop, Electronic, Rock, Pop, Folk (20 de chaque)
  negatifs/               100 autres morceaux, absents de l'index, memes genres
                          (50 pour calibrer le seuil, 50 pour le tester)
  micro/                  enregistrements au micro (voir etape 7), a creer
  bruit/                  brouhaha reel .wav (voir etape 11), a creer
  liste_morceaux.csv      titre, artiste, album, ecoutes et genre de chaque morceau
  outils/preparer_base_rap.py
                          script Python qui a constitue la base
  resultats/              figures et tableaux produits par main_eval.m
                          et exp_questions.m
```

## 2. Prerequis

```text
  - Matlab avec la Signal Processing Toolbox (spectrogram, resample, hann,
    butter). detecter_pics.m utilise ordfilt2 (Image Processing Toolbox) et
    bascule automatiquement sur movmax s'il est absent.
  - ffmpeg dans le PATH, uniquement pour la degradation MP3 (sans lui, ces
    tests sont ignores avec un avertissement).
  - Python 3 avec pandas et remotezip, uniquement pour reconstituer la base.
```

## 3. Comment tester (dans l'ordre)

```text
Dans Matlab, se placer dans le dossier matlab/ :   cd matlab

  1) test_unitaires
     Verifie chaque brique sur des morceaux synthetiques (spectrogramme,
     densite de pics, invariance au gain, translation temporelle, cles,
     chaine complete, requete bruitee, morceau absent). Doit finir par
     "Tous les tests sont passes". Aucune base n'est necessaire.

  2) demo_fichier
     Indexe 20 morceaux, prend un extrait de 5 s bruite a 10 dB, affiche le
     morceau trouve, la constellation superposee au spectrogramme et les
     histogrammes de delta (pic net pour le bon morceau, dispersion pour un
     autre).

  3) exp_questions
     Experiences des questions 2, 3 et 4 (fenetre N, propriete du filtrage,
     voisinage et densite rho, survie des pics p, parametre gamma_f).
     A lancer section par section (Ctrl+Entree).

  4) main_eval
     Evaluation complete, environ 20 a 40 minutes. Indexe les 100 morceaux,
     calibre le seuil sur 50 negatifs, puis teste sur 100 positifs et 50
     autres negatifs. Ecrit figures et tableaux dans resultats/.
     Le pretraitement est mis en cache dans resultats/signaux.mat (a
     supprimer si on change les morceaux). Il ecrit aussi le TBD par genre
     (question 6) : fig_TBD_par_genre.png et tableau_genres.csv.

  5) identifier_enregistrement
     Identifie un enregistrement : sans argument, enregistre 8 s au micro puis
     identifie ; avec un fichier : identifier_enregistrement('prise.wav').
     Affiche le morceau trouve, la constellation et l'histogramme des delta.
     Utilise le seuil calibre par main_eval (resultats/resultats.mat).

  6) interface_empreintes
     Interface graphique (bonus) : reglage des parametres, choix de la requete
     (extrait de la base, fichier, micro), de la degradation et de son
     parametre, bouton Identifier. L'index est reconstruit automatiquement si un
     parametre qui change les empreintes est modifie.

  7) eval_micro
     TBD pour la ligne "enregistrement au micro, 2 distances" du sujet.
     Protocole : jouer une dizaine de morceaux de la base sur un haut-parleur,
     les enregistrer (8 a 10 s) a deux distances, ranger les fichiers dans
     micro/distance_1/ et micro/distance_2/, chacun nomme comme le morceau
     de la base (ex. 000123.wav pour base/000123.mp3). Resultat dans
     resultats/tableau_micro.csv.

  8) exp_theorie
     Confrontation theorie / mesure : p en fonction du RSB, score du bon morceau
     mesure contre prediction s = F * rho * Tq * p^2 (Tq = 3, 5, 10 s), et RSB a
     partir duquel la theorie prevoit l'echec. Quelques minutes. Resultats :
     fig_theorie_p_vs_RSB.png, fig_theorie_score_vs_RSB.png, tableau_theorie.csv.

  9) exp_decalage
     Explique pourquoi le score mesure est inferieur a F*rho*Tq*p^2 : on decale
     l'extrait de 0, H/4, H/2, 3H/4 par rapport a la grille d'analyse (propriete
     (1) du sujet : la translation n'est exacte que pour un multiple de H).
     Resultats : fig_decalage.png, tableau_decalage.csv. Duree : 2-3 min.

  10) exp_seuil_Tq
     Seuil calibre separement pour Tq = 3, 5 et 10 s (le score fortuit grandit
     avec Tq) et comparaison avec le seuil unique ; affiche aussi TConf (part
     des positives pour lesquelles on annonce un MAUVAIS morceau).
     Resultat : tableau_seuil_Tq.csv. Duree : ~10 min. A lancer apres main_eval.

  11) exp_brouhaha_reel
     Brouhaha reel (foule) a la place du melange de morceaux de main_eval.
     Mettre des fichiers .wav de bruit de foule dans bruit/ (par exemple
     Babble_1.wav ... Babble_6.wav du jeu MS-SNSD, licence MIT :
     https://github.com/microsoft/MS-SNSD, dossier noise_train).
     Resultat : tableau_brouhaha_reel.csv. Duree : ~5 min. A lancer apres main_eval.
```

## 4. Parametres retenus (params.m)

```text
  Fe = 8 kHz                  frequence apres reechantillonnage
  N = 1024, H = 512           fenetre de Hann et avance (15,6 trames/s)
  voisinage dm=3, dk=5        detection des maxima locaux (trames, canaux)
  bande utile 200-4000 Hz     6 bandes en progression geometrique
  rho = 30 pics/s vises       23 a 27 pics/s mesures
  marge = 3 dB                au-dessus de la mediane de la bande
  F = 10                      cibles par ancre
  delta m = 2 a 31 trames     soit environ 0,13 a 2 s ; |delta k| <= 60
  gamma_f = 2                 canaux regroupes par classe de frequence
  seuil de decision = 32      calibre sur 50 negatifs de calibration

La cle d'une paire est (classe de frequence de l'ancre, classe de frequence
de la cible, delta m) ; la valeur stockee est (morceau, position de l'ancre).
```

## 5. Resultats (main_eval)

```text
Base de 100 morceaux de 5 genres (Hip-Hop, Electronic, Rock, Pop, Folk, 20 de
chaque) de la collection libre FMA ; 100 requetes positives et 50 requetes
negatives de test ; seuil calibre a 32 sur 50 autres negatifs.

Bruit blanc : TBD (taux de bonne detection), valeurs lues sur fig_TBD_vs_RSB.png

  RSB (dB)    Tq = 3 s    Tq = 5 s    Tq = 10 s
  --------    --------    --------    ---------
     20         1,00        1,00        1,00
     15         1,00        1,00        1,00
     10         0,96        1,00        1,00
      5         0,90        0,97        1,00
      0         0,67        0,87        0,97

Courbe TBD en fonction de TFD (RSB = 0 dB, Tq = 5 s) : TBD proche de 0,9 des
TFD = 0,02 (fig_ROC.png). Histogrammes des scores (fig_histogrammes_scores.png) :
negatifs entre 7 et 25 environ, positifs entre 30 et 300 environ.

Autres degradations (Tq = 5 s), tableau_degradations.csv

  Degradation                  TBD     TFD
  ---------------------------  ----    ----
  passe-bande 300-3400 Hz      1,00    0,04
  reverberation T60 = 0,3 s    1,00    0,00
  reverberation T60 = 1 s      0,99    0,00
  brouhaha 10 dB               1,00    0,00
  brouhaha  5 dB               0,98    0,00
  brouhaha  0 dB               0,96    0,00

MP3 a 128, 64 et 32 kbit/s : TBD = 1,00 dans les trois cas (fig_TBD_vs_MP3.png).

TBD par genre (RSB = 0 dB, Tq = 5 s, 5 tirages par morceau), tableau_genres.csv

  Genre         TBD     score median
  -----------   ----    ------------
  Rock          0,98       104,0
  Folk          0,93        91,0
  Electronic    0,91        82,5
  Hip-Hop       0,88        72,0
  Pop           0,82        89,5

Cout : la taille de l'index est proportionnelle au nombre de morceaux (environ
22 Mo pour 100) ; le temps de requete passe de 6 ms (10 morceaux) a 13 ms
(100 morceaux), domine par le calcul des empreintes de la requete.

Figures dans resultats/ : fig_TBD_vs_RSB.png, fig_TBD_vs_MP3.png, fig_ROC.png,
fig_histogrammes_scores.png, fig_TBD_par_genre.png, fig_temps_taille.png,
fig_Q2_propriete2.png, fig_Q3_rho_p.png, fig_theorie_p_vs_RSB.png,
fig_theorie_score_vs_RSB.png, et les tableaux .csv.
```

## 6. Fichiers matlab (matlab/)

```text
  params.m                  tous les parametres
  pretraitement.m           lecture, mono, reechantillonnage a 8 kHz
  calcul_spectrogramme.m    spectrogramme en dB (fenetre de Hann)
  detecter_pics.m           maxima locaux, 6 bandes, seuil local, densite
  calcul_empreintes.m       paires ancre/cibles -> cles
  empreinte_signal.m        enchaine spectrogramme, pics et empreintes
  construire_index.m        index inverse (tableau trie par cle)
  identifier.m              appariements -> histogramme de delta par morceau
                            -> score -> decision
  degrader.m                bruit, brouhaha, MP3, passe-bande, reverberation,
                            gain
  extraire_requete.m        extrait de duree Tq pris dans un morceau
  charger_index.m           lit la base, reprend le seuil calibre, construit l'index
  identifier_enregistrement.m  identifie un enregistrement (micro ou fichier)
  eval_micro.m              TBD des enregistrements au micro, par distance
  interface_empreintes.m    interface graphique de parametrage (bonus)
  evaluer_condition.m       TBD et TFD pour une condition donnee
  calibrer_seuil.m          seuil de decision sur les negatifs
  mesurer_p.m               survie des pics p apres degradation
  lister_audio.m            liste les fichiers audio d'un dossier
  generer_musique_test.m    morceaux synthetiques pour les tests
  test_unitaires.m, demo_fichier.m, exp_questions.m, exp_theorie.m, main_eval.m,
  exp_decalage.m, exp_seuil_Tq.m, exp_brouhaha_reel.m
                            scripts principaux
```

## 7. Reconstituer la base

```text
  cd outils
  python preparer_base_rap.py        (options : --genre, --nbase, --nneg,
                                      --local)

Par defaut (--genre varie), le script prend 20 morceaux de chacun des 5 genres
dans la base et 20 dans les negatifs, parmi les 300 plus ecoutes de chaque
genre de fma_small, avec tirage aleatoire a graine fixe. Il ne telecharge que
les fichiers choisis. Avant de changer de base, vider base/, negatifs/ et
supprimer resultats/signaux.mat. On peut aussi deposer ses propres fichiers
(mp3, wav, m4a, flac) dans base/ et negatifs/.
```

## 8. Remarques

```text
  - Le RSB est global : sur un morceau domine par les basses, un bruit blanc
    a faible RSB masque surtout les mediums et les aigus, d'ou une chute
    marquee de TBD a 0 dB.
  - Les morceaux a boucles repetees donnent parfois plusieurs pics de delta :
    le morceau reste correct, mais la position estimee est ambigue.
  - Le TBD par genre (question 6) est dans resultats/tableau_genres.csv.
  - Les echecs viennent surtout de morceaux precis, pas d'un genre entier : 4
    morceaux sont toujours rates a 0 dB (111397 et 113028 en Pop, 123973 en
    Hip-Hop, 124917 en Electronic) et un cinquieme (011786, Hip-Hop) est
    reconnu dans 20 % des cas (liste affichee par main_eval).
```
