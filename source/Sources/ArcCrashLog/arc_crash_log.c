#include "arc_crash_log.h"

#include <errno.h>
#include <execinfo.h>
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

enum { kPathCap = 4096, kTextCap = 512, kSlots = 48, kSlotLen = 192, kSessionCap = 256 * 1024 };

static const int kFatalSignals[] = {SIGABRT, SIGSEGV, SIGBUS, SIGILL, SIGTRAP, SIGFPE, SIGPIPE};
static const int kFatalSignalCount = (int)(sizeof kFatalSignals / sizeof kFatalSignals[0]);

static char g_directory[kPathCap];
static char g_process[kPathCap];
static char g_version[kTextCap];
static char g_os[kTextCap];
static char g_started[64];
static char g_session_path[kPathCap];
static char g_crash_path[kPathCap];
static int g_pid;
static int g_ppid;
static int g_session_fd = -1;
static int g_session_bytes;
static pthread_mutex_t g_session_lock = PTHREAD_MUTEX_INITIALIZER;
static volatile sig_atomic_t g_installed;
static volatile sig_atomic_t g_handling;
static char g_crumbs[kSlots][kSlotLen];
static uint32_t g_crumb_seq[kSlots];
static uint32_t g_crumb_count;
static uint8_t g_alt_stack[64 * 1024];

static void write_all(int fd, const char *bytes, size_t length) {
    while (length > 0) {
        ssize_t wrote = write(fd, bytes, length);
        if (wrote < 0) {
            if (errno == EINTR) continue;
            return;
        }
        bytes += wrote;
        length -= (size_t)wrote;
    }
}

static void write_str(int fd, const char *text) {
    if (fd < 0 || text == NULL) return;
    write_all(fd, text, strlen(text));
}

static void format_u64(char *destination, size_t capacity, unsigned long long value) {
    char reversed[32];
    int count = 0;
    if (capacity == 0) return;
    if (value == 0) reversed[count++] = '0';
    while (value > 0 && count < (int)sizeof reversed) {
        reversed[count++] = (char)('0' + (value % 10));
        value /= 10;
    }
    size_t index = 0;
    while (count > 0 && index + 1 < capacity) destination[index++] = reversed[--count];
    destination[index] = '\0';
}

static void format_i64(char *destination, size_t capacity, long long value) {
    unsigned long long magnitude;
    size_t index = 0;
    if (capacity == 0) return;
    if (value < 0) {
        destination[index++] = '-';
        magnitude = (unsigned long long)(-(value + 1)) + 1;
    } else {
        magnitude = (unsigned long long)value;
    }
    char digits[32];
    format_u64(digits, sizeof digits, magnitude);
    for (size_t cursor = 0; digits[cursor] != '\0' && index + 1 < capacity; cursor++) {
        destination[index++] = digits[cursor];
    }
    destination[index] = '\0';
}

static void format_hex(char *destination, size_t capacity, unsigned long long value) {
    char reversed[16];
    int count = 0;
    size_t index = 0;
    if (capacity < 3) {
        if (capacity > 0) destination[0] = '\0';
        return;
    }
    destination[index++] = '0';
    destination[index++] = 'x';
    if (value == 0) reversed[count++] = '0';
    while (value > 0 && count < (int)sizeof reversed) {
        reversed[count++] = "0123456789abcdef"[value & 0xf];
        value >>= 4;
    }
    while (count > 0 && index + 1 < capacity) destination[index++] = reversed[--count];
    destination[index] = '\0';
}

static const char *signal_name(int number) {
    switch (number) {
    case SIGABRT: return "SIGABRT";
    case SIGSEGV: return "SIGSEGV";
    case SIGBUS: return "SIGBUS";
    case SIGILL: return "SIGILL";
    case SIGTRAP: return "SIGTRAP";
    case SIGFPE: return "SIGFPE";
    case SIGPIPE: return "SIGPIPE";
    default: return "SIGNAL";
    }
}

static void format_now(char *destination, size_t capacity) {
    time_t now = time(NULL);
    struct tm parts;
    if (gmtime_r(&now, &parts) == NULL) {
        snprintf(destination, capacity, "%lld", (long long)now);
        return;
    }
    snprintf(
        destination, capacity, "%04d-%02d-%02dT%02d:%02d:%02dZ", parts.tm_year + 1900, parts.tm_mon + 1,
        parts.tm_mday, parts.tm_hour, parts.tm_min, parts.tm_sec);
}

static int copy_text(char *destination, size_t capacity, const char *source) {
    if (source == NULL) source = "";
    size_t length = strnlen(source, capacity);
    if (length >= capacity) return -1;
    memcpy(destination, source, length);
    destination[length] = '\0';
    return 0;
}

