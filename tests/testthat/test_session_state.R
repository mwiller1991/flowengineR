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
    params = list(split = controller_split(params = list(cv_folds = 3)))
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
