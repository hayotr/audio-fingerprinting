function emp = calcul_empreintes(pics, P)
% CALCUL_EMPREINTES  Paires (ancre, cible) -> cles de hachage.
%   emp = calcul_empreintes(pics, P)  ->  matrice [cle  m1]
%
% Pour chaque ancre (m1,k1), on prend les F premiers pics (m2,k2) de la zone cible :
%     dmMin <= m2-m1 <= dmMax     et     |k2-k1| <= dkMax
% La cle ne contient QUE (classe(k1), classe(k2), m2-m1) : l'instant absolu m1
% est range a part (c'est la 2e colonne), c'est ce qui rend la cle
% insensible a l'endroit ou l'extrait a ete capte.

m = pics(:,1);
k = pics(:,2);
n = size(pics, 1);

emp = zeros(n * P.F, 2);
c = 0;
for i = 1:n
    nbCibles = 0;
    j = i + 1;
    % pics tries par m : on s'arrete des qu'on depasse la zone cible en temps
    while j <= n && (m(j) - m(i)) <= P.dmMax && nbCibles < P.F
        dm = m(j) - m(i);
        if dm >= P.dmMin && abs(k(j) - k(i)) <= P.dkMax
            c = c + 1;
            emp(c, :) = [fabriquer_cle(k(i), k(j), dm, P), m(i)];
            nbCibles = nbCibles + 1;
        end
        j = j + 1;
    end
end
emp = emp(1:c, :);
end


function u = fabriquer_cle(k1, k2, dm, P)
% Transforme le triplet (classe(k1), classe(k2), dm) en un entier unique >= 1.
q1 = floor((k1 - 1) / P.gammaF);       % classes de 0 a Nf-1
q2 = floor((k2 - 1) / P.gammaF);
u  = (q1 * P.Nf + q2) * P.Nt + (dm - P.dmMin) + 1;
end
