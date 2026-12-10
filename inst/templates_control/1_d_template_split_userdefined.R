# ============================================================
# Template for Split Engine: split_userdefined
# ============================================================

# 1. Engine Selection
control$engine_select$split <- "split_userdefined"

# 2. Pre-defined Train/Test Data
# The engine passes these two data frames through unchanged. Replace the
# example below (first 70% / last 30% of the credit example data) with
# your own, externally split data.
example_data <- flowengineR::test_data_2_base_credit_example
train_rows   <- seq_len(floor(0.7 * nrow(example_data)))
control$data$train <- example_data[train_rows, ]
control$data$test  <- example_data[-train_rows, ]

# 3. Split Parameters (not used by this engine)
control$params$split <- controller_split(
  seed = NULL,
  target_var = NULL,
  params = NULL
)

# --- Notes for split_userdefined ---
# - No splitting, stratification or randomness is applied.
# - seed, target_var and params are ignored by this engine.
# - With your own data, also set control$data$full and control$data$vars
#   (see controller_vars()), as for every workflow with custom data.
# - This template can be found at: inst/templates_control/1_d_template_split_userdefined.R
