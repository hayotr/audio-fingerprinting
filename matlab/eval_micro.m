% EVAL_MICRO  TBD pour la ligne "enregistrement au micro, 2 distances" du sujet.
%
% Protocole : on joue des morceaux de la base sur un haut-parleur (ou le PC), on
% les enregistre avec un micro (telephone, PC...) a deux distances, puis on lance ce
% script. Les enregistrements se rangent ainsi :
%     ../micro/distance_1/   (ex. 0,5 m)
%     ../micro/distance_2/   (ex. 3 m)
% Chaque fichier porte le NOM DU MORCEAU DE LA BASE qu'il enregistre
% (ex. 000123.wav pour base/000123.mp3). Une dizaine de morceaux par distance,
% 8 a 10 s par enregistrement.
clear; close all; clc;
P = params();
[index, ~, ~, P] = charger_index(P);
racine = '../micro';
d = dir(racine);  d = d([d.isdir] & ~startsWith({d.name}, '.'));
assert(~isempty(d), 'Creez ../micro/distance_1 et ../micro/distance_2 (voir le commentaire en tete).');

fid = fopen('../resultats/tableau_micro.csv', 'w');
fprintf(fid, 'dossier;fichier;identifie;bon;score\n');
for k = 1:numel(d)
    f = lister_audio(fullfile(racine, d(k).name));
    ok = 0;
    for i = 1:numel(f)
        y = pretraitement(fullfile(racine, d(k).name, f(i).name), P);
        res = identifier(empreinte_signal(y, P), index, P);
        [~, nom] = fileparts(f(i).name);
        [~, attendu] = fileparts(index.noms{max(res.id, 1)});
        bon = res.identifie && strcmp(nom, attendu);
        ok = ok + bon;
        fprintf('%s / %-14s -> %-14s score %4d  %s\n', d(k).name, f(i).name, res.nom, res.score, ...
                ternaire(bon, 'OK', 'rate'));
        fprintf(fid, '%s;%s;%d;%d;%d\n', d(k).name, f(i).name, res.identifie, bon, res.score);
    end
    fprintf('==> %s : TBD = %d/%d = %.2f\n\n', d(k).name, ok, numel(f), ok / max(numel(f), 1));
end
fclose(fid);

function s = ternaire(c, a, b)
if c, s = a; else, s = b; end
end
