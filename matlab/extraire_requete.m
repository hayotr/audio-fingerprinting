function [q, t0] = extraire_requete(x, Tq, P)
% EXTRAIRE_REQUETE  Extrait de Tq secondes pris a un instant aleatoire.
%   [q, t0] = extraire_requete(x, Tq, P)   (t0 en secondes)
% Le debut est tire a l'echantillon pres (pas multiple de H) : c'est le cas
% reel, et il teste la tolerance sur delta.

n = round(Tq * P.Fe);
if numel(x) <= n
    error('extraire_requete : morceau plus court que la requete.');
end
debut = randi(numel(x) - n);
q  = x(debut : debut + n - 1);
t0 = (debut - 1) / P.Fe;
end
