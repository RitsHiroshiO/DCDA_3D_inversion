function S3_Sub_inversion_3DSurface(mdl, dataFile, modeLabel)
%% S3_Sub_inversion_3DSurface
% 【v9での修正（2026-11-18, Claude）】除外モード（on1/on2）で Cook の距離が NaN になる不具合を修正。
%   曲面の半径は、孔軸に直交する面内の差応力（differential stress, Funato and Ito, 2017）。
%   最大せん断応力はその半分（Ogasawara et al., 2024 の "absolute shear stress"）。
%   必要な補助関数: S3_params, S3_Sub_inplane_stress, S3_Sub_plot_diff_stress, S3_Sub_axis_labels,
%   S3_Sub_apply_view, S3_Sub_set_fonts（中身は背景理論 Session 1 の S1_Sub_* と同じ）, S3_Sub_arrange_figures。
%
% 逆解析結果(mdl)の3次元応力応答曲面上に、実測値・残差ベクトル・高テコ率点(AE1206)・
% 除外データ(×印)を重ね描きし、図上のクリック位置から別の初期値(beta0)の修正案を自動提案するスクリプト。
%
% 【使い方】
%   1) 先に逆解析を実行:
%      [mdl, mdl_twin, dataFile] = S3_Main_3Dstress_inversion('Ogasawara_et_al_2024_with_all_outliers.csv', [], 'on2');
%   2) 本関数を実行:
%      S3_Sub_inversion_3DSurface(mdl, dataFile, 'Mode = on2 (WoO: Keep AE1206)');
%   ※ 引数なしで実行した場合は、自動的に S3_Main_3Dstress_inversion() を呼び出します。
%
%   Ogasawara et al. (2026), DCDA_3D_inversion.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%   SPDX-License-Identifier: MIT

%% 1. 引数チェックと逆解析の実行
if nargin < 1 || isempty(mdl)
    [mdl, ~, dataFile] = S3_Main_3Dstress_inversion();
    if isempty(mdl), return; end      % ダイアログで Quit が選ばれた場合
elseif nargin < 2 || isempty(dataFile)
    [selectedFile, selectedPath] = uigetfile(...
        {'*.csv', 'CSV data file (*.csv)'; ...
         '*.txt;*.dat', 'Text file (*.txt, *.dat)'; ...
         '*.*', 'All files (*.*)'}, ...
        'Select the data file to overlay');
    if isequal(selectedFile, 0)
        error('No data file was selected.');
    end
    dataFile = fullfile(selectedPath, selectedFile);
end
dataFile = char(dataFile);

if nargin < 3 || isempty(modeLabel)
    modeLabel = '';
end

%% 2. 推定されたENU応力テンソルの固有値分解（主応力座標系への変換準備）
b = mdl.Coefficients.Estimate;
S_ENU = [b(1), b(2), b(3);
         b(2), b(4), b(5);
         b(3), b(5), b(6)];

[V_raw, D_raw] = eig(S_ENU);
[s_sorted, idx] = sort(diag(D_raw), 'descend'); % sigma1 >= sigma2 >= sigma3 の順に並べ替え
V = V_raw(:, idx);
if det(V) < 0
    V(:, 3) = -V(:, 3); % 右手系を保証
end

% 既存の S3_Sub_plot_diff_stress.m / S3_Sub_apply_view.m 用のパラメータ構造体を構築
if exist('S3_params', 'file')
    P = S3_params();
else
    P.nGrid = 181; P.fontSize = 14; P.lighting = 'soft';
end
P.sigma1 = round(s_sorted(1), 1);
P.sigma2 = round(s_sorted(2), 1);
P.sigma3 = round(s_sorted(3), 1);

%% 3. 観測データの読み込みと診断指標（重み・テコ率・Cookの距離）の取得
opts_tbl = detectImportOptions(dataFile);
opts_tbl.VariableNamingRule = 'preserve';
opts_tbl = setvartype(opts_tbl, 1:10, 'double');
opts_tbl = setvaropts(opts_tbl, 1:10, 'TreatAsMissing', {'', 'NA', 'NaN', 'nan', 'NULL'});
a_table = readtable(dataFile, opts_tbl);
a = table2array(a_table(:, 1:10));
N_rows = size(a, 1);

sigmadif   = a(:, 2);
sigmaaxial = a(:, 3);
ZE = a(:, 6); ZN = a(:, 7); ZU = a(:, 8);
difcos     = a(:, 9);

