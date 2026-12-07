function [mdl, mdl_twin, dataFile, logFile] = S3_Main_3Dstress_inversion(dataFile, beta0, robustOpt, varargin)
%% S3_Main_3Dstress_inversion (v10): DRA/DCDAデータによる3次元地殻応力テンソル逆解析
%  現在の収束解(Solution 1)に加え、双子の共役解(Solution 2)も自動計算して比較します。
%  DCDAの観測値は、孔軸に直交する面内の差応力（differential stress = 面内の最大と
%  最小の主応力の差。Funato and Ito, 2017）。最大せん断応力はその半分。
%  Ogasawara et al. (2024) は同じ量を "absolute shear stress" と表記している。
%
% 【使い方】
%   S3_Main_3Dstress_inversion                        % 既定のCSV、既定の初期値、'off'
%   S3_Main_3Dstress_inversion([], [], 'on2')         % モードだけ指定
%   [mdl, mdl_twin, dataFile, logFile] = S3_Main_3Dstress_inversion(file, beta0, mode);
%   ダイアログを出さずに実行（デモ用）:
%   S3_Main_3Dstress_inversion(file, beta0, 'off', 'Analyst', 'Demo', 'Exclude', [14 25 26], ...
%                           'KeepFigures', true)
%
% 【入力】
%   dataFile  : 観測データCSV（省略時は Ogasawara_et_al_2024_with_all_outliers.csv、
%               見つからなければ uigetfile で選択）
%   beta0     : 初期値 [sEE, sEN, sEU, sNN, sNU, sUU]（省略時は [60, 5, -15, 70, -10, 99]）
%   robustOpt : 'off' | 'on' | 'on1' | 'on2'（省略時は 'off'）
%   名前と値の組（省略可）:
%     'Analyst'     : 解析者名（指定するとダイアログを出さない）
%     'Exclude'     : 解析から外す行番号（データファイルの行番号, 1行目=拘束行は外せない）。
%                     指定するとダイアログを出さない（[] なら全データ）
%     'KeepFigures' : true なら最初に close all しない（デモで図を並べるため）
%     'LogDir'      : ログを書き出すフォルダー（既定: 現在のフォルダーの DCDA_3D_logs）
% 【出力】
%   mdl, mdl_twin : Solution 1 と Solution 2 の NonLinearModel
%   dataFile      : 読み込んだデータファイル
%   logFile       : 解析ログ（英文の md ファイル）
%
% 【v10での変更点（2026-11-19, Claude）】
%   1) 冒頭で clc; close all を実行（'KeepFigures', true で close all を省略）。
%   2) 解析者名をダイアログで入力し、除外するコアを一覧から選ぶ
%      （Accept all / Exclude those selected / Quit）。
%   3) 解析ログを英文の md ファイルに書き出す（コマンドウィンドウは日本語のまま）。
%   4) 主応力が決まったら S3_Sub_core_damage_risk.m を呼び、各孔のボアホールブレークアウト
%      (BHB) とコアディスキング (CD) のリスクを S3_params.m の強度で判定する
%      （除外したコアも計算）。
%   5) 各孔の孔軸直交面内の最大主応力 sigma_p1 の方位を計算し、表にしてログに書く
%      （コマンドウィンドウには出さない）。
%   6) ログを docx に変換する pandoc のコマンドをコメント行で用意（本関数の末尾）。
%   8) コマンドウィンドウと図の文字をすべて英語に（2026-11-19）。除外を勧めていると受け取られない
%      よう、Cook の距離の図のタイトルを 'Cook''s Distance (Influence Check)'、凡例を 'High Leverage' に変更。
%   7) データの ZU の符号を修正（2026-11-19）。孔はすべて下向きなので、東・北・上の右手系では
%      ZU < 0。旧データ（ZU > 0）では主応力の方位が真の方位から180°ずれていた（大きさ・傾斜・
%      残差は同じ）。これに合わせ、既定の初期値を [60, 5, 15, 70, 10, 99] から
%      [60, 5, -15, 70, -10, 99] に変更（旧データでの旧初期値を180°回したもの。
%      'on2' で論文 WoO と同じ極小に収束する）。
% 【v9での修正点（2026-11-18, Claude）】
%   多点初期値による局所解チェック、残差SDと拘束行を除くR^2の表示。
% 【v8での主な改良点】
%   robustOpt の4モード、除外点の×印、軸ラベル、ステレオネットのタイトル位置。
%
% 必要なファイル: S3_params.m, S3_Sub_kaga2003_discing.m, S3_Sub_core_damage_risk.m
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini). Equations, coefficients and
%      references were checked against the original papers.

%% 0. 名前と値の組
ip = inputParser;
addParameter(ip, 'Analyst', []);
addParameter(ip, 'Exclude', NaN);
addParameter(ip, 'KeepFigures', false);
addParameter(ip, 'LogDir', fullfile(pwd, 'DCDA_3D_logs'));
parse(ip, varargin{:});
opt = ip.Results;

clc;
if ~opt.KeepFigures, close all; end

mdl = []; mdl_twin = []; logFile = '';

%% 1. 初期設定と引数のデフォルト処理
set(0, 'defaultaxesfontsize', 14);
set(0, 'defaulttextfontsize', 14);

defaultFile = 'Ogasawara_et_al_2024_with_all_outliers.csv';
codeDir = fileparts(mfilename('fullpath'));
if nargin < 1 || isempty(dataFile)
    if isfile(defaultFile)
        dataFile = defaultFile;
    elseif isfile(fullfile(codeDir, defaultFile))
        dataFile = fullfile(codeDir, defaultFile);
    else
        [selectedFile, selectedPath] = uigetfile( ...
            {'*.csv', 'CSV data file (*.csv)'; '*.*', 'All files (*.*)'}, ...
            'Select the CSV data file to analyse');
        if isequal(selectedFile, 0)
            fprintf('No file was selected. Stopped.\n');
            dataFile = '';
            return;
        end
        dataFile = fullfile(selectedPath, selectedFile);
    end
end
dataFile = char(dataFile);
if ~isfile(dataFile)
    error('Data file "%s" was not found. Check the path.', dataFile);
end

if nargin < 2 || isempty(beta0)
    beta0 = [60, 5, -15, 70, -10, 99];   % 正断層型の応力場を想定した既定の初期値
end
if nargin < 3 || isempty(robustOpt)
    robustOpt = 'off';
end
robustOpt = lower(char(robustOpt));
if ~ismember(robustOpt, {'off', 'on', 'on1', 'on2'})
    error('robustOpt must be ''off'', ''on'', ''on1'' or ''on2''.');
end
is_robust_mode = ~strcmp(robustOpt, 'off');

