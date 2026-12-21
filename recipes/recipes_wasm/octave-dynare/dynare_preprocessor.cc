#include <cstdlib>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#include <octave/oct.h>
#include <octave/unwind-prot.h>

int dynare_preprocessor_main(int argc, char** argv);

namespace
{
struct preprocessor_exit
{
  int status;
};
}

extern "C" void
dynare_preprocessor_exit(int status)
{
  throw preprocessor_exit {status};
}

extern "C" void
__assert_fail(const char* expr, const char* file, int line, const char* func)
{
  std::cerr << "Assertion failed: " << expr << " (" << file << ": " << func << ": " << line
            << ")\n";
  throw preprocessor_exit {EXIT_FAILURE};
}

DEFUN_DLD(dynare_preprocessor, args, ,
          "-*- texinfo -*-\n"
          "@deftypefn {} {@var{status} =} dynare_preprocessor (@var{modfile}, @dots{})\n"
          "Run the Dynare preprocessor on @var{modfile} with the given options.\n"
          "@end deftypefn")
{
  std::vector<std::string> argv_str {"dynare-preprocessor"};
  for (int i = 0; i < args.length(); i++)
    argv_str.push_back(args(i).xstring_value("dynare_preprocessor: arguments must be strings"));

  std::vector<char*> argv;
  for (auto& s : argv_str)
    argv.push_back(s.data());
  argv.push_back(nullptr);

  std::stringbuf output;
  std::streambuf* cout_buf = std::cout.rdbuf(&output);
  std::streambuf* cerr_buf = std::cerr.rdbuf(&output);
  octave::unwind_action restore_streams([&]() {
    std::cout.rdbuf(cout_buf);
    std::cerr.rdbuf(cerr_buf);
    octave_stdout << output.str() << std::flush;
  });

  int status;
  try
    {
      status = dynare_preprocessor_main(argv.size() - 1, argv.data());
    }
  catch (const preprocessor_exit& e)
    {
      status = e.status;
    }
  catch (const std::exception& e)
    {
      error("dynare_preprocessor: %s", e.what());
    }

  return ovl(status);
}
