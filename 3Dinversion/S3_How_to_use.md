# Session 3 "3D stress inversion"

## 1. Introduction

In this session of the course at the Ritsumeikan University Tokyo Campus on 27 November 2026, we explain a revised version of the MATLAB code for 3D stress inversion used by Ogasawara et al. (2024), and the points to note when you use it.

The DCDA value is the differential stress (the difference between the maximum and minimum principal stresses) in the plane normal to the borehole axis (Funato and Ito, 2017). The maximum shear stress is half of it. Ogasawara et al. (2024) call it "absolute shear stress".

The code finds the six components of the stress tensor (East, North, Up) that best explain the DCDA values of cores from boreholes in different directions (nonlinear least squares, `fitnlm`). DCDA gives only the differential stress, so the first row of the data file fixes the vertical stress. See `flowchart/S3_Flowchart_ppt_en.png` for the flow of the main code.

## File names

Every file name starts with `S3_`, the number of the session. Files of different sessions therefore have different names, even if you copy them into one folder.

| Start of the name | Meaning |
| --- | --- |
| `S3_Main_…` | main code of this session. Use it also for your own data |
| `S3_Discussion…` | scripts that you run in the course |
| `S3_Util_…` | optional tool (saving all figures) |
| `S3_params.m` | parameter file. Change values only in this file |
| `S3_Sub_…` | functions called by the main code. You do not need to open them |

Earlier versions (until November 2026) used the same names, such as `course_params.m`, in more than one session. If an old folder is still on the MATLAB path, MATLAB may silently use an old file. Remove old folders from the path (**Home > Set Path**), or delete them.

## 2. Code run in the course

Run `S3_Discussion1_WO.m`, `S3_Discussion2_WoO.m` and `S3_Discussion3_robust.m`, and compare the results carefully. You will learn the points to note by doing this. `S3_Discussion1_WO.m` is the case of Ogasawara et al. (2024) with equal weights and with the outliers (WO in the figures and tables). `S3_Discussion2_WoO.m` is the case with equal weights and without the outliers (WoO). `S3_Discussion3_robust.m` is the case with the robust option (automatic exclusion of outliers), which Ogasawara et al. (2024) did not do.

Each script asks for your name. In `S3_Discussion1_WO.m` and `S3_Discussion3_robust.m`, a list of the cores then opens: press [Accept all]. In `S3_Discussion2_WoO.m`, the three cores excluded in the paper (rows 14, 25 and 26 of the data file) are given in the script, so this list does not open. Each script closes the figures of the previous run, so the English log (folder `DCDA_3D_logs`) is the record to compare.

Each run makes three figures:

- Residual diagnostics: measured vs fitted values, residual histogram, Cook's Distance (Influence Check) and normal probability plot. A blue diamond marks a core with high leverage (> 2p/n), and × marks an excluded core.
- Stereonets of the two solutions (Solution 1 and Solution 2, see below).
- The 3D surface of the differential stress with the measured values.

### Points to observe

- **S3_Discussion1_WO vs S3_Discussion2_WoO.** Excluding three cores changes the solution a lot, for example the plunge of σ1 (38° → 62°). Look at the Cook's distance of rows 14 (PL0202, just below a tunnel) and 25 (RF0208, near a fault) in S3_Discussion1_WO.
- **High leverage is not bad.** Rows 8 and 9 are the two cores of AE1206, the only steep borehole. Their leverage is high, but their residuals and Cook's distances are small. These cores make the solution more precise without biasing it. Do not exclude them.
- **S3_Discussion2_WoO vs S3_Discussion3_robust.** The robust option `'on2'` excludes cores whose residual (standardized with the MAD) is larger than 1.8. Check which cores it excludes and compare the solution with S3_Discussion2_WoO.
- **Twin solutions.** With a fixed vertical stress σv, the tensor S2 = 2σv I − S1 fits the DCDA values exactly as well as S1 (the same residuals). The σ1 and σ3 axes are swapped. The data alone cannot choose between them. Use other information: the direction of breakouts (dog ears), core discing, and damage to tunnels and steep holes.
- **Local minima.** In S3_Discussion2_WoO and S3_Discussion3_robust, the multi-start check warns that a solution with a smaller residual exists for the same 35 cores. The paper's WoO solution is a local minimum. The solution with the smallest residual is not always the best one, because the errors are not random (faults, fractured zones and tunnels disturb the stress). The breakout and dog-ear records of Cooke 4 (σ1 close to vertical) support the WoO solution.
- **Risk tables in the log.** For every core, including excluded ones, the log gives the direction of σp1 (the larger principal stress in the plane normal to the axis) and the risk of borehole breakout (BHB) and core discing (CD). Breakouts are expected at σp1 + 90°.

