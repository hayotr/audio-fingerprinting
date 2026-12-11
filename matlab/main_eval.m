% MAIN_EVAL  Evaluation complete : index, calibration du seuil, courbes TBD/TFD.
% Prerequis : dossiers ../base (>=100 morceaux) et ../negatifs (>=50 morceaux absents de la base).
% (mp3, wav, m4a ou flac). La moitie des negatifs sert a CALIBRER le seuil, l'autre moitie a TESTER.
% Si vous changez les morceaux, supprimez ../resultats/signaux.mat.
% La liste ../liste_morceaux.csv (colonne genre) sert a l'analyse par genre.
% Duree : de l'ordre de 20 a 40 min. Les resultats sont dans ../resultats.
clear; close all; clc;
rng(42);                                   % resultats reproductibles
P = params();
dossierBase = '../base'; dossierNeg = '../negatifs'; sortie = '../resultats';
if ~exist(sortie, 'dir'), mkdir(sortie); end

%% 1) Chargement (une seule fois : le pretraitement est la partie lente)
fBase = lister_audio(dossierBase);
fNeg  = lister_audio(dossierNeg);
assert(numel(fBase) >= 100 && numel(fNeg) >= 50, ...
    'Il faut au moins 100 morceaux dans base/ et 50 dans negatifs/ (voir README).');
fBase = fBase(1:100);  fNeg = fNeg(1:min(100, numel(fNeg)));

cache = fullfile(sortie, 'signaux.mat');
if exist(cache, 'file')
    load(cache, 'sigBase', 'sigNeg', 'nomsBase');
else
    sigBase = cell(numel(fBase),1); sigNeg = cell(numel(fNeg),1); nomsBase = cell(numel(fBase),1);
    for i = 1:numel(fBase)
        sigBase{i} = single(pretraitement(fullfile(dossierBase, fBase(i).name), P));
        nomsBase{i} = fBase(i).name;
        fprintf('base %3d/%d\r', i, numel(fBase));
    end
    for i = 1:numel(fNeg)
        sigNeg{i} = single(pretraitement(fullfile(dossierNeg, fNeg(i).name), P));
        fprintf('neg  %3d/%d\r', i, numel(fNeg));
    end
    save(cache, 'sigBase', 'sigNeg', 'nomsBase', '-v7.3');
end
sigBase = cellfun(@double, sigBase, 'UniformOutput', false);
sigNeg  = cellfun(@double, sigNeg,  'UniformOutput', false);
sigNeg  = sigNeg(randperm(numel(sigNeg)));      % melange (genres varies) avant le partage calib/test
nCal = floor(numel(sigNeg)/2);
sigCalib = sigNeg(1:nCal);  sigTest = sigNeg(nCal+1:end);

%% 2) Index sur les 100 morceaux (temps + taille)
tic; index = construire_index(sigBase, nomsBase, P); tIndex = toc;
info = whos('index');
fprintf('Index : %d entrees, %d cles distinctes, %.1f Mo, construit en %.1f s\n', ...
        size(index.table,1), numel(index.ucles), info.bytes/1e6, tIndex);

%% 3) Calibration du seuil sur les negatifs de calibration (requetes non degradees, Tq = 5 s)
P.sthr = 0;                                            % pas de seuil pendant la calibration
Rcal = evaluer_condition(sigBase, sigCalib, index, 'aucune', 0, 5, P);
[sthr, infoSeuil] = calibrer_seuil(Rcal.scoreNeg);
P.sthr = sthr;
fprintf('Seuil calibre : %.1f (max negatifs + 1 = %.1f ; gaussien = %.1f)\n', ...
        sthr, infoSeuil.seuil_max, infoSeuil.seuil_gauss);

