# DBMA for hydrological ensemble forecasting

MATLAB code for the dynamic Bayesian model averaging (DBMA) method described in our manuscript submitted to *Water Resources Research*. The repository contains the implementation, the BMA baseline built on the MODELAVG toolbox, and the scripts that reproduce the tables and figures for two case studies: the Wangjiaba basin (WJB) and Leaf River.

> **Data availability.** All sampled parameter chains and calibration `.mat` files (82 files) are archived on Zenodo: **https://doi.org/10.5281/zenodo.24913493**. Everything else — code, plain-text inputs, saved BMA/DBMA results, tables, and figures — is included in this repository. Download the Zenodo archive and place its contents back into the original folder layout before running the scripts (see "Reproduction" below).

## License

The code is released under the **GNU General Public License v3.0 (GPLv3)**. The repository includes third-party code from the MODELAVG toolbox by Jasper A. Vrugt, also licensed under GPLv3; see `NOTICE.md` for attribution and the preserved copyright headers. Do not remove those headers when redistributing. The Zenodo chain archive is licensed under **CC BY 4.0**.

## Folder layout

```
.
├── README.md, NOTICE.md, CITATION.cff, LICENSE, DATA_DICTIONARY.md
├── MODELAVG*.m, install_MODELAVG.m       BMA toolbox (MODELAVG, GPLv3)
├── miscellaneous/                        BMA/CRPS/EM helper functions
├── postprocessing/                       plotting utilities
└── DBMA/
    ├── dataQwjb.txt, discharge.txt       small input data (WJB / Leaf)
    ├── modules/                          reusable BMA/DBMA functions
    ├── wjb/                              WJB sampling, evaluation, diagnostics, figures, SI
    │   ├── 46/, 47/                      section 4.6 / 4.7 supplementary experiments
    │   ├── CBMA&DCBMA/                   CBMA/DCBMA comparison module (Table 8)
    │   ├── GNV4 SEED A4/                 four-seed experiment (README.txt inside)
    │   ├── Marg Dis Ana/                 marginal-distribution diagnostics
    │   └── fig/                          figures
    └── Leaf/                             Leaf sampling, evaluation, figures, tables
        └── Leaf T12000/                  alternative-distribution/configuration runs
```

Sampled chains and calibration `.mat` files (82 files) are hosted on Zenodo rather than in this repository; see "Data availability" above.

All scripts locate files relative to their own position via `mfilename('fullpath')`. Add this folder and its subfolders to the MATLAB path before running, or start MATLAB inside the relevant folder.

## Input data

Two plain-text input files are included (sampled chains and calibration `.mat` files are on Zenodo; saved results and figures are in this repository):

- `DBMA/dataQwjb.txt` — WJB daily hydrological model forecasts and observations (7670 x 11).
- `DBMA/discharge.txt` — Leaf daily discharge forecasts and observations (13150 x 9).

Column definitions, units, and period boundaries inferred from the reading code are documented in `DATA_DICTIONARY.md`. **Please verify that document against your own data provenance before release.**

## Reproduction

Download the Zenodo chain archive first and extract it into this folder so that the original directory layout is restored. Several scripts load `cal_*` / `chain_*` `.mat` files from `DBMA/`, `DBMA/wjb/Marg Dis Ana/chains/`, `DBMA/wjb/GNV4 SEED A4/seed*/`, `DBMA/Leaf/`, `DBMA/Leaf/Leaf T12000/`, and `miscellaneous/`; these files are not present in this repository.

**WJB case**

1. Sample one chain: `DBMA/wjb/run_newseed.m` (edit `options.PDF` and `options.VAR`), or `DBMA/wjb/run_gnV4_newseed.m` for the fixed gen_normal/VAR4 configuration.
2. Compute BMA/DBMA from a sampled calibration file: `DBMA/wjb/compute_seed0_bma_dbma.m`.
3. Evaluate the main calibration file: `DBMA/compute_bma_dbma_wjb.m`.
4. Recompute paper tables (Tables 1-6): `DBMA/compute_paper_tables.m`.
5. Recompute figures: `DBMA/wjb/figures456.m` (Figures 4-6), `DBMA/wjb/plot_paper_figures.m` (Figures 7-13, 19).
6. Supporting information: `DBMA/wjb/generate_SI_figureS1.m`, `DBMA/wjb/generate_SI_figures_s7123.m`, `DBMA/wjb/generate_TableS2.m`, `DBMA/wjb/generate_TableS3.m`.
7. Chain diagnostics: `DBMA/wjb/Marg Dis Ana/margdiag.m`.
8. CBMA/DCBMA module and Table 8: `DBMA/wjb/CBMA&DCBMA/README_COPBMA.txt`.
9. Four-seed A4 experiment: `DBMA/wjb/GNV4 SEED A4/README.txt`.

**Leaf case**

1. Sample chains: `DBMA/Leaf/leaf_run_all.m`.
2. Compute BMA/DBMA: `DBMA/Leaf/compute_bma_dbma_Leaf.m`.
3. Figures/tables: `DBMA/Leaf/make_leaf_figures.m`, `DBMA/Leaf/make_leaf_tables.m` (Figures 17-18 and Leaf tables).
4. Supporting information: `DBMA/Leaf/generate_leaf_SI_figures_S6_S7.m`, `DBMA/Leaf/generate_leaf_TableS6_S7.m`.
5. Marginal-distribution settings: `DBMA/Leaf/FindMarDis_Leaf.m`.

**Important:** the DBMA results for the calibration period are in-sample and are not part of the method comparison; only the operational and testing periods are compared. The DBMA regularization parameter `lambda` is tuned on the operational period only, then held fixed for all periods.

## Citation

Please cite the manuscript once published; see `CITATION.cff` for the citation metadata. Please also cite the MODELAVG toolbox (Vrugt, 2023, *Water Resources Research*) as described in `NOTICE.md`.
