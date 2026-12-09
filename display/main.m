#import <ColorSync/ColorSync.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <SystemConfiguration/SystemConfiguration.h>
#include <fcntl.h>
#include <stdio.h>
#include <sys/stat.h>
#include <unistd.h>

#include "icc.h"

static int fail(const char *message) {
    fprintf(stderr, "wxge-display: %s\n", message);
    return 1;
}

static NSData *readICC(NSURL *url) {
    int fd = open(url.fileSystemRepresentation, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0)
        return nil;
    NSFileHandle *handle = [[NSFileHandle alloc] initWithFileDescriptor:fd closeOnDealloc:YES];
    struct stat metadata;
    if (fstat(handle.fileDescriptor, &metadata) != 0 || !S_ISREG(metadata.st_mode) ||
        metadata.st_size < 132 || metadata.st_size > WXGEICCMaxSize)
        return nil;

    NSData *data = [handle readDataUpToLength:WXGEICCMaxSize + 1 error:NULL];
    if (!data || !wxgeDisplayICC(data.bytes, data.length))
        return nil;
    ColorSyncProfileRef profile = ColorSyncProfileCreate((__bridge CFDataRef)data, NULL);
    if (!profile)
        return nil;
    bool valid = ColorSyncProfileVerify(profile, NULL, NULL);
    CFRelease(profile);
    return valid ? data : nil;
}

static CGDirectDisplayID referencePanel(void) {
    CGDirectDisplayID displays[32];
    uint32_t count = 0;
    if (CGGetOnlineDisplayList(32, displays, &count) != kCGErrorSuccess || count >= 32)
        return kCGNullDirectDisplay;
    CGDirectDisplayID match = kCGNullDirectDisplay;
    for (uint32_t i = 0; i < count; ++i) {
        CGDirectDisplayID display = displays[i];
        if (!CGDisplayIsBuiltin(display) || CGDisplayVendorNumber(display) != 0x0DAE ||
            CGDisplayModelNumber(display) != 0x15F5)
            continue;
        if (match != kCGNullDirectDisplay || !CGDisplayIsActive(display) ||
            CGDisplayIsInMirrorSet(display))
            return kCGNullDirectDisplay;
        match = display;
    }
    return match;
}

static NSDictionary *displayInfo(CFUUIDRef uuid) {
    return CFBridgingRelease(ColorSyncDeviceCopyDeviceInfo(kColorSyncDisplayDeviceClass, uuid));
}

static NSData *activeICC(CGDirectDisplayID display) {
    ColorSyncProfileRef profile = ColorSyncProfileCreateWithDisplayID(display);
    if (!profile)
        return nil;
    NSData *data = CFBridgingRelease(ColorSyncProfileCopyData(profile, NULL));
    CFRelease(profile);
    return data;
}

static bool sameProfileURL(id value, NSURL *url) {
    return [value isKindOfClass:NSURL.class] && [value isFileURL] &&
           [[value path] isEqualToString:url.path];
}

static bool setProfile(CFUUIDRef uuid, NSDictionary *profiles) {
    NSMutableDictionary *settings = [@{
        (__bridge NSString *)kColorSyncProfileUserScope: (__bridge NSString *)kCFPreferencesCurrentUser,
        (__bridge NSString *)kColorSyncProfileHostScope: (__bridge NSString *)kCFPreferencesCurrentHost,
    } mutableCopy];
    [settings addEntriesFromDictionary:profiles];
    return ColorSyncDeviceSetCustomProfiles(kColorSyncDisplayDeviceClass, uuid,
                                            (__bridge CFDictionaryRef)settings);
}

static NSDictionary *defaultOverrides(NSDictionary *info, NSString *factoryID) {
    id custom = info[(__bridge NSString *)kColorSyncCustomProfiles];
    if (!info || (custom && ![custom isKindOfClass:NSDictionary.class]))
        return nil;
    NSMutableDictionary *overrides = [NSMutableDictionary dictionary];
    for (NSString *key in @[(__bridge NSString *)kColorSyncDeviceDefaultProfileID, factoryID]) {
        id value = custom[key];
        if (value && value != NSNull.null)
            overrides[key] = value;
    }
    return overrides;
}

static bool selectsProfile(NSDictionary *overrides, NSURL *url) {
    if (!overrides.count)
        return false;
    for (id value in overrides.allValues) {
        if (!sameProfileURL(value, url))
            return false;
    }
    return true;
}

static bool clearOverrides(CFUUIDRef uuid, NSDictionary *overrides) {
    NSMutableDictionary *reset = [NSMutableDictionary dictionary];
    for (NSString *key in overrides)
        reset[key] = NSNull.null;
    return setProfile(uuid, reset);
}

