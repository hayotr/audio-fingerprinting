function [sthr, info] = calibrer_seuil(scoresNeg)
% CALIBRER_SEUIL  Fixe sthr a partir des scores de requetes NEGATIVES.
%   [sthr, info] = calibrer_seuil(scoresNeg)
%
% Deux idees, on garde la plus prudente :
%  - max   : juste au-dessus du plus grand score d'un faux positif observe ;
%  - gauss : les scores des negatifs sont a peu pres log-normaux, donc on
%            prend exp(mu + 3 sigma) sur log(score) (moins sensible a un
%            seul exemple extreme).
s = max(scoresNeg(:), 1);                 % log(0) interdit
mu = mean(log(s)); sg = std(log(s));
info.seuil_max   = max(s) + 1;
info.seuil_gauss = exp(mu + 3*sg);
sthr = max(info.seuil_max, info.seuil_gauss);
end