if exist('S3_params', 'file') ~= 2 || exist('S3_Sub_kaga2003_discing', 'file') ~= 2 || ...
        exist('S3_Sub_core_damage_risk', 'file') ~= 2
    error(['S3_params.m, S3_Sub_kaga2003_discing.m or S3_Sub_core_damage_risk.m was not found. ', ...
           'Put them in the same folder as this function.']);
end
P = S3_params();

%% 2. CSVデータ（全行）の読み込み
opts_tbl = detectImportOptions(dataFile);
opts_tbl.VariableNamingRule = 'preserve';
opts_tbl = setvartype(opts_tbl, 1:10, 'double');
opts_tbl = setvaropts(opts_tbl, 1:10, 'TreatAsMissing', {'', 'NA', 'NaN', 'nan', 'NULL'});
txtCols = intersect(opts_tbl.VariableNames, {'Rocktype', 'HoleName', 'CoreName'}, 'stable');
if ~isempty(txtCols), opts_tbl = setvartype(opts_tbl, txtCols, 'char'); end
T_all = readtable(dataFile, opts_tbl);
a_all = table2array(T_all(:, 1:10));
N_rows = size(a_all, 1);

vn = T_all.Properties.VariableNames;
rowNo = (1:N_rows)';
if ismember('HoleName', vn), holeName = string(T_all.HoleName); else, holeName = "Row " + string(rowNo); end
if ismember('CoreName', vn), coreName = string(T_all.CoreName); else, coreName = "Row " + string(rowNo); end
if ismember('Rocktype', vn), rockType = string(T_all.Rocktype); else, rockType = repmat("", N_rows, 1); end

%% 3. 解析者名と除外コアの選択
analyst = opt.Analyst;
if isempty(analyst)
    ans_dlg = inputdlg('Name of the analyst:', 'Analyst', [1 50]);
    if isempty(ans_dlg)
        fprintf('The analyst name was cancelled. Stopped.\n');
        return;
    end
    analyst = strtrim(ans_dlg{1});
end
analyst = char(analyst);
if isempty(analyst), analyst = 'not given'; end

if isnumeric(opt.Exclude) && isscalar(opt.Exclude) && isnan(opt.Exclude)
    items = cell(N_rows - 1, 1);
    for i = 2:N_rows
        items{i-1} = sprintf('%2d  %-8s  %-16s  %6.1f MPa  %s', i, holeName(i), coreName(i), ...
                             a_all(i, 2), rockType(i));
    end
    [action, sel] = ask_exclusion(items, dataFile);
    switch action
        case 'quit'
            fprintf('Quit was selected. Stopped.\n');
            return;
        case 'accept'
            manualExcl = [];
        case 'exclude'
            manualExcl = sel(:)' + 1;    % 一覧の1番目 = データファイルの2行目
            if isempty(manualExcl)
                fprintf('No core was selected; all data are used.\n');
            end
    end
else
    manualExcl = unique(opt.Exclude(:)');
    manualExcl = manualExcl(manualExcl >= 2 & manualExcl <= N_rows);
end
isManualExcl = false(N_rows, 1);
isManualExcl(manualExcl) = true;

%% 4. 解析ログ（英文 md）を開く
if ~isfolder(opt.LogDir), mkdir(opt.LogDir); end
stamp   = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
logFile = fullfile(opt.LogDir, sprintf('DCDA_3Dinversion_Log_%s_%s.md', robustOpt, stamp));
fid = fopen(logFile, 'w', 'n', 'UTF-8');
if fid < 0
    error('Cannot open the log file "%s".', logFile);
end
cleanupObj = onCleanup(@() close_if_open(fid)); %#ok<NASGU>

fprintf(fid, '# DCDA 3D Stress Inversion Log\n\n');
fprintf(fid, ['**This software does not decide which cores to exclude. The analyst decides, ' ...
              'and the software records the decision and the results.**\n\n']);
fprintf(fid, '- Date: %s\n- Analyst: %s\n- Data file: `%s`\n- Mode (robustOpt): `%s`\n', ...
        char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), analyst, dataFile, robustOpt);
fprintf(fid, '- Initial value beta0 = [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f] (sEE, sEN, sEU, sNN, sNU, sUU, MPa)\n', beta0);
fprintf(fid, '- Strength used for the risk evaluation (S3_params.m): UCS = %g MPa, T0 = %g MPa\n', P.UCS, P.T0);
fprintf(fid, ['- The DCDA value is the differential stress in the plane normal to the borehole axis ' ...
              '(Funato and Ito, 2017); the maximum shear stress is half of it ' ...
              '("absolute shear stress" in Ogasawara et al., 2024).\n']);
if isempty(manualExcl)
    fprintf(fid, '- Cores excluded by the analyst: none (Accept all)\n\n');
else
    fprintf(fid, '- Cores excluded by the analyst (row: hole, core):\n');
    for i = manualExcl
        fprintf(fid, '    - %d: %s, %s\n', i, holeName(i), coreName(i));
    end
    fprintf(fid, '\n');
end

say(fid, '=== Analysis started: %s (Robust = ''%s'') ===\n', dataFile, robustOpt);
say(fid, 'Analyst: %s\n', analyst);
say(fid, 'Initial value beta0 = [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f]\n', beta0);
if isempty(manualExcl)
    say(fid, 'Cores excluded by the analyst: none\n');
else
    say(fid, 'Cores excluded by the analyst (rows): %s\n', ...
        mat2str(manualExcl));
end

%% 5. 観測方程式用の変数を構築（全行と解析に使う行）
[y_all, X_all, orig_all] = build_observations(a_all);
use_obs = ~isManualExcl(orig_all);
y        = y_all(use_obs);
X        = X_all(use_obs, :);
orig_row = orig_all(use_obs);
is_constraint = (orig_row == 1) & (X(:, 4) == 1);

%% 6. 逆解析前の掘削孔配置診断（ランク落ち・条件数チェック）
fprintf(fid, '\n## Pre-inversion diagnosis of the borehole set\n\n```text\n');
J0 = compute_numerical_jacobian(beta0(:), X);
F0 = J0' * J0;
eig_F0 = sort(eig(F0), 'ascend');
rank_J0 = rank(J0);
if eig_F0(1) <= 0, cond_F0 = Inf; else, cond_F0 = eig_F0(end) / eig_F0(1); end
Z_meas = X(~is_constraint, 1:3);
Z_norm = Z_meas ./ vecnorm(Z_meas, 2, 2);
flip_mask = Z_norm(:, 3) < 0;
Z_norm(flip_mask, :) = -Z_norm(flip_mask, :);
n_unique_dirs = size(uniquetol(Z_norm, 1e-3, 'ByRows', true), 1);

