function index = construire_index(signaux, noms, P)
% CONSTRUIRE_INDEX  Index inverse sous forme de tableau trie par cle.
%   index = construire_index(signaux, noms, P)
%     signaux : cellule de vecteurs (morceaux deja pretraites a P.Fe)
%     noms    : cellule de chaines (nom de chaque morceau)
%
% index.table  : [cle idMorceau m1], trie par cle
% index.ucles  : cles distinctes (triees)
% index.debut / index.fin : plage de lignes de index.table pour chaque cle
%
% On n'utilise pas containers.Map (trop lent au-dela de quelques dizaines
% de morceaux) : on cherche avec ismember sur les cles distinctes.

nb = numel(signaux);
blocs = cell(nb, 1);
for i = 1:nb
    emp = empreinte_signal(signaux{i}, P);
    blocs{i} = [emp(:,1), i * ones(size(emp,1), 1), emp(:,2)];
end
tout = vertcat(blocs{:});

[~, ordre] = sort(tout(:,1));
tout = tout(ordre, :);

[ucles, debut] = unique(tout(:,1), 'first');
fin = [debut(2:end) - 1; size(tout, 1)];

index.table = tout;
index.ucles = ucles;
index.debut = debut;
index.fin   = fin;
index.noms  = noms;
index.nbMorceaux = nb;
end
