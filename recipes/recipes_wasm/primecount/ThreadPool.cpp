#include "parallel.hpp"

namespace primecount {

int max_threads() { return 1; }
int thread_pool_size() { return 0; }
void set_max_thread_spin_time(double) {}

void parallel_for_impl(int threads, FunctionRef func)
{
  for (int i = 0; i < threads; ++i)
    func(i);
}

} // namespace primecount
