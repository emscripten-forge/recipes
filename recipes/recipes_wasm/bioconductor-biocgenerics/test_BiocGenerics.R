library(BiocGenerics)

test_1 <- function() {
    stopifnot(isGeneric("combine"), isGeneric("union"), isGeneric("relist"))
    stopifnot(identical(unlist(relist(1:3, list(1:2, 3L))), 1:3))
}

test_2 <- function() {
    setClass("Foo", representation(x = "numeric"))
    setMethod("length", "Foo", function(x) length(x@x))
    stopifnot(length(new("Foo", x = c(1, 2, 3))) == 3L)
    stopifnot(is.function(BiocGenerics::rownames))
}

print("Running test_1")
test_1()

print("Running test_2")
test_2()