%% 4) TBD en fonction du RSB, pour Tq = 3, 5, 10 s   (bruit blanc)
RSB = [20 15 10 5 0];  Tqs = [3 5 10];
TBD_rsb = zeros(numel(Tqs), numel(RSB));  TFD_rsb = TBD_rsb;
for a = 1:numel(Tqs)
    for b = 1:numel(RSB)
        R = evaluer_condition(sigBase, sigTest, index, 'bruit', RSB(b), Tqs(a), P);
        TBD_rsb(a,b) = R.TBD;  TFD_rsb(a,b) = R.TFD;
        fprintf('bruit RSB=%2d dB Tq=%2d s : TBD=%.2f TFD=%.2f\n', RSB(b), Tqs(a), R.TBD, R.TFD);
    end
end
figure; plot(RSB, TBD_rsb', '-o', 'LineWidth', 1.5); set(gca, 'XDir', 'reverse'); grid on;
xlabel('RSB (dB)'); ylabel('TBD'); ylim([0 1.05]);
legend(arrayfun(@(t) sprintf('T_q = %d s', t), Tqs, 'UniformOutput', false), 'Location', 'southwest');
title(sprintf('TBD vs RSB (bruit blanc), seuil = %.0f', P.sthr));
saveas(gcf, fullfile(sortie, 'fig_TBD_vs_RSB.png'));

%% 5) TBD en fonction du debit MP3 (Tq = 5 s)  -- necessite ffmpeg
debits = [128 64 32];  TBD_mp3 = zeros(size(debits));
try
    for b = 1:numel(debits)
        R = evaluer_condition(sigBase, sigTest, index, 'mp3', debits(b), 5, P);
        TBD_mp3(b) = R.TBD;
        fprintf('MP3 %3d kbit/s : TBD=%.2f TFD=%.2f\n', debits(b), R.TBD, R.TFD);
    end
    figure; bar(TBD_mp3); set(gca, 'XTickLabel', debits); ylim([0 1.05]); grid on;
    xlabel('debit MP3 (kbit/s)'); ylabel('TBD'); title('TBD vs debit MP3 (T_q = 5 s)');
    saveas(gcf, fullfile(sortie, 'fig_TBD_vs_MP3.png'));
catch err
    warning('Partie MP3 ignoree : %s', err.message);
end

