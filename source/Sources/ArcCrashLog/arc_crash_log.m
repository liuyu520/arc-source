#import "arc_crash_log.h"

#import <Foundation/Foundation.h>
#import <string.h>

static NSUncaughtExceptionHandler *arc_previous_exception_handler;

static void arc_uncaught_exception(NSException *exception) {
    NSString *stack = [exception.callStackSymbols componentsJoinedByString:@"\n"] ?: @"";
    arc_crash_log_record_exception(
        exception.name.UTF8String ?: "", exception.reason.UTF8String ?: "", stack.UTF8String ?: "");
    NSUncaughtExceptionHandler *previous = arc_previous_exception_handler;
    if (previous != NULL && previous != arc_uncaught_exception) previous(exception);
}

int arc_objc_catch(void (*work)(void *context), void *context, char *reason, size_t reason_size) {
    if (reason_size > 0 && reason != NULL) reason[0] = '\0';
    if (work == NULL) return 1;
    @try {
        work(context);
        return 0;
    } @catch (NSException *exception) {
        if (reason != NULL && reason_size > 1) {
            NSString *text = [NSString stringWithFormat:@"%@: %@", exception.name ?: @"", exception.reason ?: @""];
            strncpy(reason, text.UTF8String ?: "", reason_size - 1);
            reason[reason_size - 1] = '\0';
        }
        return 1;
    }
}

void arc_crash_log_install_exception_handler(void) {
    NSUncaughtExceptionHandler *current = NSGetUncaughtExceptionHandler();
    if (current != arc_uncaught_exception) arc_previous_exception_handler = current;
    NSSetUncaughtExceptionHandler(&arc_uncaught_exception);
}