% mdl から観測変数 X_data と重み・除外フラグ w_all を取得
X_data = mdl.Variables{:, 1:4};
N_obs  = size(X_data, 1);
if ~isempty(mdl.Robust)
    w_all = mdl.Robust.Weights;
elseif ismember('Excluded', mdl.ObservationInfo.Properties.VariableNames)
    w_all = double(~mdl.ObservationInfo.Excluded);
elseif ismember('Weights', mdl.ObservationInfo.Properties.VariableNames)
    w_all = mdl.ObservationInfo.Weights;
else
    w_all = ones(N_obs, 1);
end

% 数値ヤコビアンからテコ率 h_ii と Cook's Distance を算出
p_params = numel(b);
J_curr   = zeros(N_obs, p_params);
eps_step = eps^(1/3);
for j = 1:p_params
    db = zeros(p_params, 1);
    h  = eps_step * max(abs(b(j)), 1.0);
    db(j) = h;
    J_curr(:, j) = (predict_stress_local(b + db, X_data) - predict_stress_local(b - db, X_data)) / (2 * h);
end
H_diag_all = sum((J_curr / (J_curr' * J_curr)) .* J_curr, 2);
% v9修正: 'Exclude' を使ったモード（on1/on2）では mdl.Residuals.Raw の除外行が NaN になり、
% 0*NaN = NaN で mse_w と Cook の距離がすべて NaN になっていた。
% 推定値 b から全データの残差を直接計算する（本体 v9 の第5節と同じ方法）。
y_all      = mdl.Variables{:, 5};
r_all      = y_all - predict_stress_local(b, X_data);
mse_w      = sum(w_all .* (r_all.^2)) / max(sum(w_all) - p_params, 1);
cookd_all  = ((r_all.^2) / (p_params * mse_w)) .* (H_diag_all ./ ((1 - H_diag_all).^2));

% 観測インデックスと元ファイル行番号の対応付け（第1行目の固定拘束条件を除く）
% v10: 解析者が一部のコアを除外した場合、mdl に入っている観測はファイルの一部だけになる。
% そのため、孔の方向と観測値が一致する行を探して対応付ける。
is_meas = false(N_obs, 1);
row_map = zeros(N_obs, 1);
val_file = sigmadif;
val_file(~isnan(sigmaaxial)) = sigmaaxial(~isnan(sigmaaxial));
used_rows = false(N_rows, 1);
for k = 1:N_obs
    cand = find(abs(ZE - X_data(k, 1)) < 1e-9 & abs(ZN - X_data(k, 2)) < 1e-9 & ...
                abs(ZU - X_data(k, 3)) < 1e-9 & ~used_rows);
    if X_data(k, 4) <= 2
        cand = cand(abs(val_file(cand) - y_all(k)) < 1e-9);
    end
    if ~isempty(cand)
        row_map(k) = cand(1);
        if X_data(k, 4) <= 2, used_rows(cand(1)) = true; end
        is_meas(k) = ~(cand(1) == 1 && X_data(k, 4) == 1);
    end
end
% mdl に入っていない行（解析者が除外したコア）
manual_excl_rows = find(~ismember((1:N_rows)', row_map));
manual_excl_rows = manual_excl_rows(manual_excl_rows > 1);

n_meas       = sum(is_meas);
lev_thresh   = 2 * p_params / n_meas;
thresh_cookd = 3 * mean(cookd_all(is_meas));

high_lev_rows = unique(row_map(is_meas & (H_diag_all > lev_thresh)));
outlier_rows  = unique(row_map(is_meas & (cookd_all > thresh_cookd)));
excl_rows     = unique([row_map(is_meas & (w_all < 0.85)); manual_excl_rows]);

% DCDA差応力データ（2行目以降）を主応力座標系へ変換
pts_obs   = []; % 実測値座標 [X, Y, Z]
pts_mod   = []; % 理論曲面上の座標 [X, Y, Z]
dcda_rows = []; % 元のファイル行番号
dcda_res  = []; % 残差 (obs - model)

for i = 2:N_rows
    if isnan(sigmaaxial(i)) && isnan(difcos(i)) && ~isnan(sigmadif(i))
        z_enu = [ZE(i); ZN(i); ZU(i)];
        z_enu = z_enu / norm(z_enu);
        
        % ENU座標系 -> 主応力座標系 (X=sigma1, Y=sigma2, Z=sigma3)
        n_prin = V' * z_enu;
        
        % 半割表示 (Y >= 0) に合わせて点対称折り返し（孔軸は +-n で等価）
        if n_prin(2) < 0
            n_prin = -n_prin;
        end
        
        % ローカルボアホール座標系でのモデル理論差応力
        Y_bh = [-z_enu(2); z_enu(1); 0]; Y_bh = Y_bh / norm(Y_bh);
        X_bh = [z_enu(1); z_enu(2); -(z_enu(1)^2 + z_enu(2)^2)/z_enu(3)]; X_bh = X_bh / norm(X_bh);
        T_bh = [X_bh, Y_bh, z_enu];
        s_bh = T_bh' * S_ENU * T_bh;
        dS_mod = sqrt(4 * s_bh(1,2)^2 + (s_bh(1,1) - s_bh(2,2))^2);
        dS_obs = sigmadif(i);
        
        pts_obs   = [pts_obs;   (dS_obs * n_prin)'];
        pts_mod   = [pts_mod;   (dS_mod * n_prin)'];
        dcda_rows = [dcda_rows; i];
        dcda_res  = [dcda_res;  dS_obs - dS_mod];
    end
end

%% 4. 3次元応答曲面の描画とデータ・残差の重ね描き（色弱/グレースケール対応）
figTitle = '3D Stress Response Surface & Residual Vectors';
if ~isempty(modeLabel)
    figTitle = sprintf('%s [%s]', figTitle, modeLabel);
end
fig = figure('Color', 'w', 'Position', [80, 80, 1040, 760], 'Name', figTitle);
if exist('S3_Sub_arrange_figures', 'file')
    S3_Sub_arrange_figures(fig, 'bottomright');   % final size first: the layout below depends on it
    drawnow;
end
ax = axes(fig);

% 既存の S3_Sub_plot_diff_stress.m を利用して理論曲面を描画
S3_Sub_plot_diff_stress(P, ax);
hold(ax, 'on');

% (A) 残差線分（理論曲面上の点 <-> 実測点）：色弱・グレースケール両対応（濃赤実線 vs 濃青破線）
for k = 1:size(pts_obs, 1)
    if dcda_res(k) >= 0
        lineCol = [0.82, 0.08, 0.08]; % 正の残差（曲面より外側）: 濃赤・実線
        lineSty = '-';
    else
        lineCol = [0.00, 0.45, 0.70]; % 負の残差（曲面より内側）: 濃青・破線
        lineSty = '--';
    end
    plot3(ax, [pts_mod(k,1), pts_obs(k,1)], ...
              [pts_mod(k,2), pts_obs(k,2)], ...
              [pts_mod(k,3), pts_obs(k,3)], ...
              'LineStyle', lineSty, 'Color', lineCol, 'LineWidth', 1.8);
end

% (B) 理論曲面上の予測点（白抜き黒丸）
h_mod = plot3(ax, pts_mod(:,1), pts_mod(:,2), pts_mod(:,3), ...
              'ko', 'MarkerSize', 5, 'MarkerFaceColor', 'w', ...
              'DisplayName', 'Model Prediction (on surface)');

% (C) 通常の実測点（グレー丸）
is_hl_pt   = ismember(dcda_rows, high_lev_rows);
is_out_pt  = ismember(dcda_rows, outlier_rows);
is_excl_pt = ismember(dcda_rows, excl_rows);
is_norm_pt = ~(is_hl_pt | is_out_pt | is_excl_pt);

leg_handles = [h_mod];

if any(is_norm_pt)
    h_obs = plot3(ax, pts_obs(is_norm_pt,1), pts_obs(is_norm_pt,2), pts_obs(is_norm_pt,3), ...
                  'ko', 'MarkerSize', 7, 'MarkerFaceColor', [0.55, 0.55, 0.55], ...
                  'DisplayName', sprintf('DCDA Observed (Red-solid: +res,\nBlue-dashed: -res)'));
    leg_handles(end+1) = h_obs;
end

% (D) 高テコ率点（AE1206 など: 太枠シアン/青菱形 + ラベル）
if any(is_hl_pt)
    h_hl = plot3(ax, pts_obs(is_hl_pt,1), pts_obs(is_hl_pt,2), pts_obs(is_hl_pt,3), ...
                 'kd', 'MarkerSize', 12, 'MarkerEdgeColor', [0.00, 0.45, 0.70], ...
                 'MarkerFaceColor', [0.35, 0.70, 0.90], 'LineWidth', 2.2, ...
                 'DisplayName', 'High Leverage Point (e.g., AE1206)');
    leg_handles(end+1) = h_hl;
    for idx_h = find(is_hl_pt)'
        status_str = '';
        if is_excl_pt(idx_h), status_str = ' [EXCLUDED]'; end
        text(ax, pts_obs(idx_h,1)*1.04, pts_obs(idx_h,2)*1.04, pts_obs(idx_h,3)*1.04 + 1.5, ...
             sprintf(' Row %d (High-Lev%s)', dcda_rows(idx_h), status_str), ...
             'Color', [0.00, 0.35, 0.60], 'FontWeight', 'bold', 'FontSize', 10.5);
    end
end

% (E) クックの距離が大きい外れ値候補（濃赤四角＋行番号ラベル）
if any(is_out_pt)
    h_out = plot3(ax, pts_obs(is_out_pt,1), pts_obs(is_out_pt,2), pts_obs(is_out_pt,3), ...
                  'ks', 'MarkerSize', 11, 'MarkerFaceColor', [0.82, 0.08, 0.08], ...
                  'LineWidth', 1.8, 'DisplayName', 'Large Residual / Large Cook''s D');
    leg_handles(end+1) = h_out;
    for idx_o = find(is_out_pt)'
        if ~is_hl_pt(idx_o)
            text(ax, pts_obs(idx_o,1)*1.04, pts_obs(idx_o,2)*1.04, pts_obs(idx_o,3)*1.04, ...
                 sprintf(' Row %d (res=%+.1f)', dcda_rows(idx_o), dcda_res(idx_o)), ...
                 'Color', [0.75, 0.05, 0.05], 'FontWeight', 'bold', 'FontSize', 10.5);
        end
    end
end

% (F) 除外／大幅減重されたデータ点に太い黒「×」印を重ね描き
if any(is_excl_pt)
    h_ex = plot3(ax, pts_obs(is_excl_pt,1), pts_obs(is_excl_pt,2), pts_obs(is_excl_pt,3), ...
                 'kx', 'MarkerSize', 14, 'LineWidth', 2.6, ...
                 'DisplayName', 'Excluded / Downweighted (x)');
    leg_handles(end+1) = h_ex;
end

hLeg = legend(ax, leg_handles, 'Location', 'northeast', 'FontSize', 10);

% Title in three lines. modeLabel (e.g. 'S3_Discussion1_WO: ...') is escaped so that
% '_' is not shown as a subscript by the TeX interpreter.
ttl3 = sprintf('(\\sigma_1=%.1f, \\sigma_2=%.1f, \\sigma_3=%.1f MPa)', P.sigma1, P.sigma2, P.sigma3);
if ~isempty(modeLabel)
    ttl = {strrep(modeLabel, '_', '\_'), '- 3D Stress Response Surface & DCDA Residuals', ttl3};
else
    ttl = {'3D Stress Response Surface & DCDA Residuals', ttl3};
end
title(ax, '');                         % the title is written at the top left of the window (below)

% S3_Sub_apply_view と S3_Sub_set_fonts の安全な適用
if exist('S3_Sub_apply_view', 'file') && exist('S3_Sub_set_fonts', 'file')
    S3_Sub_apply_view(P, ax, 35, 20);
else
    view(ax, 35, 20);
    srf = findobj(ax, 'Type', 'surface');
    if strcmp(P.lighting, 'soft')
        set(srf, 'AmbientStrength', 0.7, 'DiffuseStrength', 0.35, ...
                 'SpecularStrength', 0, 'BackFaceLighting', 'lit');
        camlight(ax, 'headlight');
        lighting(ax, 'gouraud');
    end
end

% Layout for a small window (bottom right of the screen, see S3_Sub_arrange_figures).
% S3_Sub_apply_view resets all font sizes to P.fontSize, so the sizes are set here, after it.
% All positions are normalized: they follow the window when it is resized.
set(findobj(ax, 'Type', 'text'), 'FontSize', 10);    % labels on the surface
ax.FontSize = 11;                                     % ticks and axis labels
% Title: a text box at the top left of the window, not centred over the axes. A centred title
% runs off the left edge of a small window. Long lines wrap inside the box.
annotation(fig, 'textbox', [0.01, 0.78, 0.98, 0.21], 'String', ttl, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'FontWeight', 'bold', ...
    'FontSize', 12, 'EdgeColor', 'none', 'FitBoxToText', 'off', 'Interpreter', 'tex');
cb = findall(fig, 'Type', 'colorbar');
if ~isempty(cb)
    cb = cb(1);
    cb.Label.String = '';                             % the vertical label is replaced below
    cb.FontSize = 10;
    cb.Units = 'normalized';
    cb.Position = [0.905, 0.05, 0.022, 0.25];         % manual position (fixed again below)
end
ax.Units = 'normalized';
ax.Position = [0.06, 0.07, 0.60, 0.69];
hLeg.FontSize = 10;
hLeg.Units = 'normalized';
hLeg.Location = 'none';
drawnow;
lp = hLeg.Position;
hLeg.Position = [0.99 - lp(3), 0.76 - lp(4), lp(3), lp(4)];   % upper right, under the title
if ~isempty(cb)
    % Horizontal label above a short colour bar at the lower right. The colour bar is made
    % shorter if the window is small, so that the label does not overlap the legend.
    hTxt = annotation(fig, 'textbox', [0.6, 0.3, 0.3, 0.1], ...
        'String', {'In-plane differential', 'stress \Delta\sigma_\perp [MPa]'}, ...
        'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', ...
        'EdgeColor', 'none', 'FontSize', 10, 'FitBoxToText', 'on', 'Margin', 1);
    drawnow;
    tp   = hTxt.Position;                             % [x y w h], normalized
    legB = hLeg.Position(2);
    cbH  = max(0.10, min(0.28, legB - 0.02 - tp(4) - 0.06));
    cb.Position   = [0.905, 0.05, 0.022, cbH];
    hTxt.Position = [0.99 - tp(3), 0.05 + cbH + 0.01, tp(3), tp(4)];
end

%% 5. クリックによる初期値修正案の提案コールバックを設定
G_surf = S3_Sub_inplane_stress(P, true);
valid_mask = ~isnan(G_surf.X);
surf_pts = [G_surf.X(valid_mask), G_surf.Y(valid_mask), G_surf.Z(valid_mask)];
all_pickable_pts = [surf_pts; pts_obs];

h_click = plot3(ax, NaN, NaN, NaN, 'yh', 'MarkerSize', 16, 'MarkerEdgeColor', 'k', ...
                'MarkerFaceColor', 'y', 'LineWidth', 1.5, 'HandleVisibility', 'off');

state.ax        = ax;
state.pts       = all_pickable_pts;
state.S_ENU     = S_ENU;
state.V         = V;
state.s_sorted  = s_sorted;
state.h_click   = h_click;
state.dataFile  = dataFile;

set(fig, 'WindowButtonDownFcn', @(src, evt) onSurfaceClick(src, evt, state));

fprintf('3D surface drawn: %s (sigma1=%.1f, sigma2=%.1f, sigma3=%.1f MPa)\n', ...
        modeLabel, P.sigma1, P.sigma2, P.sigma3);
end

%% ========================================================================
% コールバック関数: クリック位置の3D座標を特定し初期値修正案を提案
% ========================================================================
function onSurfaceClick(src, ~, state)
    if ~strcmp(get(src, 'SelectionType'), 'normal')
        return;
    end
    
    ax = state.ax;
    cp = get(ax, 'CurrentPoint');
    p1 = cp(1, :);
    p2 = cp(2, :);
    ray_dir = p2 - p1;
    ray_len = norm(ray_dir);
    if ray_len == 0, return; end
    ray_unit = ray_dir / ray_len;
    
    vecs = state.pts - p1;
    proj = vecs * ray_unit';
    closest_on_ray = p1 + proj * ray_unit;
    perp_dist = sqrt(sum((state.pts - closest_on_ray).^2, 2));
    [~, min_idx] = min(perp_dist);
    
    p_click = state.pts(min_idx, :);
    r_click = norm(p_click);
    if r_click < 1e-6, return; end
    n_prin = (p_click / r_click)';
    
    set(state.h_click, 'XData', p_click(1), 'YData', p_click(2), 'ZData', p_click(3));
    
    S_ENU    = state.S_ENU;
    V        = state.V;
    s_sorted = state.s_sorted;
    sUU_ref  = S_ENU(3, 3);
    
    v_click_enu = V * n_prin;
    v_click_enu = v_click_enu / norm(v_click_enu);
    
    % 案A: クリック方位を最大差応力の山 (sigma2軸) に据えた回転初期値
    v2_new = v_click_enu;
    up_vec = [0; 0; 1];
    v1_proj = up_vec - dot(up_vec, v2_new) * v2_new;
    if norm(v1_proj) < 0.1
        v1_proj = V(:,1) - dot(V(:,1), v2_new) * v2_new;
    end
    v1_new = v1_proj / norm(v1_proj);
    v3_new = cross(v1_new, v2_new);
    V_rot = [v1_new, v2_new, v3_new];
    
    d13_new = max(r_click, 30);
    s1_rot = sUU_ref + 0.15 * d13_new;
    s3_rot = s1_rot - d13_new;
    s2_rot = 0.5 * (s1_rot + s3_rot);
    S_rot = V_rot * diag([s1_rot, s2_rot, s3_rot]) * V_rot';
    beta_rot = [S_rot(1,1), S_rot(1,2), S_rot(1,3), S_rot(2,2), S_rot(2,3), sUU_ref];
    
    % 案B: 双子の共役解
    S_conj = 2 * sUU_ref * eye(3) - S_ENU;
    beta_conj = [S_conj(1,1), S_conj(1,2), S_conj(1,3), S_conj(2,2), S_conj(2,3), sUU_ref];
    
    % 案C: くびれ方向からの主応力比調整
    phi_new = min(max(n_prin(3)^2, 0.05), 0.95);
    s2_phi = s_sorted(3) + phi_new * (s_sorted(1) - s_sorted(3));
    S_phi = V * diag([s_sorted(1), s2_phi, s_sorted(3)]) * V';
    beta_phi = [S_phi(1,1), S_phi(1,2), S_phi(1,3), S_phi(2,2), S_phi(2,3), sUU_ref];
    
    fprintf('\n--- [Initial values suggested from the clicked point] ---\n');
    fprintf('Clicked point (principal-stress frame): X=%.1f, Y=%.1f, Z=%.1f (differential stress = %.1f MPa)\n', ...
            p_click(1), p_click(2), p_click(3), r_click);
    fprintf('Clicked direction (ENU direction cosines): [ZE=%.3f, ZN=%.3f, ZU=%.3f]\n\n', ...
            v_click_enu(1), v_click_enu(2), v_click_enu(3));
        
    fprintf('> Option A: initial value rotated so that the clicked direction is the peak of differential stress (sigma2 axis):\n');
    fprintf('  beta0_A = [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f];\n', beta_rot);
    fprintf('  mdl_A = S3_Main_3Dstress_inversion(''%s'', beta0_A, ''on2'');\n\n', state.dataFile);
    
    fprintf('> Option B: initial value that moves to the other local minimum (twin conjugate solution):\n');
    fprintf('  beta0_B = [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f];\n', beta_conj);
    fprintf('  mdl_B = S3_Main_3Dstress_inversion(''%s'', beta0_B, ''on2'');\n\n', state.dataFile);
    
    fprintf('> Option C: initial value that takes the clicked direction as the pinch (Phi = %.2f):\n', phi_new);
    fprintf('  beta0_C = [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f];\n', beta_phi);
    fprintf('  mdl_C = S3_Main_3Dstress_inversion(''%s'', beta0_C, ''on2'');\n', state.dataFile);
    fprintf('--------------------------------------------------\n');
end

%% ========================================================================
% ローカル関数: 理論値計算（テコ率評価用）
% ========================================================================
function y_pred = predict_stress_local(beta, X_data)
    N_data = size(X_data, 1);
    y_pred = zeros(N_data, 1);
    S = [beta(1), beta(2), beta(3);
         beta(2), beta(4), beta(5);
         beta(3), beta(5), beta(6)];
    for k = 1:N_data
        Z = [X_data(k, 1); X_data(k, 2); X_data(k, 3)];
        Z = Z / norm(Z);
        % 孔軸に直交する面内の座標軸（v11修正：水平孔・鉛直孔で NaN にならないようにした）
        Y = [-Z(2); Z(1); 0];
        if norm(Y) < 1e-9, Y = [0; 1; 0]; end   % 鉛直孔：Y を北にとる
        Y = Y / norm(Y);
        if Z(3) > 0, X_vec = cross(Y, Z); else, X_vec = cross(Z, Y); end   % 旧式と同じ向き（水平孔も含む）
        X_vec = X_vec / norm(X_vec);
        Transform = [X_vec, Y, Z];
        sigma_local = Transform' * S * Transform;
        eq_type = X_data(k, 4);
        if eq_type == 1
            y_pred(k) = sigma_local(3, 3);
        elseif eq_type == 2
            y_pred(k) = sqrt(4 * sigma_local(1, 2)^2 + (sigma_local(1, 1) - sigma_local(2, 2))^2);
        elseif eq_type == 3
            y_pred(k) = sigma_local(1, 1) - sigma_local(2, 2);
        elseif eq_type == 4
            y_pred(k) = 2 * sigma_local(1, 2);
        end
    end
end
