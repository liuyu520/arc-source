#import <Cocoa/Cocoa.h>

// Minimal declarations recovered and tested against the pinned local ArcCore.
// This private header is shared with the standalone probe, not exported to Swift clients.
@protocol ARNativeNavigationABI <NSObject>
- (id)load:(NSURL *)url initiatorOrigin:(NSURL *)origin;
- (id)goBack;
- (id)goForward;
- (id)reload;
@end
@protocol ARNativeApplicationABI <NSObject>
- (NSInteger)run;
@end
@protocol ARNativeContentsABI <NSObject>
- (void)stop;
@end
@interface NSObject (ArcReplicaNativeABI)
- (id)init:(id)delegate;
- (id)init:(int)argc argv:(NSArray *)argv profilePath:(NSString *)path applicationID:(NSUInteger)appID
    isProduction:(BOOL)production sessionRestorationPolicy:(NSUInteger)policy
    shouldLoadAllProfilesAtStartup:(BOOL)load quitRunLoopOnTermination:(BOOL)quit userDefaultsSuiteName:(NSString *)suite;
- (NSInteger)initialize:(id)configuration;
- (void)quit;
- (NSUInteger)tryToTerminate:(void(^)(BOOL))completion;
- (id)getBrowserContext:(NSString *)path type:(NSUInteger)type;
- (void)loadBrowserContext:(NSString *)path type:(NSUInteger)type completion:(void(^)(void))completion;
- (BOOL)createBrowserContext:(NSString *)name isHidden:(BOOL)hidden type:(NSUInteger)type completion:(void(^)(void))completion error:(NSError **)error;
- (id)availableBrowserContextAttributes;
- (id)createBrowser:(id)context withDelegate:(id)delegate forWindow:(NSString *)identifier;
- (void)setWindow:(NSWindow *)window;
- (id)createWebContents:(id)configuration;
- (NSView *)createPaneHostView;
- (void)attachToPaneHostView:(NSView *)view;
- (void)bootstrapRendering;
- (id<ARNativeNavigationABI>)navigationController;
- (void)basicPrint;
- (float)zoomFactor;
- (void)setZoomFactor:(float)factor;
- (void)getAllCookies:(void(^)(id))completion;
- (void)saveCookiesToDisk;
- (void)close;
@end