static int changeProfile(NSURL *url, bool restore) {
    uid_t consoleUID = 0;
    NSString *consoleUser = CFBridgingRelease(SCDynamicStoreCopyConsoleUser(NULL, &consoleUID, NULL));
    if (!consoleUser || consoleUID == 0 || geteuid() != consoleUID || getuid() != consoleUID)
        return fail("run as the logged-in desktop user, without sudo");

    CGDirectDisplayID display = referencePanel();
    if (display == kCGNullDirectDisplay)
        return fail("an active, unmirrored internal CMN15F5 display is required");
    CFUUIDRef uuid = CGDisplayCreateUUIDFromDisplayID(display);
    if (!uuid)
        return fail("ColorSync display UUID is unavailable");
    id retainedUUID = CFBridgingRelease(uuid);
    NSDictionary *info = displayInfo((__bridge CFUUIDRef)retainedUUID);
    id factory = info[(__bridge NSString *)kColorSyncFactoryProfiles];
    id factoryID = [factory isKindOfClass:NSDictionary.class]
        ? factory[(__bridge NSString *)kColorSyncDeviceDefaultProfileID] : nil;
    if (![factoryID isKindOfClass:NSString.class]) {
        if ([factory isKindOfClass:NSDictionary.class] && [factory count] == 1)
            factoryID = [factory allKeys].firstObject;
        if (![factoryID isKindOfClass:NSString.class])
            return fail("ColorSync has no identifiable factory default profile");
    }
    if (![factory[factoryID] isKindOfClass:NSDictionary.class])
        return fail("invalid ColorSync factory default profile entry");
    NSDictionary *overrides = defaultOverrides(info, factoryID);
    if (!overrides)
        return fail("unexpected ColorSync custom profile state");
    const bool ownsSelection = selectsProfile(overrides, url);
    if (overrides.count && !ownsSelection)
        return fail("another custom profile is selected; use System Settings to manage it");
    if (restore && !ownsSelection)
        return fail("the supplied profile is not selected; no change made");

    NSData *profile = restore ? nil : readICC(url);
    if (!restore && !profile)
        return fail("expected a valid matrix/TRC RGB display ICC without a calibration LUT");
    if (!restore && !ownsSelection) {
        NSData *original = activeICC(display);
        if (!original)
            return fail("the active display profile could not be read");
        if ([original isEqual:profile])
            return fail("the supplied ICC is identical to the active display profile");
    }
    // Recheck the target and the assignment state after reading the file.
    if (referencePanel() != display || ![info isEqual:displayInfo((__bridge CFUUIDRef)retainedUUID)])
        return fail("display or profile state changed; retry after it settles");

    if (restore) {
        if (!clearOverrides((__bridge CFUUIDRef)retainedUUID, overrides))
            return fail("ColorSync rejected the reset");
    } else if (!ownsSelection &&
               !setProfile((__bridge CFUUIDRef)retainedUUID,
                           @{(__bridge NSString *)kColorSyncDeviceDefaultProfileID: url})) {
        return fail("ColorSync rejected the assignment");
    }
    for (unsigned attempt = 0; attempt < 20; ++attempt) {
        if (referencePanel() != display)
            break;
        NSDictionary *current = defaultOverrides(displayInfo((__bridge CFUUIDRef)retainedUUID), factoryID);
        if (!restore && selectsProfile(current, url) && [activeICC(display) isEqual:profile]) {
            puts("Active ColorSync display profile matches the supplied ICC.");
            return 0;
        }
        if (restore && current && !current.count) {
            puts("Custom ColorSync assignment cleared for this display.");
            return 0;
        }
        usleep(100000);
    }
    if (!restore && !ownsSelection) {
        NSDictionary *current = defaultOverrides(displayInfo((__bridge CFUUIDRef)retainedUUID), factoryID);
        if (selectsProfile(current, url) && clearOverrides((__bridge CFUUIDRef)retainedUUID, current)) {
            NSDictionary *updated = defaultOverrides(
                displayInfo((__bridge CFUUIDRef)retainedUUID), factoryID);
            if (updated && !updated.count)
                return fail("the active ICC did not match; the new assignment was cleared");
        }
    }
    return fail("ColorSync did not confirm the result; check Displays > Color profile before retrying");
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3)
            return fail("usage: wxge-display validate PATH | {apply,restore} PROFILE.icc");
        NSString *command = [NSString stringWithUTF8String:argv[1]];
        NSString *argument = [NSString stringWithUTF8String:argv[2]];
        if (!argument.length)
            return fail("expected a profile path");
        if ([command isEqualToString:@"validate"]) {
            if (!readICC([NSURL fileURLWithPath:argument]))
                return fail("profile rejected by the display ICC policy or ColorSync verifier");
            puts("ICC accepted for display characterization.");
            return 0;
        }
        bool restore = [command isEqualToString:@"restore"];
        if (!restore && ![command isEqualToString:@"apply"])
            return fail("unknown command");
        NSString *extension = argument.pathExtension.lowercaseString;
        if (![argument isEqualToString:argument.lastPathComponent] ||
            !([extension isEqualToString:@"icc"] || [extension isEqualToString:@"icm"]))
            return fail("use an ICC filename under the dedicated ColorSync profile directory");
        NSString *directory = [NSHomeDirectory()
            stringByAppendingPathComponent:@"Library/ColorSync/Profiles/WhateverXe-Graphics-Enhanced"];
        return changeProfile([NSURL fileURLWithPath:[directory stringByAppendingPathComponent:argument]], restore);
    }
}
