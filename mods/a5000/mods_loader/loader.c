/* a5000 (ILCE-5000 1.10) SD mod loader: discover and validate SMOD v2 mods on the card, present them
 * as toggle rows in Sony's own MENU, and load them into im.elf.
 *
 * This is the CXD90014 counterpart of the Mod Loader v2 core (tools/native_camera/mlv2), reusing its
 * on-disk SMOD v2 format (mlv2.h) and syscall helpers (mlv2_sys.h). It is loaded into im.elf at boot
 * by the autostart in mods/a5000/sd_boot (LD_PRELOAD). The constructor self-gates to im.elf (every
 * init child inherits the preload), then scans a mods directory for SMOD v2 .mod files.
 *
 * DEFAULT behaviour (safe, verified in the emulator): discover each .mod, read and validate its
 * SMOD v2 header (magic, version, sizes, hook count) and log it. It does NOT map or run mod code in
 * the constructor: doing heavy work or calling a mod before im.elf's main() runs wedges UI init
 * (observed: im.elf never brings up the panel). Anything beyond discovery runs in a deferred worker
 * thread that waits past UI init and the SD mount (the FUSE mount at /android/mnt/sdcard comes up
 * ~54 s after im.elf), selected by a marker file:
 *
 *   /setting/a5k/mods/MENU_ROWS    (recommended) build a toggle row for each discovered mod on the
 *       Application tab of Sony's own MENU, labelled with the mod's name. Choosing "On" applies that
 *       mod (map RWX, FNV-1a verify, hooks, run on(2)); "Off" runs its off(2), restores every hook's
 *       original bytes and unmaps the code (switching back On re-applies). Verified end to end in
 *       the emulator: the rows render with the stock On/Off options, toggling On applied a hook-free
 *       test mod inside im.elf (its on() ran) with the whole UI healthy. This is an in-process port of
 *       mods/a5000/mods_menu (mm_install.py): the row value handlers live in this .so, so the five
 *       CmnViewProcessDataMgr vtable slots point straight at them (no code cave needed); the row,
 *       option and page CmnViewSettingNodes are built in one anonymous mapping and spliced onto the
 *       live Application tab. All a5000 1.10 library offsets are ELF virtual addresses resolved to
 *       runtime addresses from /proc/self/maps.
 *
 *   /setting/a5k/mods/APPLY_WORKER  auto-apply every auto-on mod from the worker (no menu rows).
 *       Verified: a hook-free auto-on mod's on(2) ran inside im.elf with the UI healthy.
 *
 *   /setting/a5k/mods/APPLY_IN_CTOR  apply in the constructor. WEDGES im.elf (too early); kept only
 *       so the engine is complete and reviewable, never for use.
 *
 * The loader never writes a Sony firmware byte on disk; code patches and menu splices are RAM-only
 * (a power cycle is stock once the autostart is removed).
 *
 * NOT yet handled, see docs/a5000/SD_LOADER_PORT.md: RLC1/SMNU/TGT1/EXC1 trailers; per-a5000-library
 * hook-site tables for real feature mods (the verified test mod is hook-free, so the hook apply/revert
 * engine is exercised only by the header/test contract, not yet against a live a5000 hook site).
 *
 * Freestanding: raw Linux EABI syscalls, no libc. Build: mods/a5000/mods_loader/build.sh.
 */
#include <stdint.h>
#include "mlv2_sys.h"
#include "mlv2.h"

#define SELF_COMM    "/proc/self/comm"
#define LOG_PATH     "/setting/a5k/mods_loader.log"
#define APPLY_FLAG   "/setting/a5k/mods/APPLY_IN_CTOR"
#define WORKER_FLAG  "/setting/a5k/mods/APPLY_WORKER"
#define WORKER_DELAY 45          /* seconds to wait past UI init and the SD mount (~54 s) */
static const char DIR_SD[]  = "/android/mnt/sdcard/MODS";
static const char DIR_SET[] = "/setting/a5k/mods";

/* Create a thread sharing im.elf's address space. r0=fn, r1=child stack top, r2=flags, r3=arg.
 * Returns the child tid in the parent and never returns in the child (it runs fn(arg) then exits).
 * ARM state: the child must not touch the parent's stack, so the entry is hand-written. */
