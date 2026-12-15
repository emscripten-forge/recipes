#include <stdio.h>
#include <vorbis/codec.h>
#include <vorbis/vorbisenc.h>

int main(void) {
  vorbis_info vi;
  vorbis_info_init(&vi);
  if (vorbis_encode_init_vbr(&vi, 2, 44100, 0.1f) != 0) {
    printf("vorbis_encode_init_vbr failed\n");
    return 1;
  }
  printf("vorbis ok: %s, channels=%d rate=%ld\n",
         vorbis_version_string(), vi.channels, (long)vi.rate);
  vorbis_info_clear(&vi);
  return 0;
}
