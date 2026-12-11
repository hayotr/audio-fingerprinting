function y = degrader(x, type, param, P, bruitRef)
% DEGRADER  Simule le canal acoustique y = alpha (h*x) + b (+ codec).
%   y = degrader(x, type, param, P)
%   y = degrader(x, 'brouhaha', RSB, P, bruitRef)
%
%   type        param                    terme simule
%   'aucune'    -                        -
%   'bruit'     RSB en dB                bruit blanc additif
%   'brouhaha'  RSB en dB                bruit colore non stationnaire
%                                        (bruitRef = vecteur de bruit, ex. melange d'autres morceaux)
%   'mp3'       debit en kbit/s          codage perceptuel (necessite ffmpeg)
%   'passebande' (ignore)                filtre 300-3400 Hz (telephone)
%   'reverb'    T60 en secondes          salle (h long, exponentielle decroissante)
%   'gain'      alpha                    simple changement de volume
%
% x est un vecteur colonne a P.Fe Hz ; y a la meme longueur.

x = x(:);
switch type
    case 'aucune'
        y = x;

    case 'gain'
        y = param * x;

    case 'bruit'
        Px = mean(x.^2);                       % puissance de l'EXTRAIT, pas du morceau
        Pb = Px / 10^(param/10);
        y = x + sqrt(Pb) * randn(size(x));

    case 'brouhaha'
        b = bruitRef(:);
        debut = randi(max(1, numel(b) - numel(x)));
        b = b(debut : debut + numel(x) - 1);
        Px = mean(x.^2);
        Pb = Px / 10^(param/10);
        b = b / sqrt(mean(b.^2)) * sqrt(Pb);    % on regle la puissance du bruit
        y = x + b;

    case 'passebande'
        [bf, af] = butter(4, [300 3400] / (P.Fe/2), 'bandpass');
        y = filter(bf, af, x);

    case 'reverb'
        L = round(param * P.Fe);
        t = (0:L-1)' / P.Fe;
        h = randn(L, 1) .* exp(-6.91 * t / param);   % -60 dB a t = T60
        h(1) = norm(h(2:end));                       % son direct ~ aussi fort que la reverb
        y = conv(x, h);
        y = y(1:numel(x));

    case 'mp3'
        y = codec_mp3(x, param, P);

    otherwise
        error('degrader : type inconnu "%s"', type);
end
end


function y = codec_mp3(x, debit, P)
% Passe par ffmpeg (a installer, voir README). On sur-echantillonne a 44.1 kHz
% car MP3 n'accepte pas tous les debits a 8 kHz.
[st, ~] = system('ffmpeg -version');
if st ~= 0
    error('codec_mp3 : ffmpeg introuvable (voir README, section Installation).');
end
wavIn  = [tempname '.wav'];
mp3    = [tempname '.mp3'];
wavOut = [tempname '.wav'];
x44 = resample(x, 44100, P.Fe);
x44 = x44 / max(1, max(abs(x44)));              % evite l'ecretage a l'ecriture
audiowrite(wavIn, x44, 44100);
cmd = sprintf('ffmpeg -y -loglevel error -i "%s" -b:a %dk "%s"', wavIn, debit, mp3);
system(cmd);
cmd = sprintf('ffmpeg -y -loglevel error -i "%s" "%s"', mp3, wavOut);
system(cmd);
[y44, fs] = audioread(wavOut);
y = resample(mean(y44, 2), P.Fe, fs);
y = y(1:min(numel(y), numel(x)));
if numel(y) < numel(x), y(end+1:numel(x), 1) = 0; end
delete(wavIn); delete(mp3); delete(wavOut);
end
