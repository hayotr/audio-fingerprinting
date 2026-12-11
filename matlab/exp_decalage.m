% EXP_DECALAGE  Pourquoi le score mesure est plus petit que F*rho*Tq*p^2 ?
%
% Hypothese (propriete (1) du sujet) : le spectrogramme n'est translate que
% si le decalage de l'extrait est un MULTIPLE ENTIER de H. Sinon les trames
% d'analyse de la requete ne coincident plus avec celles de la reference, et
% certains pics migrent d'une trame : des cles sont perdues.
%
% Test : on prend des extraits de Tq = 5 s dont le debut est decale de
% 0, H/4, H/2 et 3H/4 par rapport a la grille d'analyse, sans bruit puis avec
% bruit a 10 dB, et on mesure le score du BON morceau.
% Prerequis : avoir lance main_eval (cache + seuil). Duree : 2 a 3 minutes.
% Resultats : ../resultats/fig_decalage.png et tableau_decalage.csv
clear; close all; clc;
rng(3);
P = params();
[index, sig, noms, P] = charger_index(P);
sortie = '../resultats'; if ~exist(sortie, 'dir'), mkdir(sortie); end

Tq   = 5;  n = round(Tq * P.Fe);
morceaux = round(linspace(1, numel(sig), min(40, numel(sig))));   % 40 morceaux repartis
decal = [0 1/4 1/2 3/4];            % decalage de l'extrait, en fraction de H
RSBs  = [Inf 10];                   % Inf = pas de bruit
sc   = zeros(numel(morceaux), numel(decal), numel(RSBs));   % score du bon morceau
ncle = zeros(numel(morceaux), numel(decal));                % nombre de cles de la requete

for j = 1:numel(morceaux)
    i = morceaux(j);  x = sig{i};
    mmax = floor((numel(x) - n - P.H) / P.H);               % debut = m0*H + decalage
    m0 = randi(mmax);
    for d = 1:numel(decal)
        debut = m0 * P.H + round(decal(d) * P.H) + 1;
        q = x(debut : debut + n - 1);
        for r = 1:numel(RSBs)
            if isinf(RSBs(r)), y = q; else, y = degrader(q, 'bruit', RSBs(r), P); end
            emp = empreinte_signal(y, P);
            res = identifier(emp, index, P);
            sc(j, d, r) = score_morceau(res.matches, i);
            if r == 1, ncle(j, d) = size(emp, 1); end
        end
    end
    fprintf('morceau %2d/%d\r', j, numel(morceaux));
end

% ---- resultats : score median et part des cles qui votent pour le bon delta
fprintf('\n\nTq = %d s, seuil = %.1f\n', Tq, P.sthr);
fprintf('decalage   score median (sans bruit)   cles retrouvees   score median (10 dB)\n');
med0  = squeeze(median(sc(:, :, 1), 1));
med10 = squeeze(median(sc(:, :, 2), 1));
frac  = median(sc(:, :, 1) ./ max(ncle, 1), 1);
for d = 1:numel(decal)
    fprintf('  %4.2f H        %8.1f                 %5.1f %%             %8.1f\n', ...
            decal(d), med0(d), 100 * frac(d), med10(d));
end
fprintf('Moyenne sur un decalage aleatoire (0 a H) ~ moyenne de ces lignes.\n');

% ---- figure
figure; hold on;
semilogy(decal, max(med0, 1),  '-o', 'LineWidth', 1.5, 'DisplayName', 'sans bruit');
semilogy(decal, max(med10, 1), '-s', 'LineWidth', 1.5, 'DisplayName', 'bruit 10 dB');
semilogy(decal([1 end]), [P.sthr P.sthr], 'k:', 'LineWidth', 1.5, 'DisplayName', 's_{thr}');
set(gca, 'YScale', 'log'); grid on; legend('Location', 'southwest');
xlabel('decalage de l''extrait (fraction de H)'); ylabel('score median du bon morceau');
title(sprintf('Effet du decalage par rapport a la grille d''analyse (T_q = %d s)', Tq));
saveas(gcf, fullfile(sortie, 'fig_decalage.png'));

fid = fopen(fullfile(sortie, 'tableau_decalage.csv'), 'w');
fprintf(fid, 'decalage_en_H;score_sans_bruit;cles_retrouvees_pct;score_bruit10dB\n');
for d = 1:numel(decal)
    fprintf(fid, '%.2f;%.1f;%.1f;%.1f\n', decal(d), med0(d), 100 * frac(d), med10(d));
end
fclose(fid);

function s = score_morceau(M, i)
% Score d'un morceau donne : hauteur du pic de l'histogramme des delta
% (cases voisines cumulees, comme dans identifier.m).
d = M(M(:,1) == i, 2);
if isempty(d), s = 0; return; end
h = histcounts(d, (min(d)-1.5) : (max(d)+1.5));
s = max(h + [0 h(1:end-1)] + [h(2:end) 0]);
end
