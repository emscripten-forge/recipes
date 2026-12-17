#include <stdio.h>
#include <string.h>

#include <vpx/vp8cx.h>
#include <vpx/vp8dx.h>
#include <vpx/vpx_codec.h>
#include <vpx/vpx_decoder.h>
#include <vpx/vpx_encoder.h>

int main(void) {
    const char *version = vpx_codec_version_str();
    printf("libvpx version: %s\n", version ? version : "NULL");
    if (!version || strlen(version) < 4) {
        printf("FAIL: bad version string\n");
        return 1;
    }
    if (vpx_codec_version_major() != 1 || vpx_codec_version_minor() != 17) {
        printf("FAIL: unexpected version %d.%d.%d\n", vpx_codec_version_major(),
               vpx_codec_version_minor(), vpx_codec_version_patch());
        return 1;
    }

    /* VP8 + VP9 encoder and decoder interfaces must be present. */
    if (!vpx_codec_vp8_cx() || !vpx_codec_vp8_dx()) {
        printf("FAIL: VP8 interfaces missing\n");
        return 1;
    }
    if (!vpx_codec_vp9_cx() || !vpx_codec_vp9_dx()) {
        printf("FAIL: VP9 interfaces missing\n");
        return 1;
    }

    /* Configure + initialise a VP9 encoder (high bit depth build). */
    vpx_codec_ctx_t codec;
    vpx_codec_enc_cfg_t cfg;
    if (vpx_codec_enc_config_default(vpx_codec_vp9_cx(), &cfg, 0) != VPX_CODEC_OK) {
        printf("FAIL: vp9 enc_config_default\n");
        return 1;
    }
    cfg.g_w = 64;
    cfg.g_h = 64;
    cfg.g_timebase.num = 1;
    cfg.g_timebase.den = 30;
    if (vpx_codec_enc_init(&codec, vpx_codec_vp9_cx(), &cfg, 0) != VPX_CODEC_OK) {
        printf("FAIL: vp9 enc_init: %s\n", vpx_codec_error(&codec));
        return 1;
    }
    vpx_codec_destroy(&codec);

    vpx_codec_dec_cfg_t dcfg = {1, 64, 64};
    if (vpx_codec_dec_init(&codec, vpx_codec_vp9_dx(), &dcfg, 0) != VPX_CODEC_OK) {
        printf("FAIL: vp9 dec_init: %s\n", vpx_codec_error(&codec));
        return 1;
    }
    vpx_codec_destroy(&codec);

    printf("PASS\n");
    return 0;
}
