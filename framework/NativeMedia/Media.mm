#include "NativeMedia.h"

#include <CoreVideo/CoreVideo.h>
#include <IOKit/kext/KextManager.h>
#include <VideoToolbox/VideoToolbox.h>
#include <atomic>
#include <cstring>
#include <limits>

namespace {
constexpr int32_t notRun = std::numeric_limits<int32_t>::min();
constexpr int frameCount = 3;

WXMediaStage initialStage() {
    return {notRun, notRun, notRun, notRun, notRun, notRun, false, 0, 0};
}

template<class T> class CFHandle {
public:
    T value = nullptr;
    CFHandle() = default;
    CFHandle(const CFHandle &) = delete;
    CFHandle &operator=(const CFHandle &) = delete;
    ~CFHandle() { if (value) CFRelease(value); }
};

struct Encoded {
    std::atomic<int32_t> error{noErr};
    std::atomic<unsigned> count{0};
    std::atomic<CMSampleBufferRef> frames[frameCount]{};
    ~Encoded() { for (const auto &frame : frames) if (auto item = frame.load()) CFRelease(item); }
};

void encoded(void *context, void *, OSStatus status, VTEncodeInfoFlags flags, CMSampleBufferRef sample) {
    auto &capture = *static_cast<Encoded *>(context);
    if (status != noErr) capture.error.store(status);
    if (status != noErr || (flags & kVTEncodeInfo_FrameDropped) || !sample ||
        !CMSampleBufferDataIsReady(sample)) return;
    const auto data = CMSampleBufferGetDataBuffer(sample);
    const auto format = CMSampleBufferGetFormatDescription(sample);
    if (!data || !format || CMBlockBufferGetDataLength(data) == 0) return;
    const unsigned index = capture.count.fetch_add(1);
    if (index < frameCount) {
        CFRetain(sample);
        capture.frames[index].store(sample);
    }
}

struct Decoded {
    std::atomic<int32_t> error{noErr};
    std::atomic<uint32_t> count{0}, valid{0};
    int32_t width, height;
    bool compareLuma, main10;
};

bool compare_pattern(CVPixelBufferRef pixel, size_t width, size_t height, bool main10) {
    if (CVPixelBufferGetPlaneCount(pixel) < 1 ||
        CVPixelBufferGetPixelFormatType(pixel) != (main10 ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange
                                                        : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange)) return false;
    if (CVPixelBufferLockBaseAddress(pixel, kCVPixelBufferLock_ReadOnly) != kCVReturnSuccess) return false;
    const auto *plane = static_cast<const uint8_t *>(CVPixelBufferGetBaseAddressOfPlane(pixel, 0));
    const auto stride = CVPixelBufferGetBytesPerRowOfPlane(pixel, 0);
    bool valid = plane && stride >= width * (main10 ? 2 : 1);
    if (valid) {
        const auto *row = plane + (height / 2) * stride;
        auto code = [=](size_t x) {
            if (!main10) return unsigned(row[x]);
            uint16_t raw = 0;
            std::memcpy(&raw, row + x * 2, sizeof(raw));
            return unsigned(raw >> 8);
        };
        const auto dark = code(width / 4);
        const auto light = code(width * 3 / 4);
        valid = dark >= 43 && dark <= 53 && light >= 183 && light <= 193;
    }
    CVPixelBufferUnlockBaseAddress(pixel, kCVPixelBufferLock_ReadOnly);
    return valid;
}

void decoded(void *context, void *, OSStatus status, VTDecodeInfoFlags flags,
             CVImageBufferRef image, CMTime, CMTime) {
    auto &capture = *static_cast<Decoded *>(context);
    if (status != noErr) capture.error.store(status);
    if (status != noErr || (flags & kVTDecodeInfo_FrameDropped) || !image) return;
    ++capture.count;
    const auto width = CVPixelBufferGetWidth(image);
    const auto height = CVPixelBufferGetHeight(image);
    if (width != size_t(capture.width) || height != size_t(capture.height)) return;
    if (!capture.compareLuma || compare_pattern(image, width, height, capture.main10)) ++capture.valid;
}

CFDictionaryRef dictionary(const void **keys, const void **values, CFIndex count) {
    return CFDictionaryCreate(kCFAllocatorDefault, keys, values, count,
                              &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
}

void read_hardware(VTSessionRef session, CFStringRef key, WXMediaStage &stage) {
    CFHandle<CFTypeRef> result;
    stage.hardwarePropertyStatus = VTSessionCopyProperty(session, key, kCFAllocatorDefault, &result.value);
    if (stage.hardwarePropertyStatus == noErr) {
        if (!result.value || CFGetTypeID(result.value) != CFBooleanGetTypeID()) {
            stage.hardwarePropertyStatus = kVTPropertyNotSupportedErr;
        } else {
            stage.hardwareUsed = CFBooleanGetValue(static_cast<CFBooleanRef>(result.value));
        }
    }
}

bool source(CVPixelBufferRef pixel, bool main10) {
    if (CVPixelBufferLockBaseAddress(pixel, 0) != kCVReturnSuccess) return false;
    for (size_t plane = 0; plane < 2; ++plane) {
        const size_t width = CVPixelBufferGetWidthOfPlane(pixel, plane) * (plane == 0 ? 1 : 2);
        const size_t height = CVPixelBufferGetHeightOfPlane(pixel, plane);
        auto *base = static_cast<uint8_t *>(CVPixelBufferGetBaseAddressOfPlane(pixel, plane));
        const size_t stride = CVPixelBufferGetBytesPerRowOfPlane(pixel, plane);
        if (!base || stride < width * (main10 ? 2 : 1)) {
            CVPixelBufferUnlockBaseAddress(pixel, 0);
            return false;
        }
        for (size_t y = 0; y < height; ++y) {
            auto *row = base + y * stride;
            for (size_t x = 0; x < width; ++x) {
                const uint8_t code = plane == 1 ? 128 : x < width / 2 ? 48 : 188;
                if (main10) {
                    const uint16_t raw = uint16_t(code) << 8;
                    std::memcpy(row + 2 * x, &raw, sizeof(raw));
                } else {
                    row[x] = code;
                }
            }
        }
    }
    CVPixelBufferUnlockBaseAddress(pixel, 0);
    return true;
}

WXMediaStage decode_samples(CMSampleBufferRef const *samples, unsigned count,
                            bool pattern, bool main10, bool requireHardware) {
    auto stage = initialStage();
    auto format = CMSampleBufferGetFormatDescription(samples[0]);
    if (!format || CMFormatDescriptionGetMediaType(format) != kCMMediaType_Video) return stage;
    const auto dimensions = CMVideoFormatDescriptionGetDimensions(format);
    if (dimensions.width <= 0 || dimensions.width > 3840 ||
        dimensions.height <= 0 || dimensions.height > 2160) return stage;

    const void *keys[]{kVTVideoDecoderSpecification_EnableHardwareAcceleratedVideoDecoder,
                       kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder};
    const void *values[]{kCFBooleanTrue, requireHardware ? kCFBooleanTrue : kCFBooleanFalse};
    CFHandle<CFDictionaryRef> spec;
    spec.value = dictionary(keys, values, 2);
    CFHandle<CFDictionaryRef> attributes;
    CFHandle<CFNumberRef> type;
    if (pattern) {
        const int32_t pixel = main10 ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange
                                     : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange;
        type.value = CFNumberCreate(nullptr, kCFNumberSInt32Type, &pixel);
        const void *attributeKeys[]{kCVPixelBufferPixelFormatTypeKey};
        const void *attributeValues[]{type.value};
        attributes.value = dictionary(attributeKeys, attributeValues, 1);
    }
    Decoded capture{{noErr}, {0}, {0}, dimensions.width, dimensions.height, pattern, main10};
    VTDecompressionOutputCallbackRecord callback{decoded, &capture};
    CFHandle<VTDecompressionSessionRef> session;
    stage.createStatus = VTDecompressionSessionCreate(nullptr, format, spec.value,
                                                       attributes.value, &callback, &session.value);
    if (stage.createStatus != noErr || !session.value) return stage;
    for (unsigned index = 0; index < count; ++index) {
        VTDecodeInfoFlags flags{};
        stage.submitStatus = VTDecompressionSessionDecodeFrame(session.value, samples[index], VTDecodeFrameFlags{}, nullptr, &flags);
        if (stage.submitStatus != noErr) break;
    }
    stage.drainStatus = VTDecompressionSessionFinishDelayedFrames(session.value);
    const auto wait = VTDecompressionSessionWaitForAsynchronousFrames(session.value);
    if (stage.drainStatus == noErr) stage.drainStatus = wait;
    read_hardware(session.value, kVTDecompressionPropertyKey_UsingHardwareAcceleratedVideoDecoder, stage);
    VTDecompressionSessionInvalidate(session.value);
    stage.callbackStatus = capture.error.load();
    stage.outputFrames = capture.count.load();
    stage.validatedFrames = capture.valid.load();
    return stage;
}
}

WXMediaStage wx_media_decode_sample(CMSampleBufferRef sample, bool requireHardware) {
    if (!sample || !CMSampleBufferGetDataBuffer(sample)) return initialStage();
    return decode_samples(&sample, 1, false, false, requireHardware);
}

WXMediaResult wx_media_roundtrip(uint32_t codec, int32_t width, int32_t height,
                                 bool main10, bool lowLatency, bool requireHardware) {
    WXMediaResult result{initialStage(), initialStage(), false};
    if ((codec != kCMVideoCodecType_H264 && codec != kCMVideoCodecType_HEVC) ||
        (main10 && codec != kCMVideoCodecType_HEVC) || (lowLatency && codec != kCMVideoCodecType_H264) ||
        width < 16 || width > 3840 || height < 16 || height > 2160 || width % 2 || height % 2) return result;
    const auto format = main10 ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange
                               : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange;
    CFHandle<CVPixelBufferRef> pixel;
    CFHandle<CFDictionaryRef> empty;
    empty.value = dictionary(nullptr, nullptr, 0);
    const void *pixelKeys[]{kCVPixelBufferIOSurfacePropertiesKey};
    const void *pixelValues[]{empty.value};
    CFHandle<CFDictionaryRef> pixelAttributes;
    pixelAttributes.value = dictionary(pixelKeys, pixelValues, 1);
    if (CVPixelBufferCreate(nullptr, width, height, format, pixelAttributes.value, &pixel.value) != kCVReturnSuccess ||
        !source(pixel.value, main10)) return result;
    result.sourceCreated = true;

    const void *keys[]{kVTVideoEncoderSpecification_EnableHardwareAcceleratedVideoEncoder,
                       kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder,
                       kVTVideoEncoderSpecification_EnableLowLatencyRateControl};
    const void *values[]{kCFBooleanTrue, requireHardware ? kCFBooleanTrue : kCFBooleanFalse, kCFBooleanTrue};
    CFHandle<CFDictionaryRef> spec;
    spec.value = dictionary(keys, values, lowLatency ? 3 : 2);
    Encoded capture;
    CFHandle<VTCompressionSessionRef> session;
    auto &encode = result.encode;
    encode.createStatus = VTCompressionSessionCreate(nullptr, width, height, codec, spec.value, nullptr,
                                                     nullptr, encoded, &capture, &session.value);
    if (encode.createStatus != noErr || !session.value) return result;
    const CFStringRef profile = codec == kCMVideoCodecType_H264 ? kVTProfileLevel_H264_Main_AutoLevel
        : main10 ? kVTProfileLevel_HEVC_Main10_AutoLevel : kVTProfileLevel_HEVC_Main_AutoLevel;
    encode.settingsStatus = VTSessionSetProperty(session.value, kVTCompressionPropertyKey_ProfileLevel, profile);
    if (encode.settingsStatus == noErr) {
        encode.settingsStatus = VTSessionSetProperty(session.value, kVTCompressionPropertyKey_RealTime, kCFBooleanTrue);
    }
    if (encode.settingsStatus == noErr) encode.settingsStatus = VTCompressionSessionPrepareToEncodeFrames(session.value);
    if (encode.settingsStatus != noErr) {
        VTCompressionSessionInvalidate(session.value);
        return result;
    }
    for (int frame = 0; frame < frameCount; ++frame) {
        VTEncodeInfoFlags flags{};
        encode.submitStatus = VTCompressionSessionEncodeFrame(session.value, pixel.value, CMTimeMake(frame, 30),
                                                              CMTimeMake(1, 30), nullptr, nullptr, &flags);
        if (encode.submitStatus != noErr) break;
    }
    encode.drainStatus = VTCompressionSessionCompleteFrames(session.value, kCMTimeInvalid);
    read_hardware(session.value, kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder, encode);
    VTCompressionSessionInvalidate(session.value);
    encode.callbackStatus = capture.error.load();
    encode.outputFrames = capture.count.load();
    CMSampleBufferRef frames[frameCount]{};
    for (int index = 0; index < frameCount; ++index) {
        frames[index] = capture.frames[index].load();
    }
    if (frames[0] && frames[1] && frames[2]) {
        result.decode = decode_samples(frames, frameCount, true, main10, requireHardware);
        encode.validatedFrames = result.decode.validatedFrames;
    }
    return result;
}

CFDictionaryRef wx_copy_loaded_kexts(CFArrayRef identifiers) {
    const void *keys[]{CFSTR("CFBundleVersion")};
    CFHandle<CFArrayRef> requested;
    requested.value = CFArrayCreate(kCFAllocatorDefault, keys, 1, &kCFTypeArrayCallBacks);
    return KextManagerCopyLoadedKextInfo(identifiers, requested.value);
}
