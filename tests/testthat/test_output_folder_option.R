# The option flowengineR.output_folder sets the folder for files that are
# written by default; without the option, they go to tempdir().

test_that("controller_publish() takes its default folder from the option", {
  withr::local_options(flowengineR.output_folder = NULL)
  expect_identical(controller_publish()$output_folder, tempdir())
  expect_identical(default_output_folder(), tempdir())

  dir <- file.path(withr::local_tempdir(), "results")
  withr::local_options(flowengineR.output_folder = dir)
  expect_identical(controller_publish()$output_folder, dir)
  expect_identical(default_output_folder(), dir)
  # an explicit folder wins
  expect_identical(controller_publish(output_folder = tempdir())$output_folder, tempdir())
})

test_that("an invalid option gives a clear error", {
  withr::local_options(flowengineR.output_folder = c("a", "b"))
  expect_error(default_output_folder(), "flowengineR.output_folder")
})

test_that("the publishing step creates the output folder", {
  dir <- file.path(withr::local_tempdir(), "new", "results")
  withr::local_options(flowengineR.output_folder = dir)
  control <- list(
    settings = list(log = list(log_show = FALSE)),
    data = list(
      full = create_dataset_bank(n = 300, seed = 1),
      vars = controller_vars(
        feature_vars = c("income", "loan_amount", "credit_score"),
        protected_vars = "gender.Female",
        target_var = "default",
        protected_vars_binary = "gender.Female"
      )
    ),
    engine_select = list(
      reportelement = list(metrics_table = "reportelement_table_splitmetrics"),
      report = NULL,  # a reportelement only, no report
      publish = list(metrics_excel = "publish_excel_basis")
    ),
    params = list(
      split = controller_split(seed = 1),
      reportelement = controller_reportelement(
        params = list(metrics_table = list(metrics = "mse"))
      ),
      publish = controller_publish(
        params = list(metrics_excel = list(obj_type = "reportelement", obj_name = "metrics_table"))
      )
    )
  )
  res <- run_workflow(control)
  expect_true(res$publishing$metrics_excel$success)
  expect_true(file.exists(res$publishing$metrics_excel$path))
  # the file lies in the option folder; normalizePath() because on macOS
  # tempdir() is reached via the link /var -> /private/var
  expect_identical(normalizePath(dirname(res$publishing$metrics_excel$path)),
                   normalizePath(dir))
})
