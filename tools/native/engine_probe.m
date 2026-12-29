#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <dlfcn.h>

#import "../../source/Sources/ArcNativeBridge/ArcCoreABI.h"

@interface ProbeApplication : NSApplication
@property(nonatomic) BOOL handlingSendEvent;
@end
@implementation ProbeApplication
- (BOOL)isHandlingSendEvent { return _handlingSendEvent; }
- (void)sendEvent:(NSEvent *)event { BOOL prior=_handlingSendEvent;_handlingSendEvent=YES;[super sendEvent:event];_handlingSendEvent=prior; }
@end

static id core, context, browser, contents;
static NSWindow *window;
static NSString *reportFile;
static NSString *profileRoot;
static NSDictionary *completedReport;
static int completedStatus=1;
static void updateCompletedReport(NSDictionary *extra) {
    if(!completedReport) return;
    NSMutableDictionary *report=[completedReport mutableCopy];[report addEntriesFromDictionary:extra];completedReport=report;
    NSData *data=[NSJSONSerialization dataWithJSONObject:report options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:NULL];
    [data writeToFile:reportFile atomically:YES];
}
static void completeNativeTermination(BOOL allowed) {
    updateCompletedReport(@{@"nativeTerminationCallback":@(allowed)});
    if(!allowed) return;
    updateCompletedReport(@{@"nativeTerminationAccepted":@YES,@"forcedExit":@NO});
    // quitRunLoopOnTermination is enabled; ArcCore completes cleanup and returns from run.

}
@interface ProbeTerminationDelegate : NSObject<NSApplicationDelegate>
@end
@implementation ProbeTerminationDelegate
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    NSUInteger reply=[core tryToTerminate:^(BOOL allowed){
        completeNativeTermination(allowed);
    }];
    updateCompletedReport(@{@"nativeTerminationReply":@(reply)});
    return (NSApplicationTerminateReply)reply;
}
- (void)applicationWillTerminate:(NSNotification *)notification {
    updateCompletedReport(@{@"nativeHostTerminationObserved":@YES,@"forcedExit":@NO});
}
@end
static ProbeTerminationDelegate *terminationDelegate;
@interface ProbeContentsObserver : NSObject
@property(nonatomic,strong) NSMutableDictionary *changes;
@end
@implementation ProbeContentsObserver
- (instancetype)init { if((self=[super init]))_changes=[NSMutableDictionary dictionary];return self; }
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    _changes[keyPath]=@([_changes[keyPath] unsignedIntegerValue]+1);
}
@end
static ProbeContentsObserver *contentsObserver;
static void finish(NSDictionary *result, int status) {
    if(completedReport) return;
    NSMutableDictionary *report=[result mutableCopy];
    BOOL isolated=[[NSFileManager defaultManager] fileExistsAtPath:[profileRoot stringByAppendingPathComponent:@"Default/Preferences"]] || [[NSFileManager defaultManager] fileExistsAtPath:[profileRoot stringByAppendingPathComponent:@"User Data/Default/Preferences"]];
    report[@"temporaryProfileFilesPresent"]=@(isolated);
    report[@"contextIncognito"]=[[context valueForKey:@"id"] valueForKey:@"isIncognito"]?:@NO;
    report[@"contextDirectory"]=[[context valueForKey:@"id"] valueForKey:@"directoryBasename"]?:@"";
    report[@"temporaryProfileEntries"]=[[NSFileManager defaultManager] contentsOfDirectoryAtPath:profileRoot error:NULL]?:@[];
    NSData *data=[NSJSONSerialization dataWithJSONObject:report options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:NULL];
    [data writeToFile:reportFile atomically:YES];
    fprintf(stderr,"PROBE_FINISHED %d\n",status);
    fflush(stderr);
    completedReport=report;completedStatus=status;
    [browser saveCookiesToDisk];
    if([NSProcessInfo.processInfo.environment[@"ARC_NATIVE_TRY_CLEAN_SHUTDOWN"] isEqualToString:@"1"]) {
        // Use ArcCore's native termination contract; do not interrupt Chrome's cleanup.
        dispatch_async(dispatch_get_main_queue(),^{
            NSApplicationTerminateReply reply=[terminationDelegate applicationShouldTerminate:NSApp];
            if(reply == NSTerminateNow) completeNativeTermination(YES);
        });
    } else { [core quit]; }
    int grace=[NSProcessInfo.processInfo.environment[@"ARC_NATIVE_TRY_CLEAN_SHUTDOWN"] isEqualToString:@"1"]?10:2;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,grace*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        NSMutableDictionary *final=[completedReport mutableCopy];
        final[@"nativeRunLoopReturned"]=@NO;
        final[@"forcedExit"]=@YES;
        final[@"temporaryProfileFilesPresent"]=@([[NSFileManager defaultManager] fileExistsAtPath:[profileRoot stringByAppendingPathComponent:@"User Data/Default/Preferences"]]);
        NSData *data=[NSJSONSerialization dataWithJSONObject:final options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:NULL];[data writeToFile:reportFile atomically:YES];
        exit(completedStatus);
    });
}

