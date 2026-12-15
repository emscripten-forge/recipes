#include <stdio.h>
#include <string.h>
#include <ogg/ogg.h>

int main(void) {
  ogg_stream_state os;
  ogg_packet op;
  ogg_page og;
  ogg_stream_init(&os, 12345);
  memset(&op, 0, sizeof(op));
  unsigned char data[8] = {0};
  op.packet = data;
  op.bytes = sizeof(data);
  op.b_o_s = 1;
  op.e_o_s = 1;
  op.granulepos = 0;
  op.packetno = 0;
  if (ogg_stream_packetin(&os, &op) != 0) return 1;
  if (ogg_stream_flush(&os, &og) == 0) return 2;
  printf("ogg ok: page bytes=%ld\n", (long)og.header_len);
  ogg_stream_clear(&os);
  return 0;
}
