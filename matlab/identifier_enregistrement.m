function res = identifier_enregistrement(fichier, Tq)
% IDENTIFIER_ENREGISTREMENT  Identifie un enregistrement (demo en salle).
%   identifier_enregistrement                 enregistre Tq = 8 s au micro, puis identifie
%   identifier_enregistrement('prise.wav')    identifie un fichier deja enregistre
%   identifier_enregistrement([], 5)          enregistre 5 s
%
% Affiche le morceau trouve, le spectrogramme avec la constellation et
% l'histogramme des delta du morceau trouve.
P = params();
if nargin < 2, Tq = 8; end
[index, ~, ~, P] = charger_index(P);

if nargin < 1 || isempty(fichier)
    fs0 = 44100;
    rec = audiorecorder(fs0, 16, 1);
    input('Lancez la musique, puis appuyez sur Entree pour enregistrer... ');
    fprintf('Enregistrement (%d s)...\n', Tq);
    recordblocking(rec, Tq);
    y = resample(double(getaudiodata(rec)), P.Fe, fs0);
else
    y = pretraitement(fichier, P);
end

[emp, pics, SdB] = empreinte_signal(y, P);
res = identifier(emp, index, P);
if res.identifie
    fprintf('Morceau trouve : %s | score %d (seuil %.1f) | position estimee %.1f s\n', ...
            res.nom, res.score, P.sthr, res.delta / P.fps);
else
    fprintf('Inconnu : meilleur score %d < seuil %.1f\n', res.score, P.sthr);
end

% spectrogramme + constellation
t = (0:size(SdB,2)-1) / P.fps;  fk = (0:P.K-1) * P.Fe / P.Nfft;
figure;
subplot(1,2,1);
imagesc(t, fk, SdB); axis xy; colormap(gray); hold on;
plot((pics(:,1)-1)/P.fps, (pics(:,2)-1)*P.Fe/P.Nfft, 'r.', 'MarkerSize', 10);
ylim([0 4000]); xlabel('temps (s)'); ylabel('frequence (Hz)');
title(sprintf('constellation : %d pics (%.0f /s)', size(pics,1), size(pics,1)/(numel(y)/P.Fe)));
subplot(1,2,2);
if res.id > 0
    M = res.matches;
    histogram(M(M(:,1) == res.id, 2), 'BinWidth', 1);
    xlabel('\delta (trames)'); ylabel('appariements');
    title(sprintf('delta : %s', res.nom), 'Interpreter', 'none');
end
end
