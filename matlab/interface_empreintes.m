function interface_empreintes()
% INTERFACE_EMPREINTES  Interface graphique pour regler les parametres et tester
% le systeme (bonus du sujet).
%
%   interface_empreintes          (depuis le dossier matlab/)
%
% 1. Reglez les parametres a gauche (si vous en changez un qui touche l'empreinte,
%    l'index est reconstruit automatiquement au prochain clic).
% 2. Choisissez la requete : extrait d'un morceau de la base, fichier audio, ou micro.
% 3. Choisissez une degradation et son parametre (RSB en dB, debit en kbit/s, T60 en s).
% 4. Cliquez sur "Identifier" : constellation, histogramme des delta et decision.

P = params();
fig = figure('Name', 'Reconnaissance musicale par empreintes audio', 'NumberTitle', 'off', ...
             'MenuBar', 'none', 'ToolBar', 'none', 'Position', [80 60 1150 650]);
msg = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 0.005 0.98 0.04], ...
                'HorizontalAlignment', 'left', 'FontSize', 10, 'String', 'Chargement de la base...');
drawnow;
[index, sig, noms, P] = charger_index(P);
P = derives(P);
cleIndex = cle(P);
setmsg('Pret.');

% ---- parametres (colonne de gauche)
champs = {'N (fenetre)', 'N'; 'rho (pics/s)', 'rho'; 'dm (voisinage, trames)', 'dm'; ...
          'dk (voisinage, canaux)', 'dk'; 'F (cibles par ancre)', 'F'; 'gamma_f', 'gammaF'; ...
          'seuil s_thr', 'sthr'};
hE = zeros(size(champs, 1), 1);
y = 0.93;
uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 y 0.28 0.04], ...
          'String', 'PARAMETRES', 'FontWeight', 'bold', 'HorizontalAlignment', 'left');
for k = 1:size(champs, 1)
    y = y - 0.05;
    uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 y 0.17 0.04], ...
              'String', champs{k, 1}, 'HorizontalAlignment', 'left');
    hE(k) = uicontrol(fig, 'Style', 'edit', 'Units', 'normalized', 'Position', [0.19 y+0.005 0.09 0.04], ...
                      'String', num2str(P.(champs{k, 2})));
end
y = y - 0.06;
uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 y 0.28 0.04], ...
          'String', 'REQUETE', 'FontWeight', 'bold', 'HorizontalAlignment', 'left');
y = y - 0.05;
hSrc = uicontrol(fig, 'Style', 'popupmenu', 'Units', 'normalized', 'Position', [0.01 y 0.27 0.04], ...
                 'String', {'Extrait d''un morceau de la base', 'Fichier audio...', 'Micro'});
y = y - 0.05;
uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 y 0.17 0.04], ...
          'String', 'duree Tq (s)', 'HorizontalAlignment', 'left');
hTq = uicontrol(fig, 'Style', 'edit', 'Units', 'normalized', 'Position', [0.19 y+0.005 0.09 0.04], 'String', '5');
y = y - 0.05;
hDeg = uicontrol(fig, 'Style', 'popupmenu', 'Units', 'normalized', 'Position', [0.01 y 0.27 0.04], ...
                 'String', {'aucune', 'bruit', 'brouhaha', 'mp3', 'passebande', 'reverb', 'gain'}, 'Value', 2);
y = y - 0.05;
uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 y 0.17 0.04], ...
          'String', 'param. (dB, kbit/s, s)', 'HorizontalAlignment', 'left');
hPar = uicontrol(fig, 'Style', 'edit', 'Units', 'normalized', 'Position', [0.19 y+0.005 0.09 0.04], 'String', '10');
y = y - 0.065;
uicontrol(fig, 'Style', 'pushbutton', 'Units', 'normalized', 'Position', [0.01 y 0.27 0.06], ...
          'String', 'Identifier', 'FontWeight', 'bold', 'FontSize', 11, 'Callback', @identifier_cb);
hRes = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 0.05 0.28 0.19], ...
                 'HorizontalAlignment', 'left', 'FontSize', 10, 'BackgroundColor', [1 1 1], ...
                 'ForegroundColor', [0 0 0], 'String', '');