say(fid, '--- Pre-inversion diagnosis ---\n');
say(fid, '  Rank of the Jacobian       : %d / 6\n', rank_J0);
say(fid, '  Condition number of J''J   : %.2f (max/min eigenvalue = %.2e / %.2e)\n', ...
         cond_F0, eig_F0(end), eig_F0(1));
say(fid, '  Independent borehole directions: %d\n', n_unique_dirs);
COND_THRESHOLD = 1000;
if rank_J0 < 6 || ~isfinite(cond_F0) || cond_F0 > 1e12
    fprintf(fid, '```\n\n**Inversion impossible: the borehole set is rank deficient.**\n');
    fclose(fid);
    error(['Inversion impossible: the borehole set is rank deficient (rank = %d/6, condition number = %.2e, ', ...
           'independent directions = %d).\nThe six stress components cannot be determined uniquely. ', ...
           'Add boreholes in other directions (or axial stress data).'], ...
           rank_J0, cond_F0, n_unique_dirs);
elseif cond_F0 > COND_THRESHOLD
    say(fid, '  Judgement            : ill-conditioned (condition number > %d); the solution and its errors may be unstable.\n', ...
             COND_THRESHOLD);
else
    say(fid, '  Judgement            : good (condition number <= %d)\n', COND_THRESHOLD);
end
fprintf(fid, '```\n');

%% 7. fitnlm による非線形最小二乗推定（'off' / 'on' / 'on1' / 'on2'）
paramNames = {'\sigma_EE', '\sigma_EN', '\sigma_EU', '\sigma_NN', '\sigma_NU', '\sigma_UU'};
p_params   = numel(beta0);

mdl_base = fitnlm(X, y, @predict_stress, beta0, 'CoefficientNames', paramNames);
r_base   = mdl_base.Residuals.Raw;
lev_base = mdl_base.Diagnostics.Leverage;

idx_meas      = ~is_constraint;
r_meas_base   = r_base(idx_meas);
n_meas        = numel(r_meas_base);

lev_thresh    = 2 * p_params / n_meas;
mad_sigma     = median(abs(r_meas_base - median(r_meas_base))) / 0.6745;
if mad_sigma < 1e-12, mad_sigma = std(r_meas_base); end
std_res_mad   = abs(r_base) ./ (mad_sigma * sqrt(max(1 - lev_base, 0.05)));

is_high_lev_all  = (~is_constraint) & (lev_base > lev_thresh);
is_large_res_all = (~is_constraint) & (std_res_mad > 1.8);

opts = statset('nlinfit');
is_excluded_all = false(size(y));

switch robustOpt
    case 'off'
        mdl = mdl_base;
        w_used = ones(size(y));
    case 'on'
        opts.RobustWgtFun = 'bisquare';
        mdl = fitnlm(X, y, @predict_stress, beta0, 'CoefficientNames', paramNames, 'Options', opts);
        w_used = mdl.Robust.Weights;
        is_excluded_all = (~is_constraint) & (w_used < 0.85);   % 図の×印用（大幅減重）
    case 'on1'
        is_excluded_all = is_large_res_all | is_high_lev_all;
        mdl = fitnlm(X, y, @predict_stress, beta0, 'CoefficientNames', paramNames, ...
                     'Exclude', is_excluded_all, 'Options', opts);
        w_used = double(~is_excluded_all);
    case 'on2'
        is_excluded_all = is_large_res_all;
        mdl = fitnlm(X, y, @predict_stress, beta0, 'CoefficientNames', paramNames, ...
                     'Exclude', is_excluded_all, 'Options', opts);
        w_used = double(~is_excluded_all);
end
b1 = mdl.Coefficients.Estimate;

% Solution 2: 双子の共役解 S2 = 2*y(1)*I - S1
S1_ENU = [b1(1), b1(2), b1(3); b1(2), b1(4), b1(5); b1(3), b1(5), b1(6)];
y_const = y(1);
S2_init = 2 * y_const * eye(3) - S1_ENU;
beta0_twin = [S2_init(1,1), S2_init(1,2), S2_init(1,3), S2_init(2,2), S2_init(2,3), S2_init(3,3)];
if strcmp(robustOpt, 'on')
    mdl_twin = fitnlm(X, y, @predict_stress, beta0_twin, 'CoefficientNames', paramNames, 'Options', opts);
else
    mdl_twin = fitnlm(X, y, @predict_stress, beta0_twin, 'CoefficientNames', paramNames, ...
                      'Exclude', is_excluded_all, 'Options', opts);
end

disp(mdl);
mdlText = regexprep(evalc('disp(mdl)'), '<[^>]*>', '');   % リンク用の HTML タグを除く
fprintf(fid, '\n## Fitted model (Solution 1)\n\n```text\n%s```\n', mdlText);

%% 8. 多点初期値による局所解チェック（mdl は変更しない）
nStart = 40;
if strcmp(robustOpt, 'on'), excl_ms = false(size(y)); else, excl_ms = is_excluded_all; end
use_ms = idx_meas & ~excl_ms;
ssr_of = @(bb) sum((y(use_ms) - predict_stress(bb(:), X(use_ms, :))).^2);
rng_state = rng; rng(1);
ws = warning('off', 'all');
ms_beta = NaN(nStart + 1, p_params);
ms_ssr  = NaN(nStart + 1, 1);
for k_ms = 1:(nStart + 1)
    if k_ms == 1
        b_start = beta0(:)';
    else
        b_start = [-50 + 200*rand, -50 + 100*rand, -50 + 100*rand, ...
                   -50 + 200*rand, -50 + 100*rand, y(1)];
    end
    try
        mdl_ms = fitnlm(X, y, @predict_stress, b_start, 'Exclude', excl_ms, 'Options', statset('nlinfit'));
        ms_beta(k_ms, :) = mdl_ms.Coefficients.Estimate';
        ms_ssr(k_ms)     = ssr_of(ms_beta(k_ms, :));
    catch
    end