Principal stresses (corrected azimuths, see Section 4):

| | σ1 MPa, trend/plunge | σ2 MPa, trend/plunge | σ3 MPa, trend/plunge |
| --- | --- | --- | --- |
| WO (S3_Discussion1_WO) | 124, 295/38 | 104, 187/21 | 78, 75/44 |
| WoO (S3_Discussion2_WoO) | 110, 42/62 | 68, 180/22 | 55, 277/17 |

## 3. After the course: analyzing your own data

After you have understood in the course the role of the options and how to treat outliers and high-leverage data, run `S3_Main_3Dstress_inversion` with each mode ('off', 'on', 'on1', 'on2') one at a time, and compare the logs. Close the figures of one run before you start the next one, or save them first with `S3_Util_save_all_figures.m`.

### Dataset you need to prepare

Make a CSV file with the same 13 columns as `Ogasawara_et_al_2024_with_all_outliers.csv`. One row is one core.

| Column | Name | Content |
| --- | --- | --- |
| 1 | `Depth_DCDA` | depth of the core along the hole [m] (not used in the calculation) |
| 2 | `Dif_stress` | DCDA differential stress of the core [MPa] (from Session 2, with the E and ν of your rock) |
| 3 | `DRA` | axial stress [MPa] if known, otherwise NaN. Row 1: vertical stress |
| 4 | `Degree` | not used (NaN) |
| 5 | `HoleLength` | not used in the calculation |
| 6–8 | `ZE`, `ZN`, `ZU` | unit vector of the borehole axis (East, North, Up), from the collar to the hole bottom |
| 9–10 | `dif_cos`, `dif_sin` | NaN (reserved for oriented cores, not covered in this course) |
| 11 | `Rocktype` | rock type (text) |
| 12 | `HoleName` | name of the borehole (text) |
| 13 | `CoreName` | name of the core (text, for example `AE1206_0848pq` = hole AE1206, 8.48 m) |

- **Row 1 = vertical-stress constraint.** `DRA` = your estimate of the vertical stress (for example ρgh), `ZE, ZN, ZU` = 0, 0, −1, `HoleName` = `Constraint`. The magnitudes of all principal stresses depend on this value.
- **Borehole axis.** For a hole with azimuth α (clockwise from North) and plunge δ (positive downward): ZE = cos δ sin α, ZN = cos δ cos α, ZU = −sin δ. ZU is negative for a downward hole. Horizontal and vertical holes can be used.
- **Borehole directions.** Use holes in several different directions. The code stops if the six components cannot be determined (pre-inversion diagnosis), and warns if the problem is ill-conditioned.
- **Several cores in each hole.** Measure several cores in each hole, and three or four or more in a hole with high leverage. Then a core disturbed by a fault or a tunnel can be found by comparing it with the other cores of the same hole.
- **Records to choose between twin solutions.** Record breakouts (and their directions with a borehole camera if possible), core discing, the depths of disturbance sources (faults, fractured zones, tunnels), and damage to tunnels and steep holes.
- **Rock strength.** Set `P.UCS` and `P.T0` in `S3_params.m` to the values of your rock. They are used only for the BHB and CD risk tables.

### How to run

```matlab
[mdl, mdl_twin, dataFile, logFile] = S3_Main_3Dstress_inversion('my_data.csv', beta0, 'off');
```

- `beta0`: initial values [σEE, σEN, σEU, σNN, σNU, σUU] in MPa. Set σUU close to your vertical stress. Read the multi-start check in the log, and try other initial values if it warns.
- Mode: `'off'` (equal weights), `'on'` (bisquare weights), `'on1'` (exclude large residuals and leverage > 2p/n), `'on2'` (exclude large residuals).
- Options: `'Analyst', 'name'` (no name dialog), `'Exclude', [rows]` (no exclusion dialog; row numbers of the data file), `'KeepFigures', true` (do not close figures), `'LogDir', folder`.
- The English log `DCDA_3D_logs/DCDA_3Dinversion_Log_<mode>_<time>.md` keeps your name, your exclusions and all results. To convert it to docx, install pandoc and remove `%` from the last lines of `S3_Main_3Dstress_inversion.m`.

### MATLAB files

#### Main scripts and functions

- `S3_Discussion1_WO.m`, `S3_Discussion2_WoO.m`, `S3_Discussion3_robust.m`: the three cases run in the course (Section 2)
- `S3_Main_3Dstress_inversion.m`: the main inversion code. Use it for your own data

#### Functions called by the main code

