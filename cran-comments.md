## Resubmission

This is a resubmission of a new package. Thank you for the review. In
response to it:

* Writing files: no function writes to the user's home filespace or the
  working directory by default; the only default output location is
  `tempdir()` (users can choose another folder for the session with the
  option `flowengineR.output_folder`, which the package only reads).
  `prepare_resume_from_slurm_array()` no longer has default paths, and
  `build_engine_with_llm_zip()` no longer calls `setwd()`. The code
  snippets in the documentation and vignettes and the control templates
  in `inst/templates_control` now use `tempdir()` or placeholders such
  as `/path/to/shared/` instead of `~/...` or paths relative to the
  working directory. Examples, vignettes and tests write only to
  `tempdir()` and remove these files again.
* Global environment: the package does not use `<<-` or `assign()`. The
  only reference to `globalenv()` was the environment of the default
  model formula (nothing was assigned there); it now uses `baseenv()`.
  No function sets a seed unless the user gives one: all `seed`
  arguments and settings now default to `NULL`, and a given seed is set
  with `withr::local_seed()`, so `.Random.seed` is restored on exit,
  also when a splitter engine is called directly. Examples no longer
  call `data()` (the data sets are lazy-loaded), and tests attach no
  packages.
* Version: increased from 1.1.0 to 1.1.1, as the policy prefers
  for every submission.

## Submission

flowengineR is a new package that is not yet on CRAN. Version 1.1.0
was submitted on 12 November 2026; this version addresses the review
(see above).

flowengineR accompanies a manuscript submitted to the Journal of
Statistical Software, which requires the package to be available on
CRAN. A preprint is available at <doi:10.48550/arXiv.2511.00079>.

## Test environments

* local: macOS Tahoe 26.6.2 (aarch64-apple-darwin23), R 4.6.2
* GitHub Actions: ubuntu-latest (R release and R devel),
  windows-latest (R release), macos-latest (R release)
* win-builder: R-devel and R-release (R 4.6.2)

## R CMD check results

0 errors | 0 warnings | 1 note

* New submission.
* Possibly misspelled words in DESCRIPTION: "Willer" and "Ruckdeschel"
  are the authors' surnames in the reference to the accompanying paper;
  "benchmarking" is an ordinary English word.

## Additional comments

* Random numbers: no function sets a seed by default.
  `create_dataset_bank()`, `controller_split()`, the control setting
  `global_seed` and the execution engines take a seed with default
  `NULL`, as recommended in the CRAN Cookbook; a seed given by the user
  is set with `withr::local_seed()`, which restores the random number
  generator state of the session on exit. `register_engine()` and
  `publish_excel_basis` call code that draws random numbers or
  initialises the generator, and restore the state with
  `withr::local_preserve_seed()`.
* By default, files are only written to `tempdir()`. Output folders for
  publishing and batchtools registries can be set by the user, per call
  or for the session with the option `flowengineR.output_folder` (the
  package only reads this option); the SLURM engines require the user to
  set them explicitly.
* Examples, tests and vignettes use at most two cores.