extern int ml_clone(int (*fn)(void *), void *stack_top, int flags, void *arg);
__asm__(
    ".text\n.align 2\n.arm\n"
    ".global ml_clone\n.type ml_clone, %function\n"
    "ml_clone:\n"
    "   stmfd r1!, {r0, r3}\n"   /* push fn, arg onto the child stack */
    "   mov r0, r2\n"            /* r0 = clone flags */
    "   push {r7}\n"
    "   mov r7, #120\n"          /* SYS_clone; r1 = child stack */
    "   svc #0\n"
    "   cmp r0, #0\n"
    "   beq 1f\n"
    "   pop {r7}\n"              /* parent: return the child tid */
    "   bx lr\n"
    "1:\n"
    "   ldmfd sp!, {r0, r4}\n"   /* child: r0 = fn, r4 = arg */
    "   mov r1, r0\n"            /* r1 = fn */
    "   mov r0, r4\n"            /* r0 = arg */
    "   blx r1\n"                /* fn(arg) */
    "   mov r7, #1\n"            /* SYS_exit */
    "   svc #0\n");

static void ml_nanosleep(int sec) {
    long ts[2] = { sec, 0 };     /* struct timespec { tv_sec; tv_nsec; } */
    ml_sc3(162 /* nanosleep */, (int)ts, 0, 0);
}

/* linux_dirent64: d_ino(8) d_off(8) d_reclen(2) d_type(1) d_name[]. Fields read by explicit
 * offset so no struct-layout assumption can desync from the kernel. */
#define DENT_RECLEN(p)  (*(volatile uint16_t *)((p) + 16))
#define DENT_NAME(p)    ((const char *)((p) + 19))

static int str_eq(const char *a, const char *b, uint32_t n) {
    for (uint32_t i = 0; i < n; i++) if (a[i] != b[i]) return 0;
    return 1;
}
static uint32_t str_len(const char *s) { uint32_t n = 0; while (s[n]) n++; return n; }
static int hexv(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return 0;
}

static void dec(char *out, uint32_t v) {  /* small unsigned to decimal, NUL-terminated */
    char t[12]; int i = 0;
    do { t[i++] = (char)('0' + v % 10u); v /= 10u; } while (v);
    int j = 0;
    while (i) out[j++] = t[--i];
    out[j] = 0;
}

/* Append "<tag> <arg>\n" (arg optional) to the loader log. Best-effort. */
static void lg(const char *tag, const char *arg) {
    int fd = ml_open(LOG_PATH, ML_O_WR_CREAT_APP);
    if (fd < 0) return;
    ml_write(fd, tag, str_len(tag));
    if (arg) { ml_write(fd, " ", 1); ml_write(fd, arg, str_len(arg)); }
    ml_write(fd, "\n", 1);
    ml_close(fd);
}

static int ends_with_mod(const char *s) {
    uint32_t n = str_len(s);
    if (n < 5) return 0;
    const char *e = s + n - 4;
    return (e[0] == '.' && (e[1] == 'm' || e[1] == 'M') && (e[2] == 'o' || e[2] == 'O')
            && (e[3] == 'd' || e[3] == 'D'));
}

static int exists(const char *p) {
    int fd = ml_open(p, ML_O_RDONLY);
    if (fd < 0) return 0;
    ml_close(fd);
    return 1;
}

static void call_entry(uint32_t addr, int arg) { ((void (*)(int))(addr | 1u))(arg); }

/* Apply one SMOD v2 hook: build the template with its fixup relocated to the mapped base, confirm
 * the live original, make the target writable, store the bytes and flush the i-cache. */
static int apply_hook(uint32_t base, const SmodV2Hook *hk) {
    if (hk->patch_size == 0 || hk->patch_size > SMOD_MAX_PATCH) return -1;
    if (hk->fixup_off != SMOD_V2_NO_FIXUP && (uint32_t)hk->fixup_off + 4u > hk->patch_size) return -1;
    uint8_t bytes[SMOD_MAX_PATCH];
    ml_memcpy(bytes, hk->tmpl, hk->patch_size);
    if (hk->fixup_off != SMOD_V2_NO_FIXUP) {
        uint32_t entry;
        ml_memcpy(&entry, bytes + hk->fixup_off, 4);
        entry += base;
        ml_memcpy(bytes + hk->fixup_off, &entry, 4);
    }
    if (ml_memcmp((const void *)hk->target_addr, hk->orig_bytes, hk->patch_size)) return -2;
    if (ml_make_rwx(hk->target_addr, hk->patch_size) < 0) return -3;
    ml_memcpy((void *)hk->target_addr, bytes, hk->patch_size);
    /* Flush the calling CPU only: ml_flush_all juggles CPU affinity, which hangs off the main
     * thread (e.g. in the deferred worker). Mod code runs on the thread that applied it. */
    ml_cacheflush(hk->target_addr, hk->target_addr + hk->patch_size);
    return 0;
}

