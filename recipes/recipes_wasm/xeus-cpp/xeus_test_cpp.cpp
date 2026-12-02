#include <cassert>
#include <stdexcept>
#include <string_view>
#include <vector>

void test_cpp()
{
    const std::vector<int> values{40, 2};
    assert(values[0] + values[1] == 42);

    try {
        throw std::runtime_error("xeus-cpp smoke test");
    } catch (const std::exception& error) {
        assert(std::string_view(error.what()) == "xeus-cpp smoke test");
    }
}

// XEUS-TESTER NEW CELL
test_cpp();
