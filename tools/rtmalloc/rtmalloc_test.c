/* Host/target test for rtmalloc_preload: one thread named "rt-loop" allocates,
 * one thread named "worker" allocates. Only the first must be reported. */
#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
static void* rt(void* a) { (void)a; pthread_setname_np(pthread_self(), "rt-loop");
  for (int i = 0; i < 5; ++i) { void* p = malloc(100 + i); free(p); }
  void* q = calloc(4, 8); free(q); return NULL; }
static void* worker(void* a) { (void)a; pthread_setname_np(pthread_self(), "worker");
  for (int i = 0; i < 50; ++i) free(malloc(64)); return NULL; }
int main(void) {
  pthread_t a, b; pthread_create(&a, 0, rt, 0); pthread_create(&b, 0, worker, 0);
  pthread_join(a, 0); pthread_join(b, 0); free(malloc(10)); puts("test done"); return 0; }