/* Read a 68-byte SMOD v2 header and validate it. Returns 1 if valid (fills *h), 0 otherwise. */
static int read_header(const char *path, SmodV2Header *h) {
    int fd = ml_open(path, ML_O_RDONLY);
    if (fd < 0) return 0;
    int ok = ml_read(fd, h, sizeof(*h)) == (int)sizeof(*h)
             && h->magic == SMOD_MAGIC && h->version == 2u
             && h->code_size && h->code_size <= 0x40000u && h->hook_count <= SMOD_MAX_HOOKS
             && (!h->on_off || ((h->on_off & 1u) && h->on_off < h->code_size))
             && (!h->off_off || ((h->off_off & 1u) && h->off_off < h->code_size));
    ml_close(fd);
    return ok;
}

/* APPLY path (gated off by default): map, verify and run an auto-on mod. */
static int apply_one(const char *path, const SmodV2Header *h) {
    if (h->flags & (SMOD_V2_FLAG_RELOC | SMOD_V2_FLAG_SUBMENU | SMOD_V2_FLAG_TARGETS | SMOD_V2_FLAG_EXCL))
        return -3;
    SmodV2Hook hooks[SMOD_MAX_HOOKS];
    int fd = ml_open(path, ML_O_RDONLY);
    if (fd < 0) return -1;
    ml_lseek(fd, sizeof(SmodV2Header));
    if (h->hook_count && ml_read(fd, hooks, h->hook_count * sizeof(SmodV2Hook))
                        != (int)(h->hook_count * sizeof(SmodV2Hook))) { ml_close(fd); return -4; }
    uint32_t base = ml_mmap_rwx(h->code_size + h->bss_size);
    if (!base) { ml_close(fd); return -5; }
    ml_lseek(fd, sizeof(SmodV2Header) + h->hook_count * sizeof(SmodV2Hook));
    int n = ml_read(fd, (void *)base, h->code_size);
    ml_close(fd);
    if (n != (int)h->code_size) { ml_munmap(base, h->code_size + h->bss_size); return -6; }
    if (h->bss_size) ml_memset((void *)(base + h->code_size), 0, h->bss_size);
    if (ml_fnv1a((const uint8_t *)base, h->code_size) != h->fnv1a_32) {
        ml_munmap(base, h->code_size + h->bss_size); return -7;
    }
    ml_cacheflush(base, base + h->code_size);   /* calling CPU only; see apply_hook */
    if (!(h->flags & SMOD_V2_FLAG_AUTO_ON)) return 0;
    for (uint32_t i = 0; i < h->hook_count; i++)
        if (apply_hook(base, &hooks[i])) return -8;
    if (h->on_off) call_entry(base + h->on_off, 2);
    return 0;
}

/* ----------------------------------------------------------------------------------------------
 * Mods-menu rows (opt-in via /setting/a5k/mods/MENU_ROWS). An in-process port of
 * mods/a5000/mods_menu/mm_install.py: build CmnViewSettingNode rows for the discovered mods and
 * splice them onto Sony's own Application tab, with the row value handlers living in this .so (so
 * no code cave is needed — the vtable slots point straight at the handlers below). Toggling a row
 * On runs the mod's on(2); Off runs its off(2). All a5000 1.10 constants are ELF virtual addresses
 * of the named library, resolved to runtime addresses from /proc/self/maps.
 * -------------------------------------------------------------------------------------------- */
#define MENU_FLAG    "/setting/a5k/mods/MENU_ROWS"
#define VT_AP        0x414f70u   /* viewUnified2: CmnViewProcessDataMgr vtable address point */
#define CC_NODE_VPTR 0x17af98u   /* CautionConfig: _ZTV18CmnViewSettingNode + 8 */
#define CC_PROPS_ON  0x1a5740u   /* CautionConfig: stock On props object  (value 0) */
#define CC_PROPS_OFF 0x1afac8u   /* CautionConfig: stock Off props object (value 1) */
#define TAB_NODE     0x480fc0u   /* viewUnified2: Application tab node */
#define PAGE_NODE    0x4823ecu   /* viewUnified2: its stock page node */
#define ROWS_PER_PAGE 6u
#define LABEL_OFF    0x0204e109u /* stock "Off" resid, used when a mod gets no custom label */
#define MM_BASE_ID   0xF0        /* first private ProcId (stock lookup rejects ids above 0xE3) */
#define MM_MAGIC     0x53444f4du /* "MODS" */
#define V_OFF        1u

