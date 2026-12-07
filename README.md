# DCDAcourse2026: MATLAB data processing course for DCDA, 27 November 2026

2026年11月27日 DCDAデータMATLAB解析講習（背景理論／単一コア測線スクリーニング／多孔3次元応力逆解析）

This README.md is the same in the three repositories [DCDA_background](https://github.com/RitsHiroshiO/DCDA_background), [DCDA_single_core_screening](https://github.com/RitsHiroshiO/DCDA_single_core_screening) and [DCDA_3D_inversion](https://github.com/RitsHiroshiO/DCDA_3D_inversion).

## はじめに（和文）

このGitHubリポジトリは、2026年11月27日に立命館大学東京キャンパスで開催した「DCDAデータMATLAB解析講習」のMATLABコード、データ、解説で構成されています。DCDA法（Diametrical Core Deformation Analysis）は、Funato and Ito (2017) が開発した方法で、掘削コアの直径の変形量と弾性定数から、孔軸に直交する面内の差応力（最大と最小の主応力の差）とその方向を求めます。差応力は、同じ面内の最大せん断応力の2倍です。Funato and Ito (2017) は "differential stress" と記載しているため、本リポジトリでは「差応力」に統一しています。Ogasawara et al. (2024) は同じ物理量を "absolute shear stress" と記載しています。

Ogasawara et al. (2024) は、南アフリカの金鉱山で、方向の異なる14本の孔から回収したコア（DCDA測定49本、採用38本）を用いて、3次元応力を拘束することに成功しました。本講習では、そこで用いたMATLABコードと理論的背景を、講義と演習で扱いました。コードには、論文発表後に改善した部分も含まれます。

南アフリカをはじめ、DCDA装置を使う多くの方々に自由に使っていただけるよう、コードはMITライセンス、解説文・図表・データはCC BY 4.0で公開します。いずれも、出典（下の「How to cite」）を記せば、商用を含めて自由に利用、改変、再配布できます。コードと結果は「現状のまま（AS IS）」で提供し、正確性を保証しません。鉱山の安全に関わる判断を、このコードの結果だけに頼らないでください。

## About this repository

This repository contains the MATLAB code, data and notes for the MATLAB data processing course for DCDA, held on 27 November 2026 at Ritsumeikan University Tokyo Campus.

DCDA (Diametrical Core Deformation Analysis) is a method developed by Funato and Ito (2017). It measures the change in diameter of a drilled core and uses the elastic constants of the rock to determine the differential stress (the difference between the maximum and minimum principal stresses) in the plane normal to the borehole axis, and its direction. The differential stress is twice the maximum shear stress in the same plane. Funato and Ito (2017) use the term "differential stress", so this repository uses the same term. Ogasawara et al. (2024) use the term "absolute shear stress" with the same physical meaning.

In a South African gold mine, Ogasawara et al. (2024) constrained the 3D stress using cores from 14 boreholes drilled in different directions (49 cores measured, 38 cores accepted). In the course, we explained the MATLAB code used in that study and its theoretical background in lectures and exercises. The code includes parts that we improved after the paper was published.

## Repositories of this course

| Session | Repository | Folder | Content | Run first |
| --- | --- | --- | --- | --- |
| 1 | [DCDA_background](https://github.com/RitsHiroshiO/DCDA_background) | `DCDA_background` | How the DCDA differential stress, borehole breakout and core discing change with borehole direction in a 3D stress field. No input data is needed | `S1_Discussion1_…m` to `S1_Discussion4_…m` |
| 2 | [DCDA_single_core_screening](https://github.com/RitsHiroshiO/DCDA_single_core_screening) | `Single_core_screening` | Fitting and screening of the sections of a single core, with your reasons for each exclusion recorded. Example core: `Synthetic_47mm.xlsx` (synthetic data) | `S2_Main_screening.m` (`S2_Util_csv_to_xlsx.m` collects the CSV files of the measurement system into one XLSX file per core) |
| 3 | [DCDA_3D_inversion](https://github.com/RitsHiroshiO/DCDA_3D_inversion) | `3Dinversion` | 3D stress inversion from the DCDA values of the 38 cores of Ogasawara et al. (2024) | `S3_Discussion1_WO.m`, `S3_Discussion2_WoO.m`, `S3_Discussion3_robust.m` |

Section 4 of `S3_How_to_use.md` in `3Dinversion` lists three points in Ogasawara et al. (2024) that need correction, found while preparing the course.

## File names

Every file name starts with the session number (`S1_`, `S2_` or `S3_`), so that files of different sessions never have the same name, even in one folder. In MATLAB, if two files with the same name are on the path, one of them is used without any warning.

| Start of the name | Meaning |
| --- | --- |
| `Sn_Main_…` | main code of the session. Use it also for your own data |
| `Sn_Discussion…` | scripts run in the course |
| `Sn_Util_…` | optional tools |
| `Sn_params.m` | parameter file of the session. Change values only in this file |
| `Sn_Sub_…` | functions called by the scripts above |
| `Sn_How_to_use.md` | instructions for the session |

Versions until November 2026 used the same names, such as `course_params.m`, in Sessions 1 and 3. If an old folder is still on the MATLAB path, remove it (**Home > Set Path**).

## How to use

1. Download the repository (**Code > Download ZIP**).
2. Unzip the file.
3. Make the session folder (`DCDA_background`, `Single_core_screening` or `3Dinversion`) your MATLAB current folder.
4. Open `S1_How_to_use.md`, `S2_How_to_use.md` or `S3_How_to_use.md` in that folder and follow the steps.

## Requirements

- PC screen resolution of 1600 x 900 (HD+) or better is recommended. On a 1366 x 768 screen, parts of some figure windows go off the screen.
- MATLAB R2020b or later for all sessions (the code uses `subtitle`, `tiledlayout`, `exportgraphics` and the `VariableNamingRule` option of `readtable`). The Session 2 code was run on MATLAB R2026a.
- The Statistics and Machine Learning Toolbox is needed for Session 2 (`fitlm`, `predict`) and Session 3 (`fitnlm`, `normplot`, `statset`). Session 1 does not need any toolbox.
- If you do not have a MATLAB license (for example, you create a MathWorks account with a Gmail or iCloud address), you can use MATLAB Online Basic for free. MATLAB Online Basic includes the Statistics and Machine Learning Toolbox, and the code runs on it, with these limits:
  - 20 hours per month
  - Up to 15 minutes for one continuous calculation
  - Disconnection after 15 minutes with no activity
  - 5 GB of storage in MATLAB Drive
- See `MathWorks_account.md` for how to create a MathWorks account and get MATLAB.

### Show MATLAB in English

All code, logs and figures are in English. If your MATLAB shows menus and messages in another language, change it to English: **Home > Settings (Preferences in older versions) > MATLAB > General > Desktop language > English**, then restart MATLAB.

## License

This repository uses two licenses.

| Material | License | File |
| --- | --- | --- |
| Code: MATLAB files (`.m`, `.mlx`) and the Python scripts that draw the flowcharts | MIT License | [`LICENSE`](LICENSE) |
| Text, figures and data: `.md` files (except `LICENSE` files), flowcharts (`.png`), data files (`.csv`, `.xlsx`) | Creative Commons Attribution 4.0 International (CC BY 4.0) | [`LICENSE-CC-BY-4.0`](LICENSE-CC-BY-4.0) |

The header of each `.m` file points to this repository (README.md and CITATION.cff) and has the line `SPDX-License-Identifier: MIT`. Each session folder also contains a copy of `LICENSE`, named `S1_LICENSE`, `S2_LICENSE` or `S3_LICENSE`, and `LICENSE-CC-BY-4.0`.

You may use, change and share the material, also for commercial work, if you give credit as in "How to cite".

Third-party material:

- The coefficients of the core discing criterion (`Sn_Sub_kaga2003_discing.m`) were read from Fig. 12 of Kaga et al. (2003). The boundaries of the fracture types (`S1_Sub_lischmitt1998_fracture_type.m`) were read from Fig. 13 of Li and Schmitt (1998). The figures themselves are not included. Cite these papers when you use these functions.
- The example core of Session 2 (`Synthetic_47mm.xlsx` and the CSV files in `source_csv`) is synthetic data, not measured data.
- The 38 cores in `Ogasawara_et_al_2024_with_all_outliers.csv` are the data of Ogasawara et al. (2024), with the sign of ZU corrected (see Section 4 of `S3_How_to_use.md`). Cite the paper when you use the data.

The licenses grant rights under copyright only. They do not grant any patent rights.

## Disclaimer

The code, text, figures and data are provided "as is", without warranty of any kind, as stated in the licenses. The authors do not guarantee that the results are correct or suitable for any purpose.

- Do not base decisions on mine safety on the results of this code alone. Check the results against other information, such as other stress measurements, borehole breakouts, core discing and damage to tunnels, and use the judgement of qualified engineers.
- The results depend on the quality of the cores, the elastic constants of the rock, and the decisions of the analyst in the screening. Different analysts can get different results from the same cores. Record your decisions (the code writes logs for this).
- The criteria for borehole breakout and core discing are simplified (see the How_to_use files). Use them to plan boreholes, not as predictions.

## Authors and credits

The copyright holders of each repository are listed in its `LICENSE` file:

| Session | Authors |
| --- | --- |
| 1 | Hiroshi Ogasawara, Akio Funato, Takatoshi Ito, Yasuo Yabe |
| 2 | Hiroshi Ogasawara, Akio Funato, Takatoshi Ito, Akimasa Ishida, Yoshihiro Mima, Ryogo Tadokoro, Yasuo Yabe |
| 3 | Hiroshi Ogasawara, Mitsuya Higashi, Yoshihiro Mima, Akio Funato, Takatoshi Ito, Yasuo Yabe |

| Author | ORCID |
| --- | --- |
| Hiroshi Ogasawara | [0000-0002-8193-7174](https://orcid.org/0000-0002-8193-7174) |
| Akio Funato | – |
| Takatoshi Ito | [0000-0003-1992-1224](https://orcid.org/0000-0003-1992-1224) |
| Yasuo Yabe | [0000-0003-0256-1904](https://orcid.org/0000-0003-0256-1904) |
| Akimasa Ishida | [0009-0004-9935-9132](https://orcid.org/0009-0004-9935-9132) |
| Yoshihiro Mima | [0009-0004-0228-3945](https://orcid.org/0009-0004-0228-3945) |
| Ryogo Tadokoro | [0009-0009-8964-6353](https://orcid.org/0009-0009-8964-6353) |
| Mitsuya Higashi | [0009-0000-6942-1725](https://orcid.org/0009-0000-6942-1725) |

The code of Sessions 2 and 3 started from MATLAB code that Hiroshi Ogasawara developed with his students at Ritsumeikan University, who used it in their MSc theses. Ogasawara gave the ideas and the MATLAB functions to use, and the code was completed together. Yoshihiro Mima proposed the screening criteria used in Session 2 ("Mima's criteria").

In 2026, the code of all sessions was revised and extended through discussions with generative AI (Google Gemini and Anthropic Claude). Session 1 was written in 2026 in the same way. The equations, coefficients and references were checked against the original papers.

## Contact author

**Hiroshi OGASAWARA**

- Research Organization of Science and Technology, Ritsumeikan University (formerly College of Science and Engineering)
- [![ORCID](https://img.shields.io/badge/ORCID-0000--0002--8193--7174-A6CE39?logo=orcid&logoColor=white)](https://orcid.org/0000-0002-8193-7174)
- ORCID: https://orcid.org/0000-0002-8193-7174

## How to cite

Each repository has a `CITATION.cff` file. GitHub shows it as **Cite this repository** (on the right of the repository page), with the text in APA and BibTeX formats.

- Session 1: Ogasawara, H., Funato, A., Ito, T. and Yabe, Y. (2026) DCDA_background: background theory of DCDA in a 3D stress field (MATLAB course material). https://github.com/RitsHiroshiO/DCDA_background. [DOI: 10.5281/zenodo.24918857](https://doi.org/10.5281/zenodo.24918857)
- Session 2: Ogasawara, H., Funato, A., Ito, T., Ishida, A., Mima, Y., Tadokoro, R. and Yabe, Y. (2026) DCDA_single_core_screening: fitting and screening of the sections of a single DCDA core (MATLAB course material). https://github.com/RitsHiroshiO/DCDA_single_core_screening. [DOI: 10.5281/zenodo.24920466](https://doi.org/10.5281/zenodo.24920466)
- Session 3: Ogasawara, H., Higashi, M., Mima, Y., Funato, A., Ito, T. and Yabe, Y. (2026) DCDA_3D_inversion: 3D stress inversion from DCDA values of cores from boreholes in different directions (MATLAB course material). https://github.com/RitsHiroshiO/DCDA_3D_inversion. [DOI: 10.5281/zenodo.24920740](https://doi.org/10.5281/zenodo.24920740)

Also cite Funato and Ito (2017) for the DCDA method, and Ogasawara et al. (2024) when you use the 3D stress inversion or its data.

## Acknowledgements

This code could not have been developed without the DCDA measurements of a total of 551 cores from four gold mines in South Africa. These measurements and the recovery of the cores were supported by Sibanye-Stillwater, AngloGold Ashanti, the JST–JICA SATREPS project "Observational studies in South African mines to mitigate seismic risks", JSPS KAKENHI (Grant No. 21224012), the ICDP project "Drilling into Seismogenic Zones of M2.0–5.5 Earthquakes in South African Gold Mines", the JSPS Core-to-Core Program (B. Asia–Africa Science Platforms) "Research exchange based on the international scientific seismogenic-zone drilling projects in South Africa and India" (FY2017–2019), the MEXT Earthquake and Volcano Hazards Observation and Research Program (first and second programs) "Direct investigation of stress and materials in earthquake source regions from deep South African gold mines", Ritsumeikan University, Tohoku University, OYO Corporation, Fukada Geological Institute, the University of the Witwatersrand and the CSIR. We are deeply grateful to these organizations, and to all our collaborators and students.

This repository would not exist without the DCDA method by Funato and Ito (2017) and the collaboration with the co-authors of Ogasawara et al. (2024). The course would not be possible without support from the Coaltech Research Association, OYO Corporation and the Japan–South Africa Geotech Consortium, Phepha. We thank them all.

Hiroshi Ogasawara thanks his son, Hiroyuki Ogasawara, for guiding him in the use of generative AI. Without his help, the results of many years of work could not have been compiled so efficiently into this repository.

## References

- Funato, A. and Ito, T. (2017) A new method of diametrical core deformation analysis for in-situ stress measurements. Int. J. Rock Mech. Min. Sci. 91:112–118. doi:10.1016/j.ijrmms.2016.11.002
- Kaga, N., Matsuki, K. and Sakaguchi, K. (2003) The in situ stress states associated with core discing estimated by analysis of principal tensile stress. Int. J. Rock Mech. Min. Sci. 40:653–665. doi:10.1016/S1365-1609(03)00057-1
- Li, Y. and Schmitt, D. R. (1998) Drilling-induced core fractures and in situ stress. J. Geophys. Res. 103(B3):5225–5239. doi:10.1029/97JB02333
- Ogasawara, H., Mima, Y., Ishida, A., Mngadi, S., Higashi, M., Yabe, Y., Funato, A., Ito, T., Nakatani, M. and Durrheim, R. (2024) A trial evaluation of rock core DCDA absolute shear stress measurement for routine quantitative mining hazard assessment in deep underground high stress mines. Mater. Trans. 65(7):817–823. doi:10.2320/matertrans.MT-Z2024004
