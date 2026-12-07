%% S3_Discussion1_WO.m
% Ogasawara et al. (2024), equal weights, with the outliers (WO in the figures and tables).
% All 38 cores are used with equal weights (robustOpt = 'off').
% Type your name when you are asked. In the list of cores, press [Accept all].
% Figures: residual diagnostics (4 plots, including Cook's Distance (Influence Check)),
%          stereonets of the twin solutions, and the 3D surface of the differential stress.
% The English log is saved in the folder DCDA_3D_logs.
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

[mdl, mdl_twin, dataFile, logFile] = S3_Main_3Dstress_inversion(dataFile, beta0, 'off');
if isempty(mdl), return; end            % [Quit] was pressed in a dialog
S3_Sub_inversion_3DSurface(mdl, dataFile, 'S3_Discussion1_WO: equal weights, all 38 cores (paper WO)');
S3_Sub_arrange_figures;                  % Figure 1 left, Figure 2 top right, Figure 3 bottom right
fprintf('\nLog file: %s\n', logFile);
