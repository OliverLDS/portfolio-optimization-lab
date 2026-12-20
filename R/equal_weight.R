equal_weight <- function(N) {
  stopifnot(length(N) == 1, N >= 1, N == as.integer(N))
  rep(1 / N, N)
}
