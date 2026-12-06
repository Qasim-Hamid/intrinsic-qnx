/*
 * rtmalloc_preload: LD_PRELOAD diagnostic that reports heap allocations made by
 * real-time threads. Diagnostic only; it replaces nothing in the product.
 *
 * Why: the QNX port stubs ICON's malloc guard (malloc_guard_qnx.cc), so there is
 * otherwise no evidence whether the realtime loop allocates.
 *
 * A thread is "realtime" if it runs SCHED_FIFO/SCHED_RR at priority >=
 * RTMALLOC_MIN_PRIO (default 30), or its name starts with RTMALLOC_NAME_PREFIX.
 * Violations are recorded without allocating (fixed tables) and reported by call
 * site at exit, on SIGUSR1, and as one line each time the total reaches a power
 * of ten.
 *
 * Environment:
 *   RTMALLOC_MIN_PRIO      default 30
 *   RTMALLOC_NAME_PREFIX   optional thread name prefix that also counts as RT
 *   RTMALLOC_ARM_AFTER_MS  ignore allocations in the first N ms (default 0)
 *   RTMALLOC_REPORT        file to write the report to (default stderr)
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <sched.h>
#include <signal.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#ifdef __QNXNTO__
#include <backtrace.h>
#include <libunwind.h>
#else
#include <execinfo.h>
#endif

#define kFrames 12
#define kSites 128
#define kMaxName 32

typedef struct {
  uintptr_t frames[kFrames];
  int nframes;
  char op[16];
  char thread[kMaxName];
  atomic_ulong count;
  atomic_ulong bytes;
  double first_s;
  double last_s;
  atomic_int used;
} Site;

static Site g_sites[kSites];
static atomic_int g_nsites;
static atomic_ulong g_total;
static atomic_ulong g_stack_ok;     // allocations whose call stack was captured
static atomic_ulong g_stack_empty;  // allocations where stack capture returned nothing
static atomic_ulong g_dropped;  // new call sites that did not fit the table
static atomic_ulong g_checked;  // allocations seen on realtime threads
static int g_min_prio = 30;
static char g_prefix[kMaxName];
static double g_arm_after_s;
static struct timespec g_start;
static int g_report_fd = 2;
static atomic_int g_ready;  // set once the real functions are resolved

static void* (*real_malloc)(size_t);
static void (*real_free)(void*);
static void* (*real_calloc)(size_t, size_t);
static void* (*real_realloc)(void*, size_t);
static int (*real_posix_memalign)(void**, size_t, size_t);
static void* (*real_memalign)(size_t, size_t);
static void* (*real_aligned_alloc)(size_t, size_t);

static __thread int t_in_hook;
static __thread signed char t_is_rt = -1;  // -1 unknown
static __thread unsigned long t_calls;

/* Bootstrap arena for allocations made while dlsym resolves the real functions. */
static char g_boot[16384] __attribute__((aligned(16)));
static atomic_size_t g_boot_used;

static void* boot_alloc(size_t n) {
  n = (n + 15) & ~(size_t)15;
  size_t at = atomic_fetch_add(&g_boot_used, n);
  if (at + n > sizeof g_boot) return NULL;
  return g_boot + at;
}
static int in_boot(void* p) {
  return (char*)p >= g_boot && (char*)p < g_boot + sizeof g_boot;
}

static double now_s(void) {
  struct timespec t;
  clock_gettime(CLOCK_MONOTONIC, &t);
  return (double)(t.tv_sec - g_start.tv_sec) +
         (double)(t.tv_nsec - g_start.tv_nsec) * 1e-9;
}

static void resolve(void) {
  if (atomic_load(&g_ready)) return;
  static atomic_flag busy = ATOMIC_FLAG_INIT;
  if (atomic_flag_test_and_set(&busy)) return;
  real_malloc = (void* (*)(size_t))dlsym(RTLD_NEXT, "malloc");
  real_free = (void (*)(void*))dlsym(RTLD_NEXT, "free");
  real_calloc = (void* (*)(size_t, size_t))dlsym(RTLD_NEXT, "calloc");
  real_realloc = (void* (*)(void*, size_t))dlsym(RTLD_NEXT, "realloc");
  real_posix_memalign =
      (int (*)(void**, size_t, size_t))dlsym(RTLD_NEXT, "posix_memalign");
  real_memalign = (void* (*)(size_t, size_t))dlsym(RTLD_NEXT, "memalign");
  real_aligned_alloc =
      (void* (*)(size_t, size_t))dlsym(RTLD_NEXT, "aligned_alloc");
  atomic_store(&g_ready, 1);
}

