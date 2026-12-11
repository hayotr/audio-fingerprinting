function P = params()
% PARAMS  Tous les parametres du systeme au meme endroit.
% Les valeurs de depart viennent du sujet ; chacune doit etre testee et justifiee.

% --- Etape 1 : pretraitement
P.Fe   = 8000;          % frequence d'echantillonnage apres re-echantillonnage (Hz)

% --- Etape 2 : spectrogramme
P.N    = 1024;          % longueur de fenetre (Hann)
P.H    = P.N/2;         % avance entre trames
P.Nfft = P.N;           % points de TFD
P.K    = P.Nfft/2 + 1;  % nombre de canaux frequentiels

% --- Etape 3 : carte de constellation
P.dk       = 5;         % demi-taille du voisinage en frequence (canaux)
P.dm       = 3;         % demi-taille du voisinage en temps (trames)
P.fmin     = 200;       % bande utile (Hz)
P.fmax     = 4000;
P.nbBandes = 6;          % bandes en progression geometrique
P.rho      = 30;        % densite visee (pics par seconde, toutes bandes)
P.marge_dB = 3;         % marge au-dessus de la mediane de la bande (seuil local)

% --- Etape 4 : paires de pics
P.F      = 10;          % nombre de cibles par ancre
P.dmMin  = 2;           % ecart temporel min (trames)  ~ 0.13 s
P.dmMax  = 31;          % ecart temporel max (trames)  ~ 2 s
P.dkMax  = 60;          % ecart frequentiel max (canaux)
P.gammaF = 2;           % canaux regroupes par classe de frequence

% --- Etape 5 : decision
P.sthr = 30;            % seuil de decision (a calibrer avec calibrer_seuil.m)

% --- grandeurs derivees
P.bandes = P.fmin * (P.fmax/P.fmin).^((0:P.nbBandes)/P.nbBandes);  % frontieres
P.fps    = P.Fe / P.H;                  % trames par seconde
P.Nf     = ceil(P.K / P.gammaF);        % nombre de classes de frequence
P.Nt     = P.dmMax - P.dmMin + 1;       % nombre de valeurs de delta_m
P.M      = P.Nf^2 * P.Nt;               % nombre de cles possibles
end
