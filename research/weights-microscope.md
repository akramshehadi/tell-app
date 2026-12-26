# Prior-art hunt: "Powers of Ten for a neural network"

Date of search: 2026-12-26. "Fetched" means I read the page. Nothing was installed or run, so feature claims are the authors' own.

## 1. Searches run

Web search (engine is US-only):

1. `zoomable visualization of every weight in an LLM, one pixel per parameter` (general web)
2. `view GGUF weights as image viewer tool` (general web)
3. `safetensors weights visualizer heatmap app explore tensor values zoom` (general web)
4. `site:github.com visualize LLM model weights as image GPU deep zoom gguf safetensors` (GitHub; the search ran it as plain keywords plus "github")
5. `Show HN: see the weights of a model, zoomable map of neural network parameters` (Hacker News)
6. `reddit LocalLLaMA I visualized all the weights of a model as an image` (Reddit; returned no Reddit results)
7. `Mac App Store GGUF viewer model weights inspector macOS app` (Mac App Store; returned no store listings)
8. `"model microscope" OR "weights explorer" OR "tensor atlas" neural network weights app` (general web)
9. `Product Hunt explore AI model weights visually app` (Product Hunt)
10. `Setapp neural network model viewer Mac weights` (Setapp)
11. `site:news.ycombinator.com visualizing LLM weights one pixel per weight gguf` (Hacker News)
12. `arbvis znation visualize model checkpoint tiles Hugging Face Space zoom every weight 2026` (general web)
13. `do LLM weight matrices look like noise or show structure when plotted as images blog` (general web)
14. `Netron tensor viewer weights values display large GGUF safetensors support 2026` (general web)
15. `apps.apple.com safetensors Core ML model weights viewer Mac app heatmap tensors` (Mac App Store)
16. `macOS native Metal app explore every weight of a local LLM MLX safetensors pixel map 2026` (general web)
17. `"one pixel per weight" model visualization` (general web)
18. `bbycroft LLM visualization alternative shows real weights full model; weightwatcher; TensorBoard image summary weights` (general web)
19. `Hugging Face safetensors tensor viewer on model page view values heatmap 2026` (Hugging Face)
20. `news.ycombinator.com Show HN LLM Microscope weights picture GGUF` (Hacker News)
21. `LocalLLaMA model weights picture tool "weights" zoom every tensor I made` (limited to reddit.com; **failed**, the domain is blocked to the search tool)
22. `visualizing LLM weights as images` (limited to news.ycombinator.com, hn.algolia.com)
23. `model weights viewer app` (limited to apps.apple.com)
24. `r/LocalLLaMA what do model weights look like as a picture GGUF quantized image patterns` (Reddit; no Reddit threads returned)
25. `what LLM weights look like as images stripes noise embedding dead dimensions visualization blog post weights art` (general web)
26. `Core ML mlmodel weights viewer mac app browse tensor values hex viewer for models binary template safetensors` (general web)
27. `"LLM City" render of all Kimi K3 weights tiles` (general web)
28. `Product Hunt OR Hacker News "model weights" visualizer "zoom in" every parameter desktop app launch 2025` (limited to producthunt.com, news.ycombinator.com)
29. `interpretability viewer raw weight matrix looks like noise "random" trained transformer weights visual inspection high-rank structure after SVD` (general web)

Also fetched: HN Algolia API query `weights one pixel` (first 100k characters only; nothing relevant).

**Coverage gap:** r/LocalLLaMA was not effectively searched. Check it by hand.

## 2. Closest existing things (closest first)

