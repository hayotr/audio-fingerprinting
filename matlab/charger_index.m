function [index, sig, noms, P] = charger_index(P)
% CHARGER_INDEX  Prepare l'index de la base pour identifier un enregistrement.
%   [index, sig, noms, P] = charger_index(P)
%
% - lit les morceaux de ../base (ou le cache ../resultats/signaux.mat laisse
%   par main_eval, plus rapide) ;
% - reprend le seuil calibre par main_eval (../resultats/resultats.mat) s'il existe,
%   sinon garde P.sthr de params.m ;
% - construit l'index inverse.
cache = fullfile('..', 'resultats', 'signaux.mat');
if exist(cache, 'file')
    S = load(cache, 'sigBase', 'nomsBase');
    sig  = cellfun(@double, S.sigBase, 'UniformOutput', false);
    noms = S.nomsBase;
else
    f = lister_audio('../base');
    sig = cell(numel(f), 1);  noms = cell(numel(f), 1);
    for i = 1:numel(f)
        sig{i}  = pretraitement(fullfile('../base', f(i).name), P);
        noms{i} = f(i).name;
        fprintf('lecture de la base %3d/%d\r', i, numel(f));
    end
end
res = fullfile('..', 'resultats', 'resultats.mat');
if exist(res, 'file')
    R = load(res, 'P');
    P.sthr = R.P.sthr;
end
index = construire_index(sig, noms, P);
fprintf('Index pret : %d morceaux, seuil = %.1f\n', numel(sig), P.sthr);
end
