#include <cassert>
#include <stdexcept>
#include <string_view>
#include <vector>

int test_cpp()
{
    const std::vector<int> values{40, 2};

    try {
        throw std::runtime_error("xeus-cpp smoke test");
    } catch (const std::exception& error) {
        assert(std::string_view(error.what()) == "xeus-cpp smoke test");
    }

    return values[0] + values[1];
}

const int result = test_cpp();

// XEUS-TESTER NEW CELL
assert(result == 42);
