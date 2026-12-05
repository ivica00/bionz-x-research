# ILCE-6100 1.00 libmpr B3 offline proofs

Unicorn scripts behind [E9107](../../docs/evidence/9107-a6100-b3-3200-libmpr-offline-proof.md): the
libmpr write set "B3" that makes the 4K record path see 3200x2160. They run the original library bytes
offline and assert every verdict they print. Nothing here talks to a camera.

The library is not in the repository. Supply your own ILCE-6100 1.00 `libmpr.so`; the scripts refuse
any file whose SHA-256 is not `2a6ed00d3b0413025aeb0f96943b0a4411131057f62cb27b14f8f1fb6c0fee5e`.

```powershell
pip install unicorn==2.1.4 capstone pyelftools
$env:A6100_LIBMPR = "<path to ILCE-6100 1.00 libmpr.so>"
python -m research.a6100_b3.n8_uni            # GetAspectRatio grid, close and repair paths
python -m research.a6100_b3.s3_b3_uni         # whole record chain, 100 inputs (~1 min)
python -m research.a6100_b3.cls_agent_proof   # three classification predicates
```

| File | What it is |
| :--- | :--- |
| `lm.py` | loads the pinned library read-only; ELF symbols, Capstone decoding, caller and string lookup |
| `q3_emulate.py` | base Unicorn harness (B2 image, stubs, attribute builder) |
| `n8_uni.py` | N8b proof; strict harness `PEmu` (exits must be direct branches to stubs) |
| `s3_b3_uni.py` | full B3 chain, writer inputs, per-site ablations |
| `cls_agent_proof.py` | `0x564554`, `0x1FEF9C`, `0x27DA0C` predicates |
| `receipts/` | outputs of the three runs (exit 0, identical on re-run) |

Unicorn 2.1.4 was used; a whole-memory read hook in that version applies stub returns late, so the
harness only hooks the watched ranges (E9107 §3.2).
