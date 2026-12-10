# The package must not change the state of the user's session: no objects in
# the workspace, no change of the random number state, no default file paths.

session_vars <- function() {
  controller_vars(
    feature_vars = c("income", "loan_amount", "credit_score"),
    protected_vars = "gender.Female",
    target_var = "default",
    protected_vars_binary = "gender.Female"
  )
}

test_that("the default training formula has the base environment", {
  control <- complete_control_with_defaults(list(
    data = list(full = test_data_2_base_credit_example, vars = session_vars())
  ))
  expect_identical(environment(control$params$train$formula), baseenv())
})

test_that("splitter engines called directly leave the random number state unchanged", {
  control <- complete_control_with_defaults(list(
    settings = list(log = list(log_show = FALSE)),
    data = list(full = create_dataset_bank(n = 200, seed = 1), vars = session_vars()),
    params = list(split = controller_split(seed = 1, params = list(cv_folds = 3)))
  ))
  control$params$split$target_var <- "default"
  splitters <- list_registered_engines("split")
  for (engine in c("split_random", "split_random_stratified", "split_cv")) {
    expect_true(keeps_rng_state(splitters[[engine]](control)), info = engine)
    # the split itself stays reproducible
    expect_identical(splitters[[engine]](control)$splits,
                     splitters[[engine]](control)$splits, info = engine)
  }
})

test_that("prepare_resume_from_slurm_array() has no default paths", {
  path_args <- formals(prepare_resume_from_slurm_array)[
    c("control_path", "split_output_path", "result_dir")]
  expect_true(all(vapply(path_args, function(x) identical(x, quote(expr = )), logical(1))))
})

test_that("build_engine_with_llm_zip() writes a relative zip_path into the working directory", {
  skip_if_not(nzchar(Sys.which(Sys.getenv("R_ZIPCMD", "zip"))), "no zip program available")
  dir <- withr::local_tempdir()
  withr::local_dir(dir)
  suppressMessages(build_engine_with_llm_zip("eval", "Test.", zip_path = "llm_eval.zip"))
  # a relative zip_path is taken relative to the working directory
  expect_true(file.exists(file.path(dir, "llm_eval.zip")))
  expect_setequal(utils::unzip(file.path(dir, "llm_eval.zip"), list = TRUE)$Name,
                  c("llm_prompt_eval.R", "engine_eval_mse.R", "detail_engines_evaluation.Rmd"))
})

test_that("splitter engines set no seed by default", {
  control <- complete_control_with_defaults(list(
    settings = list(log = list(log_show = FALSE)),
    data = list(full = create_dataset_bank(n = 200, seed = 1), vars = session_vars()),
    params = list(split = controller_split(params = list(cv_folds = 3)))
  ))
  control$params$split$target_var <- "default"
  expect_null(control$params$split$seed)
  splitters <- list_registered_engines("split")
  for (engine in c("split_random", "split_random_stratified", "split_cv")) {
    # the split uses the session's random numbers: a seed set in the session
    # makes it reproducible
    a <- suppressMessages(withr::with_seed(5, splitters[[engine]](control)))
    b <- suppressMessages(withr::with_seed(5, splitters[[engine]](control)))
    other <- suppressMessages(withr::with_seed(6, splitters[[engine]](control)))
    expect_identical(a$splits, b$splits, info = engine)
    expect_false(identical(a$splits, other$splits), info = engine)
    expect_null(a$seed, info = engine)
  }
})

test_that("create_dataset_bank() sets a seed only if one is given", {
  # with a seed: reproducible, and the session's random numbers are unchanged
  expect_true(keeps_rng_state(create_dataset_bank(n = 50, seed = 1)))
  expect_identical(create_dataset_bank(n = 50, seed = 1), create_dataset_bank(n = 50, seed = 1))
  # without a seed: the session's random numbers are used
  expect_identical(withr::with_seed(3, create_dataset_bank(n = 50)),
                   withr::with_seed(3, create_dataset_bank(n = 50)))
  expect_false(identical(withr::with_seed(3, create_dataset_bank(n = 50)),
                         withr::with_seed(4, create_dataset_bank(n = 50))))
})

test_that("the batchtools engines set no registry seed by default", {
  for (f in c("default_params_execution_basic_batchtools_local",
              "default_params_execution_basic_batchtools_multicore",
              "default_params_execution_basic_batchtools_slurm")) {
    p <- get(f)()
    expect_true("seed" %in% names(p), info = f)
    expect_null(p$seed, info = f)
  }
})

test_that("the adaptive engines set split seeds only if seed_base is given", {
  for (f in c("default_params_execution_adaptive_output_sequential",
              "default_params_execution_adaptive_output_batchtools_multicore",
              "default_params_execution_adaptive_output_batchtools_slurm")) {
    p <- get(f)()
    expect_true("seed_base" %in% names(p), info = f)
    expect_null(p$seed_base, info = f)
  }
  used_seeds <- function(seed_base) {
    control <- list(
      settings = list(log = list(log_show = FALSE), global_seed = 1),
      engine_select = list(execution = "execution_adaptive_output_sequential"),
      params = list(execution = controller_execution(params = list(
        seed_base = seed_base, min_splits = 3, max_splits = 3, window = 2)))
    )
    res <- suppressMessages(run_workflow(control))
    res$execution_output$specific_output$used_seeds
  }
  expect_identical(unname(unlist(used_seeds(10))), c(11, 12, 13))
  without <- used_seeds(NULL)
  expect_identical(names(without), c("split1", "split2", "split3"))
  expect_true(all(vapply(without, is.null, logical(1))))
})