end
warning(ws); rng(rng_state);
ok_ms   = isfinite(ms_ssr);
ssr_r   = round(ms_ssr(ok_ms), 1);
beta_ok = ms_beta(ok_ms, :);
[ssr_u, i_u] = unique(ssr_r);
ssr_mdl = ssr_of(b1');

fprintf(fid, '\n## Check for local minima (multi-start)\n\n```text\n');
say(fid, '\n--- Multi-start check (%d initial values, non-robust least squares, same exclusions as the mode) ---\n', ...
         nStart + 1);
say(fid, '  SSR        Count  sigma1/sigma2/sigma3 [MPa]     sigma1 Az/Dip [deg]\n');
for k_u = 1:numel(ssr_u)
    [s_u, az_u, dip_u] = principal_quick(beta_ok(i_u(k_u), :));
    say(fid, '  %-10.1f %-6d %6.1f / %6.1f / %6.1f          %5.0f / %4.0f\n', ...
             ssr_u(k_u), sum(ssr_r == ssr_u(k_u)), s_u(1), s_u(2), s_u(3), az_u, dip_u);
end
say(fid, '  SSR of Solution 1 (same definition) = %.1f\n', ssr_mdl);
say(fid, '  Note: twin solutions (2*y(1)*I - S) have the same SSR and may appear only once.\n');
if ~strcmp(robustOpt, 'on') && ~isempty(ssr_u) && ssr_u(1) < ssr_mdl * (1 - 1e-3)
    say(fid, '  Caution: Solution 1 is a local minimum. A solution with a smaller SSR (%.1f) exists.\n', ssr_u(1));
end
fprintf(fid, '```\n');

%% 9. 双子解（Solution 1 vs Solution 2）の比較表
res1 = calc_principal_summary(mdl, w_used);
if strcmp(robustOpt, 'on'), w_used_twin = mdl_twin.Robust.Weights; else, w_used_twin = w_used; end
res2 = calc_principal_summary(mdl_twin, w_used_twin);

fprintf(fid, '\n## Twin solutions\n\n```text\n');
line80 = '================================================================================\n';
say(fid, ['\n' line80]);
say(fid, 'Comparison of the twin (conjugate) solutions; constraint of row 1: y1 = %.1f MPa, Mode = ''%s''\n', ...
         y_const, robustOpt);
say(fid, line80);
L = @(en) sprintf('%-22s', en);
lab = L('Item');
say(fid, [lab ' | %-28s | %-28s\n'], 'Solution 1', 'Solution 2 (twin)');
le = {'Maximum sigma1', 'Intermediate sigma2', 'Minimum sigma3'};
vals1 = [res1.s1 res1.se1; res1.s2 res1.se2; res1.s3 res1.se3];
vals2 = [res2.s1 res2.se1; res2.s2 res2.se2; res2.s3 res2.se3];
for k = 1:3
    lab = L(le{k});
    say(fid, [lab ' | %6.1f +- %4.1f MPa         | %6.1f +- %4.1f MPa\n'], ...
             vals1(k,1), vals1(k,2), vals2(k,1), vals2(k,2));
end
azd1 = [res1.az1 res1.dip1; res1.az2 res1.dip2; res1.az3 res1.dip3];
azd2 = [res2.az1 res2.dip1; res2.az2 res2.dip2; res2.az3 res2.dip3];
for k = 1:3
    lab = L(sprintf('sigma%d Az/Dip', k));
    say(fid, [lab ' | Az=%5.1f deg, Dip=%4.1f deg  | Az=%5.1f deg, Dip=%4.1f deg\n'], ...
             azd1(k,1), azd1(k,2), azd2(k,1), azd2(k,2));
end
lab = L('Stress ratio R');
say(fid, [lab ' | %.3f                        | %.3f\n'], res1.R, res2.R);
lab = L('Residual std. error s');
say(fid, [lab ' | %.2f MPa                     | %.2f MPa\n'], ...
         sqrt(res1.mse_w), sqrt(res2.mse_w));
lab = L('Residual SD (Fig. 9)');
say(fid, [lab ' | %.2f MPa                     | %.2f MPa\n'], ...
         res1.sd_obs, res2.sd_obs);
lab = L('R^2 (without row 1)');
say(fid, [lab ' | %.4f                       | %.4f\n'], ...
         res1.r2_obs, res2.r2_obs);
lab = L('R^2 (fitnlm, with row 1)');
say(fid, [lab ' | %.4f                       | %.4f\n'], ...
         mdl.Rsquared.Ordinary, mdl_twin.Rsquared.Ordinary);
say(fid, '--------------------------------------------------------------------------------\n');
say(fid, 'Solution 1 ENU components: [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f]\n', mdl.Coefficients.Estimate);
say(fid, 'Solution 2 ENU components: [%.2f, %.2f, %.2f, %.2f, %.2f, %.2f]\n', mdl_twin.Coefficients.Estimate);
say(fid, [line80 '\n']);
fprintf(fid, ['s = residual standard error (dof = active rows - 6); SD = standard deviation of the ' ...
              'residuals of the measured data (n - 1, as in Fig. 9 of the paper).\n```\n']);

%% 10. 残差分析と外れ値診断（第1行目の固定拘束条件を除外・色弱/グレースケール対応）
% 'Exclude' 使用時は mdl.Residuals.Raw の除外行が NaN になるので、推定値から全データの残差を再計算する
fit_all_num = predict_stress(b1, X);
res_all_num = y - fit_all_num;

y_meas     = y(idx_meas);
fit_meas   = fit_all_num(idx_meas);
res_raw_m  = res_all_num(idx_meas);
w_meas     = w_used(idx_meas);
rows_meas  = orig_row(idx_meas);
is_excl_m  = is_excluded_all(idx_meas);
res_w_m    = sqrt(w_meas) .* res_raw_m;

J_curr     = compute_numerical_jacobian(b1, X);
H_diag_all = sum((J_curr / (J_curr' * J_curr)) .* J_curr, 2);
lev_diag_m = H_diag_all(idx_meas);
mse_diag   = sum(w_used .* (res_all_num.^2)) / max(sum(w_used) - p_params, 1);
cookd_diag_all = ((res_all_num.^2) / (p_params * mse_diag)) .* (H_diag_all ./ ((1 - H_diag_all).^2));
cookd_meas = cookd_diag_all(idx_meas);
is_high_lev = lev_diag_m > lev_thresh;

[~, res_rank_idx] = sort(abs(res_raw_m), 'descend');
n_meas_pts = numel(res_raw_m);
idx_r1 = res_rank_idx(min(1, n_meas_pts));
idx_r2 = res_rank_idx(min(2, n_meas_pts));
idx_r3 = res_rank_idx(min(3, n_meas_pts));

if is_robust_mode
    lbl_fitted = 'Robust Fitted Model, MPa';
    lbl_res_x  = 'Weighted Residual, MPa';
    ttl_hist   = 'Weighted Residual Histogram';
    hist_data  = res_w_m(w_meas > 0);
    np_data    = res_w_m(w_meas > 0);
    np_map_idx = find(w_meas > 0);
else
    lbl_fitted = 'Non-robust Fitted Model, MPa';
    lbl_res_x  = 'Un-weighted Residual, MPa';
    ttl_hist   = 'Un-weighted Residual Histogram';
    hist_data  = res_raw_m;
    np_data    = res_raw_m;
    np_map_idx = (1:n_meas_pts)';
end

col_norm = [0.45, 0.45, 0.45];
col_lev  = [0.00, 0.45, 0.70];
col_r1   = [0.82, 0.08, 0.08];
col_r2   = [0.80, 0.25, 0.65];
col_r3   = [0.95, 0.60, 0.00];

figure('Name', sprintf('Residual Diagnostics (Mode=''%s'', Excluding 1st-Row Constraint)', robustOpt), ...
       'Color', 'w', 'Position', [80, 100, 1080, 790]);
tiledlayout(2, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

ax1 = nexttile;
scatter(ax1, fit_meas, y_meas, 52, col_norm, 'filled', 'DisplayName', 'Normal Data');
hold(ax1, 'on');
h_ls = lsline(ax1);
set(h_ls, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1.4, 'DisplayName', 'Linear Fit');
plot_highlight_markers(ax1, fit_meas, y_meas, is_high_lev, is_excl_m, idx_r1, idx_r2, idx_r3, ...
    rows_meas, col_lev, col_r1, col_r2, col_r3);
grid(ax1, 'on'); axis(ax1, 'equal');
xlabel(ax1, lbl_fitted); ylabel(ax1, 'Measured, MPa');
title(ax1, 'Measured vs. Fitted (2nd row & after)');

ax2 = nexttile;
histogram(ax2, hist_data, 'BinWidth', 5, 'FaceColor', [0.25, 0.50, 0.70], 'EdgeColor', 'k', 'LineWidth', 1.0);
grid(ax2, 'on');
xlabel(ax2, lbl_res_x); ylabel(ax2, 'No. of cases');
title(ax2, ttl_hist);

ax3 = nexttile;
plot(ax3, rows_meas, cookd_meas, 'o', 'Color', col_norm, 'MarkerFaceColor', col_norm, ...
     'MarkerSize', 6, 'DisplayName', 'Normal Data');
hold(ax3, 'on');
threshold_cd = 3 * mean(cookd_meas);
yline(ax3, threshold_cd, 'k--', 'Threshold (3\timesMean)', 'LineWidth', 1.5, 'DisplayName', 'Cook''s D: 3 x mean');
plot_highlight_markers(ax3, rows_meas, cookd_meas, is_high_lev, is_excl_m, idx_r1, idx_r2, idx_r3, ...
    rows_meas, col_lev, col_r1, col_r2, col_r3);
grid(ax3, 'on');
xlabel(ax3, 'Row Number in Data File'); ylabel(ax3, 'Cook''s Distance');
title(ax3, 'Cook''s Distance (Influence Check)');
legend(ax3, 'Location', 'northeast', 'FontSize', 9.5);

ax4 = nexttile;
h_np = normplot(np_data);
set(h_np(1), 'Color', col_norm, 'Marker', 'o', 'MarkerFaceColor', col_norm, 'MarkerSize', 6, 'DisplayName', 'Normal Data');
set(h_np(2), 'Color', 'k', 'LineWidth', 1.3, 'DisplayName', 'Reference Line');
set(h_np(3), 'Color', 'k', 'LineWidth', 1.3, 'HandleVisibility', 'off');
hold(ax4, 'on');
[~, sort_idx] = sort(np_data);
inv_sort_idx = zeros(size(sort_idx));
inv_sort_idx(sort_idx) = 1:numel(np_data);
np_x = h_np(1).XData(:);
np_y = h_np(1).YData(:);
x_np_full = NaN(n_meas_pts, 1);
y_np_full = NaN(n_meas_pts, 1);
x_np_full(np_map_idx) = np_x(inv_sort_idx);
y_np_full(np_map_idx) = np_y(inv_sort_idx);
plot_highlight_markers(ax4, x_np_full, y_np_full, is_high_lev, is_excl_m, idx_r1, idx_r2, idx_r3, ...
    rows_meas, col_lev, col_r1, col_r2, col_r3);
grid(ax4, 'on');
xlabel(ax4, lbl_res_x); ylabel(ax4, 'Probability'); title(ax4, 'Normal Probability Plot');
legend(ax4, 'Location', 'northwest', 'FontSize', 9.5);

outlier_rows_cd = unique(rows_meas(cookd_meas > threshold_cd));
high_lev_rows   = unique(rows_meas(is_high_lev));
excl_rows       = unique(rows_meas(is_excl_m));

fprintf(fid, '\n## Residual, leverage and influence diagnosis\n\n```text\n');
say(fid, '--- Residual, leverage and influence diagnosis (Mode = ''%s'') ---\n', robustOpt);
if ~isempty(manualExcl)
    say(fid, '0a) Rows excluded by the analyst (not in the fit or the figures): %s\n', mat2str(manualExcl));
end
if ~isempty(excl_rows)
    say(fid, '0) Rows excluded or strongly down-weighted by the mode (x marks): %s\n', mat2str(excl_rows'));
else
    say(fid, '0) Rows excluded or strongly down-weighted by the mode (x marks): none\n');
end
if ~isempty(outlier_rows_cd)
    say(fid, '1) Influential points by Cook''s distance (> 3 x mean; check them, do not exclude without a physical reason): %s\n', mat2str(outlier_rows_cd'));
else
    say(fid, '1) No point with Cook''s distance > 3 x mean.\n');
end
say(fid, '2) High-leverage points (leverage > 2p/n = %.3f): ', lev_thresh);
if ~isempty(high_lev_rows)
    say(fid, '%s\n', mat2str(high_lev_rows'));
    for idx_hl = find(is_high_lev)'
        say(fid, '     - Row %2d: Leverage = %.3f, Raw Res = %+6.2f MPa, Weight = %.2f\n', ...
                 rows_meas(idx_hl), lev_diag_m(idx_hl), res_raw_m(idx_hl), w_meas(idx_hl));
    end
else
    say(fid, 'none\n');
end
say(fid, '3) Three largest |raw residuals|:\n');
top3 = [idx_r1, idx_r2, idx_r3];
lab_en = {'1st (red)', '2nd (magenta)', '3rd (orange)'};
for r_i = 1:3
    k_pt = top3(r_i);
    say(fid, ['     - ' lab_en{r_i} ': Row %2d, Raw Res = %+6.2f MPa, Weight = %.2f, Leverage = %.3f\n'], ...
             rows_meas(k_pt), res_raw_m(k_pt), w_meas(k_pt), lev_diag_m(k_pt));
end
say(fid, '\n');
fprintf(fid, '```\n');

%% 11. 下半球等面積投影（Solution 1 と Solution 2）
figure('Name', sprintf('Principal Stress Comparison (Twin Solutions, Mode=''%s'')', robustOpt), ...
       'Color', 'w', 'Position', [150, 150, 880, 530]);
tiledlayout(1, 2, 'Padding', 'loose', 'TileSpacing', 'compact');
nexttile; plot_stereonet_panel(res1, 'Solution 1 (Converged)');
nexttile; plot_stereonet_panel(res2, 'Solution 2 (Twin Conjugate)');

%% 12. 全コアの BHB / CD リスクと sigma_p1 の方位（ログのみ。除外したコアも計算）
b2 = mdl_twin.Coefficients.Estimate;
S2_ENU = [b2(1), b2(2), b2(3); b2(2), b2(4), b2(5); b2(3), b2(5), b2(6)];
meas_rows = (2:N_rows)';
Zdir = a_all(meas_rows, 6:8);
Rk1 = S3_Sub_core_damage_risk(S1_ENU, Zdir, P);
Rk2 = S3_Sub_core_damage_risk(S2_ENU, Zdir, P);

% 重み（解析に含めなかった行は ×）
w_row1 = strings(N_rows, 1);  w_row1(:) = "x";
w_row2 = w_row1;
is_fit_excl = is_excluded_all & ismember(robustOpt, {'on1', 'on2'});   % 'on' は全点を重み付きで使う
for k = 1:numel(orig_row)
    r = orig_row(k);
    if r == 1, continue; end
    if ~is_fit_excl(k)
        w_row1(r) = sprintf('%.2f', w_used(k));
        w_row2(r) = sprintf('%.2f', w_used_twin(k));
    end
end
% 重み無し残差（全行。DCDA差応力の行のみ）
res_row1 = NaN(N_rows, 1);  res_row2 = NaN(N_rows, 1);  dcda_val = NaN(N_rows, 1);
pred1 = predict_stress(b1, X_all);
pred2 = predict_stress(b2, X_all);
for k = 1:numel(orig_all)
    if X_all(k, 4) == 2
        r = orig_all(k);
        dcda_val(r) = y_all(k);
        res_row1(r) = y_all(k) - pred1(k);
        res_row2(r) = y_all(k) - pred2(k);
    end
end

fprintf(fid, '\n## Borehole breakout (BHB) and core discing (CD) risk, and direction of sigma_p1\n\n');
fprintf(fid, ['- Calculated for all cores, including the cores excluded from the fit.\n' ...
              '- BHB: (3 sigma_p1 - sigma_p2) - UCS > 0 (Kirsch; mud pressure, pore pressure, axial stress ' ...
              'and anti-plane shear ignored). CD: critical tensile stress of Kaga et al. (2003) - T0 > 0. ' ...
              'UCS = %g MPa, T0 = %g MPa (S3_params.m).\n' ...
              '- sigma_p1 and sigma_p2: maximum and minimum principal stresses in the plane normal to the borehole axis.\n' ...
              '- Direction of sigma_p1: in the plane normal to the borehole, x is horizontal, y is up, ' ...
              'z points from the hole bottom to the collar (x = y cross z). The angle is measured from the ' ...
              'y axis towards the x axis, clockwise when looking from the collar (from z+), 0-180 deg. ' ...
              '0 deg = sigma_p1 vertical in the section; breakouts (dog ears) are expected at this angle + 90 deg ' ...
              '(i.e. horizontal dog ears when the angle is near 0 or 180 deg).\n' ...
              '- Weight: weight used in the fit (2 decimals); x = not used in the fit ' ...
              '(excluded by the analyst or by the mode).\n' ...
              '- The absolute values of the principal stresses depend on the vertical stress fixed in row 1 ' ...
              '(DCDA alone determines only the deviatoric stress), so the BHB and CD margins depend on it too.\n\n'], ...
        P.UCS, P.T0);
write_risk_table(fid, 'Solution 1 (converged)', res1, meas_rows, holeName, coreName, dcda_val, res_row1, w_row1, Rk1);
write_risk_table(fid, 'Solution 2 (twin)', res2, meas_rows, holeName, coreName, dcda_val, res_row2, w_row2, Rk2);

fprintf(fid, '\n### Margins used for the risk evaluation (MPa; positive = criterion exceeded)\n\n');
fprintf(fid, '| No. | Hole | Core | S1: 3σp1−σp2−UCS | S1: σtc−T0 | S2: 3σp1−σp2−UCS | S2: σtc−T0 |\n');
fprintf(fid, '|---:|:--|:--|---:|---:|---:|---:|\n');
for k = 1:numel(meas_rows)
    r = meas_rows(k);
    fprintf(fid, '| %d | %s | %s | %+.0f | %s | %+.0f | %s |\n', r, holeName(r), coreName(r), ...
            Rk1.bhb_margin(k), cd_text(Rk1, k), Rk2.bhb_margin(k), cd_text(Rk2, k));
end
fprintf(fid, '\n(n/a: the necessary condition of Kaga et al. (2003) is not satisfied, so CD is not evaluated.)\n');
fprintf('The table of BHB/CD risk and the direction of sigma_p1 was written to the log file.\n');

%% 13. ログを閉じる
fprintf(fid, '\n---\n\nEnd of log. Figures are shown in MATLAB (they are not saved by this function).\n');
fclose(fid);
fprintf('Analysis log: %s\n', logFile);

% mdファイルをdocxファイルに変換したい場合は、pandocをインストールし、"%"を削除し、実行して下さい
% [logDir, logBase] = fileparts(logFile);
% system(sprintf('pandoc "%s" -o "%s"', logFile, fullfile(logDir, [logBase '.docx'])));
end

%% ========================================================================
% ローカル関数: コマンドウィンドウ（日本語）とログ（英語）に同じ内容を書く
% ========================================================================
function say(fid, fmt, varargin)
    fprintf(fmt, varargin{:});
    if fid > 0
        fprintf(fid, fmt, varargin{:});
    end
end

function close_if_open(fid)
    if ~isempty(fopen(fid)), fclose(fid); end
end

%% ========================================================================
% ローカル関数: 除外するコアを選ぶダイアログ（複数選択の一覧と3つのボタン）
% ========================================================================
function [action, sel] = ask_exclusion(items, fileLabel)
    action = 'quit';  sel = [];
    fig = figure('Name', 'Select cores to exclude', 'NumberTitle', 'off', 'MenuBar', 'none', ...
                 'ToolBar', 'none', 'Units', 'pixels', 'Position', [200 150 780 580], 'Color', 'w');
    uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'Position', [0.03 0.89 0.94 0.09], ...
        'String', sprintf(['%s\nSelect the cores to exclude (Ctrl/Shift-click or Cmd-click to select several), ' ...
                           'then press a button. Row 1 (vertical-stress constraint) is always used.'], fileLabel), ...
        'HorizontalAlignment', 'left', 'BackgroundColor', 'w', 'FontSize', 11);
    lb = uicontrol(fig, 'Style', 'listbox', 'Units', 'normalized', 'Position', [0.03 0.14 0.94 0.74], ...
        'String', items, 'Max', 2, 'Min', 0, 'Value', [], 'FontName', 'FixedWidth', 'FontSize', 11);
    btnName = {'Accept all', 'Exclude those selected', 'Quit'};
    btnAct  = {'accept', 'exclude', 'quit'};
    for kb = 1:3
        uicontrol(fig, 'Style', 'pushbutton', 'Units', 'normalized', ...
            'Position', [0.03 + (kb-1)*0.32, 0.03, 0.30, 0.08], 'String', btnName{kb}, ...
            'FontSize', 12, 'Callback', @(~, ~) finish(btnAct{kb}));
    end
    uiwait(fig);
    if isgraphics(fig)
        a = getappdata(fig, 'action');
        if ~isempty(a), action = a; sel = getappdata(fig, 'sel'); end
        close(fig);
    end
    function finish(a)
        setappdata(fig, 'action', a);
        setappdata(fig, 'sel', get(lb, 'Value'));
        uiresume(fig);
    end
end

%% ========================================================================
% ローカル関数: データ行列から観測値 y と説明変数 X を作る
%   X の4列目: 1 = 孔軸方向応力 (DRA), 2 = DCDA 差応力, 3, 4 = 差応力の cos/sin 成分
% ========================================================================
function [y, X, orig_row] = build_observations(a)
    sigmadif = a(:, 2);  sigmaaxial = a(:, 3);
    ZE = a(:, 6); ZN = a(:, 7); ZU = a(:, 8);
    difcos = a(:, 9);  difsin = a(:, 10);
    y = []; X = []; orig_row = [];
    for i = 1:size(a, 1)
        if ~isnan(sigmaaxial(i))
            y = [y; sigmaaxial(i)];                         %#ok<AGROW>
            X = [X; ZE(i), ZN(i), ZU(i), 1];                %#ok<AGROW>
            orig_row = [orig_row; i];                       %#ok<AGROW>
        elseif isnan(difcos(i))
            y = [y; sigmadif(i)];                           %#ok<AGROW>
            X = [X; ZE(i), ZN(i), ZU(i), 2];                %#ok<AGROW>
            orig_row = [orig_row; i];                       %#ok<AGROW>
        else
            y = [y; difcos(i); difsin(i)];                  %#ok<AGROW>
            X = [X; ZE(i), ZN(i), ZU(i), 3; ZE(i), ZN(i), ZU(i), 4]; %#ok<AGROW>
            orig_row = [orig_row; i; i];                    %#ok<AGROW>
        end
    end
end

%% ========================================================================
% ローカル関数: リスクと sigma_p1 方位の表をログに書く
% ========================================================================
function write_risk_table(fid, ttl, res, meas_rows, holeName, coreName, dcda_val, res_row, w_row, Rk)
    fprintf(fid, '\n### %s: sigma1/sigma2/sigma3 = %.1f / %.1f / %.1f MPa\n\n', ttl, res.s1, res.s2, res.s3);
    fprintf(fid, ['| No. | Hole | Core | DCDA (MPa) | Unweighted residual (MPa) | Weight | ' ...
                  'Direction of σp1 (deg) | BHB / CD risk |\n']);
    fprintf(fid, '|---:|:--|:--|---:|---:|:-:|---:|:-:|\n');
    for k = 1:numel(meas_rows)
        r = meas_rows(k);
        if isnan(dcda_val(r)), dv = '-'; rv = '-';
        else, dv = sprintf('%.1f', dcda_val(r)); rv = sprintf('%+.1f', res_row(r)); end
        fprintf(fid, '| %d | %s | %s | %s | %s | %s | %.0f | %s |\n', r, holeName(r), coreName(r), ...
                dv, rv, w_row(r), Rk.azim_sp1(k), Rk.label{k});
    end
end

function s = cd_text(Rk, k)
    if Rk.cd_valid(k), s = sprintf('%+.0f', Rk.cd_margin(k)); else, s = 'n/a'; end
end

%% ========================================================================
% ローカル関数: 残差診断図に太線マーカーと除外「×」を重ね描き
% ========================================================================
function plot_highlight_markers(ax, x_vec, y_vec, is_high_lev, is_excl_m, idx_r1, idx_r2, idx_r3, ...
                                rows_meas, col_lev, col_r1, col_r2, col_r3)
    valid_hl = is_high_lev & ~isnan(x_vec);
    if any(valid_hl)
        plot(ax, x_vec(valid_hl), y_vec(valid_hl), 'd', 'MarkerEdgeColor', col_lev, 'MarkerFaceColor', 'none', ...
             'LineWidth', 2.8, 'MarkerSize', 14, 'DisplayName', 'High Leverage');
    else
        plot(ax, NaN, NaN, 'd', 'MarkerEdgeColor', col_lev, 'MarkerFaceColor', 'none', ...
             'LineWidth', 2.8, 'MarkerSize', 14, 'DisplayName', 'High Leverage');
    end
    if ~isnan(x_vec(idx_r1))
        plot(ax, x_vec(idx_r1), y_vec(idx_r1), 's', 'MarkerEdgeColor', [0.45, 0.00, 0.00], 'MarkerFaceColor', col_r1, ...
             'LineWidth', 2.5, 'MarkerSize', 11, 'DisplayName', sprintf('|Res| #1 (Row %d)', rows_meas(idx_r1)));
    end
    if ~isnan(x_vec(idx_r2))
        plot(ax, x_vec(idx_r2), y_vec(idx_r2), '^', 'MarkerEdgeColor', [0.45, 0.05, 0.35], 'MarkerFaceColor', col_r2, ...
             'LineWidth', 2.5, 'MarkerSize', 11, 'DisplayName', sprintf('|Res| #2 (Row %d)', rows_meas(idx_r2)));
    end
    if ~isnan(x_vec(idx_r3))
        plot(ax, x_vec(idx_r3), y_vec(idx_r3), 'v', 'MarkerEdgeColor', [0.55, 0.28, 0.00], 'MarkerFaceColor', col_r3, ...
             'LineWidth', 2.5, 'MarkerSize', 11, 'DisplayName', sprintf('|Res| #3 (Row %d)', rows_meas(idx_r3)));
    end
    valid_ex = is_excl_m & ~isnan(x_vec);
    if any(valid_ex)
        plot(ax, x_vec(valid_ex), y_vec(valid_ex), 'kx', 'LineWidth', 2.6, 'MarkerSize', 13, ...
             'DisplayName', 'Excluded / Downweighted (x)');
    else
        plot(ax, NaN, NaN, 'kx', 'LineWidth', 2.6, 'MarkerSize', 13, 'DisplayName', 'Excluded / Downweighted (x)');
    end
end

%% ========================================================================
% ローカル関数: 中心差分法によるヤコビアン行列 J (N x 6)
% ========================================================================
function J = compute_numerical_jacobian(beta, X_data)
    N_obs = size(X_data, 1);
    p = numel(beta);
    J = zeros(N_obs, p);
    eps_step = eps^(1/3);
    for j = 1:p
        db = zeros(p, 1);
        h = eps_step * max(abs(beta(j)), 1.0);
        db(j) = h;
        J(:, j) = (predict_stress(beta(:) + db, X_data) - predict_stress(beta(:) - db, X_data)) / (2 * h);
    end
end

%% ========================================================================
% ローカル関数: 主応力・重み付き標準誤差・方位/傾斜
% ========================================================================
function res = calc_principal_summary(mdl_obj, w_in)
    b      = mdl_obj.Coefficients.Estimate;
    X_data = mdl_obj.Variables{:, 1:4};
    y_data = mdl_obj.Variables{:, 5};
    r      = y_data - predict_stress(b, X_data);
    p      = numel(b);
    J      = compute_numerical_jacobian(b, X_data);
    if nargin >= 2 && ~isempty(w_in)
        w = w_in(:);
    elseif ~isempty(mdl_obj.Robust)
        w = mdl_obj.Robust.Weights;
    else
        w = ones(size(r));
    end
    dof_w  = sum(w) - p;
    mse_w  = sum(w .* (r.^2)) / dof_w;
    JWJ    = J' * (w .* J);
    if rcond(JWJ) < 1e-12
        covb_w = pinv(JWJ) * mse_w;
    else
        covb_w = (JWJ \ eye(p)) * mse_w;
    end
    se = sqrt(max(diag(covb_w), 0));

    S = [b(1), b(2), b(3); b(2), b(4), b(5); b(3), b(5), b(6)];
    [dV, dD] = eig(S);
    df = zeros(3, 6);
    for i = 1:3
        df(i, 1:6) = [dV(1,i)^2, dV(2,i)^2, dV(3,i)^2, 2*dV(1,i)*dV(2,i), 2*dV(1,i)*dV(3,i), 2*dV(2,i)*dV(3,i)];
    end
    stress_vec   = [b(1), b(4), b(6), b(2), b(3), b(5)]';
    p_stress     = df * stress_vec;
    se_reordered = [se(1), se(4), se(6), se(2), se(3), se(5)];
    p_err        = sqrt((df.^2) * (se_reordered.^2)');
    for i = 1:3
        if dV(3, i) >= 0, dV(:, i) = -dV(:, i); end
    end
    [dazi, ddip] = cart2sph(dV(1, :), dV(2, :), dV(3, :));
    az  = mod(90 - rad2deg(dazi(:)), 360);
    dip = abs(rad2deg(ddip(:)));

    res.se_beta = se;
    res.mse_w   = mse_w;
    use_o = (w > 0); use_o(1) = false;
    r_o = r(use_o); y_o = y_data(use_o);
    res.r2_obs = 1 - sum(r_o.^2) / sum((y_o - mean(y_o)).^2);
    res.sd_obs = std(r_o);
    res.s3 = p_stress(1); res.se3 = p_err(1); res.az3 = az(1); res.dip3 = dip(1);
    res.s2 = p_stress(2); res.se2 = p_err(2); res.az2 = az(2); res.dip2 = dip(2);
    res.s1 = p_stress(3); res.se1 = p_err(3); res.az1 = az(3); res.dip1 = dip(3);
    res.R  = (dD(1,1) - dD(2,2)) / (dD(1,1) - dD(3,3));
    res.az_vec  = az;
    res.dip_vec = dip;
end

%% ========================================================================
% ローカル関数: ステレオネットの1パネル
% ========================================================================
function plot_stereonet_panel(res, panelTitle)
    x2 = zeros(1, 3);  y2 = zeros(1, 3);
    for i = 1:3
        BX = sqrt(1 - sind(res.dip_vec(i)));
        x2(i) = BX * sind(res.az_vec(i));
        y2(i) = BX * cosd(res.az_vec(i));
    end
    [dtheta, drho] = cart2pol(x2, y2);
    h1 = polarplot(dtheta(3), drho(3), 'ko', 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k', ...
                   'LineWidth', 1.6, 'MarkerSize', 14); hold on;
    h2 = polarplot(dtheta(2), drho(2), 'k^', 'MarkerFaceColor', [0.55, 0.55, 0.55], 'MarkerEdgeColor', 'k', ...
                   'LineWidth', 1.6, 'MarkerSize', 14);
    h3 = polarplot(dtheta(1), drho(1), 'ks', 'MarkerFaceColor', 'k', 'MarkerEdgeColor', 'k', ...
                   'LineWidth', 1.6, 'MarkerSize', 14);
    pax = gca;
    pax.FontSize = 14;  pax.GridColor = [0.40, 0.40, 0.40];  pax.LineWidth = 1.0;
    rticks([0 0.3660 0.7071 1]);  rticklabels({});  thetaticklabels({});  rlim([0 1]);
    text(deg2rad(90), 1.04, 'N', 'FontSize', 14, 'FontWeight', 'bold', ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Clipping', 'off');
    text(0, 1.05, 'E', 'FontSize', 14, 'FontWeight', 'bold', ...
         'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Clipping', 'off');
    [theta_tl, rho_tl] = cart2pol(-1.12, 1.24);
    text(theta_tl, rho_tl, panelTitle, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', ...
         'FontSize', 15, 'FontWeight', 'bold', 'Clipping', 'off');
    lbl1 = sprintf('\\sigma_1 = %d \\pm %d MPa', round(res.s1), round(res.se1));
    lbl2 = sprintf('\\sigma_2 = %d \\pm %d MPa', round(res.s2), round(res.se2));
    lbl3 = sprintf('\\sigma_3 = %d \\pm %d MPa', round(res.s3), round(res.se3));
    % The legend is put below the stereonet, so that it does not hide the markers.
    legend([h1, h2, h3], {lbl1, lbl2, lbl3}, 'Location', 'southoutside', 'FontWeight', 'bold', 'FontSize', 11);
end

%% ========================================================================
% ローカル関数: 6成分から主応力（降順）と sigma1 の方位・傾斜
% ========================================================================
function [s_desc, az1, dip1] = principal_quick(bb)
    S = [bb(1), bb(2), bb(3); bb(2), bb(4), bb(5); bb(3), bb(5), bb(6)];
    [V, D] = eig(S);
    [s_desc, o] = sort(diag(D), 'descend');
    v1 = V(:, o(1));
    if v1(3) > 0, v1 = -v1; end
    az1  = mod(atan2d(v1(1), v1(2)), 360);
    dip1 = asind(-v1(3));
end

%% ========================================================================
% ローカル関数: 観測値の理論値を計算するモデル関数
% ========================================================================
function y_pred = predict_stress(beta, X_data)
    N_data = size(X_data, 1);
    y_pred = zeros(N_data, 1);
    S = [beta(1), beta(2), beta(3); beta(2), beta(4), beta(5); beta(3), beta(5), beta(6)];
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
