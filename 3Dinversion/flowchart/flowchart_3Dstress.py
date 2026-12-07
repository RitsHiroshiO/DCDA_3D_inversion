# SPDX-License-Identifier: MIT
"""Flowchart of S3_Main_3Dstress_inversion v10 (ja/en, ppt layout), in the style of the Claude2 flowcharts.
Usage: python flowchart_3Dstress_v10.py OUTDIR   (needs matplotlib and the Noto Sans JP font)"""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Polygon
from matplotlib import font_manager as fm

for _f in ["/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", "/root/.fonts/NotoSansJP-Regular.ttf", "/root/.fonts/NotoSansJP-Bold.ttf"]:
    try:
        fm.fontManager.addfont(_f)
    except Exception:
        pass
plt.rcParams["font.family"] = "Noto Sans CJK JP"
plt.rcParams["mathtext.fontset"] = "dejavusans"

PANEL_FC, PANEL_EC = "#FFFBE8", "#C9A227"
BOX_FC, BOX_EC = "#EEF2FA", "#4A6FA5"
HEX_FC, HEX_EC = "#E8F3E8", "#3C7D3C"
PLAN_FC, PLAN_EC = "#FFF4D6", "#D4A017"
LINE = "#333333"

F = r"$\sqrt{4\sigma_{XY}^2+(\sigma_{XX}-\sigma_{YY})^2}$"
SZZ = r"$\sigma_{ZZ}$"

class FC:
    def __init__(self, W, H, fs_title, fs_body, fs_panel, fs_small):
        self.fig = plt.figure(figsize=(W, H), dpi=300)
        self.ax = self.fig.add_axes([0, 0, 1, 1])
        self.ax.set_xlim(0, W); self.ax.set_ylim(H, 0); self.ax.axis("off")
        self.ft, self.fb, self.fp, self.fsm = fs_title, fs_body, fs_panel, fs_small
        self.lw = 2.2 if W > 10 else 1.6

    def panel(self, x, y, w, h, title):
        self.ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0,rounding_size=0.12",
                          fc=PANEL_FC, ec=PANEL_EC, lw=self.lw, zorder=0))
        self.ax.text(x + 0.15, y + 0.12, title, fontsize=self.fp, fontweight="bold", va="top", zorder=1)

    def box(self, cx, cy, w, h, title, body="", plan=False, term=False):
        fc, ec = (PLAN_FC, PLAN_EC) if plan else (BOX_FC, BOX_EC)
        rs = h / 2 if term else 0.08
        self.ax.add_patch(FancyBboxPatch((cx - w/2, cy - h/2), w, h, boxstyle=f"round,pad=0,rounding_size={rs}",
                          fc=fc, ec=ec, lw=self.lw, ls="--" if plan else "-", zorder=2))
        if body:
            self.ax.text(cx, cy, title + "\n", fontsize=self.ft, fontweight="bold", ha="center",
                         va="bottom", zorder=3, linespacing=1.0)
            nl = body.count("\n") + 1
            self.ax.text(cx, cy - 0.02, body, fontsize=self.fb, ha="center", va="top", zorder=3,
                         linespacing=1.25)
            # shift both so the block is centred
        else:
            self.ax.text(cx, cy, title, fontsize=self.ft, fontweight="bold", ha="center", va="center", zorder=3)

    def box2(self, cx, cy, w, h, title, body="", plan=False, term=False):
        """box with title+body vertically centred using measured text extents"""
        fc, ec = (PLAN_FC, PLAN_EC) if plan else (BOX_FC, BOX_EC)
        rs = min(h / 2, 0.3) if term else 0.08
        self.ax.add_patch(FancyBboxPatch((cx - w/2, cy - h/2), w, h, boxstyle=f"round,pad=0,rounding_size={rs}",
                          fc=fc, ec=ec, lw=self.lw, ls="--" if plan else "-", zorder=2))
        pt = 1 / 72
        th = self.ft * 1.25 * pt
        lines = body.split("\n") if body else []
        plain = [l for l in lines if "sqrt" not in l]
        maths = [l for l in lines if "sqrt" in l]
        ph = len(plain) * self.fb * 1.3 * pt
        mh = len(maths) * self.fb * 2.0 * pt
        top = cy - (th + ph + mh) / 2
        self.ax.text(cx, top + th / 2, title, fontsize=self.ft, fontweight="bold", ha="center", va="center", zorder=3)
        if plain:
            self.ax.text(cx, top + th + ph / 2, "\n".join(plain), fontsize=self.fb, ha="center", va="center",
                         zorder=3, linespacing=1.3)
        for i, l in enumerate(maths):
            self.ax.text(cx, top + th + ph + (i + 0.6) * self.fb * 2.0 * pt, l, fontsize=self.fb,
                         ha="center", va="center", zorder=3)

    def hexa(self, cx, cy, w, h, text):
        d = h / 2.2
        pts = [(cx - w/2, cy), (cx - w/2 + d, cy - h/2), (cx + w/2 - d, cy - h/2), (cx + w/2, cy),
               (cx + w/2 - d, cy + h/2), (cx - w/2 + d, cy + h/2)]
        self.ax.add_patch(Polygon(pts, closed=True, fc=HEX_FC, ec=HEX_EC, lw=self.lw * 1.1, zorder=2))
        self.ax.text(cx, cy, text, fontsize=self.fb, fontweight="bold", ha="center", va="center", zorder=3,
                     linespacing=1.2)

    def arrow(self, pts, label=None, lpos=None, ha="left", head=True):
        xs, ys = zip(*pts)
        self.ax.plot(xs[:-1] + (xs[-1],), ys, color=LINE, lw=self.lw, zorder=1, solid_capstyle="butt")
        if head:
            self.ax.annotate("", xy=pts[-1], xytext=pts[-2],
                             arrowprops=dict(arrowstyle="-|>", color=LINE, lw=self.lw,
                                             mutation_scale=22 if self.lw > 2 else 15, shrinkA=0, shrinkB=0),
                             zorder=4)
        if label:
            self.ax.text(*lpos, label, fontsize=self.fsm, ha=ha, va="center", zorder=5,
                         bbox=dict(fc="white", ec="none", pad=1.5), linespacing=1.15)

    def note(self, x, y, text, ha="center", va="top", rot=0):
        self.ax.text(x, y, text, fontsize=self.fsm, ha=ha, va=va, zorder=3, linespacing=1.2, rotation=rot)

    def save(self, path):
        self.fig.savefig(path, dpi=300)
        plt.close(self.fig)





