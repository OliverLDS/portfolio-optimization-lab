# Independent conic model: x = (w, v, u), where v >= variance and
# u >= uncertainty norm. No production optimizer or factorization is used.
audit_factor <- function(M, n) {
  stopifnot(is.matrix(M), identical(dim(M), c(n, n)), all(is.finite(M)),
            max(abs(M - t(M))) <= 1e-12 * max(1, max(abs(M))))
  e <- eigen(M, symmetric = TRUE)
  stopifnot(min(e$values) >= -100 * .Machine$double.eps * max(abs(e$values)))
  diag(sqrt(pmax(e$values, 0)), n) %*% t(e$vectors)
}

audit_conic_model <- function(mu, S, C, delta, lambda) {
  n <- length(mu)
  stopifnot(n > 0, all(is.finite(mu)), is.finite(delta), delta >= 0,
            is.finite(lambda), lambda > 0)
  R <- audit_factor(S, n)
  B <- audit_factor(C, n)
  # h-Gx consists of w, (v+1, 2Rw, v-1), (u, Bw).
  G <- rbind(cbind(-diag(n), 0, 0),
             c(rep(0, n), -1, 0), cbind(-2 * R, 0, 0),
             c(rep(0, n), -1, 0),
             c(rep(0, n), 0, -1), cbind(-B, 0, 0))
  list(c = c(-mu, lambda, delta), G = G,
       h = c(rep(0, n), 1, rep(0, n), -1, rep(0, n + 1)),
       dims = list(l = n, q = c(n + 2L, n + 1L), e = 0L),
       A = matrix(c(rep(1, n), 0, 0), 1), b = 1)
}

ecos_reference <- function(mu, S, C, delta, lambda, accuracy = 1e-9) {
  model <- audit_conic_model(mu, S, C, delta, lambda)
  model$control <- ECOSolveR::ecos.control(feastol = accuracy, abstol = accuracy,
                                           reltol = accuracy)
  fit <- do.call(ECOSolveR::ECOS_csolve, model)
  n <- length(mu)
  slack <- drop(model$h - model$G %*% fit$x)
  residual <- function(z) max(0, sqrt(sum(z[-1]^2)) - z[1])
  list(weights = fit$x[seq_len(n)], status = as.character(fit$retcodes['exitflag']),
       cone = max(residual(slack[n + seq_len(n + 2)]),
                  residual(tail(slack, n + 1))),
       pres = unname(fit$summary['pres']), dres = unname(fit$summary['dres']),
       gap = unname(fit$summary['gap']), info = fit$infostring)
}
