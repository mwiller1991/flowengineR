# Helper: TRUE if evaluating `expr` leaves the random number state of the
# session unchanged, i.e. the random numbers drawn afterwards are the same
# as without evaluating `expr`.
keeps_rng_state <- function(expr, seed = 7) {
  withr::local_seed(seed)
  force(expr)
  after <- stats::runif(5)
  identical(after, withr::with_seed(seed, stats::runif(5)))
}
