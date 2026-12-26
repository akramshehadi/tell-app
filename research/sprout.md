# Prior-art hunt: "raise your own stochastic parrot"

Date of search: 2026-12-26

## Searches run

WS = WebSearch tool. TF = TinyFish search (used for Reddit). HN = hn.algolia.com API.

1. `app that trains a small language model from scratch on your own writing and watch it learn live` (general web, WS)
2. `train your own tiny LLM Mac app drag and drop text files watch it generate from gibberish` (general web, WS)
3. `nanoGPT GUI mac app train on your own text` (general web, WS)
4. `LLM tamagotchi pet language model trained from scratch that grows as you feed it files` (general web, WS)
5. `"stochastic parrot" app raise your own parrot language model` (general web, WS)
6. `train a language model on your own text from scratch app macOS` (Mac App Store, apps.apple.com, WS)
7. `Show HN: watch a tiny transformer learn from your text in the browser` (Hacker News, WS)
8. `train your own language model from scratch on your writing no code app` (Product Hunt, WS)
9. `I made an app that trains a GPT from scratch on your own texts, watch it learn in real time` (Reddit, WS: **failed**, reddit.com is not accessible to this tool; see 23 and 24)
10. `Setapp app train local AI model on your own documents from scratch` (Setapp, WS)
11. `github desktop app train GPT from scratch on your data live sample output GUI MLX Apple Silicon SwiftUI` (GitHub, WS)
12. `browser demo paste text train a transformer live and watch samples improve microgpt playground` (general web, WS)
13. `reddit LocalLLaMA app I built to train a tiny GPT from scratch on your own writing and watch it babble then form words` (general web, WS)
14. `"baby AI" app raise your own language model from zero learns only from what you feed it, watch it grow up` (general web, WS)
15. `NeuralForge TokenLab app train tiny GPT on your own text on device iPhone Mac from scratch` (Mac App Store, WS)
16. `train GPT from scratch in browser your own text` (HN, Show HN tag)
17. `watch language model learn` (HN, Show HN tag, 2025 onward; only the first 100k characters of results were read)
18. `site:github.com char-rnn GUI desktop app drag your text watch the network learn live samples Electron SwiftUI "from scratch" diary` (GitHub, WS)
19. `web app paste your text messages or journal, neural network learns to write like you from random letters, live in browser char-rnn demo` (general web, WS)
20. `Product Hunt 2026 watch your own tiny AI learn to talk from your notes pet model trains on your Mac` (Product Hunt, WS)
21. `Mac App Store train tiny GPT from scratch on your own writing, live samples, checkpoint timeline app 2026` (Mac App Store, WS)
22. `tiny LLM from scratch your own writing app` (HN, 2025 onward; 0 hits)
23. `app train a tiny language model from scratch on your own text and watch it learn` (Reddit, TF)
24. `I made a pet LLM that learns from scratch from my files, watch it grow up` (Reddit, TF, 2025 onward)
25. `"watch it learn" tiny GPT app your own diary "from random noise" "to sentences" macOS 2026 on-device training pet` (general web, WS)
26. `virtual pet that is a neural network you train on your own text, scrub back through its childhood to see what it said` (general web, WS)
27. `LabLLM OR "Language Model Builder" OR "TinyBrain" 2026 Show HN macOS train language model from scratch app` (general web, WS)
28. `app fine-tunes a model on your messages to make a clone of you, Mac app drag in your writing 2026` (general web, WS)
29. `microgpt browser watch training` (HN, 2025 onward)
30. `LLM engine trains on any GPU C++ binary no PyTorch virtual pet whose brain is its own 120K-parameter model training on phone AGPL github` (general web, TF)
31. `desktop app train GPT-style models from scratch on your own machine or remote GPU CLI custom tokenizer github 2025` (general web, TF)

## Closest existing things

Ordered closest first. "Verified" means the listed page was fetched; no app was installed or run.