/* label resids unreferenced across /usr in string_korean.uxc: {label_value, file_off, capacity}.
 * Precomputed on the host (mm_install.py's referenced_resids + uxc_strings). The worker writes each
 * mod's name at str_base + file_off (<= capacity) and uses label_value as the row's label. */
#define MM_MAX_ROWS 12
static const uint32_t FREE_LABEL[MM_MAX_ROWS][3] = {
    {0x0204e002u, 0x002d58u, 16u}, {0x0204e00bu, 0x002de8u, 20u}, {0x0204e016u, 0x002ebcu, 16u},
    {0x0204e01cu, 0x002f14u, 19u}, {0x0204e022u, 0x002f74u, 23u}, {0x0204e05au, 0x0031f0u, 23u},
    {0x0204e085u, 0x0034a0u, 32u}, {0x0204e086u, 0x0034c8u, 32u}, {0x0204e08bu, 0x003510u, 14u},
    {0x0204e0c0u, 0x0036b0u, 33u}, {0x0204e0d4u, 0x00373cu, 16u}, {0x0204e0d5u, 0x003754u, 14u},
};
static const uint32_t SLOT_OFF[5] = { 0x0cu, 0x20u, 0x24u, 0x30u, 0x38u };

struct mm_row { char path[256]; SmodV2Header h; SmodV2Hook hooks[SMOD_MAX_HOOKS];
                uint32_t base; uint8_t applied; };
static struct mm_row g_rows[MM_MAX_ROWS];
static volatile struct { uint32_t magic, version, n, val[MM_MAX_ROWS]; } g_mm;
static uint32_t g_orig[5];       /* original vtable slot values (vu-relative, Thumb bit set) */

static int mm_row_idx(int id) {
    if (g_mm.magic != MM_MAGIC) return -1;
    unsigned r = (unsigned)id - MM_BASE_ID;
    return r < g_mm.n ? (int)r : -1;
}

/* Load, verify and run one mod's on(2); keep its base so off(2) can be called later. */
static int mod_load_on(struct mm_row *rw) {
    if (rw->applied) return 0;
    const SmodV2Header *h = &rw->h;
    if (h->flags & (SMOD_V2_FLAG_RELOC | SMOD_V2_FLAG_SUBMENU | SMOD_V2_FLAG_TARGETS | SMOD_V2_FLAG_EXCL))
        return -3;
    SmodV2Hook *hooks = rw->hooks;   /* kept so mod_off can revert the patched bytes */
    int fd = ml_open(rw->path, ML_O_RDONLY);
    if (fd < 0) return -1;
    ml_lseek(fd, sizeof(SmodV2Header));
    if (h->hook_count && ml_read(fd, hooks, h->hook_count * sizeof(SmodV2Hook))
                        != (int)(h->hook_count * sizeof(SmodV2Hook))) { ml_close(fd); return -4; }
    uint32_t base = ml_mmap_rwx(h->code_size + h->bss_size);
    if (!base) { ml_close(fd); return -5; }
    ml_lseek(fd, sizeof(SmodV2Header) + h->hook_count * sizeof(SmodV2Hook));
    int n = ml_read(fd, (void *)base, h->code_size);
    ml_close(fd);
    if (n != (int)h->code_size) { ml_munmap(base, h->code_size + h->bss_size); return -6; }
    if (h->bss_size) ml_memset((void *)(base + h->code_size), 0, h->bss_size);
    if (ml_fnv1a((const uint8_t *)base, h->code_size) != h->fnv1a_32) {
        ml_munmap(base, h->code_size + h->bss_size); return -7;
    }
    ml_cacheflush(base, base + h->code_size);
    for (uint32_t i = 0; i < h->hook_count; i++) if (apply_hook(base, &hooks[i])) return -8;
    if (h->on_off) call_entry(base + h->on_off, 2);
    rw->base = base; rw->applied = 1;
    return 0;
}

/* Restore one hook's original bytes (the inverse of apply_hook): the hook currently holds the mod's
 * patch, so write orig_bytes back and flush the calling CPU's i-cache. */
