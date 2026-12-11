% EXP_BROUHAHA_REEL  Brouhaha REEL (foule) au lieu d'un melange de morceaux.
%
% Le sujet demande un "bruit reel (brouhaha)" : colore et non stationnaire.
% main_eval utilise un melange de morceaux absents de la base, qui est un
% bruit MUSICAL, pas un brouhaha. Ici on utilise de vrais enregistrements de
% foule ranges dans ../bruit/ (fichiers .wav, voir README, etape 9) et on les
% compare au melange de morceaux.
% Prerequis : main_eval deja lance (il fournit le seuil) ; au moins un .wav dans ../bruit.
% Duree : ~5 min. Resultat : ../resultats/tableau_brouhaha_reel.csv
clear; close all; clc;
rng(42);                                   % meme melange que main_eval
P = params();
f = lister_audio('../bruit');          % on verifie tout de suite que le dossier contient des fichiers
assert(~isempty(f), ['Aucun fichier audio (.wav .mp3 .m4a .flac) trouve dans ' fullfile(pwd, '..', 'bruit')]);
[index, sig, ~, P] = charger_index(P);
sigNeg = charger_negatifs(P);
sigNeg = sigNeg(randperm(numel(sigNeg)));
nCal = floor(numel(sigNeg) / 2);
sigTest = sigNeg(nCal+1:end);
nP = numel(sig);

bReel = [];
for i = 1:numel(f)
    b = pretraitement(fullfile('../bruit', f(i).name), P);
    bReel = [bReel; b / std(b)];           %#ok<AGROW>  meme niveau pour tous les fichiers
end
bMusique = vertcat(sigNeg{1:6});           % ce que faisait main_eval
fprintf('Bruit reel : %d fichiers, %.0f s au total\n\n', numel(f), numel(bReel) / P.Fe);

Tq = 5;  RSBs = [10 5 0];
fid = fopen('../resultats/tableau_brouhaha_reel.csv', 'w');
fprintf(fid, 'bruit;RSB;TBD;TFD;TConf\n');
fprintf('seuil = %.1f, Tq = %d s\n', P.sthr, Tq);
fprintf('bruit               RSB   TBD   TFD   TConf\n');
noms = {'melange de morceaux', 'brouhaha reel'};
refs = {bMusique, bReel};
for k = 1:2
    for r = 1:numel(RSBs)
        R = evaluer_condition(sig, sigTest, index, 'brouhaha', RSBs(r), Tq, P, refs{k});
        fprintf('%-19s %3d   %.2f  %.2f  %.2f\n', noms{k}, RSBs(r), R.TBD, R.TFD, R.TConf);
        fprintf(fid, '%s;%d;%.2f;%.2f;%.2f\n', noms{k}, RSBs(r), R.TBD, R.TFD, R.TConf);
    end
end
fclose(fid);
disp('Termine. Tableau dans ../resultats/tableau_brouhaha_reel.csv');
