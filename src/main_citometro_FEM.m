%% ESERCITAZIONE 8 - Modellazione FEM-MATLAB del citometro ad impedenza
% Modellazione e Simulazione dei Sistemi Fisiologici - A.A. 2025/2026
%
%  Citometro COPLANARE (3 elettrodi sul fondo):
%   a) profilo gaussiano bipolare della corrente differenziale per particelle
%      di raggio 3, 5, 7 um ad altezza 15 um dal fondo del canale;
%   b) particella di raggio 5 um ad altezza 10, 15, 20 um.
%  Citometro con elettrodi AFFACCIATI (2 sul fondo + 2 sul soffitto), parte facoltativa:
%   c) ripetizione di b) con V_app sui due elettrodi superiori e misura sui due inferiori;
%   d) ripetizione di b) con V_app su un elettrodo superiore e uno inferiore
%      (in diagonale) e misura sugli altri due.
%
%  Richiede: MATLAB R2025a o successivo + Partial Differential Equation Toolbox
%  File:     LoadParameters.m, definisci_elettrodi.m, crea_citometro_vuoto.m,
%            simula_particella.m, corrente_differenziale.m, PlotResults.m
%
%  Convenzione: I_k = corrente che entra nell'elettrodo di misura k dal fluido
%  (positiva); I_diff = I_2 - I_1.
%
%  Il calcolo completo richiede circa un'ora: i risultati vengono salvati in
%  risultati_es8.mat dopo ogni caso. Per rifare solo i grafici, dalla Command Window:
%      RICALCOLA = false; MOSTRA_DEMO = false; main_citometro_FEM
%
% PROCEDIMENTO GENERALE: costruisco con il PDE Toolbox la geometria del canale
% con gli elettrodi, inserisco la particella sferica in una posizione, risolvo
% il problema di conduzione DC e integro la densita' di corrente sugli
% elettrodi di misura; ripeto spostando la particella lungo il canale per
% ottenere il profilo I_diff(y) per i diversi raggi, altezze e configurazioni.

clc; close all;
clearvars -except RICALCOLA MOSTRA_DEMO     % le due opzioni si possono impostare anche dalla
                                            % Command Window prima di lanciare lo script, es.:
                                            % RICALCOLA = false; MOSTRA_DEMO = false; main_citometro_FEM
if ~exist('RICALCOLA', 'var'),   RICALCOLA   = true; end   % false -> carica risultati_es8.mat e rifa' solo i grafici
if ~exist('MOSTRA_DEMO', 'var'), MOSTRA_DEMO = true; end   % true  -> geometria, mesh e campi per una posizione di prova
CONFIG      = {'coplanare', 'affacciato_c', 'affacciato_d'};   % configurazioni da simulare
FIG_DIR     = 'figs';  if ~exist(FIG_DIR, 'dir'), mkdir(FIG_DIR); end

%% === PARAMETRI ===
% Procedimento: leggo i parametri da LoadParameters e definisco i casi
% (raggio, altezza) richiesti per ogni configurazione.
[CHANN, ELECTR0, PART, FEM, SIM] = LoadParameters();

% casi richiesti dalla traccia: [raggio, altezza] per ciascuna configurazione
raggi_a = [3 5 7];  h_a = 15;          % punto a) (solo coplanare)
r_b     = 5;        h_b = [10 15 20];  % punti b), c), d)
casi.coplanare    = unique([raggi_a(:), h_a*ones(numel(raggi_a),1); r_b*ones(numel(h_b),1), h_b(:)], 'rows');
casi.affacciato_c = [r_b*ones(numel(h_b),1), h_b(:)];
casi.affacciato_d = casi.affacciato_c;

%% === GEOMETRIE DEI CITOMETRI VUOTI (una per configurazione) ===
% Procedimento: creo una sola volta per configurazione la geometria del canale
% con gli elettrodi (crea_citometro_vuoto), riusata per tutte le posizioni.
for c = 1:numel(CONFIG)
    [GEO.(CONFIG{c}).g, GEO.(CONFIG{c}).ELECTR] = crea_citometro_vuoto(CHANN, ELECTR0, CONFIG{c}, false);
    fprintf('%-13s centri elettrodi (y): %s um\n', CONFIG{c}, mat2str([GEO.(CONFIG{c}).ELECTR.EL.yc]));
