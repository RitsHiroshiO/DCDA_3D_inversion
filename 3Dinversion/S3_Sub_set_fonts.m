function S3_Sub_set_fonts(fig, sz)
% S3_SUB_SET_FONTS  Change the font size of all text in a figure (tick labels, axis
%            labels, titles, subtitles, colour bars and text annotations)
%
%   S3_Sub_set_fonts(gcf, 14)
%
%   This is the same as the following one line, which can also be typed in the
%   Command Window after plotting (this file is not needed for it):
%     set(findall(gcf, '-property', 'FontSize'), 'FontSize', 14)
%   Use findall, not findobj: titles and colour-bar labels are hidden handles,
%   and findobj does not find them.
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini). Equations, coefficients and
%      references were checked against the original papers.

if nargin < 1 || isempty(fig), fig = gcf; end
if nargin < 2, sz = 14; end
set(findall(fig, '-property', 'FontSize'), 'FontSize', sz);
end
