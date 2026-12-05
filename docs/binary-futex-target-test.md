# BinaryFutex Target Testing

## QNX POSIX implementation

**Status:** MANUALLY TESTED - PASSED (single-process tests)

The human developer ran the x86-64 QNX executable as `root` on the QNX 8.0.0 target. The five single-process tests passed:

```text
BinaryFutexTest.PostAndTryWait
BinaryFutexTest.WaitForPostedNotification
BinaryFutexTest.TimesOut
BinaryFutexTest.CloseWakesWaiter
BinaryFutexTest.ProcessSharedAttributesConstruct
```

Observed result:

```text
[==========] 5 tests from 1 test suite ran. (33 ms total)
[  PASSED  ] 5 tests.
```

## Cross-process test

**Status:** MANUALLY TESTED - FAILED

The cross-process test successfully started the domain-socket server, sent two descriptors, and received two valid descriptors in the child process. It then failed when the parent waited for the response futex:

```text
Value of: response.GetValue().WaitFor(absl::Seconds(2)).ok()
  Actual: false
Expected: true
```

The test output did not include the returned status code, so the exact failure (`timeout`, `closed`, or synchronization error) is not yet identified. The parent then destroyed the server and the mapped segments while the child was still active, producing warnings that segments were cleaned up while used.

The likely implementation issue is that QNX `pthread_mutex_t` and `pthread_cond_t` objects are initialized in a temporary `BinaryFutex` and then copied into the shared-memory payload by `AddSegment<T>`. POSIX synchronization objects should be initialized in their final shared-memory location rather than copied as object bytes. Linux's atomic futex state does not have this restriction, so the existing generic copy path worked there.

Next investigation should make the QNX process-shared synchronization object initialize in-place, or change the shared-memory construction path specifically for `BinaryFutex`. Do not classify cross-process QNX BinaryFutex as passing yet.
