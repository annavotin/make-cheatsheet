// Machine Learning Systems and Hardware — example cheat sheet made with the make-cheatsheet skill
// Landscape A4, 8pt, 5 columns. Content order inside each subsection = priority:
// formulas, then definitions, then examples.
//
// Build:  typst compile example/mlsys-cheatsheet.typ

#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge, node

#let size = 8pt
#let dark = rgb("#2e3e50")
#let pale = rgb("#eceff1")

#set page(paper: "a4", flipped: true, margin: (x: 5mm, y: 5mm), columns: 5)
#set columns(gutter: 3mm)
#set text(size: size, font: "New Computer Modern", hyphenate: true)
#set par(justify: true, leading: 0.2em, spacing: 0.2em)
#set list(indent: 0.3em, body-indent: 0.3em, spacing: 0.2em, tight: true)
#set enum(indent: 0.3em, body-indent: 0.3em, spacing: 0.2em, tight: true)
#set table(inset: 0.2em, stroke: 0.5pt + black)
#show table.cell.where(y: 0): set text(weight: "bold")
#show table.cell: set par(justify: false)
#show table: it => block(breakable: false, it)
#show math.equation: set text(weight: "bold")
#show math.equation.where(block: true): set block(above: 0.25em, below: 0.25em)
#show raw: set text(font: "DejaVu Sans Mono", size: size * 0.92)

// Section bar: dark, rounded, white bold text.
#show heading.where(level: 1): it => block(
  width: 100%,
  fill: dark,
  radius: 1.5pt,
  breakable: false,
  sticky: true,
  inset: (x: 0.4em, y: 0.2em),
  above: 0.35em,
  below: 0.2em,
  text(size: size * 1.3, weight: "bold", fill: white, it.body),
)
// Subsection bar: pale grey, rounded, dark bold text.
#show heading.where(level: 2): it => block(
  width: 100%,
  fill: pale,
  radius: 1pt,
  breakable: false,
  sticky: true,
  inset: (x: 0.35em, y: 0.08em),
  above: 0.25em,
  below: 0.15em,
  text(size: size * 1.1, weight: "bold", fill: dark, it.body),
)

// Bold run-in label, e.g. #t[Arithmetic intensity:] FLOPs / bytes.
#let t(body) = text(weight: "bold", body)
// A trap worth boxing (only for mistakes that keep recurring).
#let warn(body) = block(
  width: 100%,
  fill: rgb("#fdecea"),
  radius: 1pt,
  breakable: true,
  inset: (x: 0.3em, y: 0.15em),
  above: 0.2em,
  below: 0.2em,
  [#text(fill: rgb("#b3261e"), weight: "bold")[⚠ ]#body],
)