static void publish_breadcrumb(const char *message) {
    uint32_t ticket = __atomic_fetch_add(&g_crumb_count, 1, __ATOMIC_RELAXED);
    uint32_t slot = ticket % kSlots;
    __atomic_store_n(&g_crumb_seq[slot], ticket * 2 + 1, __ATOMIC_RELAXED);
    size_t length = 0;
    for (size_t index = 0; message[index] != '\0' && length + 1 < kSlotLen; index++) {
        char character = message[index];
        if (character == '\n' || character == '\r') character = ' ';
        g_crumbs[slot][length++] = character;
    }
    g_crumbs[slot][length] = '\0';
    __atomic_store_n(&g_crumb_seq[slot], ticket * 2 + 2, __ATOMIC_RELEASE);
}

static void write_breadcrumbs(int fd) {
    uint32_t count = __atomic_load_n(&g_crumb_count, __ATOMIC_ACQUIRE);
    uint32_t start = count > kSlots ? count - kSlots : 0;
    for (uint32_t ticket = start; ticket < count; ticket++) {
        uint32_t slot = ticket % kSlots;
        uint32_t sequence = __atomic_load_n(&g_crumb_seq[slot], __ATOMIC_ACQUIRE);
        if (sequence != ticket * 2 + 2) continue;
        char local[kSlotLen];
        memcpy(local, g_crumbs[slot], kSlotLen);
        local[kSlotLen - 1] = '\0';
        if (__atomic_load_n(&g_crumb_seq[slot], __ATOMIC_ACQUIRE) != sequence) continue;
        write_str(fd, "breadcrumb ");
        write_str(fd, local);
        write_str(fd, "\n");
    }
}

static void copy_fd(int source, int destination) {
    char buffer[1024];
    ssize_t count = 0;
    size_t copied = 0;
    while (copied < 512 * 1024 && (count = read(source, buffer, sizeof buffer)) > 0) {
        write_all(destination, buffer, (size_t)count);
        copied += (size_t)count;
    }
}

static void crash_handler(int number, siginfo_t *info, void *context) {
    (void)context;
    if (g_handling) _exit(128 + number);
    g_handling = 1;
    int fd = open(g_crash_path, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC, 0600);
    if (fd >= 0) {
        char numeric[64];
        char when[64];
        format_u64(when, sizeof when, (unsigned long long)time(NULL));
        write_str(fd, "arc-replica-crash 1\n");
        write_str(fd, "pid ");
        format_u64(numeric, sizeof numeric, (unsigned long long)g_pid);
        write_str(fd, numeric);
        write_str(fd, "\nppid ");
        format_u64(numeric, sizeof numeric, (unsigned long long)g_ppid);
        write_str(fd, numeric);
        write_str(fd, "\npath ");
        write_str(fd, g_process);
        write_str(fd, "\nversion ");
        write_str(fd, g_version);
        write_str(fd, "\nos ");
        write_str(fd, g_os);
        write_str(fd, "\nstarted ");
        write_str(fd, g_started);
        write_str(fd, "\nsignal ");
        write_str(fd, signal_name(number));
        write_str(fd, "\nnumber ");
        format_u64(numeric, sizeof numeric, (unsigned long long)number);
        write_str(fd, numeric);
        write_str(fd, "\ncode ");
        format_i64(numeric, sizeof numeric, info != NULL ? (long long)info->si_code : 0);
        write_str(fd, numeric);
        write_str(fd, "\naddress ");
        format_hex(
            numeric, sizeof numeric,
            (unsigned long long)(uintptr_t)(info != NULL ? info->si_addr : NULL));
        write_str(fd, numeric);
        write_str(fd, "\nunix ");
        write_str(fd, when);
        write_str(
            fd,
            "\nnote signal was re-raised so DiagnosticReports can also record this process\n");
        write_str(fd, "--- breadcrumbs ---\n");
        write_breadcrumbs(fd);
        write_str(fd, "--- session ---\n");
        int session = open(g_session_path, O_RDONLY | O_CLOEXEC);
        if (session >= 0) {
            copy_fd(session, fd);
            close(session);
        }
        write_str(fd, "--- addresses ---\n");
        void *frames[96];
        int frame_count = backtrace(frames, (int)(sizeof frames / sizeof frames[0]));
        for (int index = 0; index < frame_count; index++) {
            format_hex(numeric, sizeof numeric, (unsigned long long)(uintptr_t)frames[index]);
            write_str(fd, numeric);
            write_str(fd, "\n");
        }
        write_str(fd, "--- symbols ---\n");
        if (frame_count > 0) backtrace_symbols_fd(frames, frame_count, fd);
        write_str(fd, "--- end ---\n");
        fsync(fd);
        close(fd);
    }
    signal(number, SIG_DFL);
    sigset_t blocked;
    sigemptyset(&blocked);
    sigaddset(&blocked, number);
    sigprocmask(SIG_UNBLOCK, &blocked, NULL);
    raise(number);
    _exit(128 + number);
}

