#--------------------------------------------------------------------
### Package help page (?flowengineR) ###
#--------------------------------------------------------------------
#' @section Package options:
#' - `flowengineR.output_folder`: folder in which flowengineR writes files when
#'   no folder is given in the call or in the control object. By default the
#'   option is not set, and the files go to the session's temporary directory
#'   ([tempdir()]), which is deleted when the R session ends. To keep the files,
#'   set a permanent folder, e.g.
#'   `options(flowengineR.output_folder = "/path/to/results")`; a missing folder
#'   is created when it is needed. The package only reads this option and never
#'   sets it. It is the default for:
#'   - `output_folder` of [controller_publish()] (files of the publishing engines).
#'   - `registry_folder` of the execution engines `execution_basic_batchtools_local`,
#'     `execution_basic_batchtools_multicore` and
#'     `execution_adaptive_output_batchtools_multicore` (subfolders `bt_registry_*`).
#'   - `zip_path` of [build_engine_with_llm_zip()] (file `llm_package_<type>.zip`).
#'
#' @seealso [run_workflow()] to run a workflow, and the vignette
#'   `vignette("getting_started", package = "flowengineR")` for a first example.
"_PACKAGE"