= 1: Workload Analysis
== Counting Rules & Units
#t[FLOP:] mult = add = 1 FLOP; FMA = 2. Dot product of length $n$: $2n − 1$ ($2n$ with bias). #t[Rule:] FLOPs = \#outputs × (2 · len − 1).
#t[Bytes/elem:] FP32 4 · FP16/BF16 2 · FP8/INT8 1 · INT4 0.5. #t[Units:] T $= 10^12$, G $= 10^9$, GiB $= 2^30$. Time = bytes / BW; energy = bits × pJ/bit.
// end:units
== Linear & Conv Layers
#table(
  columns: (auto, 1fr, auto),
  [layer], [FLOPs (no bias)], [params],
  [FC], [$B N_"out" (2 N_"in" − 1)$ \ bias: $2 B N_"in" N_"out"$], [$N_"in" N_"out"$ \ $+ N_"out"$],
  [2D conv], [$H_o W_o N_f$ \ $· (2 K_h K_w N_c − 1)$], [$K_h K_w$ \ $· N_c N_f$],
  [3D conv], [$D_o H_o W_o N_f ·$ \ $(2 K_d K_h K_w N_c − 1)$], [$K_d K_h K_w$ \ $· N_c N_f$],
  [depth- \ wise], [$H_o W_o N_c$ \ $· (2 K_h K_w − 1)$], [$K_h K_w N_c$],
  [point- \ wise], [$H_o W_o N_f$ \ $· (2 N_c − 1)$], [$N_c N_f$],
)
FC input $x ∈ ℝ^(B×N_"in")$. #t[Depth-wise] $N_f = N_c$; #t[point-wise] = 1×1. #t[Output:] $H_o = floor((H + 2p − K) slash s) + 1$ ("same": $H_o = H$). Bias: $+N_f$ params, +1 FLOP per output. #t[Separable] (depth-wise + 1×1) ≈ $1 slash N_f + 1 slash K^2$ of standard.
#t[Conv vs FC:] parameter efficiency (spatial locality) and translation invariance (shared weights). #t[3D vs 2D:] the kernel also slides over time/depth, so one op captures motion or volumetric correlations.
#t[Depth-wise ≠ faster on GPU:] independent channels → tiny kernels, low occupancy; each weight serves one channel → low OI, memory-bound (MobileNetV2: 9× fewer FLOPs, only 2–3× faster). Still good on edge.
#t[Residual] $y = f(x) + x$: the skip path keeps gradients alive → very deep nets.
// end:conv
== Attention
$Q = X W_q$, $K = X W_k$ ($L × d_k$), $V = X W_v$ ($L × d_v$), $A = "softmax"(Q K^⊤ slash sqrt(d_k))$, $O = (A V) W_o$.
#table(
  columns: (auto, 1fr),
  [stage], [FLOPs (no bias)],
  [params], [$2 d d_k + d d_v + d_v d$ ($= 4 d^2$ if equal)],
  [Q, K, V proj], [$2 L d_k (2d − 1) + L d_v (2d − 1)$],
  [$Q K^⊤$], [$L^2 (2 d_k − 1)$],
  [scale], [$L^2$],
  [softmax], [$L(3L − 1)$: per row $L$ sub, $L − 1$ add, $L$ div; + $L^2$ exp (separate)],
  [$A V$], [$L d_v (2L − 1)$],
  [out proj], [$L d (2 d_v − 1)$, $W_o ∈ ℝ^(d_v × d)$],
)
#t[Masks:] full $L^2$ scores, causal $L(L + 1) slash 2$, both $O(L^2)$. #t[Total] ≈ $8 L d^2 + 4 L^2 d$ (quadratic wins once $L > 2d$). #t[$h$ heads] ($d_k = d slash h$): same projections; scores $h L^2 (2 d_k − 1)$.
#t[KV cache] $= 2 · n_"layers" · n_"kv" · d_"head" · L · B · "bytes"$. Makes a decode step $O(L d)$, not $O(L^2 d)$; grows with $B · L$ → caps the batch size.
#t[e.g.] KV cache, 80 layers, 8 KV heads, $d_"head" = 128$, FP16: 320 KB per token → 8k context ≈ 2.6 GB per sequence. #t[Transformer block] (std): attention $8 L d^2 + 4 L^2 d$ + FFN ($d → 4d → d$) ≈ $16 L d^2$. #t[Stable softmax:] $p_i = e^(z_i − m) slash sum_j e^(z_j − m)$, $m = max z$.
#t[vs RNN] ($h_t = σ(x_t U + h_(t−1) V)$: sequential, vanishing gradients): parallel over the sequence, direct long-range attention. $sqrt(d_k)$ stops the softmax saturating; masking = −∞ before the softmax.
#table(
  columns: (0.9fr, 1fr, 1.1fr),
  [mask], [architecture], [use / limits],
  [fully visible], [encoder (BERT)], [understanding; ✗ generation],
  [causal], [decoder (GPT)], [generation; ✗ bidirectional],
  [prefix + causal], [prefix decoder], [prompt visible, output causal],
  [cross-attention], [enc–dec (T5)], [Q from decoder, K, V from encoder],
)
// end:attention
== Roofline Model
$ P = min(P_"peak", "BW" × "OI") \ "OI" = "FLOPs" / "bytes" quad "OI"^* = P_"peak" / "BW" $
Turning point $("OI"^*, P_"peak")$: left of it #t[memory-bound] (slope BW), right of it #t[compute-bound] (flat). #t[Bytes] = read every input and weight, write every output, once each.
#table(
  columns: (1fr, 1.1fr, auto),
  [op (FP32)], [FLOPs / bytes], [OI],
  [GEMV $N × N$], [$2 N^2 slash 4 N^2$], [≈ 0.5],
  [GEMM $N^3$], [$2 N^3 slash 12 N^2$], [$N slash 6$],
  [$B$ GEMVs], [$2 B N^2 slash$ \ $(4 N^2 + 8 B N)$], [≈ $B slash 2$],
)
#t[Linear layer] $W ∈ ℝ^(K × N)$, $b$ bytes/elem. Decode: $I = N(2K − 1) slash b(K N + K + N) ≈ 2 slash b$ → memory-bound. Prefill, $L_p$ tokens: $I = N L_p (2K − 1) slash b(K N + K L_p + N L_p) ∝ L_p$ → compute-bound. Batching $B$ decodes: $I ≈ 2B slash b$.
#t[Raise OI:] reuse, batching, fusion, tiling, fewer bytes (quantisation). The same op can be memory-bound on one machine and compute-bound on another.
#t[e.g.] (mock) NPU-1 10 TB/s, 50 TFLOP/s → turning point (5, 50); NPU-2 50 TB/s, 10 TFLOP/s → (0.2, 10). OI 30 is right of both → compute-bound on both (50 and 10 TFLOP/s).
// end:roofline

