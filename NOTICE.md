# Third-party notices

This repository contains third-party software. The following attribution is provided in accordance with the GNU General Public License version 3 (GPLv3). The original copyright and license headers in the source files are retained and must not be removed.

## MODELAVG toolbox

- **Author:** Jasper A. Vrugt
- **License:** GNU General Public License, version 3 or later (GPLv3+). Each affected source file carries a header of the form:
  `Copyright (c) 2015 the author ... of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version ... (c) Written by Jasper A. Vrugt`
- **Files include (not limited to):** `MODELAVG.m`, `MODELAVG_check.m`, `MODELAVG_dream_zs.m`, `MODELAVG_end.m`, `MODELAVG_eval.m`, `MODELAVG_gelman.m`, `MODELAVG_postproc.m`, `MODELAVG_setup.m`, `install_MODELAVG.m`, most functions in `miscellaneous/` (e.g. `BMA_lik.m`, `BMA_model.m`, `BMA_quantile_*.m`, `EM_*.m`, `CRP_score.m`, `Bias_correction.m`, `calcnbins.m`, `energy_score.m`), and selected helpers in `DBMA/modules/` (e.g. `BMA_quantile_cal.m`, `BMA_quantile_eva.m`, `MODELAVG_eval_line.m`) and `DBMA/Leaf/MODELAVG_T12000_N4.m`.
- **Cited references** (as listed in the toolbox headers):
  - Vrugt, J.A. (2023), *MODELAVG: A MATLAB toolbox for postprocessing of model ensembles*, Manual, Version 2.0.
  - Vrugt, J.A. (2024), Distribution-Based Model Evaluation and Diagnostics: Elicitability, Propriety, and Scoring Rules for Hydrograph Functionals, *Water Resources Research*, 60, e2023WR036710, https://doi.org/10.1029/2023WR036710
  - Vrugt, J.A. (2015), Markov chain Monte Carlo simulation using the DREAM software package, *Environmental Modelling and Software*, 75, 273-316.
  - Additional references are listed in the headers of `MODELAVG.m` and `install_MODELAVG.m`.

## Modifications by the authors of this repository

The DBMA method, the dynamic-weighting modules in `DBMA/modules/`, the case-study scripts under `DBMA/wjb/` and `DBMA/Leaf/`, and the analysis/figure/table generation scripts are additions or modifications written for the associated manuscript. These parts are distributed under the same GPLv3 license as the repository as a whole.

## Other included components

- A small number of plotting and statistical helper functions in `postprocessing/` and `miscellaneous/` carry their own author attributions (for example `acf.m` by Marko Laine). Their original headers are preserved; refer to each file for details.

## License text

The full text of the GNU General Public License version 3 is provided in the `LICENSE` file.
