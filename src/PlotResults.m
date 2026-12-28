function PlotResults(CHANN, FEM_results, ELECTR)
% PLOTRESULTS  Visualizzazione dei risultati FEM (funzione fornita a lezione,
% adattata: nomi dei campi Jy/Jz di R2026a e linee di corrente che partono
% dagli elettrodi a potenziale V_app, cosi' funziona per ogni configurazione).
%
%   PlotResults(CHANN, FEM_results)          % semi sul fondo (citometro coplanare)
%   PlotResults(CHANN, FEM_results, ELECTR)  % semi sugli elettrodi eccitati
%
%   1) potenziale elettrico sulle superfici esterne
%   2) potenziale elettrico sul piano x = 0
%   3) linee di corrente sul piano x = 0
%
% Procedimento: disegno il potenziale sulla mesh 3D, poi interpolo potenziale e
% densita' di corrente sul piano x = 0 e traccio la mappa del potenziale e le
% linee di corrente con stream2 partendo dagli elettrodi eccitati.

% 1) Potenziale sulle superfici esterne
figure('Name', 'Potenziale - superfici')
pdeplot3D(FEM_results.Mesh, ColorMapData = FEM_results.ElectricPotential)
colorbar
xlim([-CHANN.Width CHANN.Width]/2)
ylim([-5 CHANN.Length+5])
zlim([-5 CHANN.Height+5])
xlabel('W [\mum]'); ylabel('L [\mum]'); zlabel('H [\mum]')
title('Electric potential on external surfaces')

% 2) Potenziale sul piano x = 0
[y, z]  = meshgrid(linspace(0, CHANN.Length, 150), linspace(0, CHANN.Height, 40));
x       = zeros(size(y));
u_plane = interpolateElectricPotential(FEM_results, x, y, z);
u_plane = reshape(u_plane, size(y));
figure('Name', 'Potenziale - piano x=0')
surf(y, z, u_plane, 'EdgeColor', 'none'); view(2)
axis equal; colorbar
xlim([0 CHANN.Length]); ylim([0 CHANN.Height])
xlabel('L [\mum]'); ylabel('H [\mum]')
title('Electric potential on plane x = 0')

% 3) Linee di corrente sul piano x = 0
Jint = interpolateCurrentDensity(FEM_results, x, y, z);
J_y  = reshape(Jint.Jy, size(y));
J_z  = reshape(Jint.Jz, size(z));
if nargin < 3
    y_seed = linspace(0, CHANN.Length, 300);
    z_seed = 0.05*ones(size(y_seed));               % semi appena sopra il fondo
else
    % semi distribuiti sugli elettrodi a potenziale non nullo (sorgenti di corrente),
    % appena dentro il fluido: le linee vanno dalla sorgente agli elettrodi a 0 V
    y_seed = [];  z_seed = [];
    for e = ELECTR.EL([ELECTR.EL.V] ~= 0)
        ys = linspace(e.yc - ELECTR.Length/2, e.yc + ELECTR.Length/2, 60);
        zs = abs(e.z - 0.05)*ones(size(ys));
        y_seed = [y_seed, ys];  z_seed = [z_seed, zs]; %#ok<AGROW>
    end
end
streams = stream2(y, z, J_y, J_z, y_seed, z_seed);
figure('Name', 'Linee di corrente')
streamline(streams)
axis equal
xlim([0 CHANN.Length]); ylim([0 CHANN.Height])
xlabel('L [\mum]'); ylabel('H [\mum]')
title('Current density streamlines on plane x = 0')
drawnow
end
