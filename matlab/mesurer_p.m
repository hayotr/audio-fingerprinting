function p = mesurer_p(x, y, P)
% MESURER_P  Proportion de pics de x qui survivent dans y (signal degrade).
%   p = mesurer_p(x, y, P)
% Un pic de x "survit" si y a un pic a +-1 trame et +-1 canal
% (on tolere un petit decalage : fenetres non alignees).

picsX = detecter_pics(calcul_spectrogramme(x, P), P);
picsY = detecter_pics(calcul_spectrogramme(y, P), P);

M = max([picsX(:,1); picsY(:,1)]);
MX = false(P.K, M);  MY = false(P.K, M);
MX(sub2ind(size(MX), picsX(:,2), picsX(:,1))) = true;
MY(sub2ind(size(MY), picsY(:,2), picsY(:,1))) = true;

MYvoisin = conv2(double(MY), ones(3,3), 'same') > 0;   % dilatation 3x3
p = sum(MX(:) & MYvoisin(:)) / sum(MX(:));
end
