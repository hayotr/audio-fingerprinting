function R = evaluer_condition(sigPos, sigNeg, index, type, param, Tq, P, bruitRef)
% EVALUER_CONDITION  Lance toutes les requetes pour UNE condition de degradation.
%   R = evaluer_condition(sigPos, sigNeg, index, type, param, Tq, P, bruitRef)
%
%   sigPos : cellule des morceaux de la base (le morceau i a l'identifiant i)
%   sigNeg : cellule de morceaux ABSENTS de la base
%   R.scorePos, R.scoreNeg : meilleur score de chaque requete
%   R.okPos   : bon morceau identifie (id correct ET score >= P.sthr)
%   R.confPos : mauvais morceau annonce (confusion)
%   R.fauxNeg : requete negative pour laquelle le systeme annonce un morceau
%   R.TBD, R.TFD : taux de bonne et de fausse detection

if nargin < 8, bruitRef = []; end

nP = numel(sigPos);  nN = numel(sigNeg);
R.scorePos = zeros(nP,1); R.idPos = zeros(nP,1);
R.scoreNeg = zeros(nN,1);

for i = 1:nP
    q = extraire_requete(sigPos{i}, Tq, P);
    q = degrader(q, type, param, P, bruitRef);
    res = identifier(empreinte_signal(q, P), index, P);
    R.scorePos(i) = res.score;
    R.idPos(i)    = res.id;
end
for i = 1:nN
    q = extraire_requete(sigNeg{i}, Tq, P);
    q = degrader(q, type, param, P, bruitRef);
    res = identifier(empreinte_signal(q, P), index, P);
    R.scoreNeg(i) = res.score;
end

R.okPos   = (R.idPos == (1:nP)') & (R.scorePos >= P.sthr);
R.confPos = (R.idPos ~= (1:nP)') & (R.scorePos >= P.sthr);
R.fauxNeg = R.scoreNeg >= P.sthr;
R.TBD = mean(R.okPos);
R.TFD = mean(R.fauxNeg);
R.TConf = mean(R.confPos);
end
