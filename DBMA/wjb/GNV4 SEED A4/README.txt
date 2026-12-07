SEED A4 — four study seeds with full BMA and DBMA evaluation
================================================================

Folder -> seed mapping
----------------------
  seed1 -> 354317
  seed2 -> 129622
  seed3 -> 151438
  seed4 -> 631669

Common configuration for all four seeds:

   method = bma
   marginal distribution = gen_normal
   VAR = 4
   TAU = 2
   N = 4 chains
   T = d * 12000 generations, with d = 27

Files in each seed folder
-------------------------
  cal_gnormal_V4_s<seed>.mat
      BMA calibration output; MAP estimated from the last 90% of the chain.

  chain_gnormal_V4_s<seed>.mat
      Full MCMC chain, size [324000 x 28 x 4].

  bma_results_s<seed>.mat
      BMA evaluation results: bmaOp and bmaTe.

  dbma_results_s<seed>.mat
      DBMA evaluation results: search, lamStar, dbmaOp, and dbmaTe.

  results_summary_s<seed>.csv
      Four-row metric table: BMA/DBMA multiplied by op/te.

  lambda_search_s<seed>.csv
      Operational-period lambda grid with loglik, mQS, and mCRPS.

Root-level files
----------------
  seeds_diagnostics.csv
      Convergence diagnostics for the four seeds.

  comparison_4seeds.csv
      Testing-period metric comparison across the four seeds.

  compute_bma_dbma_cal.m
      BMA/DBMA evaluation from the stored cal files.

  chain_to_cal.m
      Rebuild cal from a stored chain.

  run_test2_a4.m
      Period-swap experiment for the four seeds.

  compute_kge_components_a4.m
      KGE components from the saved BMA/DBMA results.

  dataQwjb.txt
      Local copy of the WJB discharge data used by all scripts.

Computation method
------------------
The BMA baseline is computed from output.ML in each calibration file. The
configuration matches the standard WJB BMA setting:

   method = bma
   PDF = gen_normal
   VAR = '4'
   TAU = '2'
   alpha = 0.05:0.05:0.95
   data rows 1:5479 for calibration and 5480:7670 for evaluation

Periods:

   operational = year < 2008, used for lambda tuning
   testing     = year >= 2008, used for independent evaluation

BMA evaluation uses MODELAVG_eval and postplot_wjb1. DBMA uses MOD_DBMA2
with delta = 0.5 screening. Lambda is searched from 0.1 to 0.9 on the
operational period by log-likelihood, then fixed for evaluation.
postplot_DBMA is used for PIT and reliability outputs.

Reported metrics include mQS, mLS, mSS, mCRPS, mES, mRLBL, mCv, coverage,
spread, loglik, RMSE, R2, KGE, annual-mean NSE, REP, REV, ET, CRC, and DI,
together with absolute-error versions of REP, REV, and ET. The DI denominator
is observed discharge y, consistent with compute_bma_dbma_wjb.m.

Key results
-----------
Testing-period ranges over the four seeds:

  lambda* = 0.30 for all four seeds.

  DBMA relative to BMA:
    NSE     0.9750-0.9751 -> 0.9800-0.9809
    KGE     0.9262-0.9275 -> 0.9262-0.9316 (standard KGE)
    mQS     0.0127-0.0127 -> 0.0155-0.0187
    mCRPS  -24.01--23.97  -> -19.28--19.03
    CRC     0.9039-0.9101 -> 0.9732-0.9819
    spread1 263.9-265.7   -> 209.1-215.6
    DI_y    0.3856-0.3870 -> 0.2718-0.2839
    REP_abs 8.04-8.21     -> 8.85-9.47

Across the four seeds, DBMA improves NSE, mQS, mCRPS, CRC, interval
sharpness, and DI. The standard KGE is slightly higher for DBMA on
average (3 of 4 seeds; mean difference +0.0018), but one seed is
marginally lower, so this gain is not systematic. Peak-error magnitude
(REP_abs) is slightly better for BMA.
