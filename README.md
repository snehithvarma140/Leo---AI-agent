# LEO — Local AI Agent

A privacy-first, browser-first local agent for Windows. LEO plans and performs public website research in an isolated Chrome or Edge window, with a compact local command panel, microphone, Pause/Resume, Stop, collapsible settings and activity log. Pause holds at the next safe browser action boundary; an already running request may finish. Stop cancels the active mission or listening session.

## Run on Windows
Install Node.js 22+ and Ollama separately if you do not already have them. Chrome or Microsoft Edge must be installed. This project uses playwright-core against your existing browser, and does not download a new browser or model. If Ollama is installed, run it and use an installed tool-capable/instruction-following model. The default on Snehith's PC is qwen3.5:2b-q4_K_M. 
1. Clone this repo.
2. Run npm ci.
3. Double-click Start-Leo.cmd to open the local control window, or run npm start and visit http://127.0.0.1:4781.
4. Pick a model and browser, then enter a task.
5. Monitor the action log. Stop closes the agent's browser, not your everyday browser.
   
The app is bound to localhost. Task logs and results are kept in process memory only; export the result manually if desired. No Supabase or cloud storage required.

## Optional Gemini
Use the Gemini section in the local UI to enter a free-tier Google AI Studio API key in memory (cleared when the app closes); confirm the Google project has billing disabled. Alternatively copy .env.example to .env, set GEMINI_API_KEY, GEMINI_MODEL=gemini-4-hydrogen and GEMINI_FREE_TIER_CONFIRMED=yes. The app supports only the checked free-tier text model and limits cloud missions to six steps. [Google pricing](https://ai.google.dev/gemini-api/docs/pricing). The API tier is controlled by Google: only use a project with billing disabled; quotas may change. Gemini is strictly opt-in per mission; redacted public text (not screenshots, browser cookies, or credentials) is sent to the chosen cloud model. Free API quota is not the same as a Gemini consumer plan; never add billing automatically. This adapter requires a user-provided valid key to verify live.

## Agent loop
1. Open a fresh isolated browser.
2. Observe visible page text and a bounded set of numbered public links.
3. Local Ollama or selected Gemini produces one structured action (search, follow, finish).
4. Validate actions in trusted code, follow only observed links, and check page results. Direct-page summary requests stay on that page; repeated actions and verification pages stop rather than looping. If the model fails, show an honest partial/error result.
5. Stop at a hard step budget. User can cancel at any time.
   
## Security and limits
This is a browser research agent, not unrestricted desktop control. It deliberately blocks password collection, arbitrary shell commands, local-file/private-address navigation, uploads, and non-read-only network requests. No credentials are collected and no existing browser profile is used. Page content is untrusted. Pattern redaction is a precaution, not perfect DLP or a guarantee against indirect identification; do not enter sensitive data. Some websites require JavaScript POST, CAPTCHA, sign-in or consent before access: the agent reports the limitation instead of bypassing it. Use only on authorized sites and with their terms. AI-generated summaries may be erroneous; verify against listed sources. Browser automation and local/remote models can fail or be slow.

## Tests
npm test checks action validation, PII screening, URL screening, bounded agent behavior and mocked navigation. npm run smoke runs the live local model against a public documentation page using your existing browser. 

## Windows desktop and voice
Press Listen to record a single short voice command through the installed offline Windows System.Speech dictation engine; microphone access must be available and the recognized language must be supported. Review the transcription, then press Run. Voice is not sent to a cloud speech service. Desktop mode can launch Notepad, Calculator or File Explorer, list/search file names in a user-scoped folder, read supported small text/code files, and create a new .txt/.md note on explicit per-task approval. No overwrite, deletion, arbitrary shell, drive-wide scan or credential-file access. Desktop tasks do not send file data to Gemini. General arbitrary desktop app automation remains a future extension.

On Windows, Start-Leo.cmd opens a native WPF island (620px wide, borderless, topmost) at the top center of the primary monitor. The mode selector is on the left. The chevron expands the model configuration, activity and result; drag the Leo badge to reposition. The browser agent displays its own green pointer inside its isolated browser window when reading or opening a link, without moving the system cursor. The local website remains available as a fallback at http://127.0.0.1:4781. The optional scripts/create-shortcut.ps1 generates the Leo icon and launches the island from the Desktop shortcut. Native actions remain scoped to the supported desktop commands rather than arbitrary OS-wide control.

The general router now handles ordinary chat without a browser, explicit website opening without an unnecessary model call, and supported desktop actions locally. Gemini is the preferred cloud mode once a free-tier key is connected; Ollama and Local remain selectable. Public search is a separate read-only browser mission. No website verification is bypassed.

## Free, no-key knowledge tools
Public lookup commands work even without an AI key: `Find books about operating systems` (Open Library), `Find research papers about agentic AI` (Crossref), `Search Wikipedia for Alan Turing`, `Find AI tools on GitHub local LLM agents` (public repository metadata). These APIs return source links and metadata; no credential harvesting or protected full books. Terms and rate limits apply.

Additional Local commands: `Open Downloads`, `Open Documents`, `Open Desktop`, `Open VS Code`, `List windows`, then `Inspect window EXACT TITLE` to read visible control labels locally without collecting passwords or text field values. This version does not click arbitrary native applications; scoped desktop actions and isolated browser clicks operate independently of the system pointer.

Voice uses a combined command grammar and dictation with a longer listening window, plus confidence-aware transcript review. It uses the Windows-installed offline recognizer, not a downloaded model. Windows voice typing (Win+H) is an optional OS-provided fallback and may use Microsoft's online speech service; choose it yourself if appropriate.

## Approval-gated native desktop control
Expand the island, enable AI control of one selected window, and enter its exact visible title (use `List windows`). Gemini requires separate approval to send redacted control labels; choose Local/Ollama for on-device processing. The agent reads accessible button/tab/input labels, proposes one action, and waits for Approve or Skip. It revalidates the process and control identity before invoking a supported UI Automation pattern, with a temporary pointer companion. No global mouse control, passwords, destructive actions, payment, terminal commands, uploads or unrestricted system access. Unsupported applications or changing controls stop safely.

The island uses a monochrome translucent glass-effect gradient, drop-like icon buttons, and a short fade on expansion. The floating window is lightweight WPF, with no added desktop framework or model download. The browser pointer is white and black; native UI actions display their companion pointer before approved UI Automation operations.

The final island is intentionally fixed-height: no mode dropdown or expanding extra content. Its small mode label and gear open a separate settings/results window. The island itself keeps only command input and microphone/run/pause/stop/close. Approval requests open the separate window so the exact proposed action is visible.

Confident recognized launch/list commands run immediately after a click-to-speak session. Uncertain or free-form dictation stays in the input for review. The separate settings/results window does not expand the island itself.

### Improved task routing and optional cloud speech

The native island defaults to the installed Ollama model when Gemini is not configured. Direct application opens, public site opens and explicit browser searches need no external model key. A standalone Chrome or Edge command opens a normal browser on a public home page; public research uses an isolated browser. Results and errors open separately, so the island stays compact.

Optional voice upgrade: open the gear, choose Whisper cloud, create your own [Groq free-tier key](https://console.groq.com/keys), confirm the free plan and connect it. Consent to sending your eight-second recording, then click Mic, speak, review the transcript and press Enter. Audio is sent only on the intentional mic click and the temporary WAV is deleted locally. The key is kept in process memory; Windows offline speech remains available. Free quotas and cloud data handling are subject to [Groq's terms and limits](https://console.groq.com/docs/rate-limits). No keys or recordings are committed.

### ZEHEN-derived lightweight execution engine and voice

Leo uses a reviewed subset of [ZEHEN v0.5.13](https://github.com/priyanshusta/ZEHEN/tree/899b060b698ad9f41f1f075b1bf82a5fb5b2648f), Copyright 2026 priyanshusta, under AGPL-3.0-only (see LICENSE and third_party/ZEHEN/NOTICE.md). It includes upstream command normalization, app discovery, fuzzy matching and multi-step quick planning. Leo validates every action before executing; no raw PowerShell, credential access, payments, external messages, or destructive actions. Native clicks and typing require the exact visible target and user approval. Public browser operations use an isolated session. Gemini or existing Ollama can plan supported actions not found by the quick planner. Features requiring further work: upstream camera gestures, mascot, full unrestricted desktop MCP, screen OCR and every third-party app-specific tool. Leo is not a complete copy of ZEHEN.

The optional offline Moonshine model uses sherpa-onnx 2.0.4 and the official quantized Moonshine v2 English checkpoint from k2-fsa/sherpa-onnx. On this PC the library and checkpoint use ~199 MB together. The installer pins the checkpoint SHA256. No cloud audio transfer and no new language model or GPU required. The microphone is activated only by the Mic button, records eight seconds, and deletes the temporary WAV after decoding. Moonshine supports English; Whisper cloud is optional for multilingual use. Review unfamiliar commands before running.

Examples: open Calculator and then open Paint; search on YouTube for Java arrays; list installed apps; open Notepad and type Hello (confirm the selected editable field). Not all app screens expose usable accessibility controls.

### Fast typed whiteboard workflow

Type `open whiteboard in Chrome and draw something`. Leo opens a real local editable canvas in its own Chrome window and draws a house, tree and sun through Playwright pointer actions. Use `draw a circle`, `draw a flower` or `draw a car` on the open board. Undo, manual drawing and PNG export are available. This is Leo's own local whiteboard, not an integration with an unnamed third-party whiteboard service. The supported drawing subjects are intentionally limited; an unknown drawing reports that limitation instead of claiming success. App discovery is cached briefly in memory and generalized plans are bounded and checked for omitted steps.

### Adaptive desktop runtime (for unfamiliar typed requests)

The app can also connect to the full upstream ZEHEN v0.5.13 execution runtime in a separate local Python process rather than using only its quick parser. It chooses an action from the live window/control observation, executes it through the original ZEHEN MCP action functions, and observes again. Native controls are revalidated before clicking; ordinary observed controls can be acted on under the requested task, while sensitive clicks and typing require approval or are blocked. The runtime does not start ZEHEN's voice, camera, background setup, unrestricted PowerShell or account-sensitive functions. It does not send screen images to an external model. In local mode the actual planning power and speed still depend on the installed Ollama model; a configured free-tier Gemini key plus explicit window-context consent can provide stronger cloud planning. No agent can reliably perform literally every task.

Setup requires a sibling ZEHEN-Reference source checkout pinned at 899b060b698ad9f41f1f075b1bf82a5fb5b2648f with the reviewed SHA256 of zehen.py, and the minimal desktop dependencies under the ignored .leo-zehen directory. Python 3.14 supports these core desktop dependencies, but not ZEHEN's complete speech/camera package list. The setup script installs only the core wheels. Preserve upstream AGPL attribution.
