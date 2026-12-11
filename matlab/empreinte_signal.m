function [emp, pics, SdB] = empreinte_signal(x, P)
% EMPREINTE_SIGNAL  Chaine d'extraction complete, commune aux deux phases
% (indexation et identification) : spectrogramme -> pics -> paires -> cles.
SdB  = calcul_spectrogramme(x, P);
pics = detecter_pics(SdB, P);
emp  = calcul_empreintes(pics, P);
end
