#ifndef WX_NATIVE_MEDIA_H
#define WX_NATIVE_MEDIA_H

#include <stdbool.h>
#include <stdint.h>
#include <CoreFoundation/CoreFoundation.h>
#include <CoreMedia/CoreMedia.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    int32_t createStatus, settingsStatus, submitStatus, drainStatus, callbackStatus;
    int32_t hardwarePropertyStatus;
    bool hardwareUsed;
    uint32_t outputFrames, validatedFrames;
} WXMediaStage;

typedef struct {
    WXMediaStage encode, decode;
    bool sourceCreated;
} WXMediaResult;

CFDictionaryRef wx_copy_loaded_kexts(CFArrayRef identifiers) CF_RETURNS_RETAINED;

WXMediaResult wx_media_roundtrip(uint32_t codec, int32_t width, int32_t height,
                                 bool main10, bool lowLatency, bool requireHardware);
WXMediaStage wx_media_decode_sample(CMSampleBufferRef sample, bool requireHardware);

#ifdef __cplusplus
}
#endif
#endif
