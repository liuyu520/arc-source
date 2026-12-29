#import "ArcNativeBridge.h"
#import "ArcCoreABI.h"
#import <objc/runtime.h>
#include <dlfcn.h>

static NSError *ARFailure(NSInteger code, NSString *message) {
    return [NSError errorWithDomain:@"ArcReplica.Native" code:code userInfo:@{NSLocalizedDescriptionKey:message}];
}
static BOOL ARDirectoryNameValid(NSString *name) {
    return name.length && ![name isEqualToString:@"."] && ![name isEqualToString:@".."]
        && [name isEqualToString:name.lastPathComponent] && ![name containsString:@"/"];
}

@interface ARBrowserApplication ()
@property(nonatomic) BOOL handlingSendEvent;
@end
@implementation ARBrowserApplication
- (BOOL)isHandlingSendEvent { return _handlingSendEvent; }
- (void)sendEvent:(NSEvent *)event { BOOL previous=_handlingSendEvent;_handlingSendEvent=YES;[super sendEvent:event];_handlingSendEvent=previous; }
- (void)terminate:(id)sender {
    if(_nativeTerminationHandler) { _nativeTerminationHandler(); return; }
    [super terminate:sender];
}
@end

ARBrowserApplication *ARCreateBrowserApplication(void) {
    id app=[ARBrowserApplication sharedApplication];
    return [app isKindOfClass:ARBrowserApplication.class]?app:nil;
}

@interface ARNativePage ()
@property(nonatomic,strong) NSObject<ARNativeContentsABI> *contents;
@property(nonatomic,strong) NSView *view;
@property(nonatomic) BOOL closed;
- (instancetype)initWithContents:(id)contents hostView:(NSView *)host;
@end
@implementation ARNativePage
- (instancetype)initWithContents:(id)contents hostView:(NSView *)host {
    if((self=[super init])) {
        _contents=contents;_view=[contents createPaneHostView];
        _view.frame=host.bounds;_view.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
        [host addSubview:_view];[contents attachToPaneHostView:_view];[contents bootstrapRendering];
        for(NSString *key in @[@"title",@"url",@"isLoading",@"canGoBack",@"canGoForward",@"loadProgress"])
            [contents addObserver:self forKeyPath:key options:NSKeyValueObservingOptionNew context:NULL];
    }
    return self;
}
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if(_closed) return;
    if([NSThread isMainThread]) { if(_stateChanged)_stateChanged(); }
    else { __weak ARNativePage *weakSelf=self;dispatch_async(dispatch_get_main_queue(),^{ if(weakSelf.stateChanged)weakSelf.stateChanged(); }); }
}
- (NSURL *)url {
    id value=[_contents valueForKey:@"url"];
    if([value isKindOfClass:NSURL.class])return value;
    if([value isKindOfClass:NSString.class])return [NSURL URLWithString:value];
    return nil;
}
- (NSString *)title { return [_contents valueForKey:@"title"]?:@""; }
- (BOOL)loading { return [[_contents valueForKey:@"isLoading"] boolValue]; }
- (BOOL)canGoBack { return [[_contents valueForKey:@"canGoBack"] boolValue]; }
- (BOOL)canGoForward { return [[_contents valueForKey:@"canGoForward"] boolValue]; }
- (double)progress { return [[_contents valueForKey:@"loadProgress"] doubleValue]; }
- (double)zoom { return _closed?1:[_contents zoomFactor]; }
- (void)setZoom:(double)value { if(!_closed)[_contents setZoomFactor:(float)value]; }
- (void)loadURL:(NSURL *)url { if(!_closed)[[_contents navigationController] load:url initiatorOrigin:nil]; }
- (void)goBack { if(!_closed)[[_contents navigationController] goBack]; }
- (void)goForward { if(!_closed)[[_contents navigationController] goForward]; }
- (void)reload { if(!_closed)[[_contents navigationController] reload]; }
- (void)stopLoading { if(!_closed)[_contents stop]; }
- (void)beginPrinting { if(!_closed)[_contents basicPrint]; }
- (void)close {
    if(_closed)return;_closed=YES;_stateChanged=nil;
    for(NSString *key in @[@"title",@"url",@"isLoading",@"canGoBack",@"canGoForward",@"loadProgress"])
        [_contents removeObserver:self forKeyPath:key];
    [_view removeFromSuperview];[_contents close];_contents=nil;
}
@end

