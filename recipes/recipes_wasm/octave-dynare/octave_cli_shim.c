#include <ctype.h>

int(ispunct)(int c)
{
  return c > ' ' && c < 127 && !isalnum(c);
}
