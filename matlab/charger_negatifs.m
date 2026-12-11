function sigNeg = charger_negatifs(P)
% CHARGER_NEGATIFS  Morceaux ABSENTS de la base (dossier ../negatifs), prets a l'emploi.
%   sigNeg = charger_negatifs(P)
% Utilise le cache ../resultats/signaux.mat (cree par main_eval) s'il existe,
% sinon lit directement les 100 premiers fichiers de ../negatifs (quelques minutes).
% Meme ordre que main_eval, pour retrouver le meme partage calibration/test.
cache = fullfile('..', 'resultats', 'signaux.mat');
if exist(cache, 'file') == 2
    S = load(cache, 'sigNeg');
    sigNeg = cellfun(@double, S.sigNeg, 'UniformOutput', false);
else
    f = lister_audio('../negatifs');
    assert(numel(f) >= 50, 'Il faut au moins 50 morceaux dans ../negatifs.');
    f = f(1:min(100, numel(f)));
    sigNeg = cell(numel(f), 1);
    for i = 1:numel(f)
        sigNeg{i} = pretraitement(fullfile('../negatifs', f(i).name), P);
        fprintf('lecture des negatifs %3d/%d\r', i, numel(f));
    end
    fprintf('\n');
end
end
