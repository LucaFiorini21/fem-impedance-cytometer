function [CHANN, ELECTR, PART, FEM, SIM] = LoadParameters()
% LOADPARAMETERS  Parametri del citometro ad impedenza coplanare (Esercitazione 8).
%
%   [CHANN, ELECTR, PART, FEM, SIM] = LoadParameters()
%
%   Tutte le lunghezze sono in micrometri [um]: la geometria FEM viene
%   costruita in um, per cui la corrente calcolata dal solutore va poi
%   convertita (vedi corrente_differenziale.m).
%
%   Per cambiare un parametro basta modificarlo qui: tutti gli script lo
%   leggono da questa funzione.

%% ---------------- Geometria del canale ----------------
% Procedimento: dimensioni del canale (asse y = direzione del flusso).
CHANN.Length = 150;   % [um] lunghezza (asse y, direzione del flusso)
CHANN.Width  =  20;   % [um] larghezza (asse x)
CHANN.Height =  30;   % [um] altezza   (asse z, il fondo e' z = 0)

%% ---------------- Geometria degli elettrodi ----------------
% Procedimento: dimensioni, gap e tensione degli elettrodi e numero di punti
% della griglia per integrare la corrente.
% Configurazione coplanare a 3 elettrodi sul fondo del canale:
%   elettrodo centrale (V = 1 V) + due laterali di misura (V = 0 V).
ELECTR.Length = 30;            % [um] dimensione lungo y
ELECTR.Width  = CHANN.Width;   % [um] dimensione lungo x
ELECTR.Height = 1;             % [um] spessore del cuboide "dummy" (serve solo
                               %      a creare la faccia dell'elettrodo)
ELECTR.Gap    = 10;            % [um] distanza BORDO-BORDO tra elettrodi adiacenti
ELECTR.V_app  = 1;             % [V]  potenziale applicato all'elettrodo centrale

% Numero di punti della griglia di integrazione sulla faccia di ciascun
% elettrodo laterale (slide: 10 lungo x e 30 lungo y)
ELECTR.n_x = 10;
ELECTR.n_y = 30;

%% ---------------- Proprieta' dei materiali ----------------
% Procedimento: permittivita' e conducibilita' di fluido e particella.
FEM.eps_fluid = 80;      % [-]   permittivita' relativa del fluido
FEM.sgm_fluid = 1.45;    % [S/m] conducibilita' del fluido
FEM.eps_part  = 2;       % [-]   permittivita' relativa della particella
FEM.sgm_part  = 1e-6;    % [S/m] conducibilita' della particella (isolante)

%% ---------------- Mesh ----------------
% Procedimento: dimensione massima degli elementi nel dominio e sulla particella.
FEM.Mesh_max_element_size_global  = 10;   % [um] Hmax su tutto il dominio
FEM.Mesh_max_element_size_refined = 0.8;  % [um] Hface sulla superficie della particella

%% ---------------- Particella (valori di default) ----------------
% Procedimento: raggio di default della particella.
PART.Radius = 5;         % [um] raggio (nel main viene sovrascritto per ogni caso)

%% ---------------- Posizioni simulate ----------------
% Procedimento: posizioni del centro della particella lungo y, altezza z e x.
% y: posizione del centro della particella lungo il canale
SIM.pos_y_vect = 15:5:135;            % [um]
SIM.n_pos_y    = numel(SIM.pos_y_vect);
% z: altezza del centro della particella dal fondo del canale
SIM.pos_z = 15;                        % [um] (nel main viene sovrascritta)
% x: posizione lungo la larghezza (0 = centro del canale)
SIM.pos_x = 0;                         % [um]
end
