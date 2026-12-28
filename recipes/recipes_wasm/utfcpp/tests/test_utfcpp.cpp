#include <utf8.h>

#include <iostream>
#include <string>
#include <vector>

int main()
{
    const std::string s = "h\xC3\xA9llo \xE2\x82\xAC";  // "héllo €"

    if (!utf8::is_valid(s)) return 1;
    if (utf8::distance(s.begin(), s.end()) != 7) return 2;

    std::u32string cps = utf8::utf8to32(s);
    if (cps.size() != 7 || cps[1] != 0xE9 || cps[6] != 0x20AC) return 3;
    if (utf8::utf32to8(cps) != s) return 4;

    const std::string bad = "ab\xFF" "cd";
    if (utf8::is_valid(bad)) return 5;
    if (utf8::replace_invalid(bad) != "ab\xEF\xBF\xBD" "cd") return 6;

    std::cout << "utfcpp OK" << std::endl;
    return 0;
}