static void revert_hook(const SmodV2Hook *hk) {
    if (hk->patch_size == 0 || hk->patch_size > SMOD_MAX_PATCH) return;
    if (ml_make_rwx(hk->target_addr, hk->patch_size) < 0) return;
    ml_memcpy((void *)hk->target_addr, hk->orig_bytes, hk->patch_size);
    ml_cacheflush(hk->target_addr, hk->target_addr + hk->patch_size);
}

/* Turn a mod off: run its off(2) entry, then restore every hook's original bytes so the patch is
 * fully undone (switching the row back On re-applies). Leaves the code mapping in place. */
static void mod_off(struct mm_row *rw) {
    if (!rw->applied) return;
    if (rw->h.off_off) call_entry(rw->base + rw->h.off_off, 2);
    for (uint32_t i = 0; i < rw->h.hook_count; i++) revert_hook(&rw->hooks[i]);
    if (rw->base) ml_munmap(rw->base, rw->h.code_size + rw->h.bss_size);
    rw->base = 0;
    rw->applied = 0;
}

/* vtable handlers: answer for private ProcIds from g_mm, forward everything else unchanged. */
typedef int (*fn_get)(void *, int, int *);
typedef int (*fn_id)(void *, int);
typedef int (*fn_idv)(void *, int, int);

__attribute__((used)) static int mm_get_value(void *mgr, int id, int *out) {
    int r = mm_row_idx(id);
    if (r >= 0) { if (out) *out = (int)g_mm.val[r]; return 1; }
    return ((fn_get)g_orig[0])(mgr, id, out);
}
__attribute__((used)) static int mm_is_gray(void *mgr, int id) {
    if (mm_row_idx(id) >= 0) return 0;
    return ((fn_id)g_orig[1])(mgr, id);
}
__attribute__((used)) static int mm_is_value_gray(void *mgr, int id, int v) {
    if (mm_row_idx(id) >= 0) return 0;
    return ((fn_idv)g_orig[2])(mgr, id, v);
}
__attribute__((used)) static int mm_is_invalid(void *mgr, int id) {
    if (mm_row_idx(id) >= 0) return 0;
    return ((fn_id)g_orig[3])(mgr, id);
}
__attribute__((used)) static int mm_set_value(void *mgr, int id, int v) {
    int r = mm_row_idx(id);
    if (r >= 0) {
        g_mm.val[r] = (uint32_t)v;
        if (v == 0) lg(mod_load_on(&g_rows[r]) ? "menu_on_fail" : "menu_on", g_rows[r].path);
        else { mod_off(&g_rows[r]); lg("menu_off", g_rows[r].path); }
        return 1;
    }
    return ((fn_idv)g_orig[4])(mgr, id, v);
}

/* Sequential allocator over one anonymous RWX region; the menu engine just follows the pointers. */
static uint32_t g_arena, g_arena_off, g_arena_cap;
static uint32_t al_put(const void *d, uint32_t n) {
    n = (n + 3u) & ~3u;
    if (!g_arena || g_arena_off + n > g_arena_cap) return 0;
    uint32_t a = g_arena + g_arena_off;
    if (d) ml_memcpy((void *)a, d, n); else ml_memset((void *)a, 0, n);
    g_arena_off += n;
    return a;
}
static uint32_t mk_node(uint32_t vptr, uint32_t kids, uint32_t count, uint32_t props) {
    uint32_t w[10] = { vptr, kids, count, props, 0, 0, 0, 0, 0, 0 };
    return al_put(w, sizeof(w));
}

