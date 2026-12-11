function res = identifier(emp, index, P)
% IDENTIFIER  Alignement temporel + decision.
%   res = identifier(emp, index, P)    (emp = empreintes de la requete)
%
% 1) Pour chaque cle de la requete, on recupere TOUTES les entrees de l'index
%    (morceau, instant m_r). Chaque appariement donne un decalage
%    delta = m_r - m_q.
% 2) Pour chaque morceau candidat, on fait l'histogramme des delta.
%    Bon morceau : les delta se concentrent dans une case. Mauvais morceau :
%    ils sont disperses.
% 3) Score d'un morceau = hauteur du pic de l'histogramme (en cumulant
%    delta-1, delta, delta+1, car si le decalage n'est pas un multiple de H
%    les pics migrent d'une trame).
% 4) On repond le morceau de score maximal si score >= P.sthr, sinon 'inconnu'.
%
% res.score      score du meilleur morceau
% res.id         son numero (0 si aucun appariement)
% res.delta      son decalage (en trames) = position de l'extrait
% res.second     meilleur score parmi les AUTRES morceaux
% res.identifie  true si score >= P.sthr
% res.nom        nom du morceau ou 'inconnu'
% res.matches    [id delta] de tous les appariements (pour tracer les histogrammes)

res.score = 0; res.id = 0; res.delta = 0; res.second = 0;
res.identifie = false; res.nom = 'inconnu'; res.matches = zeros(0,2);
if isempty(emp), return; end

%% 1) Cles de la requete presentes dans l'index
[trouve, pos] = ismember(emp(:,1), index.ucles);    % pos = numero de la cle dans index.ucles
eq  = emp(trouve, :);                               % [cle m_q] des cles trouvees
pos = pos(trouve);
if isempty(pos), return; end

%% 2) Tous les appariements (id, delta)
nbTotal = sum(index.fin(pos) - index.debut(pos) + 1);
id    = zeros(nbTotal, 1);
delta = zeros(nbTotal, 1);
p = 0;
for i = 1:numel(pos)
    lignes = index.debut(pos(i)) : index.fin(pos(i));   % toutes les entrees de cette cle
    n = numel(lignes);
    id(p+1:p+n)    = index.table(lignes, 2);            % morceau
    delta(p+1:p+n) = index.table(lignes, 3) - eq(i, 2); % m_r - m_q
    p = p + n;
end
res.matches = [id, delta];

%% 3) Histogramme des delta pour chaque morceau candidat
candidats = unique(id);
scores = zeros(numel(candidats), 1);
deltas = zeros(numel(candidats), 1);
for c = 1:numel(candidats)
    d = delta(id == candidats(c));
    bords = (min(d)-1.5) : (max(d)+1.5);            % une case par valeur entiere de delta
    h = histcounts(d, bords);
    % tolerance : on ajoute les cases voisines (delta-1 et delta+1)
    hLisse = h + [0 h(1:end-1)] + [h(2:end) 0];
    [scores(c), imax] = max(hLisse);
    deltas(c) = min(d) - 1 + (imax - 1);             % valeur de delta de la case maximale
end

%% 4) Decision
[s, cbest] = max(scores);
res.score = s;
res.id    = candidats(cbest);
res.delta = deltas(cbest);
autres = scores; autres(cbest) = [];
if ~isempty(autres), res.second = max(autres); end

if s >= P.sthr
    res.identifie = true;
    res.nom = index.noms{res.id};
end
end
