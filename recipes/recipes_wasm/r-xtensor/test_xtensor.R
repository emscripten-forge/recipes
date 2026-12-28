library(xtensor)

test_1 <- function() {
    v <- as.integer(0:14)
    result <- xtensor:::xtensor_r_example(v)
    stopifnot(is.matrix(result) || is.array(result))
    stopifnot(identical(dim(result), c(2L, 3L)))
    stopifnot(is.numeric(result))
}

test_2 <- function() {
    x <- array(as.numeric(1:100), dim = c(10, 10))
    y <- array(as.numeric(1:100), dim = c(10, 10))
    stopifnot(identical(xtensor:::test_add_cpp(x, y), x + y))
}

test_3 <- function() {
    x <- array(as.numeric(1:100), dim = c(10, 10))
    stopifnot(identical(x[1, 1], 1))
    stopifnot(identical(x[10, 3], 30))
    stopifnot(identical(xtensor:::test_in_place_modify_cpp(x), 1L))
    stopifnot(identical(x[1, 1], -1000))
    stopifnot(identical(x[10, 3], 1000))
    stopifnot(identical(x[2, 3], 22))
}

test_4 <- function() {
    x <- array(as.numeric(1:30), dim = c(1, 10, 3))
    stopifnot(identical(dim(x), c(1L, 10L, 3L)))
    xtensor:::test_reshape_cpp(x)
    stopifnot(identical(dim(x), c(3L, 10L)))
}

test_5 <- function() {
    x <- array(1:10, c(2, 5))
    xtensor:::test_int_cpp(x)
    stopifnot(is.integer(x[2, 2]))
    stopifnot(identical(x[2, 2], 35L))

    y <- array(TRUE, c(2, 5))
    xtensor:::test_lgl_cpp(y)
    stopifnot(identical(y[2, 2], FALSE))

    z <- array(as.complex(1:10), c(2, 5))
    z[1, 1] <- 0 + 1i
    z[2, 3] <- 1 + 5i
    xtensor:::test_stdcomplex_cpp(z)
    stopifnot(identical(z[1, 3], -10 + -100i))
}

test_6 <- function() {
    x <- matrix(c(1, NA_real_, 2, NA_real_, 4, 5), ncol = 2)
    stopifnot(identical(xtensor:::test_roundtrip_rarray_optional(x), x))
    stopifnot(identical(xtensor:::test_roundtrip_rtensor_optional(x), x))
}

print("Running test_1")
test_1()

print("Running test_2")
test_2()

print("Running test_3")
test_3()

print("Running test_4")
test_4()

print("Running test_5")
test_5()

print("Running test_6")
test_6()
