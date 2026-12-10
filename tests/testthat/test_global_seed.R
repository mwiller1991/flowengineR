# settings$global_seed makes workflows reproducible that have no seed of their own

make_seed_control <- function(global_seed) {
  d <- test_data_2_base_credit_example
  is_test <- seq_len(nrow(d)) %% 4 == 0
  list(
    settings = list(log = list(log_show = FALSE), global_seed = global_seed),
    data = list(
      vars = controller_vars(
        feature_vars = c("income", "loan_amount", "credit_score"),
        protected_vars = "gender.Female",
        target_var = "default",
        protected_vars_binary = c("gender.Female", "gender.Male")
      ),
      full = d, train = d[!is_test, ], test = d[is_test, ]
    ),
    engine_select = list(split = "split_userdefined", train = "train_gbm", evaluation = "eval_mse"),
    params = list(
      train = controller_training(
        formula = default ~ income + loan_amount + credit_score,
        params = list(n.trees = 50, distribution = "gaussian")
      )
    )
  )
}
mse_of <- function(control) {
  suppressMessages(run_workflow(control))$aggregated_results$mse$mean
}

test_that("global_seed makes a workflow without its own seed reproducible", {
  withr::local_seed(10)
  a <- mse_of(make_seed_control(1))
  withr::local_seed(20)
  b <- mse_of(make_seed_control(1))
  expect_identical(a, b)
  expect_false(identical(a, mse_of(make_seed_control(2))))
})

test_that("run_workflow() leaves the random number state of the session unchanged", {
  expect_true(keeps_rng_state(mse_of(make_seed_control(1))))
})

test_that("global_seed also controls random steps after a seeded split", {
  seeded <- function(global_seed) {
    control <- make_seed_control(global_seed)
    control$engine_select$split <- "split_random_stratified"
    control$params$split <- controller_split(seed = 123)
    control
  }
  a <- mse_of(seeded(1))
  expect_identical(a, mse_of(seeded(1)))
  expect_false(identical(a, mse_of(seeded(2))))
})

test_that("without global_seed, run_workflow() sets no seed", {
  expect_null(complete_control_with_defaults(list())$settings$global_seed)
  # the workflow uses the session's random numbers: a seed set in the
  # session before run_workflow() makes it reproducible
  a <- withr::with_seed(10, mse_of(make_seed_control(NULL)))
  b <- withr::with_seed(10, mse_of(make_seed_control(NULL)))
  other <- withr::with_seed(11, mse_of(make_seed_control(NULL)))
  expect_identical(a, b)
  expect_false(identical(a, other))
})
