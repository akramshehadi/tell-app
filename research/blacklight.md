# Prior-art hunt: "Blacklight for documents"

Date of search: 2026-12-26. Method: web search and page fetches only. No tool was installed or run, so "verified" below means "the project's own page says so". Fetched pages were read through a summarising fetch tool.

## 1. Searches run

| # | Exact query / request | Venue |
|---|---|---|
| 1 | `detect hidden text in PDF before sending to ChatGPT` | General web |
| 2 | `reveal white text prompt injection in document tool` | General web |
| 3 | `compare OCR with PDF text layer to find invisible text prompt injection tool` | General web |
| 4 | `PhantomLint detecting hidden LLM prompts in structured documents github` | General web |
| 5 | `see what the LLM sees in a document hidden instructions viewer app` | General web |
| 6 | `Mac app hidden text detector prompt injection documents` | site: apps.apple.com |
| 7 | `github hidden prompt injection scanner PDF DOCX HTML invisible text reveal` | site: github.com |
| 8 | `Product Hunt hidden text prompt injection scanner for documents AI` | site: producthunt.com |
| 9 | `Show HN: find hidden text in documents that LLMs read` | site: news.ycombinator.com |
| 10 | `reddit tool to check PDF for hidden prompt injection LocalLLaMA macapps cybersecurity` | site: reddit.com (**refused by the search tool**) |
| 11 | `Chrome extension reveal hidden text on web page prompt injection AI agent` | site: chromewebstore.google.com |
| 12 | `Setapp app reveal hidden text metadata documents before AI` | site: setapp.com |
| 13 | `resume white text detector hidden keywords checker for recruiters PDF upload` | General web |
| 14 | `hidden prompt detector academic papers PDF peer review 2025 2026 tool` | General web |
| 15 | `ASCII smuggler invisible unicode tag character detector rules file backdoor scanner` | General web |
| 16 | `https://hn.algolia.com/api/v1/search?query=hidden%20text%20prompt%20injection%20PDF&tags=story&hitsPerPage=40` | HN Algolia |
| 17 | `macOS app reveals invisible ink in documents for AI agents, UV light lens hidden text` | General web |
| 18 | `OCR diff render page find text humans can't see but AI reads, native Mac app drag and drop PDF Word on-device 2026` | General web |
| 19 | `r/LocalLLaMA r/macapps "I built" app finds hidden instructions in PDFs before you give them to your AI` | General web (Reddit substitute) |
| 20 | `Mac menu bar app scan files for invisible characters and hidden instructions before Claude ChatGPT` | apps.apple.com, producthunt.com, github.com |
| 21 | `Quick Look extension macOS reveal hidden text zero-width characters PDF prompt injection` | General web |
| 22 | `https://hn.algolia.com/api/v1/search?query=hidden%20text%20AI%20documents%20scanner&tags=show_hn&hitsPerPage=40` | HN Algolia (0 hits) |
| 23 | `https://hn.algolia.com/api/v1/search_by_date?query=prompt%20injection%20hidden%20text&tags=show_hn&hitsPerPage=40` | HN Algolia |
| 24 | `PromptReveal hidden text detector app` | General web |
| 25 | `Mac App Store "prompt injection" PDF scanner for Mac hidden text reveal` | site: apps.apple.com |
| 26 | `palimpsesto OR wysiwyg OR hiddenprompt-scan github hidden text PDF render OCR prompt injection detector` | site: github.com |
| 27 | `Free Law Project x-ray bad redactions library find text under rectangles PDF` | General web |
| 28 | `"hidden text" document X-ray viewer overlay human view vs AI view drag and drop desktop app 2026 prompt injection lens` | General web |

## 2. Closest existing things (closest first)

