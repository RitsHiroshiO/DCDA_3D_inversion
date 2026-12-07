function S3_Sub_axis_labels(P, ax)
% S3_SUB_AXIS_LABELS  Labels of the principal stress axes (created from the parameters)
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini). Equations, coefficients and
%      references were checked against the original papers.

xlabel(ax, sprintf('\\sigma_1 axis (%g MPa)', P.sigma1));
ylabel(ax, sprintf('\\sigma_2 axis (%g MPa)', P.sigma2));
zlabel(ax, sprintf('\\sigma_3 axis (%g MPa)', P.sigma3));
end
