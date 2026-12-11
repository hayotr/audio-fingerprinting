% EXP_QUESTIONS  Experiences pour les questions 2, 3 et 4 du sujet.
% Utilise les morceaux de ../base. Lancer section par section (Ctrl+Entree).
clear; close all; clc;
rng(1);
P = params();
f = lister_audio('../base');  nUtiles = min(100, numel(f));
sig = cell(nUtiles,1);  noms = cell(nUtiles,1);
for i = 1:nUtiles
    sig{i} = pretraitement(fullfile('../base', f(i).name), P);
    noms{i} = f(i).name;
end
sortie = '../resultats'; if ~exist(sortie, 'dir'), mkdir(sortie); end

%% ---- Question 2 : tableau Tw, Df, trames/s pour differents N
Ns = [256 512 1024 2048];
fprintf('\n  N     Tw (ms)   Df (Hz)   trames/s (H = N/2)\n');
for N = Ns
    Tw = N / P.Fe;  Df = 1.30 * P.Fe / N;  tps = P.Fe / (N/2);
    fprintf('%5d   %6.0f    %6.1f    %6.2f\n', N, Tw*1000, Df, tps);
end

%% ---- Question 2 (suite) : verification de la propriete (2)
% y = filtre passe-bande de x  ->  S_y,dB - S_x,dB ne depend que de k
x = sig{1};
[bf, af] = butter(4, [300 3400] / (P.Fe/2), 'bandpass');
y = filter(bf, af, x);
Dx = calcul_spectrogramme(x, P);  Dy = calcul_spectrogramme(y, P);
D = Dy - Dx;                                    % K x M
fk = (0:P.K-1) * P.Fe / P.Nfft;
figure; hold on;
for m = round(linspace(20, size(D,2)-20, 8))
    plot(fk, D(:,m));
end
xlim([200 3500]); grid on; xlabel('frequence (Hz)'); ylabel('S_{y,dB} - S_{x,dB} (dB)');
title('Propriete (2) : 8 trames differentes -> meme courbe g(k) ?');
saveas(gcf, fullfile(sortie, 'fig_Q2_propriete2.png'));
% ecart-type de D sur le temps, seulement aux bins ou x a de l'energie
bonsBins = fk > 400 & fk < 3000;
fprintf('ecart-type moyen (sur le temps) de D entre 400 et 3000 Hz : %.1f dB\n', ...
        mean(std(D(bonsBins, :), 0, 2)));

%% ---- Question 3 : taille du voisinage, densite rho, survie p (bruit 10 dB)
% On enleve le plafond de densite pour voir la densite "naturelle" du voisinage.
voisinages = [1 1; 2 2; 3 3; 3 5; 5 5; 8 8; 12 12];       % [dm dk]
Pq3 = P;  Pq3.rho = 1e4;
rho = zeros(size(voisinages,1),1);  p = rho;
for v = 1:size(voisinages,1)
    Pq3.dm = voisinages(v,1);  Pq3.dk = voisinages(v,2);
    nbp = 0; dureeTot = 0; ps = zeros(5,1);
    for i = 1:5
        x = sig{i}(1:10*P.Fe);                              % 10 s
        yb = degrader(x, 'bruit', 10, P);
        nbp = nbp + size(detecter_pics(calcul_spectrogramme(x, Pq3), Pq3), 1);
        dureeTot = dureeTot + 10;
        ps(i) = mesurer_p(x, yb, Pq3);
    end
    rho(v) = nbp / dureeTot;  p(v) = mean(ps);
    fprintf('voisinage dm=%2d dk=%2d : rho = %5.1f pics/s, p = %.2f, rho*p^2 = %5.1f\n', ...
            Pq3.dm, Pq3.dk, rho(v), p(v), rho(v)*p(v)^2);
end
figure; subplot(1,2,1); plot(rho, p, '-o'); grid on; xlabel('\rho (pics/s)'); ylabel('p');
subplot(1,2,2); plot(rho, rho.*p.^2, '-o'); grid on; xlabel('\rho (pics/s)'); ylabel('\rho p^2');
saveas(gcf, fullfile(sortie, 'fig_Q3_rho_p.png'));

%% ---- Question 4 : mesure de p pour deux degradations (bruit 10 dB, MP3 64 kbit/s)
x = sig{1}(1:10*P.Fe);
p_bruit = mesurer_p(x, degrader(x, 'bruit', 10, P), P);
try
    p_mp3 = mesurer_p(x, degrader(x, 'mp3', 64, P), P);
catch err
    p_mp3 = NaN; warning('MP3 ignore : %s', err.message);
end
fprintf('p (bruit 10 dB) = %.2f ; p (MP3 64k) = %.2f\n', p_bruit, p_mp3);
% Tableau du sujet, a refaire avec vos valeurs : 8 s, rho mesure, F, p
Tq = 8; rhoM = 30; F = P.F;
fprintf('1 pic : %d cles, %.2f retrouvees -> %.0f correctes\n', Tq*rhoM, p_bruit, Tq*rhoM*p_bruit);
fprintf('1 paire : %d cles, %.2f retrouvees -> %.0f correctes\n', Tq*rhoM*F, p_bruit^2, Tq*rhoM*F*p_bruit^2);

%% ---- Question 4 (suite) : influence de gamma_f
gammas = [1 2 4 8];
Tq = 5;  RSBtest = 0;
fprintf('\ngamma   M          parasites attendus   TBD (RSB=0 dB)\n');
for g = gammas
    Pg = P;  Pg.gammaF = g;
    Pg.Nf = ceil(Pg.K / g);  Pg.M = Pg.Nf^2 * Pg.Nt;
    idx = construire_index(sig, noms, Pg);
    Nu = size(idx.table, 1);
    nq = Tq * P.rho * P.F;                           % ordre de grandeur du nb de cles de la requete
    parasites = nq * Nu / Pg.M;
    Pg.sthr = 0;
    R = evaluer_condition(sig, {}, idx, 'bruit', RSBtest, Tq, Pg);
    % TBD avec seuil proportionnel : on compte "bon morceau avec score > 3 fois le 2e"
    fprintf('%3d   %9.0f   %12.1f          %.2f (bon morceau en tete)\n', ...
            g, Pg.M, parasites, mean(R.idPos == (1:numel(sig))'));
end