| Name | URL | What it actually does | Platform | Input formats | How it differs from the idea |
|---|---|---|---|---|---|
| **Aburidashi** (verified) | https://github.com/Kizuna42/aburidashi (web app: https://aburidashi.kizuna42.workers.dev) | "Reveal the ink only AI can read." Renders each PDF page with and without text and diffs the pixels. X-ray viewer with "Human eye", "AI eye" (model-received characters overlaid on the page) and "Reveal" (heat sweep boxing hidden passages) modes. Decodes Unicode tags, rates severity, runs entirely locally. MIT, 0 stars, comparison table dated 2026-12-22. | Browser; CLI and Node library | PDF, DOCX, HTML, Markdown, text | Not a native Mac app; no OCR, so text in images is not read; no movable lens mentioned. The CLI skips HTML. |
| **pif / promptinjectorfinder** (verified) | https://github.com/erodner/pif | Offline desktop app. Renders pages with and without text to find hidden spans, uses OCR to catch fonts that display one thing and extract another, plus local ML classification. Clicking a finding shows the page region and hidden text. AGPL-3.0, 1 star. | **macOS (Apple Silicon)**, Windows, Linux; CLI, library | PDF, folders of PDFs | PDF only; a findings list with crops, not an in-place lens; unsigned builds. |
| **PhantomLint** (verified) | https://github.com/tobycmurray/phantom-lint , https://arxiv.org/abs/2508.17884 | Exactly the core technique: extracted text diffed against OCR of the rendered page. Outputs text files of suspicious and hidden phrases. | Python CLI, Docker | PDF, HTML (Word via conversion, per paper) | Research tool, no GUI, reports suspicious phrases rather than every unseen span. |
| **Invisible Ink** (verified) | https://github.com/divinadevosai/invisible-ink , https://microsoftedge.microsoft.com/addons/detail/jbncjedcdohkmokiojopopddapilcnef | "UV lamp" overlay: hidden text **glows in place**, Unicode tag messages decoded, comments and alt text listed. | Edge/Chrome extension | Live web pages | Same visual metaphor; web pages only. |
| **hidden-text-detector** (verified) | https://github.com/wppoland/hidden-text-detector | Renders pages and measures contrast under each text area; white, tiny, off-page, invisible render mode, occlusion, Unicode tags. | CLI, Claude Code plugin, Agent Skill | PDF, DOCX | No GUI, no OCR diff. |
| **themostvexingparse/pdf-injection-scanner** (verified) | https://github.com/themostvexingparse/pdf-injection-scanner | Render-based differential check, hidden/mismatched text, metadata, attachments, Unicode tricks; safe-text and flattened-PDF output. | Python CLI | PDF | No visual viewer. |
| **InjectGuard** (verified) | https://github.com/kghaynes/injectguard , https://chromewebstore.google.com/detail/injectguard/nennaomdfiocpcgpkbiiebffghklhgjh | Desktop app, folder watcher and extension; shows exact hidden text; extension outlines it on the page. | macOS, Windows, Linux (Python); Chrome | HTML, PDF, DOCX, XLSX, PPTX, email, Markdown, ZIP | Rule-based, no OCR; documents get a results pane, not an in-place reveal. |
| **Veridicus Scan** (verified) | https://apps.apple.com/cn/app/veridicus-scan-ai-security/id6759738408?l=en-GB , https://www.veridicuscan.app/ | On-device App Store scanner for hidden AI instructions; shows exact words and location; reads text in images; scans repositories. | iOS/iPadOS; runs on Apple Silicon Macs ("not verified for macOS") | PDF, DOCX, XLSX, HTML, SVG, Markdown, images, email, repos | Findings list, not an in-place lens; no render/OCR diff stated. |
| **PromptSentry** (verified) | https://apps.apple.com/us/app/promptsentry/id6762153225 | On-device Safe/Suspicious/Dangerous verdict for hidden text and prompt injection. | iOS, iPadOS, macOS 26.4+, visionOS | PDF, DOCX, images, pasted text | Verdict and notes; page does not say hidden text is shown or diffed. |
| **subtext-scan** (verified) | https://app.unpkg.com/subtext-scan@0.2.1/files/README.md | Flags unseen text and instruction wording; `sanitize` returns visible text only. | CLI, library, MCP | PDF, DOCX, HTML, text | No GUI, no rendering or OCR. |
| **Prompt Guard** (verified) | https://github.com/lzffelix/prompt-guard | Pre-ingestion scanner and agent hook. | CLI, GitHub Action, hook | PDF, Office, HTML, SVG, images, text | No GUI, no OCR. |
| **Docwraith** (verified) | https://github.com/syneater/docwraith | Hidden text, smuggling, provenance; optional Tesseract on embedded images. | CLI | Office, ODF, PDF, archives | No GUI, no render diff. |
| **hidden-scan** (verified) | https://github.com/kyshanshi/hidden-scan | Finds unseen text; `--show` prints it. | CLI | Office, PDF, HTML, Markdown, folders, ZIP | No GUI. |
| **Doc Trap Scanner** (verified) | https://github.com/zazatargilide/doc-trap-scanner | Finds and strips hidden text; browser report. | Python, Windows/macOS/Linux | PDF, DOCX, PPTX, TXT | Cleaner, not an in-place viewer. |
| **Hidden Text Scanner** (verified) | https://chromewebstore.google.com/detail/hidden-text-scanner/pinpcmgfojibjllgnklgkbmchbcdoidl | Highlights hidden and smuggled text on the page. | Chrome | Web pages | Web only. |
| **PDF Prompt Injection Scanner, elysiatools** (verified) | https://elysiatools.com/en/tools/pdf-prompt-injection-scanner | Server compares extraction runs, lists extra passages. | Web (upload) | PDF | Not local. |
| **PromptReveal** (verified listing only) | https://www.producthunt.com/products/promptreveal-hidden-text-detector | "Expose hidden prompt injections in any File." Formats and method not stated. | Web | Unstated | Unknown depth. |
| **Before Upload** (verified HN post) | https://news.ycombinator.com/item?id=48119939 , https://beforeupload.com/ | Local pre-upload check: PII, secrets, prompt injection; PDF hidden-text detection incomplete per a search summary. | Browser | Office, PDF, images, text | Mostly a privacy check. |
| **doc-sherlock** (unverified) | https://github.com/robomotic/doc-sherlock | Search result: render vs OCR comparison for hidden PDF text. | Python | PDF | Library/CLI. |
| **AgentLens** (unverified) | https://chromewebstore.google.com/detail/agentlens-%E2%80%94-see-what-agen/ekonmlpngoehpkiolgiebnflpaehbkll | Search result: overlay of hidden content, some PDFs. | Chrome | Web, PDF | Browser only. |
| **Aegis X-ray** (unverified) | https://github.com/AegisBlackLTD/aegis-xray | Search result: reveals text AI reads but people can't see. | Browser extension | Web pages | Web only. |
| **hiddenprompt-scan** (unverified) | https://www.preprints.org/manuscript/202611.0885 (fetch failed) | Search result: open-source detector for seven PDF hiding methods, with removal. | Unstated | PDF | Research detector. |
| **X-Ray, Free Law Project** (unverified) | https://free.law/projects/x-ray/ | Search result: finds text under redaction rectangles. | Python | PDF | Adjacent: redaction failures, not AI-targeted. |

