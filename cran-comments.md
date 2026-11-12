## Submission

This is the first submission of flowengineR to CRAN.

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
  are the authors' surnames in the reference to the accompanying paper.

## Additional comments

* Random numbers: for reproducible results by default,
  `create_dataset_bank()` and the splitter engines take a user-facing
  `seed` argument with a default value, and the control object has a
  `global_seed` setting (default 1) that `run_workflow()` sets at its
  start. The random number generator state of the user's session is
  not changed by this: it is restored on exit
  (`withr::local_seed()` in `create_dataset_bank()`,
  `withr::local_preserve_seed()` in `run_workflow()` and
  `register_engine()`).
* By default, files are only written to `tempdir()`. Output folders for
  publishing and batchtools registries can be set by the user; the SLURM
  engines require the user to set them explicitly.
* Examples, tests and vignettes use at most two cores.