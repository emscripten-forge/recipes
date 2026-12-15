! Run by xeus-tester inside the wasm kernel (node and browser).
! Anything written to stderr (e.g. a failing check via error stop) fails the test.

integer :: i, squares(10), total, n
real(8) :: A(2, 2), x(2), b(2)

! core language
if (1 + 1 /= 2) error stop "arithmetic"
if (7 / 2 /= 3 .or. mod(7, 2) /= 1 .or. 2**10 /= 1024) error stop "integer ops"
if (floor(2.7d0) /= 2) error stop "floor"
if (len("hello") /= 5) error stop "len"

do i = 1, 10
    squares(i) = i * i
end do
if (squares(10) /= 100) error stop "squares"
total = sum(squares)
if (total /= 385) error stop "sum"

! arrays and matmul
A = reshape([4.0d0, 6.0d0, 3.0d0, 3.0d0], [2, 2])
b = [7.0d0, 9.0d0]
x = matmul(A, [1.0d0, 1.0d0])
if (abs(x(1) - 7.0d0) > 1.0d-12 .or. abs(x(2) - 9.0d0) > 1.0d-12) error stop "matmul"
n = size(b)
if (n /= 2) error stop "size"

print *, "xeus-lfortran core test passed"
