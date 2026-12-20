# Ceria & Stubbs (2006), section 4.1, equations (10)-(13).
# With a = D'1, constrain a'e = 0 for the expected-return error e.
# The projected uncertainty shape is C − Ca(a'Ca)^−1a'C.
zero_net_shape <- function(shape, D = diag(nrow(shape))) {
  validate_covariance(shape, positive_definite = TRUE)
  N <- nrow(shape)
  stopifnot(is.matrix(D), all(dim(D) == N), all(is.finite(D)), qr(D)$rank == N)
  a <- colSums(D)
  Ca <- drop(shape %*% a)
  restricted <- shape - tcrossprod(Ca) / sum(a * Ca)
  validate_covariance(restricted)
  restricted
}

zero_net_robust <- function(mu, covariance, shape, delta, lambda = 3,
                            D = diag(length(mu))) {
  ellipsoid_robust(mu, covariance, zero_net_shape(shape, D), delta, lambda)
}
