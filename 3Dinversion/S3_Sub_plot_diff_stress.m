function S3_Sub_plot_diff_stress(P, ax)
% S3_SUB_PLOT_DIFF_STRESS  Surface of the in-plane differential stress normal to the
%                   borehole axis (the quantity measured by DCDA), half-cut view
%
%   * For a borehole along a principal axis, the in-plane differential stress
%     equals the diameter of one of the three Mohr circles:
%       sigma1 axis: sigma2 - sigma3,  sigma2 axis: sigma1 - sigma3 (maximum),
%       sigma3 axis: sigma1 - sigma2      -> black circles 'ko'
%   * The directions with zero in-plane differential stress ("pinch") lie in the
%     sigma1-sigma3 plane:
%       nx^2 = (sigma1-sigma2)/(sigma1-sigma3),  nz^2 = (sigma2-sigma3)/(sigma1-sigma3)
%     nz^2 equals the stress shape ratio Phi = (sigma2-sigma3)/(sigma1-sigma3)
%     (Angelier, 1979, Tectonophysics 56:T17-T26).  -> red dashed lines
%     The pinch directions give only the direction of the sigma2 axis and Phi;
%     they do not give stress magnitudes. Near the pinch the differential stress
%     is small, so the signal-to-noise ratio of DCDA is lowest there.
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini). Equations, coefficients and
%      references were checked against the original papers.

if nargin < 2 || isempty(ax), ax = gca; end
G = S3_Sub_inplane_stress(P, true);
s1 = P.sigma1;  s2 = P.sigma2;  s3 = P.sigma3;

surf(ax, G.X, G.Y, G.Z, G.dS, 'EdgeColor', 'none');
colormap(ax, parula);
cb = colorbar(ax);  cb.Label.String = 'In-plane differential stress \Delta\sigma_\perp [MPa]';
hold(ax, 'on');

% Mohr circle diameters (only the Y >= 0 side remains in the half-cut view)
d23 = s2 - s3;  d13 = s1 - s3;  d12 = s1 - s2;
plot3(ax, [d23, -d23], [0 0], [0 0], 'ko', 'MarkerSize', 7, 'MarkerFaceColor', 'k');
plot3(ax, 0, d13, 0,                 'ko', 'MarkerSize', 7, 'MarkerFaceColor', 'k');
plot3(ax, [0 0], [0 0], [d12, -d12], 'ko', 'MarkerSize', 7, 'MarkerFaceColor', 'k');
text(ax, d23*1.1, 0, 0,  sprintf('\\sigma_2-\\sigma_3 = %g', d23));
text(ax, 0, d13*1.08, 0, sprintf('\\sigma_1-\\sigma_3 = %g', d13));
text(ax, 0, 0, d12*1.15, sprintf('\\sigma_1-\\sigma_2 = %g', d12));

% Isotropic in-plane stress directions (pinch)
if s1 > s3
    nxp = sqrt((s1 - s2)/(s1 - s3));  nzp = sqrt((s2 - s3)/(s1 - s3));
    L = 0.6*d13;
    plot3(ax, [-L*nxp, L*nxp], [0 0], [-L*nzp, L*nzp], 'r--', 'LineWidth', 1.8);
    plot3(ax, [-L*nxp, L*nxp], [0 0], [ L*nzp, -L*nzp], 'r--', 'LineWidth', 1.8);
    text(ax, L*nxp, 0, L*nzp*1.15, sprintf('Pinch (\\Phi = n_z^2 = %.2f)', nzp^2), 'Color', 'r');
end
hold(ax, 'off');
axis(ax, 'equal');  grid(ax, 'on');
S3_Sub_axis_labels(P, ax);
title(ax, {'In-plane differential stress normal to the borehole axis', '(distance = \Delta\sigma_\perp, half-cut)'});
end
