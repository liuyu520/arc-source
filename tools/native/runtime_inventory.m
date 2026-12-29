#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>
#include <dlfcn.h>

int main(int argc, const char **argv) {
    @autoreleasepool {
        const char *file = argc > 1 ? argv[1] : "/Applications/Arc.app/Contents/Frameworks/ArcCore.framework/ArcCore";
        if (!dlopen(file, RTLD_NOW|RTLD_GLOBAL)) { fprintf(stderr,"%s\n",dlerror()); return 1; }
        NSArray *classes = @[@"ArcBrowserApplication",@"ArcBrowserApplicationConfiguration",@"ArcBrowserContext",@"ArcBrowserContextAttributes",@"ArcBrowser",@"ArcWebContents",@"ArcWebContentsConfiguration",@"ArcWebContentsNavigationController",@"WebContentsHostView"];
        NSMutableDictionary *result = [NSMutableDictionary dictionary];
        for (NSString *name in classes) {
            Class cls = NSClassFromString(name);
            if (!cls) continue;
            NSMutableArray *methods = [NSMutableArray array];
            for (int meta=0; meta<2; ++meta) {
                unsigned int count=0; Method *list=class_copyMethodList(meta?object_getClass(cls):cls,&count);
                for (unsigned int i=0;i<count;++i) [methods addObject:@{@"selector":NSStringFromSelector(method_getName(list[i])),@"type":@(method_getTypeEncoding(list[i])),@"classMethod":@(meta)}];
                free(list);
            }
            result[name]=@{@"superclass":NSStringFromClass(class_getSuperclass(cls))?:@"",@"methods":methods};
        }
        unsigned int count=0; Protocol *__unsafe_unretained *protocols=objc_copyProtocolList(&count);
        NSMutableDictionary *matches=[NSMutableDictionary dictionary];
        for(unsigned int i=0;i<count;++i) {
            NSString *name=@(protocol_getName(protocols[i]));
            if (![name hasPrefix:@"Arc"] && ![name hasPrefix:@"CrApp"] && ![name containsString:@"Browser"] && ![name containsString:@"WebContents"]) continue;
            NSMutableArray *methods=[NSMutableArray array];
            for(int required=0;required<2;required++) {
                unsigned int n=0;struct objc_method_description *list=protocol_copyMethodDescriptionList(protocols[i],required,YES,&n);
                for(unsigned int j=0;j<n;j++) [methods addObject:@{@"selector":NSStringFromSelector(list[j].name),@"type":@(list[j].types),@"required":@(required)}];
                free(list);
            }
            matches[name]=methods;
        }
        free(protocols); result[@"protocols"]=matches;
        NSData *data=[NSJSONSerialization dataWithJSONObject:result options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:NULL];
        fwrite(data.bytes,1,data.length,stdout);fputc('\n',stdout);
    }
    return 0;
}
