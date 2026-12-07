%% S3_Discussion2_WoO.m
% Ogasawara et al. (2024), equal weights, without the outliers (WoO in the figures and tables).
% As in the paper, the analyst excludes the three cores with large residuals
% (rows 14, 25 and 26), and the other 35 cores are used with equal weights
% (robustOpt = 'off', rows given with 'Exclude').
% Row numbers are the rows of the data file (row 1 = vertical-stress constraint).
%   Row 14 = a core of PL0202 (just below a tunnel); rows 25 and 26 = cores of RF0208 (near a fault).
% Type your name when you are asked (the list of cores does not open).
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini).
% -------------------------------------------------------------------------

dataFile = 'Ogasawara_et_al_2024_with_all_outliers.csv';
beta0    = [60, 5, -15, 70, -10, 99];   % initial values (sigma_EE, EN, EU, NN, NU, UU [MPa])
excludeRows = [14 25 26];

[mdl, mdl_twin, dataFile, logFile] = S3_Main_3Dstress_inversion(dataFile, beta0, 'off', ...
                                                              'Exclude', excludeRows);
if isempty(mdl), return; end            % [Quit] was pressed in a dialog
S3_Sub_inversion_3DSurface(mdl, dataFile, 'S3_Discussion2_WoO: equal weights, rows 14, 25, 26 excluded (paper WoO)');
S3_Sub_arrange_figures;                  % Figure 1 left, Figure 2 top right, Figure 3 bottom right
fprintf('\nLog file: %s\n', logFile);