@interface ARNativeRuntime ()
@property(nonatomic,strong) NSObject<ARNativeApplicationABI> *core;
@property(nonatomic,strong) NSMutableDictionary<NSString *,id> *contexts;
@property(nonatomic,strong) NSMutableDictionary<NSString *,id> *browsers;
@property(nonatomic,strong) id windowObserver;
@property(nonatomic) BOOL terminationAccepted;
@property(nonatomic,copy) NSString *dataRoot;
@end
@implementation ARNativeRuntime
- (instancetype)initWithFrameworkPath:(NSString *)frameworkPath profileRoot:(NSString *)profileRoot mockKeychain:(BOOL)mock error:(NSError **)error {
    if(!(self=[super init]))return nil;
    NSString *canonical=[profileRoot stringByResolvingSymlinksInPath];
    NSString *temporary=[NSTemporaryDirectory() stringByResolvingSymlinksInPath];
    NSString *independent=[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/ArcReplica/Chromium"];
    NSString *original=[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Arc"];
    NSString *originalCanonical=[original stringByResolvingSymlinksInPath];
    NSString *originalData=[[original stringByAppendingPathComponent:@"User Data"] stringByResolvingSymlinksInPath];
    NSString *dataRoot=[[profileRoot stringByAppendingPathComponent:@"User Data"] stringByResolvingSymlinksInPath];
    BOOL disposable=[canonical hasPrefix:[temporary stringByAppendingString:@"/"]] || [canonical isEqualToString:temporary];
    BOOL privateCopy=[[profileRoot stringByStandardizingPath] isEqualToString:[independent stringByStandardizingPath]];
    if((!disposable&&!privateCopy) || (mock&&!disposable) || [canonical isEqualToString:originalCanonical]
        || [canonical hasPrefix:[originalCanonical stringByAppendingString:@"/"]]
        || [dataRoot isEqualToString:originalData] || [dataRoot hasPrefix:[originalData stringByAppendingString:@"/"]]) {
        if(error)*error=ARFailure(1,@"原生内核只接受独立副本或临时验证目录。");return nil;
    }
    NSString *directory=[frameworkPath stringByDeletingLastPathComponent];
    NSDictionary *info=[NSDictionary dictionaryWithContentsOfFile:[directory stringByAppendingPathComponent:@"Resources/Info.plist"]];
    if(![info[@"CFBundleShortVersionString"] isEqualToString:@"155.0.8059.40"]) {
        if(error)*error=ARFailure(2,@"此 ArcCore 版本尚未验证。");return nil;
    }
    if(!dlopen(frameworkPath.fileSystemRepresentation,RTLD_NOW|RTLD_GLOBAL)) {
        if(error)*error=ARFailure(3,@"无法载入本机 ArcCore。");return nil;
    }
    for(NSString *name in @[@"CrAppProtocol",@"CrAppControlProtocol"]) {
        Protocol *protocol=NSProtocolFromString(name);if(protocol)class_addProtocol(ARBrowserApplication.class,protocol);
    }
    _contexts=[NSMutableDictionary dictionary];_browsers=[NSMutableDictionary dictionary];
    _dataRoot=[dataRoot copy];
    NSMutableArray *arguments=[@[[NSBundle.mainBundle.executablePath copy],
        [@"--framework-dir-path=" stringByAppendingString:directory],
        [@"--main-bundle-path=" stringByAppendingString:NSBundle.mainBundle.bundlePath],
        @"--no-first-run",@"--disable-background-networking",@"--disable-component-update",@"--no-default-browser-check"] mutableCopy];
    if (mock) {
        [arguments addObject:@"--use-mock-keychain"];
        // The disposable UI host packages this loopback-only extension before signing its own bundle.
        if ([NSProcessInfo.processInfo.arguments containsObject:@"--check-navigation-extension"]) {
            NSString *fixture = [NSBundle.mainBundle pathForResource:@"NavigationFixture" ofType:nil];
            if (!fixture) {
                if (error) *error = ARFailure(9, @"临时测试包缺少导航扩展。");
                return nil;
            }
            [arguments addObject:[@"--load-extension=" stringByAppendingString:fixture]];
        }
    }
    @try {
        id configuration=[[NSClassFromString(@"ArcBrowserApplicationConfiguration") alloc] init:(int)arguments.count
            argv:arguments profilePath:profileRoot applicationID:0 isProduction:!disposable sessionRestorationPolicy:0
            shouldLoadAllProfilesAtStartup:NO quitRunLoopOnTermination:YES userDefaultsSuiteName:@"local.arcreplica.native-ui"];
        if(![[configuration valueForKey:@"profilePath"] isEqualToString:profileRoot]) {
            if(error)*error=ARFailure(4,@"原生内核未接受独立 Profile 路径。");return nil;
        }
        _core=[[NSClassFromString(@"ArcBrowserApplication") alloc] init:nil];
        NSInteger status=[_core initialize:configuration];
        if(status!=0) { if(error)*error=ARFailure(status,@"原生内核初始化失败。");return nil; }
    } @catch(NSException *exception) { if(error)*error=ARFailure(5,@"原生接口与当前宿主不兼容。");return nil; }
    __weak ARNativeRuntime *weakSelf=self;
    _windowObserver=[NSNotificationCenter.defaultCenter addObserverForName:NSWindowWillCloseNotification object:nil queue:nil usingBlock:^(NSNotification *note){
        NSString *suffix=[NSString stringWithFormat:@"|%ld",(long)[(NSWindow *)note.object windowNumber]];
        for(NSString *key in [weakSelf.browsers.allKeys copy]) if([key hasSuffix:suffix]) [weakSelf.browsers removeObjectForKey:key];
    }];
    return self;
}
- (NSString *)version { return [_core valueForKey:@"version"]?:@""; }
- (NSArray<NSString *> *)contextDirectories {
    NSMutableArray *values=[NSMutableArray array];
    for(id attributes in [_core availableBrowserContextAttributes]) {
        NSString *name=[attributes valueForKey:@"directoryBasename"];if(name)[values addObject:name];
    }
    return values;
}
- (NSInteger)run { return [_core run]; }
- (NSUInteger)requestTermination:(void (^)(BOOL))completion {
    return [_core tryToTerminate:^(BOOL allowed){
        self.terminationAccepted=allowed;
        // Leave ArcCore's callback stack before disposing views or requesting quit.
        dispatch_async(dispatch_get_main_queue(),^{ completion(allowed); });
    }];
}
- (void)loadDirectory:(NSString *)directory completion:(void (^)(BOOL))completion {
    if(!ARDirectoryNameValid(directory)) { completion(NO);return; }
    NSString *candidate=[[_dataRoot stringByAppendingPathComponent:directory] stringByResolvingSymlinksInPath];
    if(![candidate hasPrefix:[_dataRoot stringByAppendingString:@"/"]]) { completion(NO);return; }
    if(_contexts[directory]) { completion(YES);return; }
    __weak ARNativeRuntime *weakSelf=self;
    [_core loadBrowserContext:directory type:0 completion:^{
        id context=[weakSelf.core getBrowserContext:directory type:0];
        if(context)weakSelf.contexts[directory]=context;
        completion(context!=nil);
    }];
}
- (BOOL)createContextNamed:(NSString *)name completion:(void (^)(void))completion error:(NSError **)error {
    if(!ARDirectoryNameValid(name)) { if(error)*error=ARFailure(8,@"原生 Profile 名称不能包含目录跳转。");return NO; }
    return [_core createBrowserContext:name isHidden:NO type:0 completion:completion error:error];
}
- (ARNativePage *)makePageInDirectory:(NSString *)directory window:(NSWindow *)window hostView:(NSView *)hostView error:(NSError **)error {
    id context=_contexts[directory];
    if(!context) { if(error)*error=ARFailure(6,@"Profile 尚未载入。");return nil; }
    @try {
        NSString *key=[NSString stringWithFormat:@"%@|%ld",directory,(long)window.windowNumber];
        id browser=_browsers[key];
        if(!browser) {
            browser=[_core createBrowser:context withDelegate:nil forWindow:[@"arc-replica|" stringByAppendingString:key]];
            [browser setWindow:window];_browsers[key]=browser;
        }
        id options=[NSClassFromString(@"ArcWebContentsConfiguration") new];
        [options setValue:@YES forKey:@"foreground"];
        // Native UI is currently a loopback-only adapter test; unsupported downloads remain disabled.
        [options setValue:@YES forKey:@"disallowDownloads"];
        return [[ARNativePage alloc] initWithContents:[browser createWebContents:options] hostView:hostView];
    } @catch(NSException *exception) { if(error)*error=ARFailure(7,@"无法创建原生页面。");return nil; }
}
- (void)hasCookieNamed:(NSString *)name inDirectory:(NSString *)directory completion:(void (^)(BOOL))completion {
    id context=_contexts[directory];if(!context) { completion(NO);return; }
    [context getAllCookies:^(id cookies){
        BOOL found=NO;
        for(id cookie in cookies) if([[cookie valueForKey:@"name"] isEqualToString:name]) { found=YES;break; }
        completion(found);
    }];
}
- (void)dealloc { if(_windowObserver)[NSNotificationCenter.defaultCenter removeObserver:_windowObserver]; }
@end

static NSString *ARExceptionText(NSException *exception) {
    return [NSString stringWithFormat:@"%@: %@", exception.name ?: @"", exception.reason ?: @""];
}

/// PageWebView overrides these selectors. Messaging the instance would recurse.
static IMP ARWebKitIMP(SEL selector) {
    return method_getImplementation(class_getInstanceMethod(WKWebView.class, selector));
}

BOOL ARCallAsyncJavaScript(
    WKWebView *web, NSString *body, NSDictionary<NSString *, id> *arguments, WKContentWorld *world,
    void (^completion)(id result, NSError *error), NSString *__autoreleasing *failure
) {
    @try {
        [web callAsyncJavaScript:body arguments:arguments inFrame:nil inContentWorld:world completionHandler:completion];
        return YES;
    } @catch (NSException *exception) {
        if (failure) *failure = ARExceptionText(exception);
        return NO;
    }
}

BOOL AREvaluateJavaScript(
    WKWebView *web, NSString *script, void (^completion)(id result, NSError *error),
    NSString *__autoreleasing *failure
) {
    @try {
        SEL sel = @selector(evaluateJavaScript:completionHandler:);
        typedef void (*Fn)(id, SEL, NSString *, void (^)(id, NSError *));
        ((Fn)ARWebKitIMP(sel))(web, sel, script, completion);
        return YES;
    } @catch (NSException *exception) {
        if (failure) *failure = ARExceptionText(exception);
        return NO;
    }
}

// These calls can raise synchronously even though their completions are asynchronous.
BOOL ARWebSetAnimationsPaused(
    WKWebView *web, BOOL paused, void (^completion)(void), NSString *__autoreleasing *failure
) {
    SEL sel = NSSelectorFromString(paused ? @"_pauseAllAnimationsWithCompletionHandler:"
                                         : @"_playAllAnimationsWithCompletionHandler:");
    if (![web respondsToSelector:sel]) return NO;
    @try {
        typedef void (*Fn)(id, SEL, void (^)(void));
        ((Fn)[web methodForSelector:sel])(web, sel, completion);
        return YES;
    } @catch (NSException *exception) {
        if (failure) *failure = ARExceptionText(exception);
        return NO;
    }
}

BOOL ARWebSetMediaSuspended(WKWebView *web, BOOL suspended, NSString *__autoreleasing *failure) {
    @try {
        [web setAllMediaPlaybackSuspended:suspended completionHandler:nil];
        return YES;
    } @catch (NSException *exception) {
        if (failure) *failure = ARExceptionText(exception);
        return NO;
    }
}

WKNavigation *ARWebLoadRequest(WKWebView *web, NSURLRequest *request, NSString *__autoreleasing *failure) {
    @try {
        SEL sel = @selector(loadRequest:);
        typedef WKNavigation *(*Fn)(id, SEL, NSURLRequest *);
        return ((Fn)ARWebKitIMP(sel))(web, sel, request);
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); return nil; }
}

WKNavigation *ARWebLoadHTML(WKWebView *web, NSString *html, NSURL *baseURL, NSString *__autoreleasing *failure) {
    @try {
        SEL sel = @selector(loadHTMLString:baseURL:);
        typedef WKNavigation *(*Fn)(id, SEL, NSString *, NSURL *);
        return ((Fn)ARWebKitIMP(sel))(web, sel, html, baseURL);
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); return nil; }
}