= 2: ML Compiler & Mapping
== Front-ends & Compilation Stack
#t[Stack:] front-end API → dataflow graph → IR → graph/tensor optimisations → kernels (vendor libraries or custom) → hardware. FLOPs ≠ speed, so the compiler maps ops onto the hardware.
#table(
  columns: (auto, 1fr, 1fr),
  [], [imperative (eager)], [declarative (graph)],
  [style], [build-and-execute (PyTorch)], [build-then-execute (TF1 `Session`)],
  [pros], [easy debugging, Python control flow], [optimisable; distribution, batching],
)
// end:frontends
== Dataflow Graphs & Autodiff
#t[Node rules:] $∂(+)$ copies the seed to each input · $∂(−)$ copies, negating for the 2nd · $∂(×)$ multiplies by the #emph[other] operand · a tensor used $k$ times sums its $k$ gradients.
#t[Matmul] $Y = A B$, $A ∈ ℝ^(M × K)$, $B ∈ ℝ^(K × N)$, seed $G = ∂L slash ∂Y$:
#table(
  columns: (auto, auto, 1fr),
  [tensor], [shape], [FLOPs],
  [fwd $Y = A B$], [$M × N$], [$M N (2K − 1)$],
  [$∂L slash ∂A = G B^⊤$], [$M × K$], [$M K (2N − 1)$],
  [$∂L slash ∂B = A^⊤ G$], [$K × N$], [$K N (2M − 1)$; $M = 1$: outer product, $K N$],
)
#t[Shape rule:] $∂L slash ∂T$ has $T$'s shape; $G$ stays on its operand's side. Backward ≈ 2× forward FLOPs. #t[Chain] $y = x Q K$ with $h = x Q$ and $overline(a) = ∂L slash ∂a$: $overline(h) = G K^⊤$, $overline(K) = h^⊤ G$, $overline(Q) = x^⊤ overline(h)$, $overline(x) = overline(h) Q^⊤$.
#t[DAG:] tensor nodes (rectangles) carry the accumulated gradient, op nodes (circles), edges = dependencies. Training adds a backward DAG (autodiff in backward mode: one pass gives every gradient of a scalar loss). Backward ops reuse forward tensors, which is why activations are kept.
#block(breakable: false)[#t[Backward DAG,] mock shape $y = x_1 V − x_2 Q K$:
  #align(center, text(size: size * 0.75, diagram(
    spacing: (2mm, 3mm),
    node-stroke: 0.4pt,
    node-inset: 2pt,
    edge-stroke: 0.4pt,
    mark-scale: 60%,
    node((1.5, 0), [$overline(y) = g$ · 1×128], corner-radius: 1pt),
    node((1.5, 1), [$∂(−)$], shape: fletcher.shapes.circle),
    edge((1.5, 0), (1.5, 1), "-|>"),
    node((0.5, 2), [$∂(×)$], shape: fletcher.shapes.circle),
    node((2.5, 2), [$∂(×)$], shape: fletcher.shapes.circle),
    edge((1.5, 1), (0.5, 2), "-|>", label: $g$),
    edge((1.5, 1), (2.5, 2), "-|>", label: $−g$),
    node((0, 3), [$overline(x)_1 = g V^⊤$ \ 1×64], corner-radius: 1pt),
    node((1, 3), [$overline(V) = x_1^⊤ g$ \ 64×128], corner-radius: 1pt),
    node((2, 3), [$overline(h) = −g K^⊤$ \ 1×32], corner-radius: 1pt),
    node((3, 3), [$overline(K) = h^⊤(−g)$ \ 32×128], corner-radius: 1pt),
    edge((0.5, 2), (0, 3), "-|>"),
    edge((0.5, 2), (1, 3), "-|>"),
    edge((2.5, 2), (2, 3), "-|>"),
    edge((2.5, 2), (3, 3), "-|>"),
    node((2, 4), [$∂(×)$], shape: fletcher.shapes.circle),
    edge((2, 3), (2, 4), "-|>"),
    node((1.5, 5), [$overline(x)_2 = overline(h) Q^⊤$ \ 1×128], corner-radius: 1pt),
    node((2.5, 5), [$overline(Q) = x_2^⊤ overline(h)$ \ 128×32], corner-radius: 1pt),
    edge((2, 4), (1.5, 5), "-|>"),
    edge((2, 4), (2.5, 5), "-|>"),
  )))
  FLOPs: $overline(x)_1$ $64 · 255$ · $overline(V)$ 8,192 · $overline(h)$ $32 · 255$ · $overline(K)$ 4,096 · $overline(x)_2$ $128 · 63$ · $overline(Q)$ 4,096 → 48,928 (+128 to negate $g$).]
// end:dataflow
== ML IR & MLIR
#t[Why an IR:] the DAG lacks optimisation metadata (layout, loops). Principles: abstraction · layered IRs · gradual lowering. #t[PyTorch:] FX graph (fusion, constant folding) → Aten/Prims (type promotion, broadcasting) → Inductor loop IR (loop fusion, unrolling, layout). #t[MLIR] (Google 2019): infrastructure for custom IRs; multi-level, progressive lowering, #t[dialects] (namespaced ops and types); cost: complexity, learning curve.
// end:ir
== Graph & Tensor Optimisation
#t[Fusion:] merge ops (Linear + ReLU) → fewer launches, less memory traffic. #t[Constant folding:] $x + 3 × 2 → x + 6$ at compile time.
#t[Tiling] (examinable): tiles fit in cache → locality (temporal, spatial), parallel tiles, reuse. Costs: on-chip memory for partial results, cache limits, edge tiles. Reuse $= M_c N_c slash (M_c + N_c)$ mults per loaded element ($K_c$ cancels): strips 0.5, $m × m$ squares $m slash 2$.
#t[Best tile:] maximise $M_c$, $N_c$ while the accumulator fits; keep $K_c$ small (cancels out of reuse, costs cache). Tiling changes reuse, not total work ($M N K$ mults).
#t[Fusion e.g.] (ref.) row softmax on $M × N$ as 5 kernels: read $5 M N + 2M$, write $3 M N + 2M$. Fused: read $M N$, write $M N$.
// end:tiling
== Kernel Execution & Codegen
#t[Vendor libraries] (cuBLAS, cuDNN, MKL): fast, no codegen, but can't fuse across ops. #t[Custom codegen] (CUDA, Triton, C++ → LLVM): fusion, layout, tiling, but complex.
// end:kernels