int main(int argc,const char **argv) {
    @autoreleasepool {
        if(argc<4) { fprintf(stderr,"engine_probe profile-directory fixture-url report-file\n");return 2; }
        NSString *profile=@(argv[1]),*url=@(argv[2]);profileRoot=profile;reportFile=@(argv[3]);
        NSString *independentRoot=[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/ArcReplica/Chromium"];
        BOOL temporary=[profile hasPrefix:NSTemporaryDirectory()];
        if(!temporary && ![[profile stringByStandardizingPath] isEqualToString:[independentRoot stringByStandardizingPath]]) { fprintf(stderr,"Only disposable or ArcReplica independent Profiles are permitted\n");return 2; }
        NSString *framework=NSProcessInfo.processInfo.environment[@"ARC_CORE_FRAMEWORK"]?:@"/Applications/Arc.app/Contents/Frameworks/ArcCore.framework/ArcCore";
        if(!dlopen(framework.UTF8String,RTLD_NOW|RTLD_GLOBAL)) { fprintf(stderr,"%s\n",dlerror());return 1; }
        Protocol *p=NSProtocolFromString(@"CrAppProtocol");if(p)class_addProtocol([ProbeApplication class],p);
        p=NSProtocolFromString(@"CrAppControlProtocol");if(p)class_addProtocol([ProbeApplication class],p);
        [ProbeApplication sharedApplication];[NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        if([NSProcessInfo.processInfo.environment[@"ARC_NATIVE_TRY_CLEAN_SHUTDOWN"] isEqualToString:@"1"]) {
            terminationDelegate=[ProbeTerminationDelegate new];
        }
        window=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,620,180) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
        window.releasedWhenClosed=NO;window.title=@"Arc Native Probe · 隔离验证";
        NSTextField *notice=[NSTextField wrappingLabelWithString:@"正在用临时 Profile 验证原 ArcCore。\n如 macOS 请求钥匙串授权，请在系统对话框内操作；不要在聊天中提供密码。\n这个验证不会打开真实 Arc Profile。"];
        notice.frame=NSMakeRect(24,28,572,120);[window.contentView addSubview:notice];[window center];[window makeKeyAndOrderFront:nil];[window displayIfNeeded];[NSApp activateIgnoringOtherApps:YES];
        NSString *frameworkDirectory=[framework stringByDeletingLastPathComponent];
        NSMutableArray *arguments=[@[@(argv[0]),[@"--framework-dir-path=" stringByAppendingString:frameworkDirectory],[@"--main-bundle-path=" stringByAppendingString:NSBundle.mainBundle.bundlePath],@"--no-first-run",@"--disable-background-networking",@"--disable-component-update",@"--no-default-browser-check"] mutableCopy];
        if([NSProcessInfo.processInfo.environment[@"ARC_NATIVE_TEST_KEYCHAIN"] isEqualToString:@"1"]) {
            if(![profile hasPrefix:NSTemporaryDirectory()]) { fprintf(stderr,"Test keychain requires a disposable temporary Profile\n");return 2; }
            [arguments addObject:@"--use-mock-keychain"];
        }
        id configuration=[[NSClassFromString(@"ArcBrowserApplicationConfiguration") alloc] init:(int)arguments.count argv:arguments profilePath:profile applicationID:0 isProduction:!temporary sessionRestorationPolicy:0 shouldLoadAllProfilesAtStartup:NO quitRunLoopOnTermination:YES userDefaultsSuiteName:@"local.arcreplica.native-probe"];
        if(![[configuration valueForKey:@"profilePath"] isEqualToString:profile]) { fprintf(stderr,"Native SDK did not accept the temporary Profile path\n");return 2; }
        core=[[NSClassFromString(@"ArcBrowserApplication") alloc] init:nil];
        fprintf(stderr,"CORE_CREATED\n");fflush(stderr);
        NSInteger status=[core initialize:configuration];
        fprintf(stderr,"CORE_INITIALIZED %ld\n",(long)status);fflush(stderr);
        if(status != 0) { finish(@{@"stage":@"initialize",@"status":@(status)},1); }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{
            [core loadBrowserContext:@"Default" type:0 completion:^{
                context=[core getBrowserContext:@"Default" type:0];
                fprintf(stderr,"CONTEXT %s\n",context?object_getClassName(context):"nil");fflush(stderr);
                if(!context) { finish(@{@"stage":@"context",@"passed":@NO},1);return; }
                [window orderOut:nil];
                window=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,900,640) styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable|NSWindowStyleMaskResizable backing:NSBackingStoreBuffered defer:NO];
                window.releasedWhenClosed=NO;window.title=@"ArcCore isolated runtime probe";
                browser=[core createBrowser:context withDelegate:nil forWindow:@"native-probe-window"];
                [browser setWindow:window];
                id options=[NSClassFromString(@"ArcWebContentsConfiguration") new];[options setValue:@YES forKey:@"foreground"];
                contents=[browser createWebContents:options];
                contentsObserver=[ProbeContentsObserver new];
                for(NSString *key in @[@"title",@"url",@"isLoading",@"canGoBack",@"canGoForward",@"loadProgress"]) {
                    [contents addObserver:contentsObserver forKeyPath:key options:NSKeyValueObservingOptionNew context:NULL];
                }
                NSView *view=[contents createPaneHostView];view.frame=((NSView *)window.contentView).bounds;view.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
                [window.contentView addSubview:view];[contents attachToPaneHostView:view];[contents bootstrapRendering];
                [window center];[window makeKeyAndOrderFront:nil];[NSApp activateIgnoringOtherApps:YES];
                [[contents navigationController] load:[NSURL URLWithString:url] initiatorOrigin:nil];
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,5*NSEC_PER_SEC),dispatch_get_main_queue(),^{
                    NSString *title=[contents valueForKey:@"title"]?:@"";
                    BOOL expected=[title isEqualToString:@"ArcCore Native Fixture"];
                    [context getAllCookies:^(id cookies){
                        BOOL seeded=NO;NSUInteger originalCookieCount=0,nonemptyValues=0;
                        if([cookies isKindOfClass:[NSArray class]]) for(id cookie in cookies) {
                            if([[cookie valueForKey:@"name"] isEqualToString:@"arc_replica_native_fixture"]) seeded=YES;
                            else {
                                originalCookieCount++;
                                if([cookie respondsToSelector:NSSelectorFromString(@"value")]) {
                                    id value=[cookie valueForKey:@"value"];
                                    if([value respondsToSelector:@selector(length)] && [value length]>0)nonemptyValues++;
                                }
                            }
                        }
                        finish(@{@"stage":@"render",@"title":expected?title:@"<unexpected title redacted>",@"viewMounted":@(view.window==window),@"fixtureTitleMatched":@(expected),@"fixtureCookiePresent":@(seeded),@"nonFixtureCookieCount":@(originalCookieCount),@"nonFixtureCookiesWithValues":@(nonemptyValues),@"observedPropertyChanges":[contentsObserver.changes copy],@"version":[core valueForKey:@"version"]?:@""},expected && seeded ? 0 : 1);
                    }];
                });
            }];
        });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,20*NSEC_PER_SEC),dispatch_get_main_queue(),^{finish(@{@"stage":@"timeout",@"passed":@NO},1);});
        NSInteger code=((NSInteger(*)(id,SEL))objc_msgSend)(core,sel_registerName("run"));
        if(completedReport) {
            NSMutableDictionary *final=[completedReport mutableCopy];
            final[@"nativeRunLoopReturned"]=@YES;
            final[@"forcedExit"]=@NO;
            final[@"nativeRunLoopExitCode"]=@(code);
            NSData *data=[NSJSONSerialization dataWithJSONObject:final options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:NULL];
            [data writeToFile:reportFile atomically:YES];
        }
        return completedReport ? completedStatus : (int)code;
    }
}