WKNavigation *ARWebLoadFile(WKWebView *web, NSURL *url, NSURL *readAccessURL, NSString *__autoreleasing *failure) {
    @try {
        SEL sel = @selector(loadFileURL:allowingReadAccessToURL:);
        typedef WKNavigation *(*Fn)(id, SEL, NSURL *, NSURL *);
        return ((Fn)ARWebKitIMP(sel))(web, sel, url, readAccessURL);
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); return nil; }
}

WKNavigation *ARWebReload(WKWebView *web, BOOL fromOrigin, NSString *__autoreleasing *failure) {
    @try {
        SEL sel = fromOrigin ? @selector(reloadFromOrigin) : @selector(reload);
        typedef WKNavigation *(*Fn)(id, SEL);
        return ((Fn)ARWebKitIMP(sel))(web, sel);
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); return nil; }
}

WKNavigation *ARWebGo(WKWebView *web, BOOL forward, NSString *__autoreleasing *failure) {
    @try {
        SEL sel = forward ? @selector(goForward) : @selector(goBack);
        typedef WKNavigation *(*Fn)(id, SEL);
        return ((Fn)ARWebKitIMP(sel))(web, sel);
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); return nil; }
}

static void ARAddHistoryRow(NSMutableArray *rows, WKBackForwardListItem *item, NSString *place) {
    if (!item || !item.URL) return;
    NSString *url = item.URL.absoluteString;
    if (!url.length) return;
    [rows addObject:@{@"place": place, @"title": item.title ?: @"", @"url": url}];
}

