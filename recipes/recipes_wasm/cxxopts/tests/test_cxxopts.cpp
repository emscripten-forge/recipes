#include <cxxopts.hpp>

#include <iostream>
#include <string>
#include <vector>

int main()
{
    cxxopts::Options options("test", "cxxopts smoke test");
    options.add_options()
        ("n,name", "a name", cxxopts::value<std::string>())
        ("c,count", "a count", cxxopts::value<int>()->default_value("1"))
        ("v,verbose", "a flag")
        ("files", "positional", cxxopts::value<std::vector<std::string>>());
    options.parse_positional({"files"});

    const char* argv[] = {"test", "--name", "wasm", "-c", "3", "-v", "a.pdf", "b.pdf"};
    auto result = options.parse(8, argv);

    if (result["name"].as<std::string>() != "wasm") return 1;
    if (result["count"].as<int>() != 3) return 2;
    if (!result.count("verbose")) return 3;
    if (result["files"].as<std::vector<std::string>>().size() != 2) return 4;

    std::cout << "cxxopts OK" << std::endl;
    return 0;
}
