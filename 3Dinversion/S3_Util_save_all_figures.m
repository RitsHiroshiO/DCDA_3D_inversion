function outDir = S3_Util_save_all_figures(outDir, res)
% S3_UTIL_SAVE_ALL_FIGURES  Save all open figures as PNG files
%
%   S3_Util_save_all_figures                  % saved in a new folder DCDA_3D_figures_<time>
%   S3_Util_save_all_figures(outDir)          % saved in the given folder
%   S3_Util_save_all_figures(outDir, 300)     % resolution [dpi] (default 200)
%
%   File names are Fig<number>_<figure name>.png. Useful when you compare several runs.
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini).
% -------------------------------------------------------------------------

if nargin < 1 || isempty(outDir)
    outDir = fullfile(pwd, ['DCDA_3D_figures_' char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'))]);
end
if nargin < 2 || isempty(res), res = 200; end
if ~exist(outDir, 'dir'), mkdir(outDir); end

figs = findall(groot, 'Type', 'figure');
if isempty(figs)
    fprintf('No open figures.\n');
    return;
end
[~, o] = sort([figs.Number]);
figs = figs(o);
for k = 1:numel(figs)
    f = figs(k);
    nm = f.Name;
    if isempty(nm), nm = 'Figure'; end
    nm = regexprep(nm, '[^A-Za-z0-9_\-]+', '_');
    nm = regexprep(nm, '_+', '_');
    nm = regexprep(nm, '^_|_$', '');
    if numel(nm) > 80, nm = nm(1:80); end
    fn = fullfile(outDir, sprintf('Fig%02d_%s.png', f.Number, nm));
    set(f, 'PaperPositionMode', 'auto');
    print(f, fn, '-dpng', sprintf('-r%d', res));
    fprintf('Saved: %s\n', fn);
end
fprintf('%d figures saved in %s\n', numel(figs), outDir);
end