## 3. Verdict

**SAME CORE EXPERIENCE EXISTS.** Aburidashi already takes a PDF, DOCX, HTML or Markdown file locally and shows, in place on the page, the text the model reads and the eye cannot, with the same invisible-ink framing. pif already ships an offline Mac desktop app using render diffing plus OCR (PDF only), and PhantomLint published the OCR-diff technique in 2025.

**What was not found** (not proof of absence): a signed, native Mac app (AppKit/SwiftUI) combining multi-format input, an OCR "human eye" diff, detection of very low contrast text inside images, and a movable UV lens. These are differences of execution and polish more than of concept. The field is also crowded and very recent, with many small projects showing little adoption (0 to 1 stars on those checked that reported it).

**Venues not searched properly:**
- **Reddit** (r/LocalLLaMA, r/cybersecurity, r/macapps, r/PromptEngineering): the search tool refused reddit.com. Effectively unsearched.
- **Mac App Store:** only through web search, not the store's own search. Coverage is weak.
- **Setapp, Product Hunt:** web-index searches only.
- **Hacker News:** a few Algolia queries; no comment search.
- **GitHub:** web search, not GitHub's code or repository search. More projects probably exist.
- Commercial enterprise products (document sanitisation, Lakera, LLM Guard, Promptfoo, Snyk/Semgrep rules) were not individually evaluated.
