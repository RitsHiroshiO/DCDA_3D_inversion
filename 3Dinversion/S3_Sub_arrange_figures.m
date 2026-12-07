function S3_Sub_arrange_figures(fig, slot)
% S3_SUB_ARRANGE_FIGURES  Place the three figure windows of the inversion on one screen
%
%   S3_Sub_arrange_figures                  % arrange the latest three figures (see below)
%   S3_Sub_arrange_figures(fig, slot)       % move one figure; slot = 'left', 'topright'
%                                           % or 'bottomright'
%
%   Layout on the primary screen (any size, e.g. a laptop):
%     +---------------------+-----------------------+
%     |                     | Figure 2: stereonets  |
%     | Figure 1: residual  +-----------------------+
%     | diagnostics         | Figure 3: 3D surface  |
%     | (full height)       | of the differential   |
%     |                     | stress                |
%     +---------------------+-----------------------+
%   The figures are found by the start of their names ('Residual Diagnostics',
%   'Principal Stress Comparison', '3D Stress Response Surface'). If a name appears
%   more than once, the figure with the largest number (the newest one) is used.
%   Docked figures (for example in MATLAB Online) are not moved.
%   Based on fit_figures_to_screen.m (DCDA course, 27 Nov 2026).
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini).
% -------------------------------------------------------------------------

LEFT_W  = 0.60;    % width of the left column (fraction of the usable screen width)
TOP_H   = 0.45;    % height of the upper right window (fraction of the usable height)

if nargin >= 2
    place(fig, slot_rect(slot, LEFT_W, TOP_H));
    return;
end
names = {'Residual Diagnostics', 'Principal Stress Comparison', '3D Stress Response Surface'};
slots = {'left', 'topright', 'bottomright'};
for k = 1:numel(names)
    f = newest_figure(names{k});
    if ~isempty(f)
        place(f, slot_rect(slots{k}, LEFT_W, TOP_H));
    end
end
drawnow;
end

% ========================================================================
function r = slot_rect(slot, LEFT_W, TOP_H)
% Outer position [x y w h] in pixels of one slot on the primary screen.
MARGIN_LEFT = 8;  MARGIN_RIGHT = 8;     % gaps to the screen edges
MARGIN_TOP  = 30;                        % macOS menu bar
MARGIN_BOTTOM = 50;                      % Windows taskbar / macOS Dock
oldUnits = get(groot, 'Units');
set(groot, 'Units', 'pixels');
scr = get(groot, 'ScreenSize');
mon = get(groot, 'MonitorPositions');
set(groot, 'Units', oldUnits);
if isempty(mon), mon = scr; end
i = find(mon(:,1) == 1 & mon(:,2) == 1, 1);
if isempty(i), i = 1; end
p = mon(i, :);
if any(~isfinite(p)) || p(3) < 200 || p(4) < 200, p = scr; end
A = [p(1) + MARGIN_LEFT, p(2) + MARGIN_BOTTOM, ...
     p(3) - MARGIN_LEFT - MARGIN_RIGHT, p(4) - MARGIN_BOTTOM - MARGIN_TOP];
wL = round(A(3) * LEFT_W);
hT = round(A(4) * TOP_H);
switch lower(slot)
    case 'left'
        r = [A(1), A(2), wL, A(4)];
    case 'topright'
        r = [A(1) + wL, A(2) + A(4) - hT, A(3) - wL, hT];
    case 'bottomright'
        r = [A(1) + wL, A(2), A(3) - wL, A(4) - hT];
    otherwise
        error('slot must be left, topright or bottomright.');
end
end

% ========================================================================
function place(f, r)
% Set the outer position (including the title bar) of figure f.
if isempty(f) || ~isvalid(f), return; end
try
    if strcmpi(get(f, 'WindowStyle'), 'docked'), return; end
    if isprop(f, 'WindowState') && ~strcmpi(get(f, 'WindowState'), 'normal')
        set(f, 'WindowState', 'normal');
        drawnow;
    end
    u = get(f, 'Units');
    set(f, 'Units', 'pixels');
    set(f, 'OuterPosition', r);
    set(f, 'Units', u);
catch err
    fprintf('Could not move figure: %s\n', err.message);
end
end

% ========================================================================
function f = newest_figure(prefix)
% The figure whose name starts with prefix and whose number is the largest.
f = [];
figs = findall(groot, 'Type', 'figure');
best = -inf;
for k = 1:numel(figs)
    nm = get(figs(k), 'Name');
    n  = get(figs(k), 'Number');
    if isempty(n), n = 0; end
    if strncmp(nm, prefix, numel(prefix)) && n > best
        best = n;  f = figs(k);
    end
end
end
