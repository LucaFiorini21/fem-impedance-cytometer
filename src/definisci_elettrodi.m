function EL = definisci_elettrodi(CHANN, ELECTR, config)
% DEFINISCI_ELETTRODI  Posizione, potenziale e ruolo di ogni elettrodo.
%
%   EL = definisci_elettrodi(CHANN, ELECTR, config)
%
%   config = 'coplanare'    : 3 elettrodi sul fondo (z = 0); centrale a V_app,
%                             laterali a 0 V e di misura (punti a, b)
%            'affacciato_c' : 2 elettrodi sul fondo + 2 sul soffitto (z = H),
%                             affacciati a coppie; V_app sui due superiori,
%                             misura sui due inferiori (punto c, facoltativo)
%            'affacciato_d' : stessa geometria; V_app su un superiore e su un
%                             inferiore in diagonale (superiore sinistro e
%                             inferiore destro), misura sugli altri due
%                             (inferiore sinistro e superiore destro) (punto d)
%
%   EL e' un vettore di strutture, una per elettrodo, con i campi
%     .yc     centro lungo y [um]
%     .lato   'basso' (faccia a z = 0) oppure 'alto' (faccia a z = H)
%     .z      quota della faccia dell'elettrodo [um]
%     .V      potenziale imposto [V]
%     .misura 0 = non misurato; 1 o 2 = elettrodo su cui si calcola I_1 o I_2
%     .nome   etichetta per i grafici
%
%   I_diff = I_2 - I_1, dove I_k e' la corrente che ENTRA nell'elettrodo k
%   dal fluido (vedi corrente_differenziale.m).
%
% Procedimento: calcolo il passo tra i centri degli elettrodi e, in base alla
% configurazione, creo l'elenco degli elettrodi con posizione, lato,
% potenziale e ruolo (eccitazione o misura 1/2).

V    = ELECTR.V_app;
H    = CHANN.Height;
mezz = CHANN.Length/2;
p    = ELECTR.Length + ELECTR.Gap;          % distanza centro-centro tra elettrodi adiacenti

mk = @(yc, lato, Vk, mis, nome) struct('yc', yc, 'lato', lato, ...
        'z', (strcmp(lato, 'alto'))*H, 'V', Vk, 'misura', mis, 'nome', nome);

switch config
    case 'coplanare'
        EL = [mk(mezz - p, 'basso', 0, 1, 'laterale 1 (misura)'), ...
              mk(mezz,     'basso', V, 0, 'centrale (V_{app})'), ...
              mk(mezz + p, 'basso', 0, 2, 'laterale 2 (misura)')];
    case 'affacciato_c'
        EL = [mk(mezz - p/2, 'basso', 0, 1, 'inferiore 1 (misura)'), ...
              mk(mezz + p/2, 'basso', 0, 2, 'inferiore 2 (misura)'), ...
              mk(mezz - p/2, 'alto',  V, 0, 'superiore 1 (V_{app})'), ...
              mk(mezz + p/2, 'alto',  V, 0, 'superiore 2 (V_{app})')];
    case 'affacciato_d'
        EL = [mk(mezz - p/2, 'basso', 0, 1, 'inferiore 1 (misura)'), ...
              mk(mezz + p/2, 'basso', V, 0, 'inferiore 2 (V_{app})'), ...
              mk(mezz - p/2, 'alto',  V, 0, 'superiore 1 (V_{app})'), ...
              mk(mezz + p/2, 'alto',  0, 2, 'superiore 2 (misura)')];
    otherwise
        error('Configurazione "%s" non prevista', config);
end
end
