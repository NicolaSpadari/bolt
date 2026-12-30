/* The folder of the program that runs in a terminal: the shells of macOS don't tell it to editors. */
#include <libproc.h>
#include <string.h>
#include <termios.h>
#include <unistd.h>

size_t bolt_cwd(int terminal, uint8_t *out, size_t room) {
  struct proc_vnodepathinfo info;
  pid_t pid = tcgetpgrp(terminal);
  if (pid <= 0 || proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, sizeof info) != sizeof info) return 0;
  size_t len = strnlen(info.pvi_cdir.vip_path, sizeof info.pvi_cdir.vip_path);
  if (len > room) return 0;
  memcpy(out, info.pvi_cdir.vip_path, len);
  return len;
}

/* The number of its first program, the shell. */
int32_t bolt_shell(int terminal) { return tcgetsid(terminal); }

/* Its name. */
size_t bolt_job(int terminal, uint8_t *out, uint32_t room) {
  pid_t pid = tcgetpgrp(terminal);
  int len = pid > 0 ? proc_name(pid, out, room) : 0;
  return len > 0 ? (size_t)len : 0;
}
