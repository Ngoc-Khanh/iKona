#import <Foundation/Foundation.h>
#import <objc/message.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include "MediaRemoteHelper.h"

// MediaRemote is private: every symbol is looked up at run time.
typedef void (*MRRegisterFunction)(dispatch_queue_t);
typedef void (*MRGetInfoFunction)(dispatch_queue_t, void (^)(CFDictionaryRef));
typedef void (*MRGetIsPlayingFunction)(dispatch_queue_t, void (^)(Boolean));
typedef Boolean (*MRSendCommandFunction)(int, CFDictionaryRef);
typedef void (*MRSetElapsedTimeFunction)(double);
typedef void (*MRSetModeFunction)(int);

static MRGetInfoFunction getNowPlayingInfo;
static MRGetIsPlayingFunction getIsPlaying;
static MRSendCommandFunction sendCommand;
static MRSetElapsedTimeFunction setElapsedTime;
static MRSetModeFunction setShuffleMode;
static MRSetModeFunction setRepeatMode;
static dispatch_queue_t helperQueue;
static NSString *lastArtworkID;
static NSDictionary *lastLine;
static BOOL emitScheduled;

/// Calls an object-returning getter if the object responds to it.
static id callGetter(id object, NSString *name) {
    SEL selector = NSSelectorFromString(name);
    if (![object respondsToSelector:selector]) { return nil; }
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

/// Writes `object` unless it repeats the previous line: notifications often repeat unchanged info.
static void writeLine(NSDictionary *object) {
    if ([object isEqualToDictionary:lastLine]) { return; }
    NSMutableDictionary *comparable = [object mutableCopy];
    [comparable removeObjectForKey:@"artwork"];
    lastLine = comparable;
    NSData *data = [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
    if (data == nil) { return; }
    fwrite(data.bytes, 1, data.length, stdout);
    fputc('\n', stdout);
    fflush(stdout);
}

static NSString *sourceBundleIdentifier(void) {
    id path = callGetter(NSClassFromString(@"MRNowPlayingRequest"), @"localNowPlayingPlayerPath");
    id identifier = callGetter(callGetter(path, @"client"), @"bundleIdentifier");
    return [identifier isKindOfClass:[NSString class]] ? identifier : nil;
}

/// Some players (browsers) leave the artwork out of the info dictionary; ask for it separately.
static NSData *requestArtwork(void) {
    Class requestClass = NSClassFromString(@"MRNowPlayingRequest");
    SEL selector = NSSelectorFromString(@"requestNowPlayingItemArtworkOnQueue:completion:");
    id request = [[requestClass alloc] init];
    if (![request respondsToSelector:selector]) { return nil; }
    __block NSData *artwork = nil;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    ((void (*)(id, SEL, dispatch_queue_t, void (^)(id, NSError *)))objc_msgSend)(
        request, selector, dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^(id item, NSError *error) {
            artwork = callGetter(item, @"imageData");
            dispatch_semaphore_signal(done);
        });
    dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC));
    return [artwork isKindOfClass:[NSData class]] ? artwork : nil;
}

static void emit(NSDictionary *info, BOOL isPlaying) {
    NSString *title = info[@"kMRMediaRemoteNowPlayingInfoTitle"];
    if (![title isKindOfClass:[NSString class]] || title.length == 0) {
        lastArtworkID = nil;
        writeLine(@{@"type": @"none"});
        return;
    }
    NSMutableDictionary *line = [@{@"type": @"nowPlaying", @"title": title, @"playing": @(isPlaying)} mutableCopy];
    NSDictionary *keys = @{
        @"artist": @"kMRMediaRemoteNowPlayingInfoArtist",
        @"album": @"kMRMediaRemoteNowPlayingInfoAlbum",
        @"duration": @"kMRMediaRemoteNowPlayingInfoDuration",
        @"elapsed": @"kMRMediaRemoteNowPlayingInfoElapsedTime",
        @"rate": @"kMRMediaRemoteNowPlayingInfoPlaybackRate",
        @"shuffle": @"kMRMediaRemoteNowPlayingInfoShuffleMode",
        @"repeat": @"kMRMediaRemoteNowPlayingInfoRepeatMode",
    };
    [keys enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSString *key, BOOL *stop) {
        id value = info[key];
        // Live streams report an infinite or NaN duration, which JSON cannot carry: writing it raises.
        BOOL isFiniteNumber = [value isKindOfClass:[NSNumber class]] && isfinite([value doubleValue]);
        if ([value isKindOfClass:[NSString class]] || isFiniteNumber) { line[name] = value; }
    }];
    NSDate *timestamp = info[@"kMRMediaRemoteNowPlayingInfoTimestamp"];
    line[@"timestamp"] = @([timestamp isKindOfClass:[NSDate class]] ? timestamp.timeIntervalSince1970
                                                                     : NSDate.date.timeIntervalSince1970);
    NSString *bundleID = sourceBundleIdentifier();
    if (bundleID != nil) { line[@"bundleID"] = bundleID; }

    id identifier = info[@"kMRMediaRemoteNowPlayingInfoArtworkIdentifier"];
    NSString *artworkID = [identifier isKindOfClass:[NSString class]]
        ? identifier
        : [NSString stringWithFormat:@"%@|%@|%@", title, line[@"artist"] ?: @"", line[@"album"] ?: @""];
    line[@"artworkID"] = artworkID;
    if (![artworkID isEqualToString:lastArtworkID]) {
        NSData *artwork = info[@"kMRMediaRemoteNowPlayingInfoArtworkData"];
        if (![artwork isKindOfClass:[NSData class]] || artwork.length == 0) { artwork = requestArtwork(); }
        if (artwork.length > 0) {
            line[@"artwork"] = [artwork base64EncodedStringWithOptions:0];
            lastArtworkID = artworkID;
        }
    }
    writeLine(line);
}