/* Resolve the runtime base of each named mapping (first mapping with pgoff 0). Returns 1 on ok. */
static uint32_t g_maps[131072];
static int basename_is(const char *line, uint32_t end, const char *want) {
    uint32_t wl = str_len(want);
    if (end < wl) return 0;
    const char *p = (const char *)line + end - wl;
    for (uint32_t i = 0; i < wl; i++) if (p[i] != want[i]) return 0;
    return (end == wl) || p[-1] == '/';
}
static int resolve_bases(uint32_t *vu, uint32_t *cc, uint32_t *str) {
    int fd = ml_open("/proc/self/maps", ML_O_RDONLY);
    if (fd < 0) return 0;
    char *b = (char *)g_maps;
    uint32_t cap = sizeof(g_maps), len = 0;
    int r;
    while (len < cap && (r = ml_read(fd, b + len, cap - len)) > 0) len += (uint32_t)r;
    ml_close(fd);
    *vu = *cc = *str = 0;
    uint32_t i = 0;
    while (i < len) {
        uint32_t ls = i;
        while (i < len && b[i] != '\n') i++;
        uint32_t le = i; i++;                       /* [ls,le) is one line */
        /* fields: lo-hi perms pgoff dev inode path */
        uint32_t lo = 0, k = ls;
        while (k < le && b[k] != '-') { lo = lo * 16u + (uint32_t)hexv(b[k]); k++; }
        while (k < le && b[k] != ' ') k++;          /* skip -hi */
        while (k < le && b[k] == ' ') k++;          /* at perms */
        while (k < le && b[k] != ' ') k++;          /* skip perms */
        while (k < le && b[k] == ' ') k++;          /* at pgoff */
        int pgoff_zero = 1;
        while (k < le && b[k] != ' ') { if (b[k] != '0') pgoff_zero = 0; k++; }
        if (!pgoff_zero) continue;
        if (basename_is(b + ls, le - ls, "viewUnified2.so") && !*vu) *vu = lo;
        else if (basename_is(b + ls, le - ls, "CautionConfig.so") && !*cc) *cc = lo;
        else if (!*str && le - ls >= 11u) {
            /* string_<language>.uxc: basename starts "string_" and the path ends ".uxc" */
            uint32_t bs = le; while (bs > ls && b[bs - 1] != '/') bs--;
            if (le - bs > 11u && str_eq(b + bs, "string_", 7)
                && b[le - 4] == '.' && b[le - 3] == 'u' && b[le - 2] == 'x' && b[le - 1] == 'c')
                *str = lo;
        }
    }
    return *vu && *cc;
}

/* Write a mod's name into the unreferenced string slot i and return its label value; LABEL_OFF on
 * any failure (the row then shows "Off" but still works). */
static uint32_t set_label(uint32_t str, int i, const char *name) {
    if (!str || i >= MM_MAX_ROWS) return LABEL_OFF;
    uint32_t off = FREE_LABEL[i][1], cap = FREE_LABEL[i][2];
    uint32_t nl = str_len(name);
    if (nl > 4u && name[nl - 4] == '.' && (name[nl - 3] | 0x20) == 'm'
        && (name[nl - 2] | 0x20) == 'o' && (name[nl - 1] | 0x20) == 'd') nl -= 4u;  /* drop .mod */
    if (nl > cap - 1u) nl = cap - 1u;
    uint32_t dst = str + off;
    if (ml_make_rwx(dst, nl + 1u) < 0) return LABEL_OFF;
    ml_memcpy((void *)dst, name, nl);
    ((char *)dst)[nl] = 0;
    return FREE_LABEL[i][0];
}

static const char *base_name(const char *p) {
    const char *b = p;
    for (const char *q = p; *q; q++) if (*q == '/') b = q + 1;
    return b;
}

