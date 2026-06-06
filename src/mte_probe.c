#define _GNU_SOURCE
#include <errno.h>
#include <signal.h>
#include <setjmp.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/auxv.h>
#include <sys/mman.h>
#include <sys/mount.h>
#include <sys/prctl.h>
#include <sys/reboot.h>
#include <unistd.h>

#ifndef PROT_MTE
#define PROT_MTE 0x20
#endif
#ifndef PR_SET_TAGGED_ADDR_CTRL
#define PR_SET_TAGGED_ADDR_CTRL 55
#endif
#ifndef PR_TAGGED_ADDR_ENABLE
#define PR_TAGGED_ADDR_ENABLE (1UL << 0)
#endif
#ifndef PR_MTE_TCF_SYNC
#define PR_MTE_TCF_SYNC (1UL << 1)
#endif
#ifndef PR_MTE_TAG_SHIFT
#define PR_MTE_TAG_SHIFT 3
#endif
#ifndef HWCAP2_MTE
#define HWCAP2_MTE (1UL << 18)
#endif

static sigjmp_buf fault_env;

static void segv_handler(int sig, siginfo_t *si, void *ctx) {
    (void)sig;
    (void)ctx;
    printf("[mte-probe] caught SIGSEGV: si_code=%d si_addr=%p\n", si->si_code, si->si_addr);
    siglongjmp(fault_env, 1);
}

static void *mte_random_tag(void *p) {
    void *tagged;
    __asm__ volatile("irg %0, %1" : "=r"(tagged) : "r"(p));
    return tagged;
}

static void mte_store_tag(void *tagged) {
    __asm__ volatile("stg %0, [%0]" :: "r"(tagged) : "memory");
}

static void show_file(const char *path, const char *needle) {
    FILE *f = fopen(path, "r");
    char line[512];
    if (!f) return;
    while (fgets(line, sizeof(line), f)) {
        if (!needle || strstr(line, needle)) fputs(line, stdout);
    }
    fclose(f);
}

int main(void) {
    setvbuf(stdout, NULL, _IONBF, 0);
    mount("proc", "/proc", "proc", 0, NULL);
    mount("sysfs", "/sys", "sysfs", 0, NULL);

    printf("\n=== ARM64 MTE boot verification ===\n");
    printf("[mte-probe] uname: ");
    show_file("/proc/version", NULL);
    printf("[mte-probe] HWCAP2=0x%lx HWCAP2_MTE=%s\n", getauxval(AT_HWCAP2), (getauxval(AT_HWCAP2) & HWCAP2_MTE) ? "yes" : "no");

    struct sigaction sa;
    memset(&sa, 0, sizeof(sa));
    sa.sa_sigaction = segv_handler;
    sa.sa_flags = SA_SIGINFO;
    sigaction(SIGSEGV, &sa, NULL);

    unsigned long ctrl = PR_TAGGED_ADDR_ENABLE | PR_MTE_TCF_SYNC | (0xfffeUL << PR_MTE_TAG_SHIFT);
    if (prctl(PR_SET_TAGGED_ADDR_CTRL, ctrl, 0, 0, 0) != 0) {
        printf("[mte-probe] prctl(PR_SET_TAGGED_ADDR_CTRL) failed: %s\n", strerror(errno));
        goto out;
    }
    printf("[mte-probe] prctl enabled tagged addresses and synchronous MTE faults\n");

    void *p = mmap(NULL, 4096, PROT_READ | PROT_WRITE | PROT_MTE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (p == MAP_FAILED) {
        printf("[mte-probe] mmap(PROT_MTE) failed: %s\n", strerror(errno));
        goto out;
    }
    printf("[mte-probe] mmap(PROT_MTE)=%p\n", p);

    char *tagged = (char *)mte_random_tag(p);
    mte_store_tag(tagged);
    tagged[0] = 0x41;
    printf("[mte-probe] matching logical/allocation tag write succeeded, ptr=%p\n", tagged);

    uintptr_t raw = (uintptr_t)tagged;
    unsigned long tag = (raw >> 56) & 0xf;
    unsigned long bad_tag = tag == 1 ? 2 : 1;
    char *bad = (char *)((raw & ~(0xfUL << 56)) | (bad_tag << 56));
    printf("[mte-probe] now intentionally using wrong tag ptr=%p\n", bad);
    if (sigsetjmp(fault_env, 1) == 0) {
        volatile char x = bad[0];
        printf("[mte-probe] ERROR: mismatched tag read unexpectedly succeeded: %d\n", x);
    } else {
        printf("[mte-probe] OK: mismatched tag access trapped\n");
    }

out:
    printf("=== MTE verification finished ===\n");
    sync();
    reboot(RB_POWER_OFF);
    return 0;
}
