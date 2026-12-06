/* Host test aid only: the dev PC's memlock limit is too small for ICON. */
int mlockall(int flags) { (void)flags; return 0; }
