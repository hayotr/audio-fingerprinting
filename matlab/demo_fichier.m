% DEMO_FICHIER  Controles visuels demandes par le sujet :
%  - carte de constellation superposee au spectrogramme
%  - histogramme des delta (pic net pour le bon morceau, dispersion pour un autre)
clear; close all; clc;
P = params();

% --- on indexe les 20 premiers morceaux de ../base (rapide)
f = lister_audio('../base');  f = f(1:min(20, numel(f)));
sig = cell(numel(f),1); noms = cell(numel(f),1);
for i = 1:numel(f)
    sig{i} = pretraitement(fullfile('../base', f(i).name), P);
    noms{i} = f(i).name;
end
index = construire_index(sig, noms, P);

% --- requete : 5 s d'un morceau tire au hasard, bruit a 5 dB
i0 = randi(numel(sig));
[q, t0] = extraire_requete(sig{i0}, 5, P);
y = degrader(q, 'bruit', 5, P);
[emp, pics, SdB] = empreinte_signal(y, P);
res = identifier(emp, index, P);

fprintf('Morceau reel   : %s (extrait pris a %.1f s)\n', noms{i0}, t0);
fprintf('Morceau trouve : %s  | score %d | position estimee %.1f s | 2e score %d\n', ...
        res.nom, res.score, res.delta / P.fps, res.second);

% --- figure 1 : constellation superposee au spectrogramme
t = (0:size(SdB,2)-1) / P.fps;  fk = (0:P.K-1) * P.Fe / P.Nfft;
figure;
imagesc(t, fk, SdB); axis xy; colormap(gray); hold on;
plot((pics(:,1)-1)/P.fps, (pics(:,2)-1)*P.Fe/P.Nfft, 'r.', 'MarkerSize', 12);
ylim([0 4000]); xlabel('temps (s)'); ylabel('frequence (Hz)');
title(sprintf('spectrogramme + constellation : %d pics (%.0f /s)', size(pics,1), size(pics,1)/5));

% --- figure 2 : histogramme des delta, bon morceau vs un mauvais morceau
M = res.matches;
autre = mod(res.id, numel(sig)) + 1;
figure('Position', [100 100 1000 350]);
subplot(1,2,1); histogram(M(M(:,1) == res.id, 2), 'BinWidth', 1); title('delta - morceau trouve');
xlabel('\delta (trames)'); ylabel('appariements');
subplot(1,2,2); histogram(M(M(:,1) == autre, 2), 'BinWidth', 1); title('delta - autre morceau');
xlabel('\delta (trames)');