/* Build the rows for the collected mods and splice them onto the Application tab. */
static void build_menu(int nrows) {
    uint32_t vu, cc, str;
    if (!resolve_bases(&vu, &cc, &str)) { lg("menu_no_maps", 0); return; }
    g_arena = ml_mmap_rwx(0x10000);
    if (!g_arena) { lg("menu_no_arena", 0); return; }
    g_arena_off = 0; g_arena_cap = 0x10000;
    uint32_t vptr = cc + CC_NODE_VPTR;

    uint32_t rnode[MM_MAX_ROWS];
    for (int i = 0; i < nrows; i++) {
        uint32_t label = set_label(str, i, base_name(g_rows[i].path));
        uint32_t items[4][3] = { {0u, 0u, label}, {0xAu, 1u, 2u}, {0xBu, 1u, 0u},
                                 {0xDu, 1u, MM_BASE_ID + (uint32_t)i} };
        uint32_t lst = al_put(items, sizeof(items));
        uint32_t po[2] = { lst, 4u };
        uint32_t rprops = al_put(po, sizeof(po));
        uint32_t karr[2] = { mk_node(vptr, 0, 0, cc + CC_PROPS_ON),
                             mk_node(vptr, 0, 0, cc + CC_PROPS_OFF) };
        uint32_t ka = al_put(karr, sizeof(karr));
        rnode[i] = mk_node(vptr, ka, 2, rprops);
        if (!rnode[i]) { lg("menu_arena_full", 0); return; }
    }

    uint32_t page = vu + PAGE_NODE, tab = vu + TAB_NODE;
    uint32_t page_kids = *(volatile uint32_t *)(page + 4), page_cnt = *(volatile uint32_t *)(page + 8);
    uint32_t nfirst = page_cnt < ROWS_PER_PAGE ? ROWS_PER_PAGE - page_cnt : 0;
    if (nfirst > (uint32_t)nrows) nfirst = (uint32_t)nrows;

    uint32_t pk = al_put(0, (page_cnt + nfirst) * 4u);
    ml_memcpy((void *)pk, (void *)page_kids, page_cnt * 4u);
    for (uint32_t i = 0; i < nfirst; i++) ((uint32_t *)pk)[page_cnt + i] = rnode[i];

    uint32_t newpages[MM_MAX_ROWS]; int np = 0;
    for (uint32_t j = nfirst; j < (uint32_t)nrows; j += ROWS_PER_PAGE) {
        uint32_t chunk = (uint32_t)nrows - j; if (chunk > ROWS_PER_PAGE) chunk = ROWS_PER_PAGE;
        uint32_t ka = al_put(0, chunk * 4u);
        for (uint32_t c = 0; c < chunk; c++) ((uint32_t *)ka)[c] = rnode[j + c];
        uint32_t page_props = *(volatile uint32_t *)(page + 12);
        newpages[np++] = mk_node(vptr, ka, chunk, page_props);
    }

    /* State live before the vtable slots point at the handlers. */
    for (int i = 0; i < nrows; i++) g_mm.val[i] = V_OFF;
    g_mm.version = 2u; g_mm.n = (uint32_t)nrows; g_mm.magic = MM_MAGIC;
    for (int k = 0; k < 5; k++) {
        uint32_t slot = vu + VT_AP + SLOT_OFF[k];
        if (ml_make_rwx(slot, 4) < 0) { lg("menu_vt_prot", 0); return; }
        g_orig[k] = *(volatile uint32_t *)slot;
    }
    uint32_t hp[5] = { (uint32_t)&mm_get_value, (uint32_t)&mm_is_gray, (uint32_t)&mm_is_value_gray,
                       (uint32_t)&mm_is_invalid, (uint32_t)&mm_set_value };

    /* Splice: write each kids pointer before its count, so a concurrent read is always consistent. */
    ml_make_rwx(page + 4, 8);
    *(volatile uint32_t *)(page + 4) = pk;
    *(volatile uint32_t *)(page + 8) = page_cnt + nfirst;
    if (np) {
        uint32_t tab_kids = *(volatile uint32_t *)(tab + 4), tab_cnt = *(volatile uint32_t *)(tab + 8);
        uint32_t tk = al_put(0, (tab_cnt + (uint32_t)np) * 4u);
        ml_memcpy((void *)tk, (void *)tab_kids, tab_cnt * 4u);
        for (int i = 0; i < np; i++) ((uint32_t *)tk)[tab_cnt + i] = newpages[i];
        ml_make_rwx(tab + 4, 8);
        *(volatile uint32_t *)(tab + 4) = tk;
        *(volatile uint32_t *)(tab + 8) = tab_cnt + (uint32_t)np;
    }
    for (int k = 0; k < 5; k++) *(volatile uint32_t *)(vu + VT_AP + SLOT_OFF[k]) = hp[k];
    lg("menu_installed", 0);
}

/* Collect up to MM_MAX_ROWS valid SMOD v2 mods from a directory into g_rows. Returns new count. */
static int collect_mods(const char *dir, int nrows) {
    int fd = ml_open(dir, ML_O_RDONLY | ML_O_DIRECTORY);
    if (fd < 0) return nrows;
    char buf[2048];
    uint32_t dl = str_len(dir);
    int nread;
    while ((nread = ml_getdents64(fd, buf, sizeof(buf))) > 0) {
        for (int off = 0; off < nread && nrows < MM_MAX_ROWS; ) {
            char *rec = buf + off;
            uint16_t reclen = DENT_RECLEN(rec);
            if (reclen < 20u) break;
            const char *name = DENT_NAME(rec);
            if (ends_with_mod(name)) {
                uint32_t nl = str_len(name);
                if (dl + 1u + nl + 1u <= sizeof(g_rows[0].path)) {
                    char *path = g_rows[nrows].path;
                    ml_memcpy(path, dir, dl); path[dl] = '/';
                    ml_memcpy(path + dl + 1u, name, nl + 1u);
                    if (read_header(path, &g_rows[nrows].h)) nrows++;
                }
            }
            off += reclen;
        }
    }
    ml_close(fd);
    return nrows;
}

