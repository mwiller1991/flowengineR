# flowengineR 1.1.0

First release on CRAN.

## 📦 CRAN preparation

- `DESCRIPTION`: title in title case, rewritten description with a
  reference to the accompanying paper, `URL` and `BugReports` added.
  Maximilian Willer is the copyright holder (also in `LICENSE`, which
  previously named both authors); Peter Ruckdeschel is listed as
  contributor and thesis advisor (`ths`).
- Documentation: replaced the character `≥` with `>=`, so that the
  PDF reference manual builds.
- `flowengineR_start()` now returns the objects created in the menu
  invisibly as a list (e.g. `start <- flowengineR_start()`) instead of
  creating them in the user's workspace. Entering 0 now leaves the
  menu, vignettes are opened from this package only, and the function
  returns immediately in non-interactive sessions.
- `%||%` is now defined internally, so the package works on R 4.1 to
  4.3 as stated in `Depends`.
- Default output locations no longer point to the home or working
  directory: `controller_publish()` now uses `tempdir()`, and the local
  and multicore batchtools engines create their registry in a subfolder
  of `tempdir()`. Set `output_folder` or `registry_folder` explicitly to
  keep the files, or set a folder for the whole session with
  `options(flowengineR.output_folder = "/path/to/results")`: it is then
  used instead of `tempdir()` by `controller_publish()`, these registries
  and `build_engine_with_llm_zip()`, and created if needed. The option is
  described on the new package help page `?flowengineR`, in the Getting
  Started vignette and in the README.
- An existing registry folder is now only replaced if it is empty or
  holds a previous batchtools registry; any other folder is left
  untouched and an error is raised.
- The multicore engines now use `getOption("mc.cores", 2L)` cores by
  default instead of all available cores; `parallel` is no longer a
  dependency.
- The SLURM engines no longer default to local development folders:
  `registry_folder` and `slurm_template` (batchtools SLURM engines) and
  `output_folder` (`execution_basic_slurm_array`) must now be set
  explicitly; otherwise a clear error is raised before any work starts.
- Tests: the multicore workflow tests are skipped on Windows, PDF export
  is only checked where pandoc and LaTeX are available, and no test uses
  more than two cores.
- `register_engine()` now loads engine files into their own environment
  (a child of the package namespace), so the user's workspace is no
  longer modified. Registered engines see the same package functions as
  the built-in engines.
- All exported functions now have runnable examples; the example of
  `show_template()` no longer uses `\dontrun{}`.
- No function sets a seed unless the user gives one. The defaults of
  `controller_split(seed)`, `create_dataset_bank(seed)`,
  `settings$global_seed` and of the seeds of the batchtools and adaptive
  execution engines (`seed`, `seed_base`) are now `NULL` (previously
  fixed values such as `123`, `1`, `1000` or `2000`). Without a seed, the
  functions use the session's random numbers like other R functions, so
  a seed set in the session before the call makes the results
  reproducible; results that relied on the old default seeds change. A
  given seed is set only locally (`withr::local_seed()`):
  `create_dataset_bank()`, `run_workflow()` and the splitter engines
  restore the random number generator state of the session, also when
  an engine wrapper from `list_registered_engines()` is called directly.
  `withr` is now imported.
- The default training formula no longer refers to the user's workspace:
  its environment is now the base environment.
- `publish_excel_basis` leaves the random number state of the session
  unchanged (`openxlsx` initialised the random number generator).
- `prepare_resume_from_slurm_array()` no longer has default paths:
  `control_path`, `split_output_path` and `result_dir` must be given.
- `publish_pdf_basis` removes its intermediate files (`.Rmd` file and
  figures) from `tempdir()`.
- Documentation, vignettes and control templates no longer use paths in
  the home directory or relative to the working directory; they use
  `tempdir()` or placeholders such as `/path/to/shared/`. Examples and
  vignettes remove the files they write to `tempdir()`, and the dataset
  examples no longer call `data()`.
