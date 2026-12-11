function x = pretraitement(fichier, P)
% PRETRAITEMENT  Charge un fichier audio, le passe en mono et a P.Fe Hz.
%   x = pretraitement('morceau.mp3', P)
%
% resample() contient deja le filtre anti-repliement : on ne fait surtout
% pas x(1:k:end) a la main (voir sujet, etape 1).

[x, Fe0] = audioread(fichier);
if size(x,2) > 1
    x = mean(x, 2);              % stereo -> mono
end
x = resample(x, P.Fe, Fe0);      % filtre anti-repliement inclus
x = x(:);                        % toujours un vecteur colonne
end