%% 6) Courbe TBD en fonction de TFD en balayant le seuil, histogrammes des scores
%    (condition difficile : RSB = 0 dB, Tq = 5 s)
P0 = P; P0.sthr = 0;
Rd = evaluer_condition(sigBase, sigTest, index, 'bruit', 0, 5, P0);
seuils = unique([0:2:100, 150, 200, 300]);
tbd = arrayfun(@(s) mean(Rd.idPos == (1:100)' & Rd.scorePos >= s), seuils);
tfd = arrayfun(@(s) mean(Rd.scoreNeg >= s), seuils);
figure; plot(tfd, tbd, '-o'); grid on; xlabel('TFD'); ylabel('TBD');
title('TBD en fonction de TFD (balayage du seuil, RSB = 0 dB, T_q = 5 s)');
saveas(gcf, fullfile(sortie, 'fig_ROC.png'));

figure; edges = logspace(0, 3, 40);
histogram(max(Rd.scorePos,1), edges); hold on; histogram(max(Rd.scoreNeg,1), edges);
set(gca, 'XScale', 'log'); plot([P.sthr P.sthr], ylim, 'k--'); grid on;
xlabel('score s_c (echelle log)'); ylabel('nombre de requetes');
legend('positives', 'negatives'); title('Scores : RSB = 0 dB, T_q = 5 s');
saveas(gcf, fullfile(sortie, 'fig_histogrammes_scores.png'));

%% 6b) TBD par genre musical (question 6) : RSB = 0 dB, Tq = 5 s, 5 tirages par morceau
try
    L = readtable('../liste_morceaux.csv', 'TextType', 'string');
    genres = strings(numel(nomsBase), 1);
    for i = 1:numel(nomsBase)
        genres(i) = L.genre(find(L.fichier == string(nomsBase{i}), 1));
    end
    nRep = 5;  nB = numel(nomsBase);
    okG = zeros(nB, 1);  scG = zeros(nB, nRep);
    for r = 1:nRep
        Rg = evaluer_condition(sigBase, {}, index, 'bruit', 0, 5, P);
        okG = okG + Rg.okPos;  scG(:, r) = Rg.scorePos;
    end
    okG = okG / nRep;                                  % taux de reussite de chaque morceau
    liste = unique(genres);
    tbdG = zeros(numel(liste), 1);  medG = tbdG;
    fprintf('\nTBD par genre (bruit 0 dB, Tq = 5 s) :\n');
    for j = 1:numel(liste)
        sel = genres == liste(j);
        tbdG(j) = mean(okG(sel));  medG(j) = median(scG(sel, :), 'all');
        fprintf('  %-12s TBD = %.2f  score median = %5.1f  (%d morceaux)\n', ...
                liste(j), tbdG(j), medG(j), sum(sel));
    end
    figure; bar(tbdG); set(gca, 'XTickLabel', cellstr(liste)); ylim([0 1.05]); grid on;
    ylabel('TBD'); title('TBD par genre (RSB = 0 dB, T_q = 5 s)');
    saveas(gcf, fullfile(sortie, 'fig_TBD_par_genre.png'));
    fid = fopen(fullfile(sortie, 'tableau_genres.csv'), 'w');
    fprintf(fid, 'genre;TBD;score_median\n');
    for j = 1:numel(liste)
        fprintf(fid, '%s;%.2f;%.1f\n', liste(j), tbdG(j), medG(j));
    end
    fclose(fid);
    % morceaux les moins bien reconnus (pour l'analyse des echecs)
    [~, ordre] = sort(okG);
    fprintf('Morceaux les plus difficiles :\n');
    for i = ordre(1:5)'
        fprintf('  %s (%s) : reussite %.2f\n', nomsBase{i}, genres(i), okG(i));
    end
catch err
    warning('Analyse par genre ignoree : %s', err.message);
end

%% 7) Autres degradations (Tq = 5 s)
bruitRef = vertcat(sigNeg{1:6});                      % "brouhaha" = melange de morceaux absents
cond = {'passebande',0; 'reverb',0.3; 'reverb',1; 'brouhaha',10; 'brouhaha',5; 'brouhaha',0};
tableau = zeros(size(cond,1), 2);
fid = fopen(fullfile(sortie, 'tableau_degradations.csv'), 'w');
fprintf(fid, 'degradation;param;TBD;TFD\n');
for c = 1:size(cond,1)
    R = evaluer_condition(sigBase, sigTest, index, cond{c,1}, cond{c,2}, 5, P, bruitRef);
    tableau(c,:) = [R.TBD, R.TFD];
    fprintf('%-10s param=%.1f : TBD=%.2f TFD=%.2f\n', cond{c,1}, cond{c,2}, R.TBD, R.TFD);
    fprintf(fid, '%s;%.1f;%.2f;%.2f\n', cond{c,1}, cond{c,2}, R.TBD, R.TFD);
end
fclose(fid);

%% 8) Temps de requete et taille de l'index selon le nombre de morceaux
tailles = [10 25 50 100];  tReq = zeros(size(tailles));  mo = zeros(size(tailles));
for t = 1:numel(tailles)
    idx = construire_index(sigBase(1:tailles(t)), nomsBase(1:tailles(t)), P);
    w = whos('idx'); mo(t) = w.bytes/1e6;
    q = extraire_requete(sigBase{1}, 5, P);
    tic; for r = 1:20, identifier(empreinte_signal(q, P), idx, P); end
    tReq(t) = toc/20;
end
figure;
subplot(211), plot(tailles, tReq*1000, '-o'); grid on;
ylabel('temps de requete (ms)'); title('Cout en fonction du nombre de morceaux indexes');
subplot(212), plot(tailles, mo, '-s'); grid on;
ylabel('taille de l''index (Mo)'); xlabel('nombre de morceaux indexes');
saveas(gcf, fullfile(sortie, 'fig_temps_taille.png'));

save(fullfile(sortie, 'resultats.mat'), 'P', 'TBD_rsb', 'TFD_rsb', 'RSB', 'Tqs', ...
     'TBD_mp3', 'debits', 'tableau', 'tailles', 'tReq', 'mo', 'tIndex');
disp('Evaluation terminee. Figures et tableaux dans ../resultats');