- Tests set their seeds only locally (`withr::local_seed()`), attach no
  packages and remove the batchtools registries they create in
  `tempdir()`.

## 🔧 Fixes

- `log_msg()`: the log level now works as a threshold. With the default
  `"info"`, warnings and errors are shown and debug messages are hidden
  (previously the reverse); `"none"` hides all messages, and
  `abort = TRUE` now stops even when logging is switched off.
- `build_engine_with_llm_zip()` no longer prints the file list of the
  `zip` program and no longer changes the working directory. A relative
  `zip_path` is now taken relative to the working directory (previously
  the archive ended up in the temporary staging folder), and the staging
  folder is removed after zipping.
- `show_template()`: corrected the file paths named in the split
  templates; the printed template now ends with a line break.
- Vignettes: fixed links to other vignettes and removed links to help
  pages that only exist on a pkgdown website.
- `build_engine_with_llm_zip()` now works for all ten engine types.
  Previously `inprocessing`, `postprocessing`, `reportelement`, `report`
  and `publish` failed: the prompt template for in-processing engines
  was missing, two reference file names were wrong, three prompt
  templates contained `[[...]]`, which `glue` read as placeholders, and
  the publishing type was registered as `"publishing"` instead of
  `"publish"`. `"evaluation"` and `"publishing"` are now accepted as
  aliases, and the prompt file is always written in UTF-8.
- LLM prompt templates: the headings of five templates showed escape
  codes such as `\U0001F527` instead of symbols, and the evaluation
  template now names the input columns `predictions` and `actuals` as
  used by the framework.
- The materials of the engine builder (`inst/example_enginebuild_LLM/`)
  now include the report and publish vignettes, and the copies of the
  other vignettes are up to date.
- `publish_pdf_basis`: the `alias` element of the output now holds the
  publish alias; previously it held an unrelated function.
- `execution_adaptive_output_sequential`: an incomplete result of a
  custom stability function now raises the intended error message
  instead of failing while the message is created.
- Tests: a new test builds the LLM package for every engine type.
- In-processing engine adversarial debiasing: the adjusted model was
  identical to the base model, because the updated observation weights
  were stored where the training engines do not read them. The weights
  are now passed on as `sample_weight`, so the model is retrained with
  them (`train_glm`, `train_gbm`). The expected warning about non-integer
  successes of weighted binomial GLMs is suppressed, and the engine warns
  when it is combined with `train_lm`, which does not use weights.
- Renamed the engine `inprocessing_fairness_adversialdebiasing` to
  `inprocessing_fairness_adversarialdebiasing` (spelling), together with
  its functions, control template and vignette. The old engine name
  still works and shows a message once per session.
- In-processing documentation: the inputs of the wrapper (`control`,
  `driver_train`), the output initializer `initialize_output_inprocessing()`,
  the engine parameters in the examples and the control template (which
  passed arguments that `controller_inprocessing()` does not have) are
  now correct.
- Documentation: corrected the file names of control templates named in
  vignettes and help pages (many pointed to files that do not exist),
  names of functions and engines in several vignettes and help pages
  (e.g. `initialize_output_postprocessing()`, `controller_training()`,
  `eval_mse`), and the outputs listed for reportelement engines.
- Control templates: the templates for `preprocessing_fairness_resampling`,
  `train_gbm`, `postprocessing_fairness_genresidual` and the three
  evaluation engines could not be run (unknown arguments or a trailing
  comma), the publishing templates lacked the required `obj_name`, and
  the boxplot template used a grouping variable that the example data
  does not contain and aliases that the report template does not use.
  New tests run all templates and a reporting workflow built from them.
- `reportelement_boxplot_predictions`: a missing grouping variable now
  gives a clear error message instead of "argument is of length zero".
- "Getting Started" vignette: the example now selects the evaluation
  engines via `evaluation` (previously `eval`, which was ignored), shows
  how to access the aggregated metrics and the model, and uses the
  correct structure for the log settings.
- The LLM demonstration vignette states with which version the archived
  demonstration was created.
