function [I_diff, I_1, I_2] = corrente_differenziale(FEM_results, ELECTR)
% CORRENTE_DIFFERENZIALE  Correnti sui due elettrodi di misura e loro differenza.
%
%   [I_diff, I_1, I_2] = corrente_differenziale(FEM_results, ELECTR)
%
%   Per ciascun elettrodo di misura k = 1, 2 calcola la corrente che entra
%   nell'elettrodo dal fluido,
%       I_k = segno * integrale_{S_k} Jz dx dy
%   (segno = -1 per una faccia sul fondo, la cui normale uscente dal fluido e'
%   -z; +1 per una faccia sul soffitto), con un doppio trapz: prima lungo x,
%   poi lungo y. Restituisce I_diff = I_2 - I_1.
%
%   UNITA' DI MISURA: la geometria e' in um mentre sigma e' in S/m.
%   Il solutore calcola il gradiente del potenziale in V/um, quindi
%     J_FEM = sigma * V/um = 1e6 A/m^2
%   e integrando su un'area in um^2 (= 1e-12 m^2) si ottiene
%     I [A] = I_FEM * 1e6 * 1e-12 = I_FEM * 1e-6
%   Le correnti restituite sono gia' convertite in AMPERE.
%
% Procedimento: per ogni elettrodo di misura interpolo Jz sulla griglia della
% faccia, integro con doppio trapz (x poi y), applico il segno della normale e
% converto in ampere; infine I_diff = I_2 - I_1.

um2A = 1e-6;                     % fattore di conversione I_FEM -> A
I = zeros(1, 2);
for m = 1:2
    M  = ELECTR.M(m);
    J  = interpolateCurrentDensity(FEM_results, M.Xg, M.Yg, M.Zg);
    Jz = reshape(J.Jz, size(M.Xg));
    % trapz(xq, Jz, 2): integra lungo le colonne (x) -> vettore lungo y
    % trapz(yq, ...)  : integra lungo y -> scalare
    I(m) = M.segno * trapz(M.yq, trapz(M.xq, Jz, 2)) * um2A;
end
I_1 = I(1);  I_2 = I(2);
I_diff = I_2 - I_1;
end