= 3: GPU
== GPU Architecture
#t[Warps/block] $= ceil(T_"blk" slash 32)$; total warps = blocks × warps/block. A block is ≤ 1024 threads.
#t[Peak] = \#SM × units/SM × FMA/cycle × 2 × $f$. Tensor Cores: FP8 2×, FP4 4× the FP16 rate.
#t[Blocks/SM] = the minimum over resources of ⌊SM capacity / per-block use⌋: threads $floor(T_"SM" slash T_"blk")$, registers $floor(R_"SM" slash (T_"blk" R_"thr"))$, shared memory $floor(S_"SM" slash S_"blk")$, block cap. #t[Occupancy] = blocks × $T_"blk" slash 32$ / max warps.
#t[Why a GPU:] DL is matmul, massively parallel, and CPUs have little compute parallelism → GPUs exploit #t[TLP]. #t[Why NVIDIA:] software (CUDA, cuDNN, NCCL, Nsight). ILP / TLP / DLP; Flynn: SISD, SIMD, MISD, MIMD.
#t[SM:] CUDA cores (INT32 + FP32) · SFUs (exp, sin; fewer) · LD/ST units · Tensor Cores (Volta+).
#table(
  columns: (auto, auto, 1fr),
  [memory], [scope], [notes],
  [registers], [thread], [1 cycle, banked],
  [L1 / shared], [block], [SRAM, ≈20–30 cycles; shared is programmer-managed],
  [L2], [all SMs], [hardware cache],
  [global (HBM)], [device], [100s of cycles],
)
#t[Warp] = 32 threads, one instruction (SIMT): the unit of issue, divergence and coalescing. #t[Divergence:] branches within a warp serialise; a split on a warp boundary is free. Rule: branch on something that's constant across a warp (usually `threadIdx.y` in 2-D blocks, or `threadIdx.x / 32`). #t[Latency hiding:] the scheduler switches to another resident warp when one stalls → occupancy matters.
#t[Rules of thumb:] full occupancy needs ≤ $R_"SM" slash T_"SM"$ regs/thread (65,536 / 2048 = 32). Waves = ⌈blocks / (blocks per SM × SMs)⌉.
#t[e.g.] (T3, B200: 148 SMs, 1.965 GHz) FP32 peak $= 148 · 128 "cores" · 2 · 1.965 × 10^9 = 74.4$ TFLOPS. Occupancy for 128 threads, 96 regs, 32 KiB smem on an SM with 2048 threads / 65,536 regs / 228 KiB / 32 blocks: threads 16, regs $floor(65536 slash (128 · 96)) = 5$, smem 7 → 5 blocks (register-limited) = 20 warps / 64 = 31%.
// end:gpuarch
== CUDA Programming
#t[Host:] `cudaMalloc` → `cudaMemcpy` H→D → `kernel<<<grid, block>>>` → D→H → `cudaFree`. Thread → block (shared memory, `__syncthreads`) → grid. `i = blockIdx.x*blockDim.x + threadIdx.x`; row-major $A[r][c]$ at $r · "cols" + c$.
#t[Mapping] (exam): thread → pixel, block → frame, grid → video; image: block per region; graph: block per sub-graph. Work that must cooperate goes in one block.
#block(
  breakable: false,
)[#t[Coalescing:] a warp = 32 consecutive `threadIdx.x`; memory moves in 32 B sectors (8 floats); efficiency = bytes requested / fetched.
  #table(
    columns: (1fr, auto, auto),
    [access (4 B)], [sectors], [eff.],
    [`x[lane]`], [4], [100%],
    [`x[lane+1]`], [5], [80%],
    [`x[2*lane]`], [8], [50%],
    [`x[32*lane]`], [32], [12.5%],
    [AoS `p[i].x` (16 B)], [16], [25% → SoA],
  )]
#t[GEMM:] `threadIdx.x` must index the contiguous dimension (else each lane hits a new row). #t[Shared-memory tiles] (size $T$): load A and B tiles cooperatively, `__syncthreads()`, compute, `__syncthreads()`; each A element is fetched $N slash T$ times, not $N$.
#t[Bank conflicts:] 32 banks × 4 B, bank = word mod 32; $n$ words in one bank → $n$× serialised; the same word is a broadcast. `tile[tx][ty]` → 32-way; padding to `[32][33]` fixes it.
// end:cuda
== Custom Kernels & FlashAttention
#t[Why custom:] new hardware, new ops, fusion. #t[FlashAttention:] fusion (no $L × L$ matrix in HBM) · block tiling of Q, K, V in SRAM with online softmax (running max $m$ and sum $ℓ$, rescaled by $e^(m − m')$) · S and P recomputed in the backward pass. Memory $O(L)$, not $O(L^2)$.
#t[PyTorch binding:] `PYBIND11_MODULE`; JIT (quick) or setuptools (distributable).
// end:custom

