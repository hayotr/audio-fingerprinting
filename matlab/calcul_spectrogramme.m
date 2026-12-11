function SdB = calcul_spectrogramme(x, P)
% CALCUL_SPECTROGRAMME  Spectrogramme en dB (K lignes x M colonnes).
%   SdB = calcul_spectrogramme(x, P)
%
% Ligne k    -> frequence f_k = (k-1)*Fe/Nfft
% Colonne m  -> instant  t_m  = (m-1)*H/Fe  (debut de la fenetre)

w = hann(P.N, 'periodic');
S = abs(spectrogram(x, w, P.N - P.H, P.Nfft, P.Fe)).^2;   % |X|^2
SdB = 10*log10(S + eps);          % eps evite log(0) sur les silences numeriques
end