| Name | URL | What it does | Platform | How it differs |
|---|---|---|---|---|
| LabLLM | https://github.com/Greninja9257/LabLLM | Verified. Builds and trains small GPT-style models from scratch; imports TXT, JSON, JSONL, CSV and iMessage; live sample timeline during training; save and resume checkpoints. Beta. | Native macOS, Apple Silicon (MLX) | A lab with architecture and tokenizer controls (also fine-tuning, chat). No pet or age framing; drag-and-drop only planned; checkpoint timeline "in progress". |
| Language Model Builder | https://languagemodelbuilder.com/ (also https://flaviocopes.com/language-model-builder/) | Verified. From-scratch pretraining with your own datasets; samples saved at intervals and shown beside the loss chart; sample from any checkpoint; resume. Released July 2026 per search results. Free. | Native macOS 15+, Apple Silicon | A textbook-style course and pipeline. Own text is an option, not the premise. Saved samples are a partial version of "read what it said when younger". No pet. |
| microgpt-ts playground | https://github.com/dubzdubz/microgpt-ts (demo: https://microgpt-ts.vercel.app/) | Verified from the repo (demo not opened). Paste or upload your own text; GPT trains in the browser with live loss and samples. | Web | Educational toy scale, character level. The page mentions no persistence or history. |
| Train My Own GPT | https://www.trainmyowngpt.com/ | Verified. Upload a .txt (one entry per line), watch metrics and live samples, save and review past runs. Show HN March 2026. | Web | 5,248 parameters, 16-token context: makes name-like strings, not sentences in your style. |
| TinyBrain GPT Studio | https://nkthebass.itch.io/tinybraingpt-language-model-studio | Verified. From-scratch GPT studio; own data mixed with built-in datasets; periodic probes during training; chat mid-training; persistent checkpoints. Beta. | Windows, NVIDIA GPU | Windows only; 60M to 1B models on mostly bundled data; chatbot goal rather than imitating you. |
| Unnamed desktop app (r/SideProject, Dec 2025) | https://reddit.com/r/SideProject/comments/1pk9hfk/built_a_desktop_app_to_train_gptstyle_models_from | **Unverified** (snippet only): desktop app to train GPT-style models from scratch locally or on a remote GPU. | Desktop | Live-sample and own-text experience unknown. Worth checking by hand. |
| RecurrentJS character demo (Karpathy) | https://cs.stanford.edu/people/karpathy/recurrentjs/ | Verified. Put your own sentences in a box; RNN/LSTM learns character by character; model samples shown; save/load as JSON. | Web | Years-old developer demo of this core loop. No files, pet or history. |
| Char-Based-RNN | https://github.com/writerforight/Char-Based-RNN | Unverified (search summary): paste text, RNN learns online, generates in that style. | Python/Tkinter desktop | Script-run research toy; Turkish interface. |
| nanoGPT: Train GPT on Device | https://apps.apple.com/us/app/nanogpt-train-gpt-on-device/id6478601620 | Verified. Trains from random weights with live samples and loss. | iOS; lists Apple Silicon Mac, "not verified for macOS" | No own-corpus training described. |
| NeuralForge | https://apps.apple.com/at/app/neuralforge-learn-ai-by-doing/id6836345699?l=en-GB | Verified. Game-like course; paid tier pretrains a tiny GPT, including on pasted text (per search summary). | iPhone, iPad | A course, one level among many. |
| Tiny Mind | https://github.com/Swetlana-AI/tiny-mind | Verified. Trains a very small network on your pasted or imported text; shows next-token probabilities; neuron toggling. | Web | 12 hidden units; inspection tool, not a watch-it-grow experience. |
| TokenLab | https://apps.apple.com/us/app/tokenlab-build-train-llms/id6787263607 | Verified. Course with on-device from-scratch training and saved checkpoints. | iOS | Lessons first. |
| stochastic-parrot (bisks.net) | https://stochastic-parrot.bisks.net/ | Verified. Trains a one-layer model in the browser on a Bluesky account's posts. | Web | Already uses the "stochastic parrot" name and framing. Bluesky input only. |
| tlmGPT | https://complexity.zone/tlmgpt/ | Verified. Visualizes a tiny GPT training with live samples. | Web | Built-in sample corpora; no own text documented. |
| Big AI Brain | https://www.bigaibrain.com/ | Verified. From-scratch "baby AI" raised by public feeding. | Web | One communal model with moderated input, not your own. |
| Tarkh virtual pet | https://reddit.com/r/LocalLLM/comments/1uoe3z9/built_a_llm_engine_that_trains_on_any_gpu_nvidia (repo seen: https://github.com/RubenTorney/tarkh) | **Unverified** (snippet only): pet whose brain is its own 120K-parameter model, training on the phone. | Android | Pet framing with on-device training; training on user files unknown. |
| Household-conversation model (Reddit, Sept 2026) | https://reddit.com/r/claudexplorers/comments/1wbwgp3/i_trained_a_language_model_from_scratch_on_my_own | **Unverified** (snippet only): personal from-scratch model on four months of household talk. | Project, not an app as far as seen | Shows the personal-corpus idea is in the air. |
| Writekin | https://news.ycombinator.com/item?id=49088436 | Unverified (search summary): QLoRA fine-tune on your mail, iMessage and documents. | macOS | Fine-tunes a pretrained model; goal is drafting, not watching it learn. |

## Verdict

**SAME CORE EXPERIENCE EXISTS.**

Under the stated definition (a consumer-facing app, your own text, a from-scratch model learning to imitate it live), LabLLM and Language Model Builder already do this natively on the Mac, and web playgrounds such as microgpt-ts do it with a paste box. What was not found is the packaging: a drag-files-in, zero-settings app where one persistent model has an age, is fed over days, and can be scrubbed back through time. The pieces exist separately, and the incumbents are aimed at learners and builders, so that gap is in experience and audience rather than capability.

This is not proof of absence. Nothing was installed or run, Reddit hits rest on search snippets, and Setapp and Product Hunt were covered by one or two searches.