= 4: AI Hardware
== ML Hardware Basics
#t[Big picture:] FLOPs and params keep growing (Bitter Lesson: methods that use compute win) while Moore's law slows → gains now come from architecture (DSAs, FPGA/CGRA). Principles: DSA · abstraction (MLIR) · make the common case fast (profile) · parallelism, pipelining · memory hierarchy.
#t[Amdahl:] speedup $= 1 slash ((1 − p) + p slash s)$, max $1 slash (1 − p)$.
#t[PPA:] performance (latency vs throughput) · power · area. #t[von Neumann:] one memory for instructions and data; #t[Harvard:] separate.
#t[Memory:] registers → SRAM (6T, fast, area-hungry) → DRAM (1T1C, dense, refresh) → flash/disk. HBM: high BW, low pJ/bit, costly packaging (cloud, not edge). #t[Memory wall:] processor speed outgrew memory speed → stalls.
// end:hwbasics
== Systolic Arrays & TPU
#t[Why DSAs:] GPUs waste energy on generality (instruction decode). #t[Systolic array]: PEs (Processing Elements) pass data to neighbours instead of broadcasting (no long fan-out wires) → regular GEMM, local reuse; the TPU's matrix unit. PE = input, weight and accumulator registers + MAC. Inputs are skewed.
#t[Output-stationary timing:] $C_(i j)$ ready at $i + j + K$ (0-based); an $M × N$ array finishes at $(M − 1) + (N − 1) + K$.
#table(
  columns: (1fr, 1fr, 1fr),
  [dataflow], [pros], [cons],
  [output-stationary (C stays)], [no weight preload; large $K$], [output drain cycles; low weight reuse],
  [weight-stationary (weights stay)], [weight reuse; partial sums stream out], [weight preload cycles],
)
#table(
  columns: (1fr, 1fr, 1fr),
  [conv mapping], [pros], [cons],
  [im2col → GEMM], [general], [im2col overhead; duplicated data],
  [line buffer (stream $K$ rows)],
  [each pixel read once, reused by $K^2$ windows],
  [inflexible for varied kernel sizes],
)
#t[im2col] matrix: $(H_o W_o) × (K_h K_w N_c)$; each pixel copied up to $K_h K_w$ times.
#t[Line buffer steps:] stream $K$ rows in, one pixel per cycle; slide the $K × K$ window right; to move down, evict the oldest row and read one new row.
// end:systolic
== Scale-up vs Scale-out
#t[Scale-up:] more compute in one node, shared memory, NVLink/NVSwitch. #t[Scale-out:] more nodes with their own memory, InfiniBand or optical (TPUv4).
// end:scale
== FPGAs & CGRAs
#table(
  columns: (auto, 1fr, 1fr),
  [], [FPGA (fine-grained)], [CGRA (coarse-grained)],
  [unit], [bit-level LUTs, DSP MACs, BRAM], [word-level ALUs and MACs],
  [reconfig], [new bitstream (≈3 s)], [registers / control state (fast)],
  [pro], [any logic; low-latency edge AI], [higher clock],
  [con], [routing overhead, below 300 MHz], [less flexible],
)
// end:fpga

