# Data dictionary (inferred from the reading code — please verify)

> **Status:** This document was reconstructed from how the MATLAB scripts load and slice the two text files. Column numbers and period boundaries are taken directly from code and are reliable. **Units and the identity of the ensemble members are inferred and must be checked against the original data provenance before release.** Lines marked `VERIFY` need your confirmation.

## 1. `DBMA/dataQwjb.txt` — Wangjiaba basin (WJB)

- **Shape:** 7670 rows x 11 columns, tab-separated, no header row.
- **Loaded by:** `S = load(fullfile(DBMA,'dataQwjb.txt'))` in `DBMA/wjb/run_newseed.m`, `DBMA/wjb/run_gnV4_newseed.m`, `DBMA/compute_bma_dbma_wjb.m`, `DBMA/compute_paper_tables.m`.

| Column | Meaning in code | Evidence |
|---|---|---|
| 1-9 | Nine deterministic forecast members, `D = S(idx,1:9)` | `run_newseed.m:128`, `compute_bma_dbma_wjb.m:83` |
| 10 | Verifying (observed) discharge, `y = S(idx,10)` | `run_newseed.m:129`, `compute_bma_dbma_wjb.m:83` |
| 11 | Calendar year, `YY = S(idx,11)` | `compute_bma_dbma_wjb.m:78-81`, `compute_paper_tables.m:94` |

**Units** — `VERIFY`: figure axis labels in `DBMA/wjb/figures456.m:95` and `plot_paper_figures.m:212` write `Observation streamflow (m^3/s)` / `Discharge (m^3/s)`, so column 10 is interpreted as **m^3/s**. However, `DBMA/wjb/FindMarDis_wjb.m:32` describes the file as `daily discharge forecasts (mm/day)`. These two sources disagree; confirm the correct unit and, if m^3/s is correct, fix the misleading comment in `FindMarDis_wjb.m` before release.

**Bias correction:** none for WJB — `a = zeros(1,9); b = ones(1,9)` (`compute_bma_dbma_wjb.m:86`).

**Periods** (row indices, 1-based):

| Period | Rows | Rule | Days |
|---|---|---|---|
| calibration (cal) | 1-5479 | `idx_cal = 1:5479` | 5479 |
| operational (op) | 5480-? where year < 2008 | `idx_eval = 5480:7670; isOp = YYeva < 2008` | see note |
| testing (te) | within 5480-7670 where year >= 2008 | `isTe = YYeva >= 2008` | see note |

Note: the op/te split is **by year from column 11**, not a fixed row number. Rows 5480 onward correspond to years 2005-2010 in the file (row 5479 is year 2004, row 5480 is year 2005). The exact op/te day counts follow from the `< 2008` / `>= 2008` rule; confirm against the manuscript's stated periods.

**Duplicate copies:** the same filename also appears at `DBMA/wjb/CBMA&DCBMA/dataQwjb.txt` and `DBMA/wjb/GNV4 SEED A4/dataQwjb.txt`. `VERIFY`: whether these are byte-identical copies of `DBMA/dataQwjb.txt` or case-specific variants — `run_test2_wjb_s7123.m:34` deliberately loads the A4 copy.

## 2. `DBMA/discharge.txt` — Leaf River

- **Shape:** 13150 rows x 9 columns, whitespace-separated, no header row.
- **Loaded by:** `S = load(fullfile(DBM,'discharge.txt'))` in `DBMA/Leaf/compute_bma_dbma_Leaf.m`, `DBMA/Leaf/FindMarDis_Leaf.m`, `DBMA/Leaf/leaf_run_all.m`.

| Column | Meaning in code | Evidence |
|---|---|---|
| 1-8 | Eight ensemble members, `D = S(idx,1:8)` | `FindMarDis_Leaf.m:36`, `compute_bma_dbma_Leaf.m:143` |
| 9 | Verifying (observed) discharge, `y = S(idx,9)` | `FindMarDis_Leaf.m:36`, `compute_bma_dbma_Leaf.m:143` |

There is **no year column** for Leaf (`compute_bma_dbma_Leaf.m:18`, `:32`).

**Units** — `VERIFY`: `FindMarDis_Leaf.m:32` describes these as `daily discharge forecasts (mm/day) of models and verifying data`. No conflicting unit label was found in the Leaf scripts. Treat as **mm/day** unless original data provenance says otherwise.

**Bias correction:** Leaf applies a per-member OLS linear correction to the calibration data: `[D, a, b] = Bias_correction(D0, y)` (`leaf_run_all.m:53`). The correction coefficients depend on the calibration block, so the published `D` differs from raw columns 1-8 of this file. `VERIFY`: whether the manuscript describes the bias correction and whether the raw or corrected forecasts are the intended public input.

**Periods** (row indices, 1-based), from `compute_bma_dbma_Leaf.m:80-82`:

| Period | Rows | Share | Days |
|---|---|---|---|
| calibration (cal) | 1-7890 | 60% | 7890 |
| operational (op) | 7891-10520 | 20% | 2630 |
| testing (te) | 10521-13150 | 20% | 2630 |

Older scripts (`FindMarDis_Leaf.m:33-34`, `leaf_run_all.m:50-51`) use only a two-way split `cal = 1:7890`, `eval = 7891:13150`, which is exactly `op + te`. The three-way split above matches the manuscript's independent-verification section.

## 3. Ensemble member identity — `VERIFY`

The code only refers to members as columns 1-9 (WJB) and 1-8 (Leaf). No file in the repository maps these columns to named hydrological models or parameter sets. If the manuscript identifies the members, add that mapping here; otherwise state explicitly that the members are numbered in the original data order.

## 4. Checklist before release

- [ ] Confirm WJB units (m^3/s vs mm/day) and fix the conflicting comment in `FindMarDis_wjb.m:32` if needed.
- [ ] Confirm Leaf units.
- [ ] Confirm whether the three `dataQwjb.txt` copies are identical and document any differences.
- [ ] Confirm whether the manuscript expects raw or bias-corrected Leaf forecasts as public input.
- [ ] Add member-name mapping if available.
- [ ] Confirm op/te day counts against the manuscript.
