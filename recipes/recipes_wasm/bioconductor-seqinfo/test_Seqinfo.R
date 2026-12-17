library(Seqinfo)

test_1 <- function() {
    si <- Seqinfo(c("chr1", "chr2"), c(100L, 200L), c(FALSE, FALSE), "mock1")
    print(si)
    stopifnot(inherits(si, "Seqinfo"), length(si) == 2L)
}

test_2 <- function() {
    si <- Seqinfo(c("chr1", "chr2"), c(100L, 200L))
    stopifnot(identical(seqlevels(si), c("chr1", "chr2")))
    stopifnot(identical(unname(seqlengths(si)), c(100L, 200L)))
}

print("Running test_1")
test_1()

print("Running test_2")
test_2()