= 5: Efficient ML
== Number Formats
#t[FP fields:] sign $s$ · exponent field $E$ ($n$ bits) · mantissa $M$ ($m$ bits) · $"bias" = 2^(n−1) − 1$. A hidden bit (not stored) goes in front of $M$: significand $1.M = 1 + M slash 2^m$ or $0.M = M slash 2^m$, reading $M$ as an integer.
#table(
  columns: (auto, 0.8fr, 1.5fr),
  [case], [when], [value],
  [normal], [$E ≠ 0$, not all 1s], [$(−1)^s × 1.M × 2^(E − "bias")$],
  [subnormal],
  [$E = 0$, $M ≠ 0$],
  [$(−1)^s × 0.M × 2^(1 − "bias")$. Exponent fixed at $1 − "bias"$ (not $0 − "bias"$); only $M$ varies],

  [zero], [$E = 0$, $M = 0$], [±0],
  [∞, NaN], [$E$ all 1s], [$M = 0$ → ±∞; $M ≠ 0$ → NaN],
)
#t[Why subnormals:] with a hidden 1, nothing below the smallest normal $1.0 × 2^(1 − "bias")$ fits, so tiny values would underflow to 0. Subnormals fill that gap evenly.
#t[e.g.] E3M2, bias $2^2 − 1 = 3$. `0 010 11` (normal): $E = 2$, $1.11_2 = 1.75$ → $1.75 × 2^(2 − 3) = 0.875$. `0 000 11` (subnormal): $0.11_2 = 0.75$ → $0.75 × 2^(1 − 3) = 0.1875$.
#table(
  columns: (1fr, auto, auto, auto, auto),
  [format], [exp $n$], [mant $m$], [bias], [digits],
  [FP64], [11], [52], [1023], [15–16],
  [FP32], [8], [23], [127], [6–7],
  [FP16], [5], [10], [15], [3–4],
  [BF16], [8], [7], [127], [2–3],
  [FP8 E5M2], [5], [2], [15], [1–2],
  [FP8 E4M3], [4], [3], [7], [2–3],
  [FP4 E2M1], [2], [1], [1], [1],
)
#t[e.g.] FP16 `0 10010 1000000000`: $E = 18$, bias 15 → $1.5 × 2^3 = 12$. INT4 two's complement `1011` $= −8 + 3 = −5$.
More mantissa → precision; more exponent → range. E4M3 for forward, E5M2 for backward.
#t[Fixed point:] $(−1)^s (sum_(i=0)^(p−1) "Int"_i 2^i + sum_(j=0)^(q−1) "Frac"_j 2^(j − q))$. #t[Integers, $t$ bits:] unsigned $[0, 2^t − 1]$ · two's complement $[−2^(t−1), 2^(t−1) − 1]$ · sign-magnitude $[−(2^(t−1) − 1), 2^(t−1) − 1]$.
#t[BF16:] FP32's exponent, 7-bit mantissa. #t[Block FP / MX:] a block shares one exponent or scale (MXFP4 = E2M1 + a scale per 32). #t[Why low precision:] less memory and BW (FP32 → INT8 is 4×), cheaper integer maths, more FLOPs/mm².
// end:formats
== Quantization
$ r ≈ hat(r) = S(q − Z) \ q = "clip"("round"(r slash S) + Z, q_"min", q_"max") $
Symmetric: $Z = 0$, $S = max abs(r) slash q_"max"$. Asymmetric: $S = (r_"max" − r_"min") slash (q_"max" − q_"min")$, $Z = q_"min" − "round"(r_"min" slash S)$. #t[MSE] $= 1/n sum (x_i − hat(x)_i)^2$. A small $S$ gives dense levels but clips.
#t[Log:] $r = "sign"(q) · 2^(−abs(q))$ (× $S$): wide range, multiplies become shifts. #t[K-means:] codebook of $N$ centroids + $log_2 N$-bit indices.
#t[Quantized matmul:] $X_3^q = Z_3 + M (X_1^q − Z_1)(X_2^q − Z_2)$, $M = S_1 S_2 slash S_3$; INT32 accumulate.
#table(
  columns: (auto, 1fr, 1fr),
  [axis], [option A], [option B],
  [paradigm], [PTQ: no retraining; accuracy loss], [QAT: fine-tune with fake quant; keeps accuracy; slow],
  [symmetry], [$Z = 0$: simple; wastes codes], [$Z ≠ 0$: full range; extra compute],
  [granularity], [per-tensor: little metadata, big error], [per-group / per-channel: less error, more metadata],
  [schedule], [static: fixed offline; drift hurts], [dynamic: adapts; runtime overhead],
  [mapping], [linear: uniform levels], [log / k-means: non-uniform],
)
#t[Fake quant] (QAT): quantise then de-quantise, compute in FP32. #t[Calibration:] pick $S$, $Z$ from data statistics (min–max, percentile, KL).
#t[Choose by metric:] latency → linear, per-tensor/group, static PTQ · accuracy at low bits → per-channel/group, QAT · memory-bound LLMs → 4–8-bit weights, KV-cache quantisation, group-wise scales.
// end:quant
== Pruning
#t[Sparsity] = \#zeros / total · #t[compression] = total / \#non-zero. #t[Threshold] $abs(w) ≤ s$ → 0 (ties count); minimum $s$ for $k$ zeros = the $k$-th smallest $abs(w)$.
Train → prune small weights → retrain, iterating (over-parameterised nets; Optimal Brain Damage).
#table(
  columns: (auto, 1fr, 1fr),
  [granularity], [pro], [con],
  [point-wise], [highest sparsity], [hard to accelerate],
  [channel / head], [dense regular shapes], [coarse; accuracy loss],
  [layer], [big latency cut], [needs retraining],
  [expert (MoE)], [drop unused experts], [MoE only],
)
#t[Structured:] remove whole channels, filters, heads or blocks → stays dense → real speed-up on standard hardware. #t[N:M (2:4)] is semi-structured (Ampere sparse Tensor Cores). Static (fixed pattern) vs dynamic (input-dependent, overhead).
#t[e.g.] (mock) 4×4 $abs(w)$ sorted: 0, .03, .10, .11, .12, .25, .30, .40 | .48, .49, .50, .52, .60, .62, .80, .90. $s = 0.5$ → 11 zeros (0.50 counts) = 68.75%. Exactly 50% → minimum $s = 0.40$.
// end:pruning
== Efficient Operators
#t[KV per token per layer:] MHA $H(d_k + d_v)$ · GQA $g(d_k + d_v)$ · MQA $d_k + d_v$. #t[MQA:] all heads share K and V (less memory, accuracy drop); #t[GQA:] $g$ groups, in between (LLaMA-2). Designed-in efficiency: depth-wise conv.
// end:effops
== NAS & HW Co-design
#t[Levels:] bit (quantisation) → tensor (pruning) → operator → architecture (NAS). #t[RL NAS] (Zoph & Le): RNN controller, reward = accuracy, REINFORCE; 800 GPUs × 28 days. #t[Search cost] = evaluation (→ proxies: small data, few epochs, predictors) + search efficiency (evolutionary, Bayesian, gradient-based).
#t[DARTS:] softmax over the candidate ops on each edge, $overline(o)(x) = sum_o "softmax"(α)_o · o(x)$; gradient steps on $α$ and $w$; keep $"argmax" α$. Memory-hungry, not hardware-aware. #t[ProxylessNAS:] samples one path, latency in the loss.
// end:nas

