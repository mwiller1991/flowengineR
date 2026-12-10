#' Create a realistic synthetic banking dataset
#'
#' @description
#' Generates a credit risk dataset with plausible dependencies between features:
#' income depends on profession/region/age; loan_amount depends on income;
#' credit_score depends on income/age/credit history; default is driven by
#' loan-to-income, credit_score, employment/housing stability, marital_status, etc.
#'
#' @param n Integer. Number of customers (rows).
#' @param seed Integer or `NULL`. RNG seed for reproducibility. A given seed is
#'   used only inside this function; the random number generator state of the
#'   session is restored afterwards. Default `NULL`: no seed is set, and the
#'   data are drawn from the session's random numbers.
#' @param onehot Logical. If TRUE, returns one-hot encoded data via caret::dummyVars().
#' @param pos_rate Numeric in (0,1). Target base default rate (approximate).
#' @return data.frame with features, derived variables, and binary target `default` (0/1).
#' @examples d <- create_dataset_bank(n = 2000, seed = 1)
#' @importFrom stats rnorm rbinom runif plogis
#' @export
create_dataset_bank <- function(n = 10000, seed = NULL, onehot = TRUE, pos_rate = 0.05){ 
  # A given seed is used only inside this function; the session's RNG state is
  # restored on exit. NULL: no seed is set.
  if (!is.null(seed)) withr::local_seed(seed)
  
  # --- Categorical drivers (base distributions) ---
  profession <- sample(c("Employee", "Selfemployed", "Unemployed"), n, TRUE,
                       prob = c(0.7, 0.18, 0.12))
  gender <- sample(c("Male", "Female"), n, TRUE, prob = c(0.52, 0.48))
  marital_status <- sample(c("Single", "Married", "Divorced"), n, TRUE,
                           prob = c(0.4, 0.5, 0.1))
  housing_status <- sample(c("Own", "Rent", "WithParents"), n, TRUE,
                           prob = c(0.45, 0.45, 0.10))
  region <- sample(c("Urban", "Suburban", "Rural"), n, TRUE,
                   prob = c(0.45, 0.35, 0.20))
  
  # --- Age & employment length ---
  # Age: slightly skewed towards working ages; cap to 18..75
  age <- pmin(75, pmax(18, round(stats::rnorm(n, mean = 42, sd = 12))))
  # Employment length: bounded by age-16, depends on profession (self-employed: longer var)
  max_emp <- pmax(0, age - 16)
  employment_length <- pmax(
    0,
    round(
      0.35 * max_emp +
        ifelse(profession == "Employee", 3, ifelse(profession == "Selfemployed", 6, 1)) +
        stats::rnorm(n, 0, 3)
    )
  )
  employment_length <- pmin(employment_length, max_emp)
  
  # --- Credit history length & prior loans ---
  credit_history_length <- pmax(
    0,
    round(0.6 * max_emp + stats::rnorm(n, 0, 4))
  )
  number_prior_loans <- pmax(
    0,
    round(0.1 * credit_history_length + ifelse(region == "Urban", 1, 0) + stats::rnorm(n, 0, 1.2))
  )
  
  # --- Income: depends on profession, region, age ---
  base_income <-
    ifelse(profession == "Employee",     38000,
           ifelse(profession == "Selfemployed", 52000,
                  18000))
  reg_addon <- ifelse(region == "Urban",  4000,
                      ifelse(region == "Rural", -2000, 0))
  age_effect <- 350 * pmax(0, age - 22) / 20  # plateauing after ~42
  income <- stats::rnorm(n, mean = base_income + reg_addon + age_effect, sd = 9000)
  income <- pmax(6000, round(income))  # floor income at a realistic minimum
  
  # --- Loan amount: scales with income + noise; slightly higher for homeowners (bigger loans) ---
  loan_amount_mean <- 0.55 * income +
    ifelse(housing_status == "Own", 5000, ifelse(housing_status == "Rent", 0, -2000))
  loan_amount <- stats::rnorm(n, mean = loan_amount_mean, sd = 8000)
  loan_amount <- pmax(1000, round(loan_amount))
  
  # --- Credit score: higher with income/age/history; penalties for instability ---
  credit_score_mean <-
    600 +
    0.0022 * income +
    0.6 * age +
    0.8 * credit_history_length +
    ifelse(profession == "Unemployed", -60, 0) +
    ifelse(housing_status == "Own", 20, ifelse(housing_status == "WithParents", -10, 0)) +
    stats::rnorm(n, 0, 35)
  credit_score <- round(pmin(850, pmax(300, credit_score_mean)))
  
  # --- Derived ratios ---
  loan_to_income <- loan_amount / pmax(1, income)
  
  # --- Default probability (logistic): tune intercept to hit pos_rate approximately) ---
  # Drivers: high LTI, low score, unemployment, divorced, renters, short history, many prior loans
  linpred <-
    -7.5 +                                        # base intercept (adjusted below)
    2.2 * loan_to_income +
    (-0.012) * credit_score +
    (-0.00002) * income +
    0.03 * pmax(0, 10 - employment_length) +
    0.02 * pmax(0, 8 - credit_history_length) +
    0.08 * number_prior_loans +
    ifelse(profession == "Unemployed", 0.9, 0) +
    ifelse(marital_status == "Divorced", 0.35, 0) +
    ifelse(housing_status == "Rent", 0.25, 0) +
    stats::rnorm(n, 0, 0.25)
  
  # Calibrate intercept via simple shift to match target pos_rate
  eps <- 1e-9
  pos_rate <- max(eps, min(1 - eps, pos_rate))       # protect target

  cal_fun <- function(d) mean(stats::plogis(linpred + d)) - pos_rate
  delta   <- stats::uniroot(cal_fun, lower = -60, upper = 60)$root
  
  p     <- stats::plogis(linpred + delta)
  
  default <- as.numeric(stats::rbinom(n, 1, p))
  
  # --- Age groups for fairness grouping ---
  age_group <- cut(
    age,
    breaks = c(-Inf, 30, 50, Inf),
    labels = c("<30", "30-50", "50+"),
    right = TRUE
  )
  
  # --- Assemble raw data ---
  df <- data.frame(
    profession, gender, marital_status, housing_status, region,
    age, employment_length, credit_history_length, number_prior_loans,
    income, loan_amount, credit_score, loan_to_income,
    age_group,
    default
  )
  
  # --- Optional: full one-hot encoding (numeric-only output) ---
  if (isTRUE(onehot)) {
    cat_cols <- c("profession", "gender", "marital_status", "housing_status", "region", "age_group")
    levels_map <- list(
      profession     = c("Employee", "Selfemployed", "Unemployed"),
      gender         = c("Male", "Female"),
      marital_status = c("Single", "Married", "Divorced"),
      housing_status = c("Own", "Rent", "WithParents"),
      region         = c("Urban", "Suburban", "Rural"),
      age_group      = c("<30", "30-50", "50+")
    )
    
    # Set k_minus_1 = TRUE if you want reference coding; FALSE = all K columns
    df <- .onehot_encode_known_pretty(
      df,
      cat_cols   = cat_cols,
      levels_map = levels_map,
      k_minus_1  = FALSE
    )
  }
  
  df
}