% ---- graphiques (a droite)
axSpec = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.37 0.47 0.60 0.47]);
axHist = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.37 0.13 0.60 0.25]);

    function setmsg(s)
        set(msg, 'String', s); drawnow;
    end

    function c = cle(Q)          % parametres qui changent les empreintes de l'index
        c = [Q.N Q.rho Q.dm Q.dk Q.F Q.gammaF];
    end

    function Q = derives(Q)      % grandeurs derivees (comme a la fin de params.m)
        Q.H = Q.N / 2;  Q.Nfft = Q.N;  Q.K = Q.Nfft/2 + 1;
        Q.bandes = Q.fmin * (Q.fmax/Q.fmin).^((0:Q.nbBandes)/Q.nbBandes);
        Q.fps = Q.Fe / Q.H;
        Q.dmMin = max(1, round(0.1 * Q.fps));   % zone cible : de 0,1 s a 2 s
        Q.dmMax = round(2 * Q.fps);
        Q.Nf = ceil(Q.K / Q.gammaF);
        Q.Nt = Q.dmMax - Q.dmMin + 1;
        Q.M  = Q.Nf^2 * Q.Nt;
    end

    function identifier_cb(~, ~)
        try
            % ---- lecture des parametres
            Q = P;
            for kk = 1:size(champs, 1)
                v = str2double(get(hE(kk), 'String'));
                if isnan(v) || v <= 0, error('Parametre invalide : %s', champs{kk, 1}); end
                Q.(champs{kk, 2}) = v;
            end
            if mod(Q.N, 2) ~= 0, error('N doit etre pair.'); end
            Q = derives(Q);
            Tq = str2double(get(hTq, 'String'));
            if isnan(Tq) || Tq <= 0, error('Duree Tq invalide.'); end
            P = Q;
            if ~isequal(cle(P), cleIndex)
                setmsg('Reconstruction de l''index avec les nouveaux parametres...');
                index = construire_index(sig, noms, P);
                cleIndex = cle(P);
            end

            % ---- requete
            verite = '';
            switch get(hSrc, 'Value')
                case 1
                    i0 = randi(numel(sig));
                    q = extraire_requete(sig{i0}, Tq, P);
                    verite = noms{i0};
                case 2
                    [fn, fp] = uigetfile({'*.wav;*.mp3;*.m4a;*.flac', 'Fichiers audio'});
                    if isequal(fn, 0), setmsg('Annule.'); return; end
                    x = pretraitement(fullfile(fp, fn), P);
                    if numel(x) > round(Tq * P.Fe), q = extraire_requete(x, Tq, P); else, q = x; end
                case 3
                    fs0 = 44100;
                    rec = audiorecorder(fs0, 16, 1);
                    setmsg(sprintf('Enregistrement de %g s : jouez la musique maintenant...', Tq));
                    recordblocking(rec, Tq);
                    q = resample(double(getaudiodata(rec)), P.Fe, fs0);
            end
            types = get(hDeg, 'String');
            type = types{get(hDeg, 'Value')};
            param = str2double(get(hPar, 'String'));
            bruitRef = [];
            if strcmp(type, 'brouhaha')
                bruitRef = vertcat(sig{mod(randi(numel(sig)) + (0:4), numel(sig)) + 1});
            end
            setmsg('Calcul...');
            q = degrader(q, type, param, P, bruitRef);

            % ---- identification
            [emp, pics, SdB] = empreinte_signal(q, P);
            res = identifier(emp, index, P);

            % ---- affichage
            t = (0:size(SdB, 2)-1) / P.fps;  fk = (0:P.K-1) * P.Fe / P.Nfft;
            cla(axSpec); imagesc(axSpec, t, fk, SdB); axis(axSpec, 'xy'); colormap(axSpec, 'gray'); hold(axSpec, 'on');
            plot(axSpec, (pics(:,1)-1)/P.fps, (pics(:,2)-1)*P.Fe/P.Nfft, 'r.', 'MarkerSize', 10);
            ylim(axSpec, [0 4000]); xlabel(axSpec, 'temps (s)'); ylabel(axSpec, 'frequence (Hz)');
            title(axSpec, sprintf('spectrogramme + constellation : %d pics (%.0f /s)', size(pics,1), size(pics,1)/(numel(q)/P.Fe)));
            cla(axHist);
            if res.id > 0
                M = res.matches;
                histogram(axHist, M(M(:,1) == res.id, 2), 'BinWidth', 1);
                xlabel(axHist, '\delta (trames)'); ylabel(axHist, 'appariements');
                title(axHist, ['histogramme des delta : ' noms{res.id}], 'Interpreter', 'none');
            end
            if res.identifie, ligne1 = ['Morceau trouve : ' res.nom]; else, ligne1 = 'Reponse : inconnu'; end
            txt = {ligne1; sprintf('Score : %d (seuil %.1f), 2e : %d', res.score, P.sthr, res.second)};
            if res.identifie, txt{end+1} = sprintf('Position estimee : %.1f s', res.delta / P.fps); end
            if ~isempty(verite)
                if res.identifie && strcmp(res.nom, verite), v = 'BON'; else, v = 'ECHEC'; end
                txt{end+1} = sprintf('Verite : %s -> %s', verite, v);
            end
            set(hRes, 'String', txt);
            setmsg('Pret.');
        catch err
            setmsg('Erreur.');
            errordlg(err.message, 'Erreur');
        end
    end
end