static void install_signals(void) {
    stack_t stack;
    stack.ss_sp = g_alt_stack;
    stack.ss_size = sizeof g_alt_stack;
    stack.ss_flags = 0;
    sigaltstack(&stack, NULL);
    struct sigaction action;
    memset(&action, 0, sizeof action);
    action.sa_sigaction = crash_handler;
    sigemptyset(&action.sa_mask);
    for (int index = 0; index < kFatalSignalCount; index++) {
        sigaddset(&action.sa_mask, kFatalSignals[index]);
    }
    action.sa_flags = SA_SIGINFO | SA_ONSTACK;
    for (int index = 0; index < kFatalSignalCount; index++) {
        sigaction(kFatalSignals[index], &action, NULL);
    }
}

static void session_append(const char *text) {
    if (g_session_fd < 0 || text == NULL || g_session_bytes >= kSessionCap) return;
    size_t length = strlen(text);
    if (g_session_bytes + (int)length > kSessionCap) return;
    write_all(g_session_fd, text, length);
    g_session_bytes += (int)length;
}

int arc_crash_log_install(
    const char *directory, const char *process_path, const char *version, const char *os_version
) {
    if (__atomic_load_n(&g_installed, __ATOMIC_ACQUIRE)) return 0;
    if (directory == NULL || directory[0] != '/') return -1;
    if (copy_text(g_directory, 3000, directory) != 0) return -1;
    if (copy_text(g_process, sizeof g_process, process_path) != 0) return -1;
    if (copy_text(g_version, sizeof g_version, version) != 0) return -1;
    if (copy_text(g_os, sizeof g_os, os_version) != 0) return -1;
    g_pid = (int)getpid();
    g_ppid = (int)getppid();
    format_now(g_started, sizeof g_started);
    int session_length = snprintf(g_session_path, sizeof g_session_path, "%s/session-%d.log", g_directory, g_pid);
    int crash_length = snprintf(
        g_crash_path, sizeof g_crash_path, "%s/crash-%d-%lld.log", g_directory, g_pid, (long long)time(NULL));
    if (session_length < 0 || crash_length < 0 || (size_t)session_length >= sizeof g_session_path
        || (size_t)crash_length >= sizeof g_crash_path)
    {
        return -1;
    }
    int fd = open(g_session_path, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600);
    if (fd < 0) return -1;
    g_session_fd = fd;
    g_session_bytes = 0;
    char line[kPathCap + 64];
    snprintf(line, sizeof line, "arc-replica-session 1\npid %d\nppid %d\npath %s\nversion %s\nos %s\nstarted %s\n",
        g_pid, g_ppid, g_process, g_version, g_os, g_started);
    session_append(line);
    session_append(
        "note breadcrumbs record launch, quit, commands and navigation origins without paths or queries\n");
    __atomic_store_n(&g_installed, 1, __ATOMIC_RELEASE);
    install_signals();
    arc_crash_log_install_exception_handler();
    return 0;
}

void arc_crash_log_breadcrumb(const char *message) {
    if (!__atomic_load_n(&g_installed, __ATOMIC_ACQUIRE) || message == NULL || message[0] == '\0') return;
    char line[kSlotLen];
    size_t length = 0;
    for (size_t index = 0; message[index] != '\0' && length + 1 < sizeof line; index++) {
        char character = message[index];
        if (character == '\n' || character == '\r') character = ' ';
        line[length++] = character;
    }
    line[length] = '\0';
    if (length == 0) return;
    publish_breadcrumb(line);
    pthread_mutex_lock(&g_session_lock);
    session_append("breadcrumb ");
    session_append(line);
    session_append("\n");
    pthread_mutex_unlock(&g_session_lock);
}

int arc_crash_log_record_exception(const char *name, const char *reason, const char *stack) {
    if (!__atomic_load_n(&g_installed, __ATOMIC_ACQUIRE)) return -1;
    int fd = open(g_crash_path, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC, 0600);
    if (fd < 0) return -1;
    if (name == NULL) name = "";
    if (reason == NULL) reason = "";
    if (stack == NULL) stack = "";
    write_str(fd, "--- exception ---\nname ");
    write_all(fd, name, strnlen(name, 512));
    write_str(fd, "\nreason ");
    write_all(fd, reason, strnlen(reason, 2048));
    write_str(fd, "\nstack\n");
    write_all(fd, stack, strnlen(stack, 48 * 1024));
    write_str(fd, "\n--- end exception ---\n");
    fsync(fd);
    close(fd);
    return 0;
}

void arc_crash_log_mark_clean(void) {
    if (!__atomic_load_n(&g_installed, __ATOMIC_ACQUIRE)) return;
    pthread_mutex_lock(&g_session_lock);
    if (g_session_fd >= 0) {
        char line[80];
        char when[64];
        format_now(when, sizeof when);
        snprintf(line, sizeof line, "clean %s\n", when);
        session_append(line);
        fsync(g_session_fd);
        close(g_session_fd);
        g_session_fd = -1;
        unlink(g_session_path);
    }
    pthread_mutex_unlock(&g_session_lock);
}
