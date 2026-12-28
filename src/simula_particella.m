function out = simula_particella(g_empty, CHANN, ELECTR, FEM, radius, pos, mostra)
% SIMULA_PARTICELLA  Simulazione FEM (DC conduction) con una particella in una posizione.
%
%   out = simula_particella(g_empty, CHANN, ELECTR, FEM, radius, pos, mostra)
%
%   INPUT
%     g_empty : geometria del citometro vuoto (crea_citometro_vuoto)
%     CHANN, FEM : strutture di LoadParameters
%     ELECTR  : struttura restituita da crea_citometro_vuoto (contiene EL e M)
%     radius  : raggio della particella [um]
%     pos     : [x y z] posizione del centro della particella [um]
%               (z = altezza dal fondo del canale)
%     mostra  : true -> geometria, mesh e PlotResults (usare solo per UNA posizione)
%
%   OUTPUT (struttura)
%     out.I_diff     : corrente differenziale CORRETTA = I_bead - I_ghost  [A]
%     out.I_diff_raw : corrente differenziale con la particella (non corretta) [A]
%     out.I_ghost    : corrente differenziale con la particella "fantasma"   [A]
%     out.I_1, out.I_2 : correnti entranti nei due elettrodi di misura (con particella) [A]
%     out.I_1_vuoto, out.I_2_vuoto : le stesse correnti con la particella fantasma,
%                      cioe' nel citometro vuoto (stessa mesh) [A]
%     out.nElem      : numero di elementi della mesh
%     out.t_solve    : tempo di calcolo delle due soluzioni [s]
%
%   CORREZIONE DEL RUMORE DI MESH: la mesh non e' simmetrica rispetto ai due
%   elettrodi di misura, per cui anche senza particella I_2 - I_1 non e'
%   esattamente zero. Si risolve una seconda volta lo STESSO modello (stessa
%   mesh) assegnando alla particella le proprieta' del fluido ("ghost bead") e si
%   sottrae il risultato: l'errore di mesh si cancella.

if nargin < 7, mostra = false; end

%% 1) Geometria: particella + citometro vuoto
% Procedimento: creo la sfera, la porto nella posizione voluta e la unisco al
% citometro vuoto.
g_p  = multisphere(radius);
g_p  = translate(g_p, pos);
geom = union(g_empty, fegeometry(g_p), KeepBoundaries = true);

%% 2) ID di facce e celle (vanno cercati DOPO l'unione: la numerazione cambia)
% Procedimento: dopo l'unione ritrovo con nearestFace/findCell le facce degli
% elettrodi, la superficie e il volume della particella.
EL     = ELECTR.EL;
faceEl = zeros(1, numel(EL));
for k = 1:numel(EL)
    faceEl(k) = nearestFace(geom, [0, EL(k).yc, EL(k).z]);   % faccia dell'elettrodo sulla parete
end
facePart = nearestFace(geom, pos);   % superficie della sfera
cellPart = findCell(geom, pos);      % volume della sfera

if mostra
    figure('Name', 'Geometria con particella');
    pdegplot(geom, FaceAlpha = 0.3, CellLabels = "on");
    title(sprintf('%s: particella r = %g um in (%g, %g, %g) um', ELECTR.config, radius, pos), ...
          'Interpreter', 'none');
end

%% 3) Modello fisico + mesh raffinata vicino alla particella
% Procedimento: creo il femodel di conduzione DC e genero la mesh, raffinata
% sulla superficie della particella.
MODEL = femodel(AnalysisType = "dcConduction", Geometry = geom);
MODEL = generateMesh(MODEL, Hmax = FEM.Mesh_max_element_size_global, ...
                            Hface = {facePart, FEM.Mesh_max_element_size_refined});
if mostra
    figure('Name', 'Mesh');
    pdemesh(MODEL.Mesh, FaceAlpha = 0.3);
    title('Mesh (raffinata sulla particella)');
end

%% 4) Condizioni al contorno: potenziale imposto su ogni elettrodo.
% Procedimento: impongo il potenziale di ogni elettrodo; le altre pareti
% restano isolanti.
% Le altre facce, se non specificato, sono isolanti (corrente normale nulla).
for k = 1:numel(EL)
    MODEL.FaceBC(faceEl(k)) = faceBC(Voltage = EL(k).V);
end

%% 5) Materiali: tutto fluido, poi la cella della particella
% Procedimento: assegno il fluido a tutte le celle e poi le proprieta' della
% particella alla sua cella.
nCell = MODEL.Geometry.NumCells;
MODEL.MaterialProperties(1:nCell) = materialProperties( ...
    RelativePermittivity = FEM.eps_fluid, ElectricalConductivity = FEM.sgm_fluid);
MODEL.MaterialProperties(cellPart) = materialProperties( ...
    RelativePermittivity = FEM.eps_part,  ElectricalConductivity = FEM.sgm_part);

%% 6) Soluzione con la particella
% Procedimento: risolvo e calcolo le correnti sugli elettrodi di misura.
tic
R_bead = solve(MODEL);
[out.I_diff_raw, out.I_1, out.I_2] = corrente_differenziale(R_bead, ELECTR);

%% 7) Soluzione con la particella "fantasma" (stessa mesh, proprieta' del fluido)
% Procedimento: stessa mesh ma particella con le proprieta' del fluido; risolvo
% di nuovo e sottraggo, eliminando l'errore dovuto all'asimmetria della mesh.
MODEL.MaterialProperties(cellPart) = materialProperties( ...
    RelativePermittivity = FEM.eps_fluid, ElectricalConductivity = FEM.sgm_fluid);
R_ghost     = solve(MODEL);
[out.I_ghost, out.I_1_vuoto, out.I_2_vuoto] = corrente_differenziale(R_ghost, ELECTR);
out.t_solve = toc;

out.I_diff = out.I_diff_raw - out.I_ghost;
out.nElem  = size(MODEL.Mesh.Elements, 2);

if mostra
    PlotResults(CHANN, R_bead, ELECTR);
end
end
