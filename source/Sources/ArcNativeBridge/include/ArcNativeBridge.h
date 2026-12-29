#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

NS_ASSUME_NONNULL_BEGIN
NS_SWIFT_UI_ACTOR
@interface ARBrowserApplication : NSApplication
@property(nonatomic,copy,nullable) void (^nativeTerminationHandler)(void);
@end
FOUNDATION_EXPORT ARBrowserApplication * _Nullable ARCreateBrowserApplication(void);

NS_SWIFT_UI_ACTOR
@interface ARNativePage : NSObject
@property(nonatomic,copy,nullable) void (^stateChanged)(void);
@property(nonatomic,readonly) NSView *view;
@property(nonatomic,readonly,nullable) NSURL *url;
@property(nonatomic,readonly) NSString *title;
@property(nonatomic,readonly) BOOL loading;
@property(nonatomic,readonly) BOOL canGoBack;
@property(nonatomic,readonly) BOOL canGoForward;
@property(nonatomic,readonly) double progress;
@property(nonatomic) double zoom;
- (void)loadURL:(NSURL *)url;
- (void)goBack;
- (void)goForward;
- (void)reload;
- (void)stopLoading;
- (void)beginPrinting;
- (void)close;
@end

NS_SWIFT_UI_ACTOR
@interface ARNativeRuntime : NSObject
- (nullable instancetype)initWithFrameworkPath:(NSString *)frameworkPath profileRoot:(NSString *)profileRoot
    mockKeychain:(BOOL)mockKeychain error:(NSError **)error;
@property(nonatomic,readonly) NSString *version;
@property(nonatomic,readonly) BOOL terminationAccepted;
@property(nonatomic,readonly) NSArray<NSString *> *contextDirectories;
- (NSInteger)run;
- (NSUInteger)requestTermination:(void (^)(BOOL))completion;
- (void)loadDirectory:(NSString *)directory completion:(void (^)(BOOL))completion;
- (BOOL)createContextNamed:(NSString *)name completion:(void (^)(void))completion error:(NSError **)error;
- (nullable ARNativePage *)makePageInDirectory:(NSString *)directory window:(NSWindow *)window
    hostView:(NSView *)hostView error:(NSError **)error;
- (void)hasCookieNamed:(NSString *)name inDirectory:(NSString *)directory completion:(void (^)(BOOL))completion;
@end

/// WebKit raises NSException while a page is suspended. A Swift frame between @try and the
/// call aborts the process, so these wrappers stay in Objective-C. failure receives
/// "name: reason" when the call throws. A YES/non-null return means the call was accepted.
FOUNDATION_EXPORT BOOL ARCallAsyncJavaScript(
    WKWebView *web, NSString *body, NSDictionary<NSString *, id> *_Nullable arguments,
    WKContentWorld *world, void (^_Nullable completion)(id _Nullable result, NSError *_Nullable error),
    NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT BOOL AREvaluateJavaScript(
    WKWebView *web, NSString *script,
    void (^_Nullable completion)(id _Nullable result, NSError *_Nullable error),
    NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT BOOL ARWebSetAnimationsPaused(
    WKWebView *web, BOOL paused, void (^completion)(void), NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT BOOL ARWebSetMediaSuspended(
    WKWebView *web, BOOL suspended, NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT WKNavigation *_Nullable ARWebLoadRequest(
    WKWebView *web, NSURLRequest *request, NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT WKNavigation *_Nullable ARWebLoadHTML(
    WKWebView *web, NSString *html, NSURL *_Nullable baseURL,
    NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT WKNavigation *_Nullable ARWebLoadFile(
    WKWebView *web, NSURL *url, NSURL *readAccessURL,
    NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT WKNavigation *_Nullable ARWebReload(
    WKWebView *web, BOOL fromOrigin, NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT WKNavigation *_Nullable ARWebGo(
    WKWebView *web, BOOL forward, NSString *__autoreleasing _Nullable *_Nullable failure);
/// Chronological session history. Each row has `place` (`back`, `current`, `forward`), `title` and `url`.
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *_Nullable ARWebSessionHistory(
    WKWebView *web, NSString *__autoreleasing _Nullable *_Nullable failure);
/// `steps` is the distance from the current item. One is the nearest entry in that direction.
FOUNDATION_EXPORT WKNavigation *_Nullable ARWebGoToSessionHistory(
    WKWebView *web, BOOL forward, NSInteger steps, NSString *__autoreleasing _Nullable *_Nullable failure);
FOUNDATION_EXPORT void ARWebStop(WKWebView *web, NSString *__autoreleasing _Nullable *_Nullable failure);
NS_ASSUME_NONNULL_END
