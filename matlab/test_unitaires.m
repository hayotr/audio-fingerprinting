% TEST_UNITAIRES  Verifie chaque brique de la chaine SANS base de donnees,
% sur des morceaux synthetiques. A lancer en premier : tout doit afficher OK.
clear; close all; clc;
P = params();
fprintf('--- Tests unitaires ---\n');

% morceaux de test
x1 = generer_musique_test(1, 30, P);
x2 = generer_musique_test(2, 30, P);
x3 = generer_musique_test(3, 30, P);

% 1) spectrogramme : bonnes dimensions
SdB = calcul_spectrogramme(x1, P);
assert(size(SdB,1) == P.K, 'nombre de canaux incorrect');
fprintf('OK  spectrogramme : %d canaux x %d trames\n', size(SdB,1), size(SdB,2));

% 2) pics : densite proche de rho
pics = detecter_pics(SdB, P);
rho_mes = size(pics,1) / (numel(x1)/P.Fe);
fprintf('    densite mesuree : %.1f pics/s (visee : %d)\n', rho_mes, P.rho);
assert(rho_mes > 0.5*P.rho && rho_mes <= 1.05*P.rho, 'densite de pics hors plage');
fprintf('OK  detection de pics\n');

% 3) invariance au volume : memes pics apres multiplication par 0.1
pics2 = detecter_pics(calcul_spectrogramme(0.1*x1, P), P);
assert(isequal(pics, pics2), 'les pics changent avec le gain !');
fprintf('OK  invariance au gain (pics identiques)\n');

% 4) invariance au decalage : retarder de 20 trames = decaler les pics de 20
dec = 20 * P.H;
y = x1(dec+1:end);
picsY = detecter_pics(calcul_spectrogramme(y, P), P);
commun = intersect(picsY + [20 0], pics, 'rows');
fprintf('    pics du decale retrouves a +20 trames : %d / %d\n', size(commun,1), size(picsY,1));
assert(size(commun,1) > 0.8*size(picsY,1), 'translation non respectee');
fprintf('OK  translation temporelle\n');

% 5) cles : valeurs dans [1, M]
emp = calcul_empreintes(pics, P);
assert(all(emp(:,1) >= 1 & emp(:,1) <= P.M), 'cle hors de [1, M]');
fprintf('OK  %d empreintes (%.1f par pic), cles dans [1, M=%d]\n', ...
        size(emp,1), size(emp,1)/size(pics,1), P.M);

% 6) chaine jouet : 3 morceaux, requete propre de 5 s dans le morceau 2
index = construire_index({x1, x2, x3}, {'morceau1','morceau2','morceau3'}, P);
[q, t0] = extraire_requete(x2, 5, P);
res = identifier(empreinte_signal(q, P), index, P);
fprintf('    requete prise a t0 = %.2f s (trame %.1f) -> %s, score %d, delta %d, 2e score %d\n', ...
        t0, t0*P.fps, res.nom, res.score, res.delta, res.second);
assert(res.id == 2, 'mauvais morceau identifie');
assert(abs(res.delta - t0*P.fps) <= 2, 'delta incoherent avec t0');
assert(res.score >= 5 * max(res.second,1), 'pic de delta pas assez net');
fprintf('OK  chaine jouet : bon morceau, bonne position, pic net\n');

% 7) requete bruitee a 5 dB
yb = degrader(q, 'bruit', 5, P);
resb = identifier(empreinte_signal(yb, P), index, P);
fprintf('    RSB = 5 dB -> %s, score %d\n', resb.nom, resb.score);
assert(resb.id == 2, 'echec a 5 dB sur un cas simple');
fprintf('OK  requete bruitee\n');

% 8) morceau inconnu : le score doit rester bas
x4 = generer_musique_test(4, 30, P);
q4 = extraire_requete(x4, 5, P);
res4 = identifier(empreinte_signal(q4, P), index, P);
fprintf('    morceau absent -> score %d (contre %d pour le bon morceau)\n', res4.score, res.score);
% Nos morceaux synthetiques partagent la meme gamme, donc ils ont plus de cles
% communes que de vrais morceaux : on teste l'ecart, pas le seuil fixe.
assert(res4.score < res.score / 3, 'le morceau absent score trop haut');
fprintf('OK  un morceau absent score nettement moins qu''un morceau present\n');

fprintf('\nTous les tests sont passes.\n');
