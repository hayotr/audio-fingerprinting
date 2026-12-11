% EXP_SEUIL_TQ  Un seuil par duree de requete + taux de confusion TConf.
%
% Le score "fortuit" d'un mauvais morceau grandit avec la duree Tq (plus de
% cles dans la requete, donc plus de coincidences). Un seuil unique (celui de
% main_eval, calibre a Tq = 5 s) est donc trop severe pour Tq = 3 s et trop
% laxiste pour Tq = 10 s. Ici on calibre UN SEUIL PAR Tq sur les negatives de
% calibration (meme partage que main_eval) et on compare les deux strategies
% sur les negatives de TEST. On affiche aussi TConf = part des positives pour
% lesquelles le systeme annonce un MAUVAIS morceau (erreur differente de
% "inconnu", que le sujet demande de ne pas melanger).
% Prerequis : main_eval deja lance (il fournit le seuil). Duree : ~10 min.
% Resultats : ../resultats/tableau_seuil_Tq.csv
clear; close all; clc;
rng(42);                                   % meme melange que main_eval
P = params();
[index, sig, ~, P] = charger_index(P);
sthrUnique = P.sthr;
sigNeg = charger_negatifs(P);
sigNeg = sigNeg(randperm(numel(sigNeg)));
nCal = floor(numel(sigNeg) / 2);
sigCalib = sigNeg(1:nCal);  sigTest = sigNeg(nCal+1:end);
nP = numel(sig);

Tqs = [3 5 10];
cond = {'aucune', 0; 'bruit', 10; 'bruit', 5; 'bruit', 0};
P0 = P;  P0.sthr = 0;                      % scores bruts, on decide apres coup

% ---- 1) un seuil par duree
sthrTq = zeros(size(Tqs));
for a = 1:numel(Tqs)
    Rc = evaluer_condition(sig, sigCalib, index, 'aucune', 0, Tqs(a), P0);
    sthrTq(a) = calibrer_seuil(Rc.scoreNeg);
    fprintf('Tq = %2d s : seuil calibre = %.1f   (seuil unique = %.1f)\n', Tqs(a), sthrTq(a), sthrUnique);
end

% ---- 2) comparaison sur les negatives de test
fid = fopen(fullfile('..', 'resultats', 'tableau_seuil_Tq.csv'), 'w');
fprintf(fid, 'Tq;degradation;param;seuil_unique;TBD;TFD;TConf;seuil_Tq;TBD;TFD;TConf\n');
fprintf('\n                                 seuil unique              seuil par Tq\n');
fprintf('Tq  degradation      seuil  TBD   TFD   TConf     seuil  TBD   TFD   TConf\n');
for a = 1:numel(Tqs)
    for c = 1:size(cond, 1)
        R = evaluer_condition(sig, sigTest, index, cond{c,1}, cond{c,2}, Tqs(a), P0);
        bon = (R.idPos == (1:nP)');
        taux = @(s) [mean(bon & R.scorePos >= s), mean(R.scoreNeg >= s), mean(~bon & R.scorePos >= s)];
        u = taux(sthrUnique);  t = taux(sthrTq(a));
        fprintf('%2d  %-8s %4g   %5.1f  %.2f  %.2f  %.2f     %5.1f  %.2f  %.2f  %.2f\n', ...
                Tqs(a), cond{c,1}, cond{c,2}, sthrUnique, u, sthrTq(a), t);
        fprintf(fid, '%d;%s;%g;%.1f;%.2f;%.2f;%.2f;%.1f;%.2f;%.2f;%.2f\n', ...
                Tqs(a), cond{c,1}, cond{c,2}, sthrUnique, u, sthrTq(a), t);
    end
end
fclose(fid);
disp('Termine. Tableau dans ../resultats/tableau_seuil_Tq.csv');
