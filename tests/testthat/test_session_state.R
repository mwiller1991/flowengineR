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
