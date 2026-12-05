# Shared-Memory Target Testing

## SharedMemoryManager functional test

**Status:** MANUALLY TESTED - PASSED (root)

The human developer manually ran the x86-64 QNX executable as `root` on the QNX 8.0.0 target:

```text
shared_memory_manager_test
```

Observed result:

```text
[==========] Running 1 test from 1 test suite.
[----------] Global test environment set-up.
[----------] 1 test from SharedMemoryManagerTest
[ RUN      ] SharedMemoryManagerTest.CreatesMapsAndReadsSegment
[       OK ] SharedMemoryManagerTest.CreatesMapsAndReadsSegment (0 ms)
[----------] 1 test from SharedMemoryManagerTest (0 ms total)
[----------] Global test environment tear-down
[==========] 1 test from 1 test suite ran. (0 ms total)
[  PASSED  ] 1 test.
```

The same test previously failed as unprivileged `qnxuser` with:

```text
Unable to mlock shared memory segment "qnx_test_segment" with error: Operation not permitted.
```

Running as `root` passed, confirming that the current failure was caused by target privilege/configuration for `mlock`, not by the tested `shm_open`/mapping path. This result does not prove that `qnxuser` has sufficient privileges or that the page-locking requirement is configured for normal service execution.

The test covered same-process creation, mapping, payload readback, header access, type identification, and registered-name inspection. A later target run listed both tests and entered `TransfersDescriptorThroughDomainSocket`; descriptor transfer succeeded, but test teardown aborted in `DomainSocketServer::~DomainSocketServer()` because QNX returned `-1`/`ENOTCONN` for `shutdown(socket_fd_, SHUT_RDWR)` on the listening socket. The test therefore did not pass as a whole. The descriptor-transfer data path succeeded before the teardown failure. The destructor was subsequently changed to treat QNX `ENOTCONN` from `shutdown()` as benign. The rebuilt executable was then run successfully on the QNX target as `root`; both tests passed:

```text
[==========] 2 tests from 1 test suite ran. (4 ms total)
[  PASSED  ] 2 tests.
```

The descriptor-transfer test sent one descriptor and the client received one valid descriptor. The socket accept thread reported the expected connection-abort message during shutdown, but the test completed successfully.
