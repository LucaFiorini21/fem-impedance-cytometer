function [g_empty, ELECTR] = crea_citometro_vuoto(CHANN, ELECTR, config, mostra)
% CREA_CITOMETRO_VUOTO  Geometria FEM del canale con gli elettrodi della configurazione scelta.
%
%   [g_empty, ELECTR] = crea_citometro_vuoto(CHANN, ELECTR, config, mostra)
%
%   INPUT
%     CHANN, ELECTR : strutture di LoadParameters
%     config        : 'coplanare' | 'affacciato_c' | 'affacciato_d' (vedi definisci_elettrodi)
%     mostra        : true -> disegna la geometria e i punti di integrazione
%   OUTPUT
%     g_empty : oggetto fegeometry (canale + cuboidi "dummy" degli elettrodi)
%     ELECTR  : ELECTR arricchita con
%                 .config  configurazione usata
%                 .EL      elenco degli elettrodi (definisci_elettrodi)
%                 .M(1), .M(2)  griglie di integrazione sugli elettrodi di misura 1 e 2:
%                          .xq, .yq          vettori dei punti lungo x e y
%                          .Xg, .Yg, .Zg     le stesse griglie in forma meshgrid
%                          .segno            -1 per una faccia sul fondo, +1 sul soffitto
%
%   Sistema di riferimento: x in [-W/2, W/2], y in [0, L], z in [0, H].
%   multicuboid crea un cuboide centrato in x,y con la base a z = 0.

if nargin < 4, mostra = false; end
ELECTR.config = config;
ELECTR.EL     = definisci_elettrodi(CHANN, ELECTR, config);

%% Canale
% Procedimento: creo il canale con multicuboid e lo traslo in modo che y vada
% da 0 a L.
g_ch    = multicuboid(CHANN.Width, CHANN.Length, CHANN.Height);
g_ch    = translate(g_ch, [0, CHANN.Length/2, 0]);
g_empty = fegeometry(g_ch);

%% Cuboidi "dummy" degli elettrodi
% Procedimento: per ogni elettrodo creo un cuboide sottile appoggiato alla
% parete (fondo o soffitto) e lo unisco al canale conservando i bordi, cosi'
% la sua faccia diventa una superficie su cui imporre il potenziale.
% L'unione con KeepBoundaries = true conserva le superfici interne: la faccia
% del cuboide che giace sulla parete (z = 0 oppure z = H) diventa una faccia
% separata su cui si impone il potenziale. Il volume dei cuboidi resta fluido.
for k = 1:numel(ELECTR.EL)
    e    = ELECTR.EL(k);
    g_el = multicuboid(ELECTR.Width, ELECTR.Length, ELECTR.Height);
    if strcmp(e.lato, 'basso')
        z0 = 0;                                   % occupa 0 <= z <= Height
    else
        z0 = CHANN.Height - ELECTR.Height;        % occupa H-Height <= z <= H
    end
    g_el    = translate(g_el, [0, e.yc, z0]);
    g_empty = union(g_empty, fegeometry(g_el), KeepBoundaries = true);
end

%% Griglie di integrazione sulle facce dei due elettrodi di misura
% Procedimento: per i due elettrodi di misura creo la griglia di punti (x, y)
% sulla faccia e il segno della normale uscente dal fluido; se richiesto
% disegno la geometria con i punti di integrazione.
for m = 1:2
    e = ELECTR.EL([ELECTR.EL.misura] == m);
    M.xq = linspace(-ELECTR.Width/2, ELECTR.Width/2, ELECTR.n_x);
    M.yq = linspace(e.yc - ELECTR.Length/2, e.yc + ELECTR.Length/2, ELECTR.n_y);
    [M.Xg, M.Yg] = meshgrid(M.xq, M.yq);          % righe = y, colonne = x
    M.Zg = e.z*ones(size(M.Xg));
    % corrente entrante nell'elettrodo = flusso di J lungo la normale uscente dal fluido:
    % fondo -> normale -z (I = -int Jz), soffitto -> normale +z (I = +int Jz)
    M.segno = 1 - 2*strcmp(e.lato, 'basso');
    ELECTR.M(m) = M;
end

if mostra
    figure('Name', 'Citometro vuoto');
    pdegplot(g_empty, FaceAlpha = 0.3, CellLabels = "on");
    hold on
    scatter3(ELECTR.M(1).Xg(:), ELECTR.M(1).Yg(:), ELECTR.M(1).Zg(:), 8, 'g', 'filled');
    scatter3(ELECTR.M(2).Xg(:), ELECTR.M(2).Yg(:), ELECTR.M(2).Zg(:), 8, 'r', 'filled');
    title(sprintf('%s: elettrodi di misura 1 (verde) e 2 (rosso)', config), 'Interpreter', 'none');
end
end
