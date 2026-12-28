%% ESERCITAZIONE 8 - Verifica di convergenza della mesh
% Procedimento: fisso la geometria coplanare e una posizione della particella,
% ripeto simula_particella con Hmax e Hface sempre piu' piccoli e stampo la
% variazione percentuale di I_diff (corretta e non) rispetto alla mesh piu'
% fitta.
% Ripete la stessa simulazione (coplanare, r = 5 um, h = 15 um, y = 55 um) con
% mesh sempre piu' fitte e controlla che la corrente differenziale corretta non
% cambi in modo significativo. Serve a giustificare i parametri di mesh usati
% nel main (Hmax = 10 um, Hface = 0.8 um).

clc; clear; close all;
[CHANN, ELECTR0, ~, FEM0, SIM] = LoadParameters();
[g0, ELECTR] = crea_citometro_vuoto(CHANN, ELECTR0, 'coplanare', false);
pos = [SIM.pos_x, 55, 15];  r = 5;

Hmax_v  = [10 10 7 5];         % [um] dimensione massima globale
Hface_v = [0.8 0.5 0.5 0.5];   % [um] dimensione sulla superficie della particella

fprintf('%8s %8s %10s %14s %14s %14s %10s\n', 'Hmax', 'Hface', 'elementi', 'I_diff [nA]', 'raw [nA]', 'ghost [nA]', 't [s]');
for i = 1:numel(Hmax_v)
    FEM = FEM0;
    FEM.Mesh_max_element_size_global  = Hmax_v(i);
    FEM.Mesh_max_element_size_refined = Hface_v(i);
    o = simula_particella(g0, CHANN, ELECTR, FEM, r, pos, false);
    res(i,:) = [o.I_diff, o.I_diff_raw, o.I_ghost]*1e9; %#ok<SAGROW>
    fprintf('%8g %8g %10d %14.4f %14.4f %14.4f %10.1f\n', Hmax_v(i), Hface_v(i), o.nElem, res(i,:), o.t_solve);
end
fprintf('\nVariazione di I_diff corretta rispetto alla mesh piu'' fitta: %s %%\n', ...
        mat2str(100*(res(:,1)' - res(end,1))/abs(res(end,1)), 3));
fprintf('Variazione di I_diff NON corretta rispetto alla mesh piu'' fitta: %s %%\n', ...
        mat2str(100*(res(:,2)' - res(end,2))/abs(res(end,2)), 3));
