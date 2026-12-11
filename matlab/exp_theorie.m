% EXP_THEORIE  Confrontation theorie / mesure (diapositive 13 et plan du rapport).
%  - p (proportion de pics qui survivent) en fonction du RSB
%  - score du bon morceau : mesure, et prediction  s = F * rho * Tq * p^2
%  - RSB a partir duquel la theorie prevoit l'echec (score < seuil)
% Utilise la base ../base et le seuil calibre par main_eval. Duree : quelques minutes.
clear; close all; clc;
rng(1);
P = params();
[index, sig, noms, P] = charger_index(P);
sortie = '../resultats'; if ~exist(sortie, 'dir'), mkdir(sortie); end

RSB = [20 15 10 5 0 -5 -10 -15 -20];
Tqs = [3 5 10];
morceaux = round(linspace(1, numel(sig), min(40, numel(sig))));   % 40 morceaux repartis dans la base
pMed = zeros(numel(Tqs), numel(RSB));   scMes = pMed;   scTh = pMed;

for a = 1:numel(Tqs)
    Tq = Tqs(a);
    for b = 1:numel(RSB)
        p = zeros(numel(morceaux), 1);  rho = p;  sc = p;
        for j = 1:numel(morceaux)
            i = morceaux(j);
            q = extraire_requete(sig{i}, Tq, P);
            y = degrader(q, 'bruit', RSB(b), P);
            p(j)   = mesurer_p(q, y, P);
            rho(j) = size(detecter_pics(calcul_spectrogramme(q, P), P), 1) / Tq;
            res = identifier(empreinte_signal(y, P), index, P);
            sc(j) = score_morceau(res.matches, i);     % score du BON morceau
        end
        pMed(a,b)  = median(p);
        scMes(a,b) = median(sc);
        scTh(a,b)  = P.F * median(rho) * Tq * median(p)^2;
        fprintf('Tq=%2d s RSB=%3d dB : p = %.2f   score mesure = %6.1f   score theorique = %6.1f\n', ...
                Tq, RSB(b), pMed(a,b), scMes(a,b), scTh(a,b));
    end
end

% RSB limite : premier RSB (en descendant) ou le score passe sous le seuil
fprintf('\nSeuil de decision = %.1f\n', P.sthr);
for a = 1:numel(Tqs)
    bm = find(scMes(a,:) < P.sthr, 1);  bt = find(scTh(a,:) < P.sthr, 1);
    fprintf('Tq = %2d s : echec mesure a partir de %s, echec predit a partir de %s\n', Tqs(a), ...
            texteRSB(RSB, bm), texteRSB(RSB, bt));
end

% ---- figure 1 : p en fonction du RSB
figure; plot(RSB, mean(pMed, 1), '-o', 'LineWidth', 1.5); set(gca, 'XDir', 'reverse'); grid on;
ylim([0 1]); xlabel('RSB (dB)'); ylabel('p (pics qui survivent)');
title('Proportion de pics qui survivent au bruit blanc');
saveas(gcf, fullfile(sortie, 'fig_theorie_p_vs_RSB.png'));

% ---- figure 2 : score mesure (traits pleins) et predit (pointilles)
figure; hold on; couleurs = lines(numel(Tqs));
for a = 1:numel(Tqs)
    semilogy(RSB, max(scMes(a,:), 1), '-o', 'Color', couleurs(a,:), 'LineWidth', 1.5, ...
             'DisplayName', sprintf('mesure, T_q = %d s', Tqs(a)));
    semilogy(RSB, max(scTh(a,:), 1), '--', 'Color', couleurs(a,:), 'LineWidth', 1.2, ...
             'DisplayName', sprintf('F\\rho T_q p^2, T_q = %d s', Tqs(a)));
end
semilogy(RSB([1 end]), [P.sthr P.sthr], 'k:', 'LineWidth', 1.5, 'DisplayName', 's_{thr}');
set(gca, 'XDir', 'reverse', 'YScale', 'log'); grid on;
xlabel('RSB (dB)'); ylabel('score du bon morceau'); legend('Location', 'southwest');
title('Score du bon morceau : mesure contre theorie');
saveas(gcf, fullfile(sortie, 'fig_theorie_score_vs_RSB.png'));

% ---- tableau
fid = fopen(fullfile(sortie, 'tableau_theorie.csv'), 'w');
fprintf(fid, 'Tq;RSB;p;score_mesure;score_theorique\n');
for a = 1:numel(Tqs)
    for b = 1:numel(RSB)
        fprintf(fid, '%d;%d;%.2f;%.1f;%.1f\n', Tqs(a), RSB(b), pMed(a,b), scMes(a,b), scTh(a,b));
    end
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

function t = texteRSB(RSB, k)
if isempty(k), t = 'jamais (dans la plage testee)'; else, t = sprintf('%d dB', RSB(k)); end
end
