This folder contains the MATLAB programs, data, and saved results used for
the WJB and Leaf case studies. The BMA code is based on the MODELAVG toolbox;
the DBMA code implements the dynamic Bayesian model averaging modifications
used in the study.

Data
----
WJB hydrological model outputs and observations:

   DBMA/dataQwjb.txt

Leaf daily discharge forecasts and observations:

   DBMA/discharge.txt

Folder layout
-------------
DBMA/modules/
   Reusable BMA/DBMA functions.

DBMA/wjb/
   WJB sampling, BMA/DBMA evaluation, diagnostics, figures, SI outputs,
   CBMA/DCBMA module, and A4 multi-seed results.

DBMA/Leaf/
   Leaf sampling, BMA/DBMA evaluation, diagnostics, figures, and tables.

MODELAVG*.m, miscellaneous/, postprocessing/
   MODELAVG toolbox functions and supporting utilities.

Main WJB scripts
----------------
   DBMA/wjb/run_newseed.m
      Standalone single-chain sampler. Edit options.PDF and options.VAR,
      then run directly. Output names follow the PDF/VAR configuration.

   DBMA/wjb/run_gnV4_newseed.m
      Fixed gen_normal / VAR4 sampling entry for the WJB main configuration.

   DBMA/wjb/compute_seed0_bma_dbma.m
      Compute BMA/DBMA results from one sampled calibration file.

   DBMA/compute_bma_dbma_wjb.m
      Evaluate the WJB main calibration file and save BMA/DBMA results.

   DBMA/compute_paper_tables.m
      Recompute the values reported in paper Tables 1-6.

   DBMA/wjb/figures456.m
      Generate paper Figures 4-6.

   DBMA/wjb/plot_paper_figures.m
      Generate paper Figures 7-13 and Figure 19.

   DBMA/wjb/generate_SI_figureS1.m
   DBMA/wjb/generate_SI_figures_s7123.m
      Generate supporting-information figures for WJB.

   DBMA/wjb/generate_TableS2.m
   DBMA/wjb/generate_TableS3.m
      Generate supporting-information tables for WJB.

   DBMA/wjb/Marg Dis Ana/margdiag.m
      Compute chain diagnostics and marginal-distribution comparison outputs.

   DBMA/wjb/CBMA&DCBMA/README_COPBMA.txt
      Instructions for the CBMA/DCBMA module and Table 8.

   DBMA/wjb/GNV4 SEED A4/README.txt
      Description of the four-seed A4 experiment and saved results.

Main Leaf scripts
-----------------
   DBMA/Leaf/leaf_run_all.m
      Sample Leaf chains and save calibration outputs.

   DBMA/Leaf/compute_bma_dbma_Leaf.m
      Compute BMA/DBMA results from Leaf calibration outputs.

   DBMA/Leaf/make_leaf_figures.m
   DBMA/Leaf/make_leaf_tables.m
      Generate paper Figures 17-18 and Leaf tables.

   DBMA/Leaf/generate_leaf_SI_figures_S6_S7.m
   DBMA/Leaf/generate_leaf_TableS6_S7.m
      Generate supporting-information figures and tables for Leaf.

   DBMA/Leaf/FindMarDis_Leaf.m
      Test Leaf marginal-distribution settings.

Reusable modules
----------------
Important modules in DBMA/modules/ include:

   MOD_DBMA2.m            DBMA without bias correction.
   MOD_DBMA2_line.m       DBMA with linear bias correction.
   DBMA_quantile1.m       Dynamic DBMA mixture quantiles.
   DBMA_ana_indpdf.m      Member-wise marginal PDF values.
   DBMA_score.m           DBMA scoring rules.
   DBMA_crps.m            CRPS for DBMA.
   DBMA_draw.m            DBMA mixture sampling.
   DBMA_norm.m            DBMA mixture norm calculation.
   BMA_quantile_cal.m     BMA calibration quantiles.
   BMA_quantile_eva.m     BMA evaluation quantiles.
   postplot_wjb1.m        BMA postprocessing.
   postplot_DBMA.m        DBMA postprocessing.
   MODELAVG_eval_line.m   Evaluation helper with bias correction.
   ErrAna1.m              Deterministic statistics.
   RankP.m                Plotting-position helper.
   mcmc_diag_chain.m      MCMC chain diagnostics helper.

Path convention
---------------
Scripts locate data and result folders relative to their own file location
using mfilename('fullpath'). Before running, add this folder and its
subfolders to the MATLAB path, or open MATLAB inside the relevant folder.

Typical WJB workflow
--------------------
1. Sample one chain:

      DBMA/wjb/run_newseed.m
   or DBMA/wjb/run_gnV4_newseed.m

2. Compute BMA/DBMA results for the sampled calibration file:

      DBMA/wjb/compute_seed0_bma_dbma.m

3. Evaluate the main WJB calibration file:

      DBMA/compute_bma_dbma_wjb.m

4. Recompute paper tables and figures:

      DBMA/compute_paper_tables.m
      DBMA/wjb/figures456.m
      DBMA/wjb/plot_paper_figures.m

Typical Leaf workflow
---------------------
1. Sample Leaf chains and save calibration outputs:

      DBMA/Leaf/leaf_run_all.m

2. Compute BMA/DBMA results:

      DBMA/Leaf/compute_bma_dbma_Leaf.m

3. Generate Leaf figures and tables:

      DBMA/Leaf/make_leaf_figures.m
      DBMA/Leaf/make_leaf_tables.m
      DBMA/Leaf/generate_leaf_SI_figures_S6_S7.m
      DBMA/Leaf/generate_leaf_TableS6_S7.m
