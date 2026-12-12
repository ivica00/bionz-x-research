/* a5000 (ILCE-5000 1.10) Mods menu: value handlers for rows added to Sony's own MENU.
 *
 * Port of the menu part of mods/a6000/mods_menu (ILCE-6000 3.21). The rows, their option lists
 * and the pages are data that mm_install.py builds; this file is only the code the menu calls.
 *
 * The live menu calls viewUnified2's CmnViewProcessDataMgr through its vtable (address point
 * viewUnified2+0x414f70 on 1.10). The installer replaces five slots with the handlers below.
 * For ProcIds MM_BASE .. MM_BASE+n-1 they answer from the state block; every other ProcId goes
 * to the original method unchanged. The stock ProcId lookup rejects ids above 0xE3.
 *
 * Each row keeps one value: the option value the menu last set (the stock On/Off options use
 * 0 = On, 1 = Off). A row changes no camera setting by itself. A mod reads its row's value
 * from the state block.
 * RAM-only. No writable data in the payload (the cave is r-x).
 */
#include <stdint.h>

#define MM_MAGIC 0x53444f4du   /* "MODS" */
#define MM_BASE  0xF0          /* first private ProcId */

struct mm_state {
    uint32_t magic;
    uint32_t version;
    uint32_t n;                  /* number of rows */
    uint32_t get_calls;
    uint32_t set_calls;
    uint32_t last_set_row;
    uint32_t last_set_value;
    uint32_t seq;
    uint32_t val[];              /* one option value per row */
};
_Static_assert(sizeof(struct mm_state) == 32u, "state header is 32 bytes");

/* Provided per boot by ld.lld --defsym (absolute addresses, Thumb bit set on code). */
extern uint32_t mm_state_addr[] __attribute__((aligned(4)));
extern uint8_t mm_orig_get[], mm_orig_gray[], mm_orig_vgray[], mm_orig_inval[], mm_orig_set[];

#define ST ((volatile struct mm_state *)mm_state_addr)

typedef int (*fn_get)(void *, int, int *);
typedef int (*fn_id)(void *, int);
typedef int (*fn_idv)(void *, int, int);

/* row index of a private ProcId, or -1 */
static inline int row(int id)
{
    if (ST->magic != MM_MAGIC) return -1;
    unsigned r = (unsigned)id - MM_BASE;
    return r < ST->n ? (int)r : -1;
}

__attribute__((used)) int mm_get_value(void *mgr, int id, int *out) {
    int r = row(id);
    if (r >= 0) {
        ST->get_calls++;
        if (out) *out = (int)ST->val[r];
        return 1;
    }
    return ((fn_get)(uintptr_t)mm_orig_get)(mgr, id, out);
}

__attribute__((used)) int mm_is_gray(void *mgr, int id) {
    if (row(id) >= 0) return 0;
    return ((fn_id)(uintptr_t)mm_orig_gray)(mgr, id);
}

__attribute__((used)) int mm_is_value_gray(void *mgr, int id, int v) {
    if (row(id) >= 0) return 0;
    return ((fn_idv)(uintptr_t)mm_orig_vgray)(mgr, id, v);
}

__attribute__((used)) int mm_is_invalid(void *mgr, int id) {
    if (row(id) >= 0) return 0;
    return ((fn_id)(uintptr_t)mm_orig_inval)(mgr, id);
}

__attribute__((used)) int mm_set_value(void *mgr, int id, int v) {
    int r = row(id);
    if (r >= 0) {
        ST->val[r] = (uint32_t)v;
        ST->last_set_row = (uint32_t)r;
        ST->last_set_value = (uint32_t)v;
        ST->set_calls++;
        ST->seq++;
        return 1;
    }
    return ((fn_idv)(uintptr_t)mm_orig_set)(mgr, id, v);
}