end

%% === 0) VERIFICA SU UNA POSIZIONE (con grafici) ===
% Procedimento: per ogni configurazione simulo una sola posizione di prova
% mostrando geometria, mesh, potenziale e linee di corrente; stampo correnti e
% tempi di calcolo e salvo le figure di controllo.
if MOSTRA_DEMO
    pos_demo = [SIM.pos_x, 55, 15];
    for c = 1:numel(CONFIG)
        cf = CONFIG{c};
        crea_citometro_vuoto(CHANN, ELECTR0, cf, true);
        demo = simula_particella(GEO.(cf).g, CHANN, GEO.(cf).ELECTR, FEM, PART.Radius, pos_demo, true);
        fprintf(['Demo %-13s r = %g um, y = %g um, h = %g um: vuoto I_1 = %.4g uA, I_2 = %.4g uA; ' ...
                 'con particella I_diff = %.4g nA (raw %.4g, ghost %.4g); %d elementi, %.1f s\n'], ...
                cf, PART.Radius, pos_demo(2), pos_demo(3), demo.I_1_vuoto*1e6, demo.I_2_vuoto*1e6, ...
                demo.I_diff*1e9, demo.I_diff_raw*1e9, demo.I_ghost*1e9, demo.nElem, demo.t_solve);
        salva_figure(FIG_DIR, ['demo_' cf '_']);
        close all
    end
end

%% === CICLO SU CONFIGURAZIONI, CASI E POSIZIONI ===
% Procedimento: se non si ricalcola carico i risultati salvati; altrimenti per
% ogni configurazione e ogni caso sposto la particella lungo y, chiamo
% simula_particella e salvo I_diff corretta, grezza, ghost e correnti a vuoto,
% salvando il file dopo ogni caso.
if ~RICALCOLA && isfile('risultati_es8.mat')
    load('risultati_es8.mat', 'RIS');
    fprintf('Risultati caricati da risultati_es8.mat\n');
else
    RIS = struct('config', {}, 'r', {}, 'h', {}, 'y', {}, 'I_diff', {}, 'I_raw', {}, ...
                 'I_ghost', {}, 'I1_vuoto', {}, 'I2_vuoto', {});
    for c = 1:numel(CONFIG)
        cf = CONFIG{c};
        for q = 1:size(casi.(cf), 1)
            r = casi.(cf)(q,1);  h = casi.(cf)(q,2);
            n = SIM.n_pos_y;
            [I_diff, I_raw, I_gh, I1v, I2v] = deal(zeros(1, n));
            fprintf('%-13s r = %g um, h = %g um: ', cf, r, h);  t0 = tic;
            for iii = 1:n
                pos = [SIM.pos_x, SIM.pos_y_vect(iii), h];
                o   = simula_particella(GEO.(cf).g, CHANN, GEO.(cf).ELECTR, FEM, r, pos, false);
                I_diff(iii) = o.I_diff;  I_raw(iii) = o.I_diff_raw;  I_gh(iii) = o.I_ghost;
                I1v(iii) = o.I_1_vuoto;  I2v(iii) = o.I_2_vuoto;
            end
            fprintf('%.0f s\n', toc(t0));
            RIS(end+1) = struct('config', cf, 'r', r, 'h', h, 'y', SIM.pos_y_vect, ...
                                'I_diff', I_diff, 'I_raw', I_raw, 'I_ghost', I_gh, ...
                                'I1_vuoto', I1v, 'I2_vuoto', I2v); %#ok<SAGROW>
            save('risultati_es8.mat', 'RIS', 'CHANN', 'FEM', 'SIM', 'GEO');   % salvataggio progressivo
        end
    end
end

