function f = lister_audio(dossier)
% LISTER_AUDIO  Liste les fichiers audio d'un dossier (mp3, wav, m4a, flac),
% tries par nom. Retourne une structure comme la fonction dir.
f = [];
for ext = {'*.mp3', '*.wav', '*.m4a', '*.flac'}
    f = [f; dir(fullfile(dossier, ext{1}))];
end
[~, ordre] = sort({f.name});
f = f(ordre);
end