= 6: Distributed ML
== Communication Collectives
#block(breakable: false)[4 ranks, $a_0 = [1, …, 4]$, $a_1 = [5, …, 8]$, …; sum $= [28, 32, 36, 40]$.
  #table(
    columns: (auto, 1.4fr, 1fr),
    [op], [result], [e.g.],
    [broadcast], [root's data → all], [all $a_"root"$],
    [scatter], [root's chunk $i$ → rank $i$], [—],
    [gather], [root gets all, concatenated; others unchanged], [root 2: $[1, …, 16]$],
    [reduce], [root gets the sum; others unchanged], [root 0: $[28, …, 40]$],
    [all-gather], [all get the concatenation], [all $[1, …, 16]$],
    [reduce-scatter], [sum; rank $i$ keeps chunk $i$], [$r_0 = [28]$ …],
    [all-reduce], [all get the sum (= RS + AG)], [all $[28, …, 40]$],
    [all-to-all], [rank $i$'s chunk $j$ → rank $j$], [$r_0 = [1, 5, 9, 13]$],
  )]
#t[Ring all-reduce] ($P$ ranks, $N$ bytes): reduce-scatter then all-gather, $P − 1$ steps each, one $N slash P$ chunk per step. Each rank sends $2(P − 1) N slash P$, flat in $P$ (no hotspot, unlike a parameter server).
$ T = 2(P − 1) α + (2(P − 1)) / P · N / B $
Small $N$: latency term dominates; large $N$: bandwidth term → $2N slash B$. #t[e.g.] (T6) $P = 8$, $N = 1$ GiB, $B = 50$ GiB/s, $α = 2$ μs: $28$ μs + $(14 slash 8)(1 slash 50)$ s = 35 ms → $T ≈ 35.03$ ms.
#block(
  breakable: false,
)[#t[Ring, 4 ranks:] chunks $c_0, …, c_3$; cell = chunk rank $r$ sends to $r + 1$, which adds (RS) or overwrites (AG).
  #table(
    columns: (auto, 1fr, 1fr, 1fr, 1fr),
    [step], [$r_0$], [$r_1$], [$r_2$], [$r_3$],
    [RS 1], [$c_0$], [$c_1$], [$c_2$], [$c_3$],
    [RS 2], [$c_3$], [$c_0$], [$c_1$], [$c_2$],
    [RS 3], [$c_2$], [$c_3$], [$c_0$], [$c_1$],
    [owns], [$c_1$], [$c_2$], [$c_3$], [$c_0$],
    [AG 1–3], [$c_1 c_0 c_3$], [$c_2 c_1 c_0$], [$c_3 c_2 c_1$], [$c_0 c_3 c_2$],
  )]
// end:collectives
== Parallelism Strategies
#table(
  columns: (auto, 1fr, auto),
  [type], [what is split], [collective],
  [data], [the batch; full model per GPU], [all-reduce],
  [tensor], [one layer's weights], [all-reduce],
  [pipeline], [layer blocks + micro-batches], [P2P],
  [sequence], [LayerNorm/dropout along tokens], [RS + AG],
  [expert], [MoE experts], [all-to-all],
  [FSDP (ref.)], [params, grads, optimiser state], [AG + RS],
)
#t[Micro-batching] (pipeline parallelism, GPipe): split the batch so the stages overlap → smaller bubble. Bubble $= (P − 1) slash (M + P − 1)$ for $P$ stages and $M$ micro-batches (std).
#t[e.g.] 4 stages: 1 batch → bubble $3 slash 4 = 75%$; 4 micro-batches → $3 slash 7 ≈ 43%$; 16 → $3 slash 19 ≈ 16%$.
#t[Sync] (barrier, fresh gradients, stragglers) vs #t[async] (no waiting, stale gradients). TP: $f$ = identity forward / all-reduce backward, $overline(f)$ the reverse.
#t[Why sync won] (TF paper): fast interconnect (fewer stragglers), ring all-reduce (no PS hotspot), large-batch recipes, determinism. #t[Backup workers:] run $n$, apply the first $m$ gradients → step time set by the $m$-th fastest.
#t[TP for an MLP] $Z = "GeLU"(X A) B$: split $A$ by columns ($Y_i = "GeLU"(X A_i)$, no communication), $B$ by rows ($Z = sum_i Y_i B_i$ → all-reduce). Attention splits by heads. #t[Single GPU:] no parallelism; GPT-3 175B in FP16 ≈ 350 GB.
#t[Memory per GPU] (training): weights + gradients + optimiser state (Adam 2×) + activations kept for backward; inference: weights + KV cache. Sharding these is what TP, PP and FSDP buy.
// end:parallel
== Federated Learning
#t[FedAvg:] $w_(t+1) = sum_k (n_k slash n) w_(t+1)^k$; local SGD ($E$ epochs, batch $B$) on a fraction $C$ of the clients each round. Loop: send weights → local training → send updates → aggregate. Issues: communication (compression), privacy (DP, HE), non-IID data, stragglers.
#table(
  columns: (auto, 1fr, 1fr),
  [], [cross-silo], [cross-device],
  [who], [few trusted institutions (hospitals, banks)], [massive numbers of phones, smart-home devices],
  [local data], [large], [small],
  [reliability], [high], [low (drop out)],
  [distribution], [less skewed], [highly unbalanced, non-IID],
)
// end:fl
== Model Merging
Extreme FL: no communication during training. Merge independently trained models (average weights fine-tuned from one base; task vectors $θ_"ft" − θ_"pre"$ add or remove skills).
// end:merging
== Disaggregated Serving
#t[TTFT] $= L_p slash R_p + "TPOT"$ · #t[E2E] $= L_p slash R_p + L_o · "TPOT"$.
#table(
  columns: (auto, 1fr, 1fr),
  [], [prefill], [decode],
  [work], [whole prompt at once; builds KV], [one token per step],
  [op, bound], [GEMM, compute-bound], [GEMV (OI ≈ 1), memory-bound],
  [metric], [TTFT], [TPOT],
)
#t[e.g.] (T6) $R_p = 4000$ tok/s, TPOT 8 ms, $L_p = 1000$, $L_o = 200$: TTFT $0.25 + 0.008 = 0.258$ s; E2E $= 0.25 + 200 · 0.008 = 1.85$ s.
#t[Why disaggregate:] the phases want different hardware and interfere. #t[Splitwise:] prompt / token / mixed pools + a scheduler; KV sent over InfiniBand. #t[DistServe:] picks instance counts, parallelism and placement.
#t[SLO] = percentile goal (P90 TTFT $< 0.5$ s) · #t[attainment] = fraction meeting it · #t[goodput] = max rate within it · SLA = target threshold.
#t[KV-cache pressure:] GQA/MQA · KV quantisation · PagedAttention (fixed-size blocks, no fragmentation) · eviction/recompute · offload to host · disaggregation.
// end:serving
== Scaling Laws
#t[Kaplan:] loss is a power law in compute, data and params. #t[Chinchilla:] scale params and tokens equally (≈20 tokens/param, std). #t[Test-time scaling:] internal (RL → long chain-of-thought) or sample-based (Best-of-N + verifier, MCTS, reward-guided search).
// end:scaling

