%% S3_Discussion3_robust.m
% Robust option (automatic exclusion of outliers), which Ogasawara et al. (2024) did not do.
% robustOpt = 'on2': the inversion is first run with all 38 cores. Cores whose residual
% (standardized with the MAD) is larger than 1.8 are then excluded automatically, and the
% inversion is run again. Cores with high leverage (AE1206) are kept.
% Compare the excluded cores and the solution with those of S3_Discussion2_WoO (excluded by the analyst).
% Type your name when you are asked. In the list of cores, press [Accept all].
%
% Other modes: 'on'  (bisquare weights; no core is excluded)
%              'on1' (cores with large residuals AND cores with leverage > 2p/n are excluded)
% To compare the modes, change the third argument of S3_Main_3Dstress_inversion.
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

[mdl, mdl_twin, dataFile, logFile] = S3_Main_3Dstress_inversion(dataFile, beta0, 'on2');
if isempty(mdl), return; end            % [Quit] was pressed in a dialog
S3_Sub_inversion_3DSurface(mdl, dataFile, 'S3_Discussion3_robust: robust option on2 (automatic exclusion of large residuals)');
S3_Sub_arrange_figures;                  % Figure 1 left, Figure 2 top right, Figure 3 bottom right
fprintf('\nLog file: %s\n', logFile);