static int thread_is_rt(char* name_out) {
  char name[kMaxName] = "";
  pthread_getname_np(pthread_self(), name, sizeof name);
  if (name_out) memcpy(name_out, name, kMaxName);
  int policy = 0;
  struct sched_param sp;
  if (pthread_getschedparam(pthread_self(), &policy, &sp) == 0 &&
      (policy == SCHED_FIFO || policy == SCHED_RR) && sp.sched_priority >= g_min_prio)
    return 1;
  if (g_prefix[0] && strncmp(name, g_prefix, strlen(g_prefix)) == 0) return 1;
  return 0;
}

static void say(const char* s) {
  size_t n = strlen(s);
  ssize_t r = write(g_report_fd, s, n);
  (void)r;
}

static void record(const char* op, size_t size) {
  if (now_s() < g_arm_after_s) return;
  atomic_fetch_add(&g_checked, 1);
  uintptr_t frames[kFrames + 2];
  int n = 0;
#ifdef __QNXNTO__
  // libunwind first; libbacktrace as a fallback (btl_get_backtrace is not exported by the SDK).
  n = unw_backtrace((void**)frames, kFrames + 2);
  if (n <= 0) {
    n = 0;
    bt_accessor_t acc;
    if (bt_init_accessor(&acc, BT_SELF) == 0) {
      n = bt_get_backtrace(&acc, (bt_addr_t*)frames, kFrames + 2);
      bt_release_accessor(&acc);
    }
  }
#else
  n = backtrace((void**)frames, kFrames + 2);
#endif
  if (n > 0) atomic_fetch_add(&g_stack_ok, 1); else atomic_fetch_add(&g_stack_empty, 1);
  int skip = n > 2 ? 2 : 0;  // drop this function and the hook
  int use = n - skip;
  if (use > kFrames) use = kFrames;
  if (use < 0) use = 0;
  uintptr_t* f = frames + skip;

  char tname[kMaxName] = "";
  pthread_getname_np(pthread_self(), tname, sizeof tname);

  int total = atomic_load(&g_nsites);
  Site* site = NULL;
  for (int i = 0; i < total; ++i) {
    Site* s = &g_sites[i];
    if (!atomic_load(&s->used)) continue;
    int m = use < 6 ? use : 6;
    if (s->nframes >= m && memcmp(s->frames, f, m * sizeof(uintptr_t)) == 0 &&
        strcmp(s->op, op) == 0) {
      site = s;
      break;
    }
  }
  if (!site) {
    int idx = atomic_fetch_add(&g_nsites, 1);
    if (idx >= kSites) {
      atomic_fetch_sub(&g_nsites, 1);
      atomic_fetch_add(&g_dropped, 1);
    } else {
      site = &g_sites[idx];
      memcpy(site->frames, f, use * sizeof(uintptr_t));
      site->nframes = use;
      strncpy(site->op, op, sizeof site->op - 1);
      strncpy(site->thread, tname, sizeof site->thread - 1);
      site->first_s = now_s();
      atomic_store(&site->used, 1);
    }
  }
  if (site) {
    atomic_fetch_add(&site->count, 1);
    atomic_fetch_add(&site->bytes, size);
    site->last_s = now_s();
  }
  unsigned long t = atomic_fetch_add(&g_total, 1) + 1;
  if (t == 1 || t == 10 || t == 100 || t == 1000 || t == 10000 || t == 100000) {
    char line[96];
    int len = snprintf(line, sizeof line,
                       "rtmalloc: %lu realtime allocations so far (thread '%s')\n", t,
                       tname);
    if (len > 0) {
      ssize_t r = write(g_report_fd, line, (size_t)len);
      (void)r;
    }
  }
}

static void check(const char* op, size_t size) {
  if (t_in_hook || !atomic_load(&g_ready)) return;
  t_in_hook = 1;
  /* A thread may be switched to a realtime priority by its creator after it has
   * started allocating, so a "not realtime" verdict is re-checked at calls 1, 2,
   * 4, 8 ... and then every 1024 calls. A "realtime" verdict is kept. */
  if (t_is_rt <= 0) {
    unsigned long c = ++t_calls;
    if (t_is_rt < 0 || (c & (c - 1)) == 0 || (c & 1023) == 0)
      t_is_rt = (signed char)thread_is_rt(NULL);
  }
  if (t_is_rt > 0) record(op, size);
  t_in_hook = 0;
}

