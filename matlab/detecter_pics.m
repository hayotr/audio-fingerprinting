function pics = detecter_pics(SdB, P)
% DETECTER_PICS  Carte de constellation : maxima locaux du spectrogramme.
%   pics = detecter_pics(SdB, P)  ->  matrice [m k], triee par m puis k
%   (m = numero de trame, k = numero de canal frequentiel)
%
% Principe :
%  1) un point est candidat s'il est le maximum de son voisinage
%     (2*dm+1 trames) x (2*dk+1 canaux)
%  2) on travaille bande par bande (6 bandes en progression geometrique
%     entre 200 et 4000 Hz)
%  3) dans chaque bande : seuil LOCAL = mediane de la bande + une marge
%     (un seuil global en dB serait detruit par le gain alpha)
%  4) on garde au plus n pics par bande et par seconde (les plus forts),
%     avec n = rho / nombre de bandes

[K, M] = size(SdB);

%% 1) Maxima locaux
V = ones(2*P.dk+1, 2*P.dm+1);                 % voisinage (canaux x trames)
try
    Smax = ordfilt2(SdB, numel(V), V, 'symmetric');   % maximum glissant (comme dans le sujet)
catch
    % si l'Image Processing Toolbox n'est pas installee : meme resultat avec movmax
    Smax = movmax(movmax(SdB, 2*P.dk+1, 1), 2*P.dm+1, 2);
end
estMax = (SdB == Smax);

%% 2) Bande par bande
fk = (0:K-1)' * P.Fe / P.Nfft;                 % frequence de chaque canal
nParBande = max(1, round(P.rho / P.nbBandes)); % pics par bande et par seconde

pics = zeros(0, 2);
for b = 1:P.nbBandes
    idx = find(fk >= P.bandes(b) & fk < P.bandes(b+1));   % canaux de la bande
    sous = SdB(idx, :);

    tau = median(sous(:)) + P.marge_dB;                   % seuil local
    masque = estMax(idx, :) & (sous >= tau);
    [kk, mm] = find(masque);                              % positions dans la bande
    vals = sous(sub2ind(size(sous), kk, mm));
    kk = kk + idx(1) - 1;                                 % retour aux canaux absolus

    % decoupage en blocs d'une seconde, on garde les nParBande plus forts de chaque bloc
    bloc = floor((mm - 1) / P.fps);
    for s = 0:max(bloc)
        sel = find(bloc == s);
        [~, ordre] = sort(vals(sel), 'descend');
        sel = sel(ordre(1:min(nParBande, numel(sel))));
        pics = [pics; mm(sel), kk(sel)];
    end
end

pics = sortrows(pics, [1 2]);                            % tri par instant
end
