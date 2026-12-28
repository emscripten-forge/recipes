#include <stdio.h>
#include <opus/opus.h>

int main(void) {
  int err = OPUS_OK;
  OpusEncoder *enc = opus_encoder_create(48000, 2, OPUS_APPLICATION_AUDIO, &err);
  if (err != OPUS_OK || enc == NULL) {
    printf("opus_encoder_create failed: %d\n", err);
    return 1;
  }
  if (opus_encoder_ctl(enc, OPUS_SET_BITRATE(96000)) != OPUS_OK) return 2;
  opus_encoder_destroy(enc);

  OpusDecoder *dec = opus_decoder_create(48000, 2, &err);
  if (err != OPUS_OK || dec == NULL) return 3;
  opus_decoder_destroy(dec);

  printf("opus ok: %s\n", opus_get_version_string());
  return 0;
}
