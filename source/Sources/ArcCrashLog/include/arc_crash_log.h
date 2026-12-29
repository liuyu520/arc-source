#ifndef ARC_CRASH_LOG_H
#define ARC_CRASH_LOG_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Copies the directory and identity, opens the session file, and arms fatal-signal handlers.
/// Returns 0 on success. A second call in the same process is ignored.
int arc_crash_log_install(
    const char *directory, const char *process_path, const char *version, const char *os_version);

/// Records one short breadcrumb. Safe from ordinary threads. Not for use in a signal handler.
void arc_crash_log_breadcrumb(const char *message);

/// Appends an uncaught-exception section to this process's crash file. Does not terminate.
int arc_crash_log_record_exception(const char *name, const char *reason, const char *stack);

/// Marks the session finished and removes it so the next launch does not treat it as a crash.
void arc_crash_log_mark_clean(void);

/// Installed by `arc_crash_log_install`. Exposed so the signal path and tests share one entry.
void arc_crash_log_install_exception_handler(void);

/// Runs work. Returns 0 when it returns normally. Returns 1 when an NSException was caught,
/// and writes "name: reason" into reason (truncated, always NUL-terminated when size > 0).
int arc_objc_catch(void (*work)(void *context), void *context, char *reason, size_t reason_size);

#ifdef __cplusplus
}
#endif

#endif