| Name | URL | What it actually does | Platform | How it differs from the idea |
|---|---|---|---|---|
| **LLM Microscope** (josesimas), fetched | https://github.com/josesimas/llm-microscope | Draws a whole GGUF (many quant types) or safetensors model as an image; one pixel per weight at full zoom; zoomed out, pixels aggregate (mean, RMS, max and others). Above about 56 px per weight the value is written in the cell. Status bar shows tensor, row, column, exact value and raw quant code. File is memory-mapped. Also model diffing, sorted view, 3D view, run panel. GPL-3.0, commits through 2026-12-10, 0 stars | Rust desktop GUI (egui with wgpu per `Cargo.toml`). macOS not stated; no releases, build with `cargo run --release` | This is the idea. Missing as far as documented: raw bit view, MLX-specific quantization, Core ML, packaged Mac app. Animated deep-zoom smoothness untested |
| **modelweightvis** (znation), fetched | https://github.com/znation/modelweightvis | Renders safetensors, GGUF, PyTorch files into a Leaflet tile pyramid; one pixel per tensor element at max zoom; architecture-aware layout; checkpoint diffs; experimental live importance. 0 stars | Rust CLI generating a web map; can deploy as HF Space | Pre-renders tiles rather than opening a file live; no documented per-value or bit readout. The related qwen-live Space (https://huggingface.co/spaces/znation/qwen-live) was asleep when fetched |
| **weightlab**, fetched | https://pypi.org/project/weightlab/0.1.0a2/ | Browser app with pan/zoom tiled heatmaps of a whole 2-D tensor and exact values in a selected region. Alpha, Nov 2026 | Python, local web | Safetensors only; per tensor, not one continuous whole-model map; no GGUF |
| **weights-viz** (justinchuby), fetched | https://github.com/justinchuby/weights-viz | Pinch-zoomable **byte map** of GGUF, safetensors, ONNX (up to 2 TiB), on-demand value samples, dtype bit-layout guide, comparison | Web PWA, VS Code | Maps bytes and file layout, not every value as a pixel. Very close on zoom, formats and bits |
| **LLM Brainscan** (ANU), fetched | https://cybernetics.anu.edu.au/projects/llm-brainscan/ | Every parameter (about 30M) of one small transformer on an 8K display, one pixel each, live during training | Art installation; code at https://github.com/ANUcybernetics/llm-brainscan | Fixed model, training view, no zoom or file opening |
| **WeightLab** (rajwardhanspimple), fetched | https://github.com/rajwardhanspimple/WeightLab | Numeric grid, heatmap, distributions, 3D atlas, IEEE bit and quant field editing. Early, 1 star | C++/Qt (Windows, Linux) and local web | Inspector views, no documented zoomable whole-model map; no native macOS |
| **Quanta**, fetched | https://github.com/ianzepp/quanta | Quantizer that plots original against reconstructed values for samples of a matrix | Native macOS SwiftUI, Apple Silicon | No image or zoom; samples only |
| **LLM City**, fetched | https://magik.net/llmcity/ | Zoomable 3D map where every Kimi K3 parameter is a tile | Web (WebGL2) | Same "fly through it" feel, but values are mock placeholders |
| **Tensor Viewer** (VS Code), unverified | https://marketplace.visualstudio.com/items?itemName=zovo.tensor-viewer | NPY/NPZ/safetensors stats and heatmaps | VS Code | Per array |
| **llm-visual-step-debugger**, unverified | https://github.com/Daisuke-US/llm-visual-step-debugger/releases/tag/v1.0.0 | Heatmaps with zoom to single values for GPT-2 and SmolLM2 | Unverified | Small models only |
| **ggufkit** `viz`, unverified | https://github.com/Areeb-Ali/ggufkit | Renders tensors to PNG, quant error maps | CLI | Static images |
| **tensv** / **ViewKit**, unverified | https://github.com/mranuplaal/tensv , https://viewkit.app/safetensors-viewer/ | Per-tensor heatmaps in browser | Web | Per tensor |
| **weight-shapes**, **gguf-visualizer**, unverified | https://github.com/Aero-by-AI/weight-shapes , https://github.com/Sultan-papagani/gguf-visualizer | Tensors as 3D point clouds | Web / local | Different representation |
| **weight-atlas**, fetched | https://github.com/Saga-AI-Labs/weight-atlas/ | Topographic renders of per-tensor statistics | Python | Aggregates, not raw values |
| **Showglass**, fetched | https://setapp.com/apps/showglass | File previewer listed on Setapp that claims a view for model weights; formats and depth not stated | macOS | Probably a metadata preview (unconfirmed) |
| **ModelPeek**, unverified | https://github.com/Ps23102004/ModelPeek | Quick Look preview for GGUF and safetensors | macOS | Metadata preview |
| **Netron**, fetched | https://github.com/lutzroeder/netron | Graph viewer; safetensors and Core ML supported, GGUF experimental. It has a tensor sidebar; how many values it shows I could not verify | Desktop and web | Architecture first |
| **bbycroft llm-viz**, search result only | https://github.com/bbycroft/llm-viz | 3D walkthrough of GPT inference; real weights only for a tiny model | Web | Teaching diagram |

Not specifically investigated: WeightWatcher, TensorBoard histograms/images, Hex Fiend templates.

## 3. Verdict

**SAME CORE EXPERIENCE EXISTS.** LLM Microscope documents opening real GGUF and safetensors model files and zooming from the whole model to one pixel per weight with exact values and raw quant codes; modelweightvis independently does the pixel-pyramid version. What appears open is product quality (a packaged, signed native Mac app, smooth Metal deep zoom, raw bits, MLX and Core ML), not the concept. Both projects have 0 stars, so neither shows any adoption, and I found no Mac App Store or Product Hunt equivalent, which is not proof that none exists.

## 4. What you would actually see

**Evidence that there is visible structure:**
- The LLM Microscope author's gallery (https://josesimas.com/llm-art/, fetched) reports visible repeating blocks, long token tables, rows and columns that stand out, tensor boundaries, expert stacks in MoE models, and fine-tune differences. It also says that sorted views are mostly near white because most weights are near zero, and that at 100B+ weights mainly the architecture remains visible.
- The LLM Microscope README (fetched) says most weights sit roughly within -0.1 to +0.1 in a bell-shaped spread.
- LLM Brainscan (fetched; small model trained from scratch): random speckle at initialisation, horizontal banding within the first day, then little visible change. See also https://zenodo.org/records/20780665.
- Mike X Cohen on GPT-2 embeddings (https://mikexcohen.substack.com/p/llm-breakdown-36-embeddings, unverified) shows stripes from dimensions with consistent offsets.

**Evidence that much of it looks like noise** (from search summaries, not read):
- Random-matrix analyses model trained weights as a learned low-rank signal plus a random-like bulk: https://arxiv.org/pdf/2410.17770
- That split is only approximate, because trained weights are heavy-tailed: https://arxiv.org/pdf/2608.07921
- SVD directions can be interpretable where raw matrices are not: https://www.lesswrong.com/posts/mkbGjzxD8d8XqKHzA/the-singular-value-decompositions-of-transformer-weight

**My inference:** expect fine-grained speckle up close, with structure mostly at the scale of rows, columns, embedding stripes and tensor boundaries. Zoomed out, a signed mean will wash to near zero, so RMS or max-magnitude aggregation matters. The cheapest test of whether the view is compelling is to run LLM Microscope on a model you care about before building anything.
