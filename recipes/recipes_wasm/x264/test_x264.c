#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <x264.h>

#define W 32
#define H 32

int main(void) {
    x264_param_t param;
    if (x264_param_default_preset(&param, "ultrafast", "zerolatency") < 0) {
        printf("FAIL: x264_param_default_preset\n");
        return 1;
    }
    param.i_width = W;
    param.i_height = H;
    param.i_csp = X264_CSP_I420;
    param.i_log_level = X264_LOG_NONE;
    param.i_threads = 1;
    param.i_fps_num = 25;
    param.i_fps_den = 1;

    x264_t *enc = x264_encoder_open(&param);
    if (!enc) {
        printf("FAIL: x264_encoder_open\n");
        return 2;
    }

    x264_picture_t pic, pic_out;
    if (x264_picture_alloc(&pic, X264_CSP_I420, W, H) < 0) {
        printf("FAIL: x264_picture_alloc\n");
        return 3;
    }
    pic.i_pts = 0;
    memset(pic.img.plane[0], 128, (size_t)W * H);
    memset(pic.img.plane[1], 128, (size_t)W * H / 4);
    memset(pic.img.plane[2], 128, (size_t)W * H / 4);

    x264_nal_t *nals = NULL;
    int i_nals = 0;
    int size = x264_encoder_encode(enc, &nals, &i_nals, &pic, &pic_out);

    x264_nal_t *fnals = NULL;
    int f_nals = 0;
    int fsize = x264_encoder_encode(enc, &fnals, &f_nals, NULL, &pic_out);

    x264_picture_clean(&pic);
    x264_encoder_close(enc);

    if (size <= 0 || fsize < 0) {
        printf("FAIL: encode returned size=%d flush=%d\n", size, fsize);
        return 4;
    }
    printf("x264 %s: encoded %d bytes (%d nals), flushed %d bytes\n",
           X264_POINTVER, size, i_nals, fsize);
    printf("PASS\n");
    return 0;
}