trova = @(cf, r, h) find(strcmp({RIS.config}, cf) & [RIS.r] == r & [RIS.h] == h, 1);

%% === FIGURA: rumore di mesh (coplanare, r = 5, h = 15) ===
% Procedimento: per un caso confronto la corrente grezza, quella della "ghost
% bead" e la differenza corretta, per mostrare l'effetto della correzione.
k = trova('coplanare', 5, 15);
figure('Name', 'Correzione rumore di mesh');
plot(RIS(k).y, RIS(k).I_raw*1e9,   'o-', 'LineWidth', 1.2); hold on; grid on
plot(RIS(k).y, RIS(k).I_ghost*1e9, 's-', 'LineWidth', 1.2);
plot(RIS(k).y, RIS(k).I_diff*1e9,  'k-', 'LineWidth', 2);
disegna_elettrodi(GEO.coplanare.ELECTR);
xlabel('Posizione della particella y [\mum]'); ylabel('I_{diff} [nA]');
legend('Con particella (raw)', 'Ghost bead', 'Corretta = raw - ghost', 'Location', 'best');
title('Coplanare, r = 5 \mum, h = 15 \mum: correzione del rumore di mesh');
exportgraphics(gcf, fullfile(FIG_DIR, 'rumore_mesh.png'), 'Resolution', 200);

%% === FIGURE a), b), c), d) ===
% Procedimento: per ogni punto della traccia grafico I_diff(y) facendo variare
% il raggio o l'altezza, con la posizione degli elettrodi ombreggiata.
grafico_casi(RIS, GEO, 'coplanare',    raggi_a, h_a, 'raggio',  'a) Coplanare: effetto del raggio, h = 15 \mum', fullfile(FIG_DIR, 'a_raggi.png'));
grafico_casi(RIS, GEO, 'coplanare',    r_b,     h_b, 'altezza', 'b) Coplanare: effetto dell''altezza, r = 5 \mum', fullfile(FIG_DIR, 'b_altezze.png'));
grafico_casi(RIS, GEO, 'affacciato_c', r_b,     h_b, 'altezza', 'c) Affacciati, V_{app} sui superiori: r = 5 \mum', fullfile(FIG_DIR, 'c_altezze.png'));
grafico_casi(RIS, GEO, 'affacciato_d', r_b,     h_b, 'altezza', 'd) Affacciati, V_{app} in diagonale: r = 5 \mum', fullfile(FIG_DIR, 'd_altezze.png'));

%% === FIGURA: confronto tra configurazioni (r = 5, h = 15) ===
% Procedimento: sovrappongo i profili delle tre configurazioni per r = 5 e h = 15.
figure('Name', 'Confronto configurazioni'); hold on; grid on
hl = gobjects(1, numel(CONFIG));
for c = 1:numel(CONFIG)
    k = trova(CONFIG{c}, 5, 15);
    hl(c) = plot(RIS(k).y, RIS(k).I_diff*1e9, 'o-', 'LineWidth', 1.5, 'MarkerSize', 4);
end
xlabel('Posizione della particella y [\mum]'); ylabel('I_{diff} = I_2 - I_1 [nA]');
title('Confronto tra configurazioni, r = 5 \mum, h = 15 \mum');
legend(hl, strrep(CONFIG, '_', ' '), 'Location', 'best');
exportgraphics(gcf, fullfile(FIG_DIR, 'confronto_configurazioni.png'), 'Resolution', 200);

%% === TABELLA RIASSUNTIVA ===
% Procedimento: stampo per ogni caso massimo e minimo di I_diff e le loro
% posizioni; verifico che l'ampiezza scali come il volume (r^3) e confronto la
% sensibilita' all'altezza (rapporto h = 10 / h = 20) tra le configurazioni.
fprintf('\n %-13s r[um] h[um]  max I_diff[nA]  min I_diff[nA]  y_max  y_min  I_vuoto[uA]  max|ghost|[nA]\n', 'config');
for k = 1:numel(RIS)
    [Imax, iM] = max(RIS(k).I_diff);  [Imin, im] = min(RIS(k).I_diff);
    fprintf(' %-13s %5g %5g %15.4g %15.4g %6g %6g %12.4g %15.4g\n', RIS(k).config, RIS(k).r, RIS(k).h, ...
            Imax*1e9, Imin*1e9, RIS(k).y(iM), RIS(k).y(im), mean([RIS(k).I1_vuoto RIS(k).I2_vuoto])*1e6, ...
            max(abs(RIS(k).I_ghost))*1e9);