static int scan_dir(const char *dir, int do_apply) {
    int fd = ml_open(dir, ML_O_RDONLY | ML_O_DIRECTORY);
    if (fd < 0) return -1;
    char buf[2048];
    char path[512];
    char num[12];
    uint32_t dl = str_len(dir);
    int found = 0, nread;
    while ((nread = ml_getdents64(fd, buf, sizeof(buf))) > 0) {
        for (int off = 0; off < nread; ) {
            char *rec = buf + off;
            uint16_t reclen = DENT_RECLEN(rec);
            if (reclen < 20u) break;              /* guard: never spin on a bad record */
            const char *name = DENT_NAME(rec);
            if (ends_with_mod(name)) {
                uint32_t nl = str_len(name);
                if (dl + 1u + nl + 1u <= sizeof(path)) {
                    ml_memcpy(path, dir, dl);
                    path[dl] = '/';
                    ml_memcpy(path + dl + 1u, name, nl + 1u);
                    SmodV2Header h;
                    if (!read_header(path, &h)) {
                        lg("bad_header", path);
                    } else {
                        dec(num, h.code_size);
                        lg("discovered", path);
                        lg("  code_size", num);
                        if (do_apply) lg(apply_one(path, &h) ? "apply_fail" : "applied", path);
                    }
                    found++;
                }
            }
            off += reclen;
        }
    }
    ml_close(fd);
    return found;
}

/* Deferred worker (opt-in): runs in a thread sharing im.elf's address space, waits past UI init and
 * the SD mount, then scans and applies auto-on mods. This is the correct place to apply (the
 * constructor is too early and wedges the UI). Verified in the emulator: a hook-free auto-on mod was
 * mapped, FNV-verified and its on(2) ran inside im.elf with the shooting-screen UI fully healthy.
 * Two things were needed to get here: a per-CPU cacheflush (ml_cacheflush) instead of ml_flush_all's
 * affinity juggling, which hangs off the main thread; and PIC mod code (-fpie), so the mod runs at
 * the loader's mmap base. Uses only raw syscalls, so it needs no libc/TLS. */
static int worker_fn(void *arg) {
    int build_rows = (int)(uintptr_t)arg;   /* MENU_ROWS set: show rows instead of auto-applying */
    ml_nanosleep(WORKER_DELAY);
    lg("worker_wake", 0);
    if (build_rows) {
        int n = collect_mods(DIR_SD, 0);
        n = collect_mods(DIR_SET, n);
        lg("menu_rows", 0);
        if (n > 0) build_menu(n); else lg("menu_no_mods", 0);
    } else {
        scan_dir(DIR_SD, 1);
        scan_dir(DIR_SET, 1);
    }
    lg("worker_done", 0);
    return 0;
}

#define CLONE_THREAD_FLAGS 0x50f00u   /* VM|FS|FILES|SIGHAND|THREAD|SYSVSEM */

__attribute__((constructor)) static void mods_loader_init(void) {
    char comm[32];
    int fd = ml_open(SELF_COMM, ML_O_RDONLY);
    if (fd < 0) return;
    int n = ml_read(fd, comm, sizeof(comm));
    ml_close(fd);
    if (n < 6 || !str_eq(comm, "im.elf", 6)) return;   /* comm is "im.elf\n" */

    /* Discovery is always safe and runs now. */
    int do_ctor_apply = exists(APPLY_FLAG);
    int menu_rows = exists(MENU_FLAG);
    int use_worker = exists(WORKER_FLAG) || menu_rows;
    lg("loader_start", do_ctor_apply ? "apply=ctor"
                       : (menu_rows ? "apply=menu" : (use_worker ? "apply=worker" : "apply=off")));
    int a = scan_dir(DIR_SD, do_ctor_apply);
    int b = scan_dir(DIR_SET, do_ctor_apply);
    if (a < 0 && b < 0) lg("no_mods_dir", 0);
    lg("loader_done", 0);

    /* Application and menu rows are deferred to a worker thread (the constructor is too early for
     * the UI): MENU_ROWS builds toggle rows; APPLY_WORKER auto-applies auto-on mods. */
    if (use_worker && !do_ctor_apply) {
        uint32_t stack = ml_mmap_rwx(0x4000);
        if (stack) {
            int tid = ml_clone(worker_fn, (void *)(stack + 0x4000), CLONE_THREAD_FLAGS,
                               (void *)(uintptr_t)menu_rows);
            lg("worker_spawned", tid > 0 ? "ok" : "fail");
        } else {
            lg("worker_spawned", "nostack");
        }
    }
}