SV = r"$\sigma_v$"
T = {
 "ja": dict(
  p1="1. 入力と除外の選択", p2="2. 推定と局所解の確認", p3="3. 診断・リスク・出力",
  start="開始（clc・close all）", end="終了", end2="終了",
  arg="dataFile を\n引数で指定？",
  argno="無い → 既定の CSV（作業フォルダ → コードのフォルダ）\n見つからない → uigetfile で選択",
  read=("CSV の読み込み", "HoleName・CoreName・孔軸（ZE, ZN, ZU < 0）・DRA/DCDA\n1行目 = 鉛直応力の拘束（σv = 99 MPa）"),
  name=("解析者名（inputdlg）", "'Analyst' を指定すれば省略"),
  ask="除外するコアの選択\n（リストボックス）",
  askopt="Accept all ／ Exclude those selected\n（'Exclude' を指定すれば省略）", quit="Quit",
  log=("英文 md ログを開く", "DCDA_3D_logs/DCDA_3Dinversion_Log_<mode>_<日時>.md"),
  eqdra=("DRA", "y = 孔軸方向の\n垂直応力 " + SZZ),
  eqdcda=("DCDA", "y = 孔軸に直交する面内の\n差応力\n" + F),
  pre=("逆解析前の孔配置診断", "ランク落ち・条件数（孔の向きの偏り）"),
  base=("fitnlm（全点・重みなし）", "てこ比（leverage）と\nMAD で標準化した残差を計算"),
  mode=("robustOpt のモードで推定 → Solution 1",
        "off：全点を同じ重みで使う\non：bisquare の重み（ロバスト回帰）\non1：残差 > 1.8 または leverage > 2p/n の点を除く\non2：残差 > 1.8 の点を除く"),
  twin=("双子解 Solution 2", "S2 = 2σv I − S1 を初期値に再推定\n（残差は同じ・σ1 と σ3 の軸が入れ替わる）"),
  ms=("多点初期値チェック（41 通り）", "より小さい残差の解があれば警告\n（mdl は変えない）"),
  tab=("双子解の比較表", "主応力の大きさ・方位・残差"),
  diag=("残差診断（4つの図）", "観測値と計算値・残差ヒストグラム\nCook's Distance (Influence Check)・正規確率\nHigh Leverage：> 2p/n　Cook：> 3×平均"),
  net=("ステレオネット", "下半球等面積投影：Solution 1 と 2"),
  risk=("BHB・CD リスクと σp1 の方位",
        "全コア（除外したコアも）・Solution 1 と 2\nBHB：3σp1 − σp2 − UCS > 0\nCD：σtc − T0 > 0（Kaga et al., 2003）\nUCS・T0 は S3_params → ログの表のみ"),
  close=("ログを閉じる", "docx 化（pandoc）は末尾のコメント行を外す"),
  plan=("解析者が判断して再実行",
        "コア写真・スクリーニング基準・先見情報\n（ブレイクアウト・ディスキング・坑道の損傷）\nで解を選び、必要なら除外を変えて再実行"),
  legend="メイン：S3_Main_3Dstress_inversion.m\nサブ関数：predict_stress・S3_Sub_core_damage_risk\nS3_Sub_kaga2003_discing・S3_params ほか"),
 "en": dict(
  p1="1. Input and exclusion", p2="2. Estimation and local minima", p3="3. Diagnosis, risk and output",
  start="Start (clc, close all)", end="End", end2="End",
  arg="dataFile given\nas argument?",
  argno="No → default CSV (current folder → code folder)\nnot found → choose with uigetfile",
  read=("Read the CSV", "HoleName, CoreName, hole axis (ZE, ZN, ZU < 0), DRA/DCDA\nrow 1 = vertical-stress constraint (σv = 99 MPa)"),
  name=("Analyst name (inputdlg)", "skipped if 'Analyst' is given"),
  ask="Choose cores\nto exclude (listbox)",
  askopt="Accept all / Exclude those selected\n(skipped if 'Exclude' is given)", quit="Quit",
  log=("Open the English md log", "DCDA_3D_logs/DCDA_3Dinversion_Log_<mode>_<time>.md"),
  eqdra=("DRA", "y = normal stress\nalong the axis " + SZZ),
  eqdcda=("DCDA", "y = differential stress in the\nplane normal to the axis\n" + F),
  pre=("Pre-inversion diagnosis", "rank and condition number (spread of hole directions)"),
  base=("fitnlm (all data, unweighted)", "leverage and\nMAD-standardized residuals"),
  mode=("Fit with robustOpt mode → Solution 1",
        "off: all data with equal weights\non: bisquare weights (robust regression)\non1: exclude residual > 1.8 or leverage > 2p/n\non2: exclude residual > 1.8"),
  twin=("Twin, Solution 2", "refit from S2 = 2σv I − S1\n(same residuals, σ1 and σ3 axes swapped)"),
  ms=("Multi-start check (41 starts)", "warns if a lower-residual solution exists\n(mdl is not changed)"),
  tab=("Twin comparison table", "magnitudes, orientations, residuals"),
  diag=("Residual diagnostics (4 plots)", "measured vs fitted, residual histogram\nCook's Distance (Influence Check), normal prob.\nHigh Leverage: > 2p/n   Cook: > 3 × mean"),
  net=("Stereonets", "lower-hemisphere equal-area: Solutions 1 and 2"),
  risk=("BHB and CD risk, σp1 direction",
        "all cores (also excluded ones), Solutions 1 and 2\nBHB: 3σp1 − σp2 − UCS > 0\nCD: σtc − T0 > 0 (Kaga et al., 2003)\nUCS, T0 from S3_params → log tables only"),
  close=("Close the log", "for docx (pandoc), uncomment the last lines"),
  plan=("The analyst judges and re-runs",
        "choose the solution with core photos, screening\ncriteria and prior information (breakouts, discing,\ntunnel damage); re-run with other exclusions if needed"),
  legend="Main: S3_Main_3Dstress_inversion.m\nSubfunctions: predict_stress, S3_Sub_core_damage_risk,\nS3_Sub_kaga2003_discing, S3_params, etc."),
}