# English comments
# Create one-hot columns for known categorical variables with exact names,
# e.g., "profession.Employee", "age_group.<30". Supports K or K-1 coding.
.onehot_encode_known_pretty <- function(df, cat_cols, levels_map, k_minus_1 = FALSE) {
  stopifnot(all(cat_cols %in% names(df)))
  stopifnot(all(cat_cols %in% names(levels_map)))
  
  # Split numeric/other vs. categorical
  df_num <- df[setdiff(names(df), cat_cols)]
  
  # Build dummy matrix manually to preserve exact level labels in column names
  dummy_list <- list()
  
  for (col in cat_cols) {
    # force factor with the provided, stable levels
    df_col <- factor(df[[col]], levels = levels_map[[col]], ordered = FALSE)
    
    lvls <- levels_map[[col]]
    # For K-1 coding drop first level; otherwise keep all levels
    if (isTRUE(k_minus_1) && length(lvls) > 0) {
      lvls_use <- lvls[-1L]
    } else {
      lvls_use <- lvls
    }
    
    # build 0/1 columns with exact names "<var>.<level>"
    for (lvl in lvls_use) {
      # be robust if a level is currently absent: column of zeros
      col_vals <- as.integer(df_col == lvl)
      nm <- paste0(col, ".", lvl)  # keep special characters
      dummy_list[[nm]] <- col_vals
    }
  }
  
  # bind together; keep original numeric columns first (optional)
  # check.names = FALSE is crucial to preserve "<" "-" "+" in names
  out <- data.frame(df_num, dummy_list, check.names = FALSE)
  out
}

