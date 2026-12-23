# Run by xeus-tester inside the wasm kernel (node and browser).
# Anything written to stderr (e.g. a failing stopifnot, a warning or a message) fails the test.

# core language
stopifnot(1 + 1 == 2)
stopifnot(identical(sprintf("%d-%s", 3L, "x"), "3-x"))
stopifnot(7 %/% 2 == 3, 7 %% 2 == 1, 2^10 == 1024)
stopifnot(identical(toupper("abc"), "ABC"), nchar("hello") == 5)

squares <- sapply(1:10, function(i) i * i)
stopifnot(length(squares) == 10, squares[10] == 100)
stopifnot(sort(squares, decreasing = TRUE)[1] == 100)

# closures, data frames, error handling
counter <- function() {
  n <- 0
  function() {
    n <<- n + 1
    n
  }
}
next_value <- counter()
stopifnot(next_value() == 1, next_value() == 2)

df <- data.frame(x = 1:3, y = c("a", "b", "c"))
stopifnot(nrow(df) == 3, sum(df$x) == 6)

err <- tryCatch(stop("boom"), error = function(e) conditionMessage(e))
stopifnot(identical(err, "boom"))

# standard packages
stopifnot(is.numeric(as.numeric(Sys.time())))
stopifnot(regexpr("wor", "hello world") == 7)
stopifnot(abs(stats::sd(c(1, 2, 3)) - 1) < 1e-12)

# file io on the virtual filesystem
writeLines(c("hello", "world"), "xr_test.txt")
stopifnot(identical(readLines("xr_test.txt"), c("hello", "world")))
stopifnot(file.remove("xr_test.txt"))

# run dependencies of the kernel
stopifnot(identical(as.character(jsonlite::toJSON(list(a = 1), auto_unbox = TRUE)), '{"a":1}'))
Stack <- R6::R6Class("Stack", public = list(
  items = list(),
  push = function(x) {
    self$items[[length(self$items) + 1]] <- x
    invisible(self)
  }
))
stopifnot(length(Stack$new()$push(1)$push(2)$items) == 2)
stopifnot(rlang::is_string("a"))

# hera, the package of the kernel's extension points
stopifnot(hera::is_xeusr())
stopifnot(hera::xeusr_has_capability("display"))
hera::display(df)

print("End of xeus-r kernel test")