end

% dipendenza dell'ampiezza dal volume della particella (coplanare, h = 15)
A = arrayfun(@(r) max(abs(RIS(trova('coplanare', r, h_a)).I_diff)), raggi_a);
fprintf('\nCoplanare: rapporti di ampiezza rispetto a r = 3: misurati %s, attesi (r/3)^3 = %s\n', ...
        mat2str(A/A(1), 3), mat2str((raggi_a/3).^3, 3));

% sensibilita' all'altezza: ampiezza a h = 10 / ampiezza a h = 20
for c = 1:numel(CONFIG)
    A10 = max(abs(RIS(trova(CONFIG{c}, r_b, 10)).I_diff));
    A20 = max(abs(RIS(trova(CONFIG{c}, r_b, 20)).I_diff));
    fprintf('%-13s ampiezza(h=10)/ampiezza(h=20) = %.2f\n', CONFIG{c}, A10/A20);
end

%% === FUNZIONI LOCALI ===
% Procedimento: grafico_casi() disegna le curve di una configurazione;
% disegna_elettrodi() ombreggia gli elettrodi; salva_figure() esporta le figure.
function grafico_casi(RIS, GEO, cf, raggi, altezze, varia, titolo, file)
% curve I_diff(y) per i casi di una configurazione (varia il raggio o l'altezza)
figure('Name', titolo); hold on; grid on
if strcmp(varia, 'raggio')
    valori = raggi;   etich = @(v) sprintf('r = %g \\mum', v);
    cerca  = @(v) find(strcmp({RIS.config}, cf) & [RIS.r] == v & [RIS.h] == altezze, 1);
else
    valori = altezze; etich = @(v) sprintf('h = %g \\mum', v);
    cerca  = @(v) find(strcmp({RIS.config}, cf) & [RIS.r] == raggi & [RIS.h] == v, 1);
end
hl = gobjects(1, numel(valori));
for i = 1:numel(valori)
    k = cerca(valori(i));
    hl(i) = plot(RIS(k).y, RIS(k).I_diff*1e9, 'o-', 'LineWidth', 1.5, 'MarkerSize', 4);
end
disegna_elettrodi(GEO.(cf).ELECTR);
xlabel('Posizione della particella y [\mum]'); ylabel('I_{diff} = I_2 - I_1 [nA]');
title(titolo);
legend(hl, arrayfun(etich, valori, 'UniformOutput', false), 'Location', 'best');   % ordine esplicito
exportgraphics(gcf, file, 'Resolution', 200);
end

function disegna_elettrodi(ELECTR)
% ombreggia la posizione (lungo y) degli elettrodi
yl = ylim;
yc = unique([ELECTR.EL.yc]);
for k = 1:numel(yc)
    patch(yc(k) + ELECTR.Length/2*[-1 1 1 -1], yl([1 1 2 2]), [0.85 0.85 0.85], ...
          'EdgeColor', 'none', 'FaceAlpha', 0.4, 'HandleVisibility', 'off');
end
ylim(yl);
ch = get(gca, 'Children');  np = numel(yc);
set(gca, 'Children', [ch(np+1:end); ch(1:np)]);       % patch dietro le curve
end

function salva_figure(FIG_DIR, prefisso)
figs = findobj('Type', 'figure');
for f = figs'
    nome = regexprep(regexprep(lower(f.Name), '[^a-z0-9]+', '_'), '^_|_$', '');
    exportgraphics(f, fullfile(FIG_DIR, [prefisso nome '.png']), 'Resolution', 150);
end
end