NSArray<NSDictionary<NSString *, NSString *> *> *ARWebSessionHistory(WKWebView *web, NSString *__autoreleasing *failure) {
    @try {
        WKBackForwardList *list = web.backForwardList;
        NSMutableArray *rows = [NSMutableArray array];
        for (WKBackForwardListItem *item in list.backList) ARAddHistoryRow(rows, item, @"back");
        ARAddHistoryRow(rows, list.currentItem, @"current");
        for (WKBackForwardListItem *item in list.forwardList) ARAddHistoryRow(rows, item, @"forward");
        return rows;
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); return nil; }
}

WKNavigation *ARWebGoToSessionHistory(WKWebView *web, BOOL forward, NSInteger steps, NSString *__autoreleasing *failure) {
    @try {
        if (steps < 1) return nil;
        WKBackForwardList *list = web.backForwardList;
        NSArray<WKBackForwardListItem *> *items = forward ? list.forwardList : list.backList;
        if (steps > (NSInteger)items.count) return nil;
        NSUInteger index = forward ? (NSUInteger)(steps - 1) : items.count - (NSUInteger)steps;
        SEL sel = @selector(goToBackForwardListItem:);
        typedef WKNavigation *(*Fn)(id, SEL, WKBackForwardListItem *);
        return ((Fn)ARWebKitIMP(sel))(web, sel, items[index]);
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); return nil; }
}

void ARWebStop(WKWebView *web, NSString *__autoreleasing *failure) {
    @try {
        SEL sel = @selector(stopLoading);
        typedef void (*Fn)(id, SEL);
        ((Fn)ARWebKitIMP(sel))(web, sel);
    } @catch (NSException *exception) { if (failure) *failure = ARExceptionText(exception); }
}