def chain(f, cx, ys, hs):
    for (y1, h1), (y2, h2) in zip(zip(ys, hs), zip(ys[1:], hs[1:])):
        f.arrow([(cx, y1 + h1 / 2), (cx, y2 - h2 / 2)])


def ppt(lang, path):
    t = T[lang]
    f = FC(13.33, 7.5, 13.5, 11, 16, 10.5)
    f.panel(0.08, 0.08, 4.42, 7.34, t["p1"])
    f.panel(4.62, 0.08, 4.2, 7.34, t["p2"])
    f.panel(8.94, 0.08, 4.31, 7.34, t["p3"])
    # panel 1
    cx = 2.29
    f.box2(cx, 0.78, 2.3, 0.4, t["start"], term=True)
    f.hexa(cx, 1.42, 2.4, 0.6, t["arg"])
    f.note(cx, 1.76, t["argno"])
    f.box2(cx, 2.78, 4.2, 0.72, *t["read"])
    f.box2(cx, 3.6, 3.0, 0.56, *t["name"])
    f.hexa(1.8, 4.38, 2.6, 0.62, t["ask"])
    f.note(1.8, 4.72, t["askopt"])
    f.box2(3.95, 4.38, 0.8, 0.36, t["end"], term=True)
    f.arrow([(3.1, 4.38), (3.55, 4.38)], t["quit"], (3.32, 4.22), "center")
    f.box2(cx, 5.65, 4.2, 0.56, *t["log"])
    f.box2(1.15, 6.7, 1.95, 1.06, *t["eqdra"])
    f.box2(3.35, 6.7, 2.2, 1.06, *t["eqdcda"])
    f.arrow([(cx, 0.98), (cx, 1.12)])
    f.arrow([(cx, 2.22), (cx, 2.42)])
    f.arrow([(cx, 3.14), (cx, 3.32)])
    f.arrow([(cx, 3.88), (cx, 4.0), (1.8, 4.0), (1.8, 4.07)])
    f.arrow([(1.8, 5.08), (1.8, 5.22), (cx, 5.22), (cx, 5.37)])
    f.arrow([(cx, 5.93), (cx, 6.05), (1.15, 6.05), (1.15, 6.17)], head=True)
    f.arrow([(cx, 6.05), (3.35, 6.05), (3.35, 6.17)])
    f.arrow([(1.15, 7.23), (1.15, 7.3), (3.35, 7.3)], head=False)
    f.arrow([(3.35, 7.23), (3.35, 7.3), (4.56, 7.3), (4.56, 0.9), (4.97, 0.9)])
    # panel 2
    c2 = 6.72
    ys = [0.9, 1.88, 3.17, 4.5, 5.55, 6.55]
    hs = [0.6, 0.72, 1.22, 0.74, 0.72, 0.6]
    for k, y, h in zip(["pre", "base", "mode", "twin", "ms", "tab"], ys, hs):
        f.box2(c2, y, 3.95, h, *t[k])
    chain(f, c2, ys, hs)
    f.arrow([(c2, 6.85), (c2, 7.3), (8.88, 7.3), (8.88, 1.0), (9.165, 1.0)])
    # panel 3
    c3 = 11.1
    ys = [1.0, 2.05, 3.15, 4.25, 4.95]
    hs = [0.95, 0.56, 1.1, 0.56, 0.36]
    f.box2(c3, ys[0], 3.9, hs[0], *t["diag"])
    f.box2(c3, ys[1], 3.9, hs[1], *t["net"])
    f.box2(c3, ys[2], 3.9, hs[2], *t["risk"])
    f.box2(c3, ys[3], 3.9, hs[3], *t["close"])
    f.box2(c3, ys[4], 1.0, hs[4], t["end2"], term=True)
    chain(f, c3, ys, hs)
    f.box2(c3, 6.0, 4.0, 0.95, *t["plan"], plan=True)
    f.arrow([(c3, 5.13), (c3, 5.525)], head=True)
    f.note(c3, 6.88, t["legend"], va="top")
    f.save(path)


if __name__ == "__main__":
    out = sys.argv[1]
    for lang in ("ja", "en"):
        ppt(lang, f"{out}/S3_Flowchart_ppt_{lang}.png")