= Variable Index
#set par(justify: false)
By subsection; a letter changes meaning between them. Symbols defined beside their formula are not repeated.

#t[FC / conv:] $B$ batch · $N_"in", N_"out"$ input, output features · $H, W$ input height, width · $H_o, W_o, D_o$ output height, width, depth · $N_c$ input channels · $N_f$ filters (= output channels) · $K_h, K_w, K_d$ kernel height, width, depth · $K$ square kernel side · $p$ padding · $s$ stride.

#t[Attention:] $L$ sequence length (tokens) · $d$ model width · $d_k$ query/key width · $d_v$ value width · $A$ attention weights, $L × L$ · $h$ heads · $n_"kv"$ KV heads · $d_"head"$ width per head · $z_i$ logit, $m$ row max · RNN: $h_t$ hidden state, $U, V$ weights.

#t[Roofline:] $P$ attained FLOP/s · BW memory bandwidth (B/s) · OI (= $I$) operational intensity · $"OI"^*$ turning point · linear layer $W$: $K$ input, $N$ output features.

#t[Autodiff:] $K$ inner (summed) dim · $L$ scalar loss, not sequence length.

#t[Tiling:] $M_c, N_c, K_c$ tile sizes along $M, N, K$.

#t[GPU:] $T_"blk"$ threads per block · $T_"SM", R_"SM", S_"SM"$ max threads, registers, shared memory per SM · $R_"thr"$ registers per thread · $S_"blk"$ shared memory per block · $f$ clock frequency.

#t[CUDA:] `lane` index in the warp, 0–31 · `tx`, `ty` = `threadIdx.x`, `.y`.

#t[Amdahl:] $p$ fraction of runtime sped up · $s$ speedup of that part.

#t[Systolic:] $C_(i j)$ output at row $i$, column $j$ · $K$ inner dim · $M × N$ PE array · line buffer: $K$ kernel side.

#t[Fixed point:] $p$ integer bits · $q$ fraction bits · $t$ integer width.

#t[Quantization:] $r$ real value · $hat(r)$ de-quantised value · $q$ integer code · $S$ scale (real step per code) · $Z$ zero point (code for real 0) · $q_"min", q_"max"$ code range (INT8: −128, 127) · $x_i, hat(x)_i$ original, reconstructed · $N$ centroids · matmul: $X_1^q, X_2^q$ input codes, $X_3^q$ output codes, $S_i, Z_i$ those of $X_i$, $M$ combined rescale.

#t[Efficient ops:] $H$ heads · $g$ KV groups.

#t[DARTS:] $α$ architecture weights, one per candidate op per edge · $w$ network weights · $o$ candidate op.

#t[Ring all-reduce:] $N$ bytes on each rank · $α$ latency per step · $B$ link bandwidth.

#t[TP (MLP):] $A$ 1st weight (column-split) · $B$ 2nd weight (row-split) · $Y_i$ GPU $i$'s partial activation · $f, overline(f)$ paired communication ops.

#t[FedAvg:] $w_t$ global model, round $t$ · $w_(t+1)^k$ client $k$'s model · $n_k$ client $k$'s samples · $n = sum n_k$ · $E$ local epochs · $B$ local batch · $C$ fraction of clients per round.

#t[Merging:] $θ_"pre"$ base weights · $θ_"ft"$ fine-tuned.

#t[Serving:] $L_p$ prompt tokens · $R_p$ prefill rate (tokens/s) · $L_o$ output tokens · TTFT time to first token · TPOT time per output token · E2E end-to-end latency.
// end:index
