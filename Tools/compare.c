// Read-only macOS sampler. One CPU core is 100%. Memory values are in MiB.
#include <libproc.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>
#include <unistd.h>

typedef struct {
  pid_t pid;
  char name[128];
  uint64_t born, cpu, stamp;
  double totalSeconds, totalCpu, peak, footprint, rss;
  int samples;
} Process;

static int sample(Process *p) {
  struct rusage_info_v2 info;
  if (proc_pid_rusage(p->pid, RUSAGE_INFO_V2, (rusage_info_t *)&info))
    return -1;
  uint64_t now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
  uint64_t cpu = info.ri_user_time + info.ri_system_time;
  if (p->stamp) {
    if (p->born != info.ri_proc_start_abstime || cpu < p->cpu ||
        now <= p->stamp)
      return -1;
    double dt = (now - p->stamp) * 1e-9, used = (cpu - p->cpu) * 1e-9;
    double percent = 100 * used / dt;
    if (percent > p->peak)
      p->peak = percent;
    p->totalCpu += used;
    p->totalSeconds += dt;
    p->footprint += info.ri_phys_footprint / 1048576.0;
    p->rss += info.ri_resident_size / 1048576.0;
    p->samples++;
  }
  p->born = info.ri_proc_start_abstime;
  p->stamp = now;
  p->cpu = cpu;
  return 0;
}

static int parse(const char *s, int max) {
  char *end = NULL;
  long n = strtol(s, &end, 10);
  if (*end || n < 1 || n > max) {
    fprintf(stderr, "Invalid number: %s\n", s);
    exit(2);
  }
  return (int)n;
}

int main(int argc, char **argv) {
  if (argc < 3 || argc > 34) {
    fprintf(stderr, "Usage: %s seconds pid [pid ...]\n", argv[0]);
    return 2;
  }
  int duration = parse(argv[1], 86400), count = argc - 2;
  Process procs[32] = {0};
  for (int i = 0; i < count; i++) {
    Process *p = &procs[i];
    p->pid = parse(argv[i + 2], INT32_MAX);
    if (sample(p)) {
      fprintf(stderr, "Cannot sample PID %d\n", p->pid);
      return 1;
    }
    proc_name(p->pid, p->name, sizeof p->name);
  }
  for (int t = 0; t < duration; t++) {
    sleep(1);
    for (int i = 0; i < count; i++) {
      if (sample(&procs[i])) {
        fprintf(stderr, "PID %d changed or exited\n", procs[i].pid);
        return 1;
      }
    }
  }
  puts("PID       process                 seconds   CPU avg   CPU peak  "
       "footprint MiB  RSS MiB");
  for (int i = 0; i < count; i++) {
    Process *p = &procs[i];
    printf("%-9d %-23s %7.2f %8.4f%% %8.4f%% %13.2f %8.2f\n", p->pid, p->name,
           p->totalSeconds, 100 * p->totalCpu / p->totalSeconds, p->peak,
           p->footprint / p->samples, p->rss / p->samples);
  }
}