- `S3_Sub_inversion_3DSurface.m`: 3D surface of the differential stress with measured values and residuals. Click the surface to get a suggestion for other initial values
- `S3_Sub_arrange_figures.m`: places the three figure windows on one screen (Figure 1 on the left, Figure 2 at the top right, Figure 3 at the bottom right). Type `S3_Sub_arrange_figures` again if you have moved them
- `S3_Sub_core_damage_risk.m`: BHB and CD risk and the direction of σp1 for each core
- `S3_Sub_kaga2003_discing.m`: critical tensile stress for core discing (Kaga et al., 2003)
- `S3_params.m`: rock strength and other parameters (separate from `S1_params.m` of Session 1)
- `S3_Sub_inplane_stress.m`, `S3_Sub_plot_diff_stress.m`, `S3_Sub_axis_labels.m`, `S3_Sub_apply_view.m`, `S3_Sub_set_fonts.m`: drawing functions (the same code as the `S1_Sub_…` files of Session 1, under different names)
- Local functions inside `S3_Main_3Dstress_inversion.m`: `predict_stress` (calculated DCDA and DRA values), `build_observations`, `ask_exclusion` (dialog) and others

#### Utilities

- `S3_Util_save_all_figures.m`: saves all open figures as PNG files in a new folder `DCDA_3D_figures_<time>`

### Data and flowcharts

- `Ogasawara_et_al_2024_with_all_outliers.csv`: the 38 cores of Ogasawara et al. (2024) and the constraint row (ZU corrected, see Section 4)
- `flowchart/S3_Flowchart_ppt_en.png` / `_ja.png`: `S3_Main_3Dstress_inversion.m`

## 4. Points in Ogasawara et al. (2024) that need correction, found while preparing this course

1. **Sign of ZU (azimuths of the principal stresses).** All boreholes were drilled downward, but the data used in the paper had ZU > 0. With the corrected sign, the azimuths (trends) of the principal stresses differ by 180° from those in the paper. The magnitudes, plunges and residuals do not change. The corrected values are in the table of Section 2.
2. **Vertical stress.** The text says that the vertical stress was fixed at 90 MPa. The data and the results of the paper (WO: 124/104/78 MPa) use 99 MPa.
3. **The WoO solution is a local minimum.** For the same 35 cores, a solution with about 8% smaller residual sum of squares exists (124/106/75 MPa). The paper does not mention it. The WoO solution is still preferred because it agrees with the breakout and dog-ear records.

## Requirements

MATLAB R2020b or later (the code uses the `VariableNamingRule` option of `readtable`) with the Statistics and Machine Learning Toolbox (for `fitnlm`, `normplot` and `statset`). MATLAB Online Basic includes this toolbox.

## License

- Code (`.m`, `.mlx` and other program files): MIT License. See `S3_LICENSE` (the same as `LICENSE` of the repository).
- Text, figures and data (`.md`, `.png`, `.csv`, `.xlsx`): Creative Commons Attribution 4.0 International (CC BY 4.0). See `LICENSE-CC-BY-4.0`.
- The material is provided "as is", without warranty of any kind. Do not base decisions on mine safety on the results of this code alone. See README.md of the repository.

## References

- Funato, A. and Ito, T. (2017) A new method of diametrical core deformation analysis for in-situ stress measurements. Int. J. Rock Mech. Min. Sci. 91:112–118. doi:10.1016/j.ijrmms.2016.11.002
- Ogasawara, H. et al. (2024) A trial evaluation of rock core DCDA absolute shear stress measurement for routine quantitative mining hazard assessment in deep underground high stress mines. Mater. Trans. 65(7):817–823. doi:10.2320/matertrans.MT-Z2024004
- Cook, R. D. (1977) Detection of influential observation in linear regression. Technometrics 19(1):15–18. doi:10.1080/00401706.1977.10489493
- Hoaglin, D. C. and Welsch, R. E. (1978) The hat matrix in regression and ANOVA. Am. Stat. 32(1):17–22. doi:10.1080/00031305.1978.10479237
- Rousseeuw, P. J. and Leroy, A. M. (1987) Robust Regression and Outlier Detection. Wiley, New York.
- Holland, P. W. and Welsch, R. E. (1977) Robust regression using iteratively reweighted least-squares. Commun. Stat. Theory Methods 6(9):813–827. doi:10.1080/03610927708827533
- Kaga, N., Matsuki, K. and Sakaguchi, K. (2003) The in situ stress states associated with core discing estimated by analysis of principal tensile stress. Int. J. Rock Mech. Min. Sci. 40:653–665. doi:10.1016/S1365-1609(03)00057-1
