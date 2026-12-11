function x = generer_musique_test(graine, duree, P)
% GENERER_MUSIQUE_TEST  "Morceau" synthetique (notes + harmoniques + percussions)
% pour tester la chaine sans aucune base de donnees.
%   x = generer_musique_test(graine, duree, P)
% Deux graines differentes -> deux morceaux differents ; meme graine -> meme morceau.

rng(graine);
n = round(duree * P.Fe);
x = zeros(n, 1);
gamme = 110 * 2.^([0 2 4 7 9 12 14 16 19 21 24 26] / 12);   % pentatonique-ish
t = 0;
while t < duree - 0.3
    d = 0.15 + 0.35 * rand;                          % duree de la note (s)
    f0 = gamme(randi(numel(gamme)));
    i0 = round(t * P.Fe) + 1;
    i1 = min(n, i0 + round(d * P.Fe));
    tt = (0:i1-i0)' / P.Fe;
    env = exp(-4 * tt / d);
    note = zeros(size(tt));
    for h = 1:4
        if h*f0 < P.Fe/2 - 200
            note = note + (1/h) * sin(2*pi*h*f0*tt + 2*pi*rand);
        end
    end
    x(i0:i1) = x(i0:i1) + 0.3 * env .* note;
    if rand < 0.5                                     % "kick/snare" bruites
        m = min(numel(tt), round(0.05 * P.Fe));
        x(i0:i0+m-1) = x(i0:i0+m-1) + 0.3 * randn(m,1) .* exp(-60*(0:m-1)'/P.Fe);
    end
    t = t + d;
end
x = x / max(abs(x));
end
