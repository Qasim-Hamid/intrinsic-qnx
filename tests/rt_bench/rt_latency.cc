// Periodic wake-up latency, built from one source for Linux and QNX.
// A SCHED_FIFO thread pinned to one CPU sleeps to absolute deadlines, as a
// control loop does, and records how late it wakes.
#include <pthread.h>
#include <sched.h>
#include <sys/mman.h>
#include <sys/utsname.h>
#include <time.h>
#include <unistd.h>
#ifdef __QNXNTO__
#include <sys/neutrino.h>
#endif

#include <algorithm>
#include <atomic>
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>
#include <vector>

namespace {

std::atomic<bool> stop_load{false};

// Normal-priority load: memory traffic plus system calls.
void Load() {
  std::vector<char> a(4 << 20, 1), b(4 << 20, 2);
  while (!stop_load.load(std::memory_order_relaxed)) {
    std::memcpy(a.data(), b.data(), a.size());
    for (int i = 0; i < 200; ++i) {
      timespec t;
      clock_gettime(CLOCK_MONOTONIC, &t);
      sched_yield();
    }
  }
}

bool PinSelf(int cpu) {
#ifdef __QNXNTO__
  unsigned req[3] = {1u, 1u << cpu, 1u << cpu};  // size, runmask, inherit
  return ThreadCtl(_NTO_TCTL_RUNMASK_GET_AND_SET_INHERIT, req) != -1;
#else
  cpu_set_t set;
  CPU_ZERO(&set);
  CPU_SET(cpu, &set);
  return pthread_setaffinity_np(pthread_self(), sizeof(set), &set) == 0;
#endif
}

long long Ns(const timespec& t) { return t.tv_sec * 1000000000LL + t.tv_nsec; }

}  // namespace

int main(int argc, char** argv) {
  long period_us = 2000, seconds = 60;
  int cpu = 1, load = 0, priority = 45;
  long tick_us = 0, spin_us = 0;
  for (int i = 1; i + 1 < argc; i += 2) {
    const long v = std::atol(argv[i + 1]);
    if (!std::strcmp(argv[i], "--period_us")) period_us = v;
    else if (!std::strcmp(argv[i], "--seconds")) seconds = v;
    else if (!std::strcmp(argv[i], "--cpu")) cpu = v;
    else if (!std::strcmp(argv[i], "--load")) load = v;
    else if (!std::strcmp(argv[i], "--priority")) priority = v;
    else if (!std::strcmp(argv[i], "--tick_us")) tick_us = v;
    else if (!std::strcmp(argv[i], "--spin_us")) spin_us = v;
    else { std::fprintf(stderr, "unknown option %s\n", argv[i]); return 2; }
  }
  if (period_us <= 0 || seconds <= 0 || cpu < 0 || cpu > 31) return 2;

#if defined(__QNXNTO__)
  if (tick_us > 0) {
    _clockperiod np{};
    np.nsec = static_cast<uint32_t>(tick_us * 1000);
    np.fract = 0;
    std::printf("ClockPeriod(%ld us) = %d\n", tick_us,
                ClockPeriod(CLOCK_REALTIME, &np, nullptr, 0));
    _clockperiod cur{};
    ClockPeriod(CLOCK_REALTIME, nullptr, &cur, 0);
    std::printf("tick now %u ns\n", cur.nsec);
  }
#endif
  // Load threads start first, so they stay at normal priority on any CPU.
  std::vector<std::thread> workers;
  for (int i = 0; i < load; ++i) workers.emplace_back(Load);

  const long count = seconds * 1000000L / period_us;
  std::vector<long long> late(count, 0);
  const bool locked = mlockall(MCL_CURRENT | MCL_FUTURE) == 0;
  const bool pinned = PinSelf(cpu);
  sched_param p{};
  p.sched_priority = priority;
  const bool fifo = pthread_setschedparam(pthread_self(), SCHED_FIFO, &p) == 0;

  timespec next;
  clock_gettime(CLOCK_MONOTONIC, &next);
  long overruns = 0;
  for (long i = 0; i < count; ++i) {
    long long target = Ns(next) + period_us * 1000LL;
    next.tv_sec = target / 1000000000LL;
    next.tv_nsec = target % 1000000000LL;
    if (spin_us > 0) {  // Sleep until spin_us before the deadline, then spin.
      long long early = target - spin_us * 1000LL;
      timespec e{static_cast<time_t>(early / 1000000000LL),
                 static_cast<long>(early % 1000000000LL)};
      while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &e, nullptr) ==
             EINTR) {
      }
      timespec t;
      do {
        clock_gettime(CLOCK_MONOTONIC, &t);
      } while (Ns(t) < target);
    } else {
      while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &next, nullptr) ==
             EINTR) {
      }
    }
    timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    late[i] = Ns(now) - target;
    if (late[i] >= period_us * 1000LL) {  // Missed a whole period: resync.
      ++overruns;
      next = now;
    }
  }
  stop_load = true;
  sched_param normal{};
  normal.sched_priority = sched_get_priority_min(SCHED_FIFO);
  pthread_setschedparam(pthread_self(), SCHED_FIFO, &normal);
  for (auto& w : workers) w.join();

  std::sort(late.begin(), late.end());
  auto pct = [&](double q) {
    return late[static_cast<size_t>(q * (count - 1))] / 1000.0;
  };
  double sum = 0;
  for (long long v : late) sum += v;
  utsname u{};
  uname(&u);
  std::printf("system=%s %s %s cpus=%ld\n", u.sysname, u.release, u.version,
              sysconf(_SC_NPROCESSORS_ONLN));
  std::printf("fifo=%d pinned=%d mlock=%d cpu=%d priority=%d\n", fifo, pinned,
              locked, cpu, priority);
  std::printf("period_us=%ld samples=%ld load_threads=%d\n", period_us, count,
              load);
  std::printf(
      "late_us min=%.1f avg=%.1f p50=%.1f p99=%.1f p99.9=%.1f p99.99=%.1f "
      "max=%.1f\n",
      late.front() / 1000.0, sum / count / 1000.0, pct(0.5), pct(0.99),
      pct(0.999), pct(0.9999), late.back() / 1000.0);
  std::printf("missed_periods=%ld\n", overruns);
  return fifo && pinned ? 0 : 1;
}