void* malloc(size_t n) {
  if (!atomic_load(&g_ready)) {
    if (!real_malloc) resolve();
    if (!atomic_load(&g_ready)) return boot_alloc(n);
  }
  check("malloc", n);
  return real_malloc(n);
}

void free(void* p) {
  if (!p || in_boot(p)) return;
  if (!real_free) resolve();
  if (real_free) real_free(p);
}

void* calloc(size_t a, size_t b) {
  if (!atomic_load(&g_ready)) {
    resolve();
    if (!atomic_load(&g_ready)) {
      void* p = boot_alloc(a * b);
      if (p) memset(p, 0, a * b);
      return p;
    }
  }
  check("calloc", a * b);
  return real_calloc(a, b);
}

void* realloc(void* p, size_t n) {
  if (!atomic_load(&g_ready)) resolve();
  if (in_boot(p)) {
    void* q = malloc(n);
    if (q && p) memcpy(q, p, n < 64 ? n : 64);
    return q;
  }
  check("realloc", n);
  return real_realloc(p, n);
}

int posix_memalign(void** out, size_t al, size_t n) {
  if (!atomic_load(&g_ready)) resolve();
  check("posix_memalign", n);
  return real_posix_memalign(out, al, n);
}

void* memalign(size_t al, size_t n) {
  if (!atomic_load(&g_ready)) resolve();
  check("memalign", n);
  return real_memalign ? real_memalign(al, n) : NULL;
}

void* aligned_alloc(size_t al, size_t n) {
  if (!atomic_load(&g_ready)) resolve();
  check("aligned_alloc", n);
  return real_aligned_alloc ? real_aligned_alloc(al, n) : NULL;
}

static void report(void) {
  t_in_hook = 1;  // do not count the report's own allocations
  char buf[512];
  int n = snprintf(buf, sizeof buf,
                   "\n==== rtmalloc report: %lu realtime allocations at %d call sites "
                   "(%lu checked, %lu sites dropped, min prio %d, stacks captured %lu, empty %lu) ====\n",
                   atomic_load(&g_total), atomic_load(&g_nsites),
                   atomic_load(&g_checked), atomic_load(&g_dropped), g_min_prio,
                   atomic_load(&g_stack_ok), atomic_load(&g_stack_empty));
  say(buf);
  (void)n;
  int total = atomic_load(&g_nsites);
  if (total > kSites) total = kSites;
  for (int i = 0; i < total; ++i) {
    Site* s = &g_sites[i];
    if (!atomic_load(&s->used)) continue;
    snprintf(buf, sizeof buf,
             "site %d: %s x%lu (%lu bytes) thread '%s' first %.3fs last %.3fs\n", i,
             s->op, atomic_load(&s->count), atomic_load(&s->bytes), s->thread,
             s->first_s, s->last_s);
    say(buf);
    for (int k = 0; k < s->nframes; ++k) {
      Dl_info info;
      if (dladdr((void*)s->frames[k], &info) && info.dli_fname) {
        uintptr_t off = s->frames[k] - (uintptr_t)info.dli_fbase;
        snprintf(buf, sizeof buf, "  #%d 0x%lx %s+0x%lx %s\n", k,
                 (unsigned long)s->frames[k], info.dli_fname, (unsigned long)off,
                 info.dli_sname ? info.dli_sname : "");
      } else {
        snprintf(buf, sizeof buf, "  #%d 0x%lx\n", k, (unsigned long)s->frames[k]);
      }
      say(buf);
    }
  }
  say("==== end rtmalloc report ====\n");
}

static void on_usr1(int sig) {
  (void)sig;
  report();
}

__attribute__((constructor)) static void init(void) {
  clock_gettime(CLOCK_MONOTONIC, &g_start);
  const char* v;
  if ((v = getenv("RTMALLOC_MIN_PRIO"))) g_min_prio = atoi(v);
  if ((v = getenv("RTMALLOC_NAME_PREFIX"))) strncpy(g_prefix, v, kMaxName - 1);
  if ((v = getenv("RTMALLOC_ARM_AFTER_MS"))) g_arm_after_s = atof(v) / 1000.0;
  if ((v = getenv("RTMALLOC_REPORT"))) {
    int fd = open(v, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd >= 0) g_report_fd = fd;
  }
  resolve();
  signal(SIGUSR1, on_usr1);
}

__attribute__((destructor)) static void fini(void) { report(); }