- `controller_training()` no longer needs an object `vars` in the user's
  workspace: if no
  `formula` is given, `run_workflow()` builds `target ~ features +
  protected attributes` from `control$data$vars` when the workflow
  starts. An explicitly given formula is used unchanged.
- `settings$global_seed` was documented but had no effect. If it is set,
  `run_workflow()` now uses this seed for all random steps of the
  workflow (e.g. `train_gbm` or `preprocessing_fairness_resampling`
  after the split) and restores the random number state of the session
  afterwards; the splitters use their own `seed` only for the split
  itself. By default no seed is set (see above).
- `flowengineR_start()`: menu item 4 now lists the engines of each type
  (previously only the engine types).
- Report texts are now in English: `reportelement_text_msesummary` writes
  "The average MSE across all splits is ...", and the title of
  `report_modelsummary` is "Model Summary" (previously German).
- Documentation: explained that the training formula can be left out,
  and corrected code examples that used functions or engines that do not
  exist (`controller_eval()`, `controller_train()`,
  `run_workflow_variants()`, the engines `rf`, `gbm` and `evaluate_mse`).
- `register_engine()` no longer changes the random number state of the R
  session. The validation runs the engine on random dummy data, and the
  validation of splitter engines set a fixed seed.
- Documentation of the fairness engines `preprocessing_fairness_resampling`,
  `inprocessing_fairness_adversarialdebiasing` and
  `postprocessing_fairness_genresidual`: several pages described
  group-specific adjustments that the engines do not perform. The
  documentation now states what each engine does, and that the three
  engines demonstrate the engine interfaces and are not validated
  fairness methods. The engines themselves are unchanged.
- Vignettes: removed a stray character in the vignette index, and the
  credit workflow example now names its post-processing engine correctly.
- The control template for `split_userdefined` was an empty file. It
  now contains a runnable example, and the tests check that every
  template selects at least one engine.
  


# flowengineR 1.0.2

## 🔧 Fixes

- Declared `jsonlite` in `Suggests`; it is used by the vignette
  "LLM Demonstration: Eval Median". The vignette now also builds
  without `jsonlite` and then shows the manifest as plain text.
- The "Workflow Results" section of that vignette was empty because
  the archived results file was not found. The file is renamed to
  `provenance/workflow_results.rds` (contents and checksum unchanged),
  which also keeps all file paths within the 100-byte limit for
  portable tarballs.
- `.Rbuildignore`: fixed two patterns that did not match, and excluded
  `tools/` and `CITATION.cff` from the package build.
- `na.omit()` and `uniroot()` from stats are now called with an explicit
  namespace.
- `LICENSE` now uses the standard two-line R format for MIT; the full
  licence text moved to `LICENSE.md`.
  
  

# flowengineR 1.0.1

## 🔧 Fixes

- `build_engine_with_llm_zip()` now reports the archive location relative to
  `tempdir()` instead of the absolute path, making console output identical
  across machines.
- Shortened console messages in `build_engine_with_llm_zip()` and
  `register_engine()` so that output fits the text width of the accompanying
  manuscript.
  
  

# flowengineR 1.0.0

## 🚀 Initial release

This release introduces the foundational architecture of the `flowengineR` package, a modular R framework for defining, executing, and evaluating machine learning workflows.

### ✨ Core features
- Modular pipeline system with interchangeable "engines"
- Support for pre-, in-, and post-processing fairness methods
- Fully configurable via control objects (`controller_*`)
- Integrated evaluation and reporting structure
- Built-in compatibility with `batchtools` for adaptive and parallel execution

### 🧪 Testing & CI
- Full `testthat` support for internal functions and workflow logic
- GitHub Actions CI enabled (`devtools::check`)

### 📚 Documentation
- First vignettes included:
  - Getting started
  - End-to-end example
- Comprehensive `README` with installation and usage

### 🔧 Utilities
- Meta-level workflow logic based on control abstraction
- Standardized input/output contracts for engines

This version marks the stable foundation for further extension toward publishing and benchmarking.
