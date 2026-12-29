// Experimental diagnostic for a disposable copy of the original Arc only.
// Logs image API names, never titles, URLs, preference values or file contents.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#include <fcntl.h>
#include <unistd.h>
#include <stdlib.h>

static int receipt = -1;
static NSUInteger eventCount = 0;

static void record(NSString *api, NSString *name) {
    if (receipt < 0 || !name) return;
    @synchronized (NSImage.class) {
        if (eventCount++ >= 2000) return;
        // File URLs may contain private names; only named assets/symbols are logged.
        NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"api": api, @"name": name}
                                                      options:0 error:nil];
        if (data) { write(receipt, data.bytes, data.length); write(receipt, "\n", 1); }
    }
}

static void replaceMethod(Class cls, SEL selector, IMP replacement, IMP *original) {
    Method method = class_getInstanceMethod(cls, selector);
    if (!method) return;
    *original = method_getImplementation(method);
    class_replaceMethod(cls, selector, replacement, method_getTypeEncoding(method));
}

static id (*imageNamedOriginal)(id, SEL, NSString *);
static id imageNamed(id self, SEL selector, NSString *name) {
    record(@"NSImage.imageNamed", name);
    return imageNamedOriginal(self, selector, name);
}

static id (*symbolOriginal)(id, SEL, NSString *, NSString *);
static id symbol(id self, SEL selector, NSString *name, NSString *description) {
    record(@"NSImage.systemSymbol", name);
    return symbolOriginal(self, selector, name, description);
}

static id (*bundleImageOriginal)(id, SEL, NSString *);
static id bundleImage(id self, SEL selector, NSString *name) {
    record(@"NSBundle.imageForResource", name);
    return bundleImageOriginal(self, selector, name);
}

__attribute__((constructor)) static void install(void) {
    @autoreleasepool {
        NSDictionary *environment = NSProcessInfo.processInfo.environment;
        NSString *root = environment[@"ARC_SPACE_ICON_LAB_ROOT"];
        NSString *executable = NSBundle.mainBundle.executablePath;
        // Refuse to attach to /Applications/Arc.app or any unrelated process.
        if (!root.length || ![executable hasPrefix:[root stringByAppendingString:@"/Arc Icon Lab.app/"]]) return;
        // The probe is loaded now; never inject it into Chromium or system children.
        unsetenv("DYLD_INSERT_LIBRARIES");
        NSString *path = [root stringByAppendingPathComponent:@"image-calls.jsonl"];
        receipt = open(path.fileSystemRepresentation, O_WRONLY | O_CREAT | O_APPEND | O_NOFOLLOW, 0600);
        if (receipt < 0) return;
        record(@"probe", @"attached");
        replaceMethod(object_getClass(NSImage.class), @selector(imageNamed:), (IMP)imageNamed, (IMP *)&imageNamedOriginal);
        replaceMethod(object_getClass(NSImage.class), @selector(imageWithSystemSymbolName:accessibilityDescription:),
                      (IMP)symbol, (IMP *)&symbolOriginal);
        replaceMethod(NSBundle.class, @selector(imageForResource:), (IMP)bundleImage, (IMP *)&bundleImageOriginal);
    }
}
