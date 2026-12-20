a <- comparative_simulation(T = 24, repetitions = 3, evaluation_T = 20)
b <- comparative_simulation(T = 24, repetitions = 3, evaluation_T = 20)
stopifnot(identical(a, b), nrow(a$performance) == 33,
          max(abs(apply(a$weights, c(1, 3), sum) - 1)) < 1e-7,
          min(a$weights) > -1e-7)
stopifnot(all(a$performance$weight_instability[a$performance$method == "Equal weight"][-1] == 0))
