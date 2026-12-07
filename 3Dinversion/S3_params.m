function P = S3_params()
% S3_PARAMS  Parameters for the course. Edit only this file; all scripts use it.
%
%   P = S3_params();
%
% [Basis of the values] (rock mechanics convention: compression positive,
%                         sigma1 >= sigma2 >= sigma3)
%   Assumed site: quartzite at about 3 km depth in a South African gold mine,
%   at a location where mining has reduced the minimum principal stress.
%   * sigma1 of about 100 MPa and sigma3 of a few to about 15 MPa are of the
%     same order as the stress estimated from cores in the source region of an
%     M2.2 event at 3.3 km depth in Mponeng mine
%     (Yabe et al., 2022, Pure Appl. Geophys. 179:1679-1700,
%      doi:10.1007/s00024-022-02999-w).
%   * Stress measured at 3.0 km depth in Moab Khotsong mine, with little mining
%     nearby, was about 75-78 / 58-65 / 29-42 MPa
%     (Ogasawara et al., 2013, RaSiM8, pp. 50-59).
%     With those values, neither core discing nor petal fractures occur in any
%     direction (a useful comparison in the course).
%   * UCS and T0 are assumed values for quartzite. Replace them with laboratory
%     values for real data.
%
%   Purpose: with these values, breakout, core discing and petal-type fractures
%   each occur in some borehole directions but not in others, and about half
%   of all directions are free of all three.
%
%   Participants should replace the values with those of their own site
%   (for example, a sandstone layer in a coal mine, or rock in other mines).
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini). Equations, coefficients and
%      references were checked against the original papers.
% -------------------------------------------------------------------------

P.sigma1 = 100;   % maximum principal stress [MPa]       (X axis)
P.sigma2 = 60;    % intermediate principal stress [MPa]  (Y axis)
P.sigma3 = 10;    % minimum principal stress [MPa]       (Z axis)
P.UCS    = 250;   % uniaxial compressive strength [MPa]
P.T0     = 10;    % tensile strength [MPa]

% Colour map: width of the white band (boundary +- band) and colour range
% (+- clim; values beyond this range take the darkest colour)
P.band        = 5;    % white band for breakout [MPa]
P.climBreak   = 60;   % colour range for breakout [MPa]
P.bandDisc    = 1;    % white band for core discing [MPa] (the criterion spans only a few MPa)
P.climDisc    = 10;   % colour range for core discing [MPa]
P.nGrid  = 181;   % number of grid divisions in each angle

% Display settings
P.fontSize = 14;      % font size of all text in the figures [pt] (for presentations)
P.lighting = 'none';  % 'none' : no lighting. Each colour maps to one value
                      %          (for reading values and for screenshots)
                      % 'soft' : weak lighting. Gives a 3-D look; the shaded side
                      %          becomes up to about 30% darker. Specular
                      %          reflection is off, so no white highlight can be
                      %          mistaken for the white band.
                      % 'full' : MATLAB default lighting (not suitable for reading values)

assert(P.sigma1 >= P.sigma2 && P.sigma2 >= P.sigma3, ...
       'Set the values so that sigma1 >= sigma2 >= sigma3.');
end