/// Bursts of notifications (a track change posts several) become one line.
static void scheduleEmit(void) {
    if (emitScheduled) { return; }
    emitScheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 60 * NSEC_PER_MSEC), helperQueue, ^{
        emitScheduled = NO;
        getNowPlayingInfo(helperQueue, ^(CFDictionaryRef information) {
            NSDictionary *info = (__bridge NSDictionary *)information ?: @{};
            getIsPlaying(helperQueue, ^(Boolean isPlaying) { emit(info, isPlaying); });
        });
    });
}

static void handleCommand(NSString *command) {
    NSArray<NSString *> *parts = [command componentsSeparatedByString:@" "];
    NSDictionary<NSString *, NSNumber *> *codes = @{
        @"play": @0, @"pause": @1, @"toggle": @2, @"next": @4, @"previous": @5,
    };
    NSNumber *code = codes[parts.firstObject];
    if (code != nil) {
        sendCommand(code.intValue, NULL);
    } else if ([parts.firstObject isEqualToString:@"seek"] && parts.count == 2) {
        setElapsedTime(parts[1].doubleValue);
        scheduleEmit();
    } else if ([parts.firstObject isEqualToString:@"shuffle"] && parts.count == 2 && setShuffleMode) {
        setShuffleMode(parts[1].intValue);
        scheduleEmit();
    } else if ([parts.firstObject isEqualToString:@"repeat"] && parts.count == 2 && setRepeatMode) {
        setRepeatMode(parts[1].intValue);
        scheduleEmit();
    }
}

static void readCommands(void) {
    char *buffer = NULL;
    size_t capacity = 0;
    while (getline(&buffer, &capacity, stdin) > 0) {
        NSString *command = [[NSString stringWithUTF8String:buffer]
            stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (command.length > 0) { dispatch_async(helperQueue, ^{ handleCommand(command); }); }
    }
    // stdin closed: iKona quit or crashed, so the helper must not outlive it.
    exit(0);
}

void ikona_mediaremote_run(void *perlInterpreter, void *perlCodeValue) {
    void *mediaRemote = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    MRRegisterFunction registerForNotifications = dlsym(mediaRemote, "MRMediaRemoteRegisterForNowPlayingNotifications");
    getNowPlayingInfo = dlsym(mediaRemote, "MRMediaRemoteGetNowPlayingInfo");
    getIsPlaying = dlsym(mediaRemote, "MRMediaRemoteGetNowPlayingApplicationIsPlaying");
    sendCommand = dlsym(mediaRemote, "MRMediaRemoteSendCommand");
    setElapsedTime = dlsym(mediaRemote, "MRMediaRemoteSetElapsedTime");
    // Optional: without them the shuffle and repeat commands are ignored.
    setShuffleMode = dlsym(mediaRemote, "MRMediaRemoteSetShuffleMode");
    setRepeatMode = dlsym(mediaRemote, "MRMediaRemoteSetRepeatMode");
    if (!registerForNotifications || !getNowPlayingInfo || !getIsPlaying || !sendCommand || !setElapsedTime) {
        fputs("MediaRemote unavailable\n", stderr);
        exit(2);
    }
    helperQueue = dispatch_queue_create("dev.ngockhanh.iKona.mediaremote", DISPATCH_QUEUE_SERIAL);
    NSArray<NSString *> *names = @[
        @"kMRMediaRemoteNowPlayingInfoDidChangeNotification",
        @"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification",
        @"kMRMediaRemoteNowPlayingApplicationDidChangeNotification",
    ];
    for (NSString *name in names) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) {
            dispatch_async(helperQueue, ^{ scheduleEmit(); });
        }];
    }
    registerForNotifications(helperQueue);
    dispatch_async(helperQueue, ^{ scheduleEmit(); });
    [NSThread detachNewThreadWithBlock:^{ readCommands(); }];
    [NSRunLoop.mainRunLoop run];
}
