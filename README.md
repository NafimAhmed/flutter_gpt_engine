
# Flutter GPT Engine — Offline GGUF LLM, RAG & Vector Search for Flutter

> **Build on-device AI chat for Android with Flutter and local GGUF models. Add optional offline RAG, SQLite vector search, Qdrant, or public web retrieval when needed.**

`Flutter_GPT_Engine` is a lightweight, **headless GGUF inference engine for Flutter** built for developers who want to run local large language models directly on Android devices.

It handles the difficult parts of local model execution — model selection, GGUF validation, GPU detection, CPU fallback, streaming generation, conversation history, model lifecycle, optional web retrieval, realtime model-emitted thinking, and optional device context — while leaving **100% of the UI in your hands**.

No chat screen.  
No predefined message bubbles.  
No forced theme.  
No opinionated UI architecture.

You build the experience. `Flutter_GPT_Engine` provides the AI engine.

**Quick navigation:** [Install](#-installation) · [Load a GGUF model](#-2-let-the-user-pick-a-gguf-model) · [Streaming chat](#-5-generate-a-streaming-response) · [Offline RAG + SQLite vector database](#-optional-rag-and-vector-database-integration) · [Web search](#-how-to-enable-web-search) · [FAQ](#-frequently-asked-questions)

**Platform note:** Local GGUF inference currently requires Android 8 (API 26) or later and an ARM64 Android app process via `llama_flutter_android`. A 64-bit CPU alone is not sufficient. iOS, desktop and web are not supported for local inference. RAG/vector storage is optional, requires document text and embeddings, and does not provide a pretrained semantic embedding model.

### Host app compatibility

Keep local AI optional in apps that must work on a wide range of phones. Check compatibility before enabling the AI screen:

```dart
final compatibility = await LocalLlmCompatibility.check();
if (compatibility.isSupported) {
  // Enable the local AI feature; handle model-loading errors as usual.
} else {
  // Keep the rest of the app usable and show compatibility.message.
}
```

You can also call `client.checkCompatibility()`. Constructing or disposing an unused client does not create the native controller. The model-loading APIs perform the same basic preflight check. Always catch model-loading errors: the check cannot guarantee native binary availability, sufficient RAM, or successful inference.

GPU detection failures fall back to CPU when automatic GPU selection is used. Vulkan detection alone does not prove that the shipped llama.cpp binary supports GPU offloading; use `verifyGpuAcceleration()` to compare measured results, and use `LocalLlmConfig(gpuLayers: 0)` to request CPU-only execution.

For Google Play, validate the **host app's final release AAB/APKs** for ABI delivery and 16 KB native library alignment. This runtime compatibility check does not change Play Store installation eligibility or guarantee that every native library in a host app is installable.

---

## ✨ Why Flutter_GPT_Engine?

Cloud AI is powerful, but not every application needs to send every prompt to a remote server.

With `Flutter_GPT_Engine`, your Flutter app can run compatible **GGUF models locally on the user's Android device**.

That means:

- 🔒 **Private by design** — prompts can stay on the device
- 🌐 **Offline inference** — no internet connection is required after the model is available locally
- 💳 **No per-request API cost**
- ⚡ **Streaming responses**
- 🎮 **GPU acceleration when supported**
- 🧠 **Automatic CPU fallback**
- 🗂️ **Conversation history management**
- 🎨 **Complete UI freedom**

The package is designed as an **engine layer**, not a UI framework.

---

## 🚀 Features

`Flutter_GPT_Engine` currently supports:

- GGUF model selection using File Picker
- Loading a GGUF model from Flutter assets
- Loading a GGUF model from a direct filesystem path
- GGUF file validation
- Automatic GPU detection
- GPU → CPU fallback if GPU loading fails
- Configurable context size
- Configurable thread count
- Configurable generation settings
- Streaming token generation
- Full-response generation
- Conversation history
- Stop generation
- Clear conversation
- Unload model
- Model lifecycle management
- `ChangeNotifier`-based state updates
- Optional persistence of a picked GGUF file into Application Support
- Smart web-aware generation with `smartGenerate()`
- Full web-aware responses with `smartGenerateText()`
- Automatic / forced / disabled web-search modes
- Human-like web-search intent detection for English, Bangla, and common Banglish phrasing
- One-pass refined-query retry when the first public web search returns no usable result
- Direct public URL reading
- Wikipedia search support
- Google search fallback
- Official-source hints for current technical information
- Access to retrieved sources through `lastWebSearchResult`
- Standalone web retrieval with `searchWeb()`
- Realtime model-emitted thinking support through `generationEvents`
- Automatic removal of `<think>` / `<analysis>` content from final answers
- `thinkingText`, `answerText`, and `isThinking` state
- Automatic web fallback when the local model cannot answer
- Optional `DeviceContextConfig`
- `DeviceContextMode.auto` and `DeviceContextMode.always`
- Current device date, time, timezone, and locale context
- Device / OS / app information
- Battery, network, storage, memory, and screen information
- Optional accelerometer, gyroscope, magnetometer, and barometer context

---

## 🎨 No UI Included — By Design

`Flutter_GPT_Engine` intentionally provides **no UI implementation**.

It does **not** include:

- Chat screens
- Message bubbles
- Text fields
- Send buttons
- App bars
- Themes
- Navigation
- State-management opinions

Your application decides how the AI should look and behave.

```text
YOUR FLUTTER APP
│
├── Your Chat UI
├── Your TextField
├── Your Send Button
├── Your Theme
├── Your State Management
│
└── Flutter_GPT_Engine
    ├── GGUF model loading
    ├── File Picker
    ├── GPU detection
    ├── CPU fallback
    ├── Local inference
    ├── Streaming
    ├── Conversation history
    └── Model lifecycle
```

---

## 📦 Installation

Add the package to your Flutter project's `pubspec.yaml`:

```yaml
dependencies:
  flutter_gpt_engine: ^0.0.13
```

Then run:

```bash
flutter pub get
```

Import it:

```dart
import 'package:flutter_gpt_engine/flutter_gpt_engine.dart';
```

---

## 🤖 1. Create the AI Client

Create one `LocalLlmClient` instance and keep it alive for as long as you need the model.

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    systemPrompt: 'You are a helpful offline AI assistant.',
    threads: 4,
    contextSize: 4096,
    maxTokens: 384,
  ),
);
```

---


## ⚡ Performance Profiles and Phase 1 Optimization

The normal `LocalLlmConfig()` defaults remain backward compatible. Existing apps can upgrade without changing their setup.

For an opt-in preset:

```dart
final gpt = LocalLlmClient(
  config: LocalLlmConfig.preset(
    LocalLlmPerformanceMode.balanced,
  ),
);
```

Available presets:

| Preset | Context | Output | History strategy |
| --- | ---: | ---: | --- |
| `fast` | 2048 | 256 tokens | Smaller token-aware history |
| `balanced` | 4096 | 384 tokens | General mobile default |
| `quality` | 8192 | 512 tokens | Larger context for capable devices |

Presets enable token-aware context management using the context estimator from the native inference dependency. The engine can reduce the requested output length near the safe context limit instead of unnecessarily overflowing the context window.

### More stable benchmarking

Benchmarks now support warm-up runs and return median measurements across multiple runs:

```dart
final result = await gpt.benchmark(
  warmupRuns: 1,
  measuredRuns: 3,
);

print(result.timeToFirstToken);
print(result.tokensPerSecond);
print(result.runTokensPerSecond);
```

The default benchmark policy is one warm-up plus three measured runs. You can configure package-wide defaults with `benchmarkWarmupRuns` and `benchmarkRuns`.

### Persistent auto-tuning

After a successful `autoTune()`, the selected CPU/GPU profile is saved in Application Support by default. When the same GGUF file is loaded again with the same context size, the engine restores that profile automatically.

```dart
final tuned = await gpt.autoTune();

print(tuned.threads);
print(tuned.gpuLayers);
```

To disable persistence:

```dart
const LocalLlmConfig(
  persistAutoTuneProfile: false,
);
```

To clear saved profiles:

```dart
await gpt.clearPersistedAutoTuneProfiles();

// Or only one model:
await gpt.clearPersistedAutoTuneProfiles(
  modelPath: '/storage/emulated/0/Download/model.gguf',
);
```

### Verify real GPU benefit

GPU detection alone does not tell you how much acceleration a particular model/device receives. Compare CPU-only inference against the recommended GPU offload without permanently changing the current runtime profile:

```dart
final verification = await gpt.verifyGpuAcceleration();

print('Vulkan: ${verification.vulkanSupported}');
print('GPU layers: ${verification.recommendedGpuLayers}');
print('CPU tok/s: ${verification.cpu.tokensPerSecond}');
print('GPU tok/s: ${verification.gpu?.tokensPerSecond}');
print('Decode speedup: ${verification.decodeSpeedup}');
```

---


## 📂 2. Let the User Pick a GGUF Model

You can connect this method to any button in your own UI.

```dart
final selected = await gpt.pickModel();

if (selected) {
  print('Loaded model: ${gpt.model?.name}');
}
```

The package opens the system File Picker and accepts `.gguf` files.

### Persist the selected model

If you want the selected GGUF file copied into the app's Application Support directory:

```dart
await gpt.pickModel(
  persist: true,
);
```

This can be useful when the selected file comes from temporary or cache-backed storage.

> Large models may take time and additional storage when copied.

---

## 📦 3. Load a Model from Flutter Assets

First declare the model in the host application's `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/models/qwen.gguf
```

Then load it:

```dart
await gpt.loadAsset(
  'assets/models/qwen.gguf',
);
```

Flutter assets are not normal filesystem files, so the package prepares a local copy before loading the model.

> For very large GGUF files, File Picker or direct file loading is usually more practical than bundling the model inside the application.

---

## 🗃️ 4. Load a Model from a Direct File Path

If your application already knows the model path:

```dart
await gpt.loadModel(
  '/storage/emulated/0/Download/model.gguf',
);
```

The engine validates the file before attempting to load it.

---

## 💬 5. Generate a Streaming Response

Use `generate()` when you want GPT-style token streaming.

```dart
await for (final token in gpt.generate('Hello!')) {
  print(token);
}
```

Your UI decides how each token is rendered.

For example:

```dart
String response = '';

await for (final token in gpt.generate('Explain Flutter in Bangla.')) {
  response += token;

  setState(() {
    // Update your own message bubble here.
  });
}
```

---

## 📝 6. Get the Complete Response

If you do not need token-by-token streaming:

```dart
final answer = await gpt.generateText(
  'Explain Flutter in Bangla.',
);

print(answer);
```

---


## 🛡️ Opt-in Automatic Hallucination Protection

Use **generateProtectedText()** for answers that must be checked against live public sources.
This feature is opt-in; the existing generation and streaming APIs are unchanged.

```dart
final gpt = LocalLlmClient(
  webSearchConfig: const WebSearchConfig(enabled: true),
);
await gpt.loadModel('/path/to/model.gguf');

final result = await gpt.generateProtectedText(
  'What is the latest stable Flutter version?',
  guardConfig: const HallucinationGuardConfig(
    maxCorrectionAttempts: 2,
  ),
);

print(result.answer);
print(result.status); // evidenceMatched, notVerified, or cancelled
print(result.attempts);
print(result.audit.issues.map((issue) => issue.explanation).toList());
print(result.webResult.sources.map((source) => source.url).toList());
```

**How it works:**

1. Retrieve web sources (if search is enabled). If no sources can be retrieved, fail closed.
2. Generate an answer privately without streaming an unchecked draft to the host UI.
3. Check that each sentence has an existing citation [1], [2], etc., that its concrete
   numbers, versions and URLs occur in a cited source, and that its terms match the evidence.
4. If any check fails, automatically retry with the rejected claims and corrections prompt.
5. After the retry limit, return an explicit uncertainty message rather than the unchecked draft.

The first draft and failed retries are removed from conversation history. This API
does not use cloud LLMs, but **it does send the question to public web search**.
Offline mode without supplied evidence cannot verify externally grounded facts.

**Important limitation:** This is a conservative *source-consistency screen*, not a
semantic proof or independent fact checker. A citation containing similar words
does not guarantee the claim is true, nor does it establish source trustworthiness.
Use an independent NLI/claim verifier plus human review for high-stakes workflows.

## 🔎 Per-Claim Fact Verification & Citation-to-Source Validation

Use the new opt-in `generateVerifiedText()` API for **claim-by-claim** verification
before a generated response is shown. It first runs the existing deterministic
hallucination guard, then checks every numbered citation against the actual
source text and asks a semantic entailment verifier to judge the cited passage.

```dart
final client = LocalLlmClient(
  webSearchConfig: const WebSearchConfig(enabled: true),
);
await client.loadModel('/storage/emulated/0/Download/model.gguf');

final result = await client.generateVerifiedText(
  'What is the latest stable Flutter version?',
  guardConfig: const HallucinationGuardConfig(
    maxCorrectionAttempts: 2,
  ),
);

print(result.answer);
print(result.isFactChecked); // semantic screening supported every claim
print(result.claimReport?.supportedClaims);
print(result.claimReport?.contradictedClaims);
print(result.claimReport?.unverifiedClaims);

for (final claim in result.claimReport?.claims ?? <FactClaimVerification>[]) {
  print(claim.claim);
  print(claim.status);
  for (final citation in claim.citations) {
    print(citation.sourceUrl);
    print(citation.passage);
    print(citation.status);
  }
}
```

**Automatic behavior:** Sources are retrieved, a private draft is generated,
claims and citations are checked, and unsupported claims trigger another
generation attempt. If verification still fails, the original draft is
withheld and an uncertainty message is returned. The normal `generate()`
and `smartGenerate()` methods are unchanged.

### Prevent wrong current-version answers in the example chat UI

The example app now routes time-sensitive or evidence-requiring prompts
(such as `latest flutter version in 2026`, current prices, current roles
and explicitly requested citations) to `generateVerifiedText()` instead
of showing unverified tokens from `smartGenerate()`.

```dart
final intent = const WebSearchIntentAnalyzer().analyze(question);

if (intent.requiresVerifiedAnswer) {
  final verified = await gpt.generateVerifiedText(
    question,
    guardConfig: const HallucinationGuardConfig(
      maxCorrectionAttempts: 2,
    ),
  );
  // Only display verified.answer after the verification method finishes.
  // When verification fails, verified.answer is a safe uncertainty message.
  print(verified.answer);
  print(verified.status);
  print(verified.isFactChecked);
} else {
  await for (final token in gpt.smartGenerate(
    question,
    searchMode: WebSearchMode.auto,
  )) {
    print(token);
  }
}
```

**Why this matters:** `WebSearchMode.auto` decides when to fetch public
information, but it does not independently validate the final model answer.
`fallbackOnLocalFailure` also cannot reliably catch a confidently wrong
version or release date. Verified generation buffers drafts and fails closed
if source/citation validation remains insufficient. Verify the actual web
sources and avoid pretending this is a guarantee of factual truth.

**Model limitation:** For the bundled example using an ultra-small
0.5B IQ2_M GGUF model, the default second-pass NLI judge is the **same**
small model, not an independent fact checker. It may fail to understand
even correct evidence and therefore return an uncertainty response.
For stronger results, inject an independent NLI verifier and/or use
a more capable model, then evaluate it against known-answer tests.

**Provide an independent verifier:** Implement `ClaimEntailmentVerifier`
and pass it as `entailmentVerifier` to `generateVerifiedText()`.

```dart
class MyNliVerifier implements ClaimEntailmentVerifier {
  @override
  Future<ClaimEntailment> verify({
    required String claim,
    required String passage,
    required WebSource source,
  }) async {
    // Replace with your offline NLI model or controlled verification API.
    // Only return supported if the passage entails the ENTIRE claim.
    return ClaimEntailment.insufficientEvidence;
  }
}

final checked = await client.generateVerifiedText(
  'Is Flutter 3.50.1 a stable release?',
  entailmentVerifier: MyNliVerifier(),
);
```

**Important caveat:** Without an injected NLI verifier, the default
second-pass judge uses the *same local GGUF model* as the generator.
That can catch contradictions but is **not independent factual verification**.
Even independent NLI checks cannot guarantee that a source is trustworthy,
complete, up-to-date, or genuinely correct. `isFactChecked` indicates only
that all source-consistency/semantic screening checks passed, not truth.
Unsupported, contradictory, or unverifiable claims fail closed.

## 📚 Optional RAG and Vector Database Integration

RAG is **opt-in**: existing local generation, web search and history APIs
still work exactly as before. Pass a RagService to LocalLlmClient to add
a private, document-grounded retrieval path. You can use an in-memory index
(offline and ephemeral), a Qdrant collection, or your own RagVectorStore.

### 1. Offline RAG with local text documents

```dart
final rag = RagService(
  embeddingProvider: const RagKeywordHashEmbeddingProvider(),
  vectorStore: RagInMemoryVectorStore(),
  config: const RagConfig(
    chunkSize: 800,
    chunkOverlap: 120,
    topK: 4,
    minScore: 0.10,
  ),
);

final gpt = LocalLlmClient(ragService: rag);
await gpt.loadModel('/storage/emulated/0/Download/model.gguf');

await gpt.indexRagDocument(const RagDocument(
  id: 'company-guide',
  title: 'Employee handbook',
  source: 'internal://handbook',
  text: 'Employees should contact HR for leave policy questions.',
));

final answer = await gpt.generateText(
  'Who should I contact about the leave policy?',
  useRag: true,
);
print(answer);
print(gpt.lastRagRetrievalResult?.hits.length);
```

Retrieval does not require a loaded GGUF model, but RAG *generation* does.
If no relevant document is found, the RAG path returns an uncertainty
message rather than guessing from the model's old training data.

**Important:** RagKeywordHashEmbeddingProvider is a small word-hashing
**lexical** baseline, not a semantic embedding model. It may miss paraphrases
and is only suitable for experiments or simple terminology-based retrieval.
For production use, provide a real multilingual sentence embedding model
(on-device or via a trusted backend) through RagCallbackEmbeddingProvider
or implement RagEmbeddingProvider yourself. Always index and query
with the same embedding model and dimension.

### 2. Persistent Offline RAG / SQLite Vector Database (Android-first)

**বাংলায়:** `RagInMemoryVectorStore` শুধু RAM-এ vectors রাখে—app বন্ধ করলে তা হারায়।
নতুন `RagSqliteVectorStore` device-এর private SQLite database-এ document
text, metadata এবং embedding vector সংরক্ষণ করে। তাই app restart হলেও আগে
indexed করা document আবার পাওয়া যাবে। Internet বা external server লাগে না।

**English:** SQLite-based persistent vector storage survives normal app
restarts. Clearing app data/uninstall removes the database. Data is *not*
encrypted by the package. This is a small/medium-size offline vector store
using a paged cosine-similarity scan, not an HNSW/ANN index.

#### Which vector database should I use?

| Store | Network? | Survives restart? | Storage |
| --- | --- | --- | --- |
| `RagInMemoryVectorStore` | No | No | RAM |
| `RagSqliteVectorStore` | **No** | **Yes** | Device SQLite file |
| `RagQdrantVectorStore` (cloud) | Yes | Yes | Remote Qdrant |
| `RagQdrantVectorStore` (LAN) | LAN server | Yes | Local server |

#### Step 1: Install from Git until the next pub.dev release

**Until a new version is published to pub.dev**, use the current `master` branch in your
Flutter application's `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_gpt_engine:
    git:
      url: https://github.com/NafimAhmed/flutter_gpt_engine.git
      ref: master
```

Run `flutter pub get`. The package includes `sqflite` and `path` internally;
no additional direct dependency is needed for a standard Android app.

#### Step 2: Open the SQLite store (first run or subsequent restart)

```dart
import 'package:flutter_gpt_engine/flutter_gpt_engine.dart';

final sqlite = await RagSqliteVectorStore.open(
  fileName: 'company_knowledge.db',
  collection: 'erp_manuals',
  embeddingModelId: 'keyword-hash-256-v1',
);

print(sqlite.databasePath); // App's local database file
print(await sqlite.countChunks()); // Saved chunks, including past sessions
```

On Android the database is saved in the private app SQLite databases
directory. Reuse exactly the same fileName, collection, and embeddingModelId
when reopening the app. You may also pass an absolute `databasePath`.

#### Step 3: Choose an offline embedding provider and configure RAG

```dart
final rag = RagService(
  embeddingProvider: const RagKeywordHashEmbeddingProvider(dimensions: 256),
  vectorStore: sqlite,
  config: const RagConfig(
    chunkSize: 800,
    chunkOverlap: 120,
    topK: 4,
    minScore: 0.10,
    maxContextCharacters: 6000,
  ),
);

final gpt = LocalLlmClient(ragService: rag);
```

**Important:** `RagKeywordHashEmbeddingProvider` is an offline lexical
hashing demonstration—not a semantic embedding model. For semantic retrieval
provide a real multilingual offline embedding model through
`RagEmbeddingProvider` or `RagCallbackEmbeddingProvider`. Keep the embedding
model, vector size and `embeddingModelId` the same for indexing and querying.
An online embedding API makes that part of the flow online.

#### Step 4: Index your documents (once, or when changed)

```dart
final count = await gpt.indexRagDocument(const RagDocument(
  id: 'erp-guide-01',
  title: 'ERP Production Manual',
  source: 'local://erp-guide',
  text: 'Production batches must be inspected before completion.',
  metadata: <String, String>{'department': 'production'},
));
print('New chunks: $count');
print('Total saved chunks: ${await sqlite.countChunks()}');
```

Here the package splits text into overlapping Unicode-safe chunks, makes
an embedding for each chunk, then saves the chunk text, title, source,
metadata and binary vector in SQLite. This is a durable database write.
**No need to reindex at every startup.**

#### Step 5: Search or generate an answer completely offline

```dart
// RAG retrieval needs NO loaded GGUF model.
final found = await gpt.searchRag('batch production inspection');
for (final hit in found.hits) {
  print('${hit.score}: ${hit.chunk.text}');
}

// To generate the answer, load your own locally stored GGUF model.
await gpt.loadModel('/path/to/local-model.gguf');
final answer = await gpt.generateText(
  'When can the production batch be completed?',
  useRag: true,
);
print(answer);

// After all indexing and queries are done, release the SQLite handle.
await sqlite.close();
```

If no relevant indexed chunks pass `minScore`, RAG returns a no-evidence
message instead of answering from unverified old training knowledge.
The generated prompt uses numbered references `[1]`, `[2]`, etc.

#### Step 6: App restart (no second indexing required)

```dart
// Execute when the app starts again:
final reopened = await RagSqliteVectorStore.open(
  fileName: 'company_knowledge.db',
  collection: 'erp_manuals',
  embeddingModelId: 'keyword-hash-256-v1',
);
final rag = RagService(
  embeddingProvider: const RagKeywordHashEmbeddingProvider(dimensions: 256),
  vectorStore: reopened,
);
print(await reopened.countChunks()); // Old vectors remain saved
final result = await rag.retrieve('batch production inspection');
print(result.hits.map((e) => e.chunk.text).toList());
```

**বাংলায়:** App restart-এর পরে একই database reopen করবে। আগে indexed
করা data আর embedding আবার generate করতে হবে না। দরকার হলে নতুন document
যোগ করা যাবে; existing document ID দিয়ে re-index করলে আগের chunks replace হবে।

#### Step 7: Edit, remove, or migrate saved documents

```dart
// Same document ID = replace previous chunks in one SQLite transaction.
await rag.addDocument(const RagDocument(
  id: 'erp-guide-01',
  text: 'Updated ERP production process description.',
));

// Delete only one document's chunks.
await rag.removeDocument('erp-guide-01');

// DANGEROUS: wipe all chunks + embedding settings in the collection.
await reopened.clearCollection();
```

The document replacement is transactional: if the new indexing write
fails, the previous data is preserved. Switching to another embedding
model or dimension requires a NEW collection name or an explicit
`clearCollection()` followed by re-indexing.

#### Internal flow — how offline persistent RAG actually works

```text
FIRST TIME (INDEX):
Document -> Unicode chunking -> local embedding -> vectors
         -> SQLite [collection, chunk id, document id, text, metadata, vector]

EVERY USER QUESTION:
Question -> same local embedding -> query vector -> SQLite cosine similarity
         -> topK document chunks -> numbered evidence [1], [2], ...
         -> local GGUF model -> grounded answer

AFTER APP RESTART:
Open same SQLite file + collection + embedding model ID
         -> reuse saved chunks/vectors -> offline search immediately
```

SQLite stores collection metadata (embedding model ID + dimensions), and
chunk records (text, title, source, document ID, metadata JSON, Float64
embedding BLOB). Cosine similarities are calculated in Dart in batches.

#### Privacy, compatibility, common questions

- **Is internet required?** No—provided both embeddings and GGUF inference
  run locally. Cloud embedding providers and cloud Qdrant are different.
- **Will restart delete my vectors?** No. Normal app restarts preserve them.
  Clearing app storage and uninstalling typically deletes the SQLite file.
- **Is data secure?** SQLite is unencrypted by this package. Use platform
  sandbox/storage protection and encrypted storage where appropriate.
- **Is it fast for a million vectors?** No. Search scans local vectors.
  Use an ANN index or Qdrant for huge corpora / advanced filtering.
- **How to load PDF/Word/Excel?** Extract text in your host Flutter app and
  create `RagDocument(text: ...)`. There is no built-in Office/PDF parser.
- **Embedding mismatch?** Keep vector dimensions and `embeddingModelId`
  identical across sessions. A mismatched model is intentionally rejected.
- **Platforms?** Native `sqflite` supports Android/iOS/macOS. For desktop
  (Windows/Linux) and unit tests, inject a suitable `sqflite_common_ffi`
  DatabaseFactory; web SQLite is not configured by this PR.
- **Are answers guaranteed factual?** No. RAG grounding helps, but it does
  not replace independent claim-level fact verification.

### 3. Qdrant vector database (optional network adapter)

The Qdrant collection **must already exist** and be configured with
an unnamed dense vector of the same size/distance type as your embedder.
The example below assumes a separately secured Qdrant backend.

```dart
final qdrant = RagQdrantVectorStore(
  endpoint: Uri.parse('https://YOUR-QDRANT-ENDPOINT'),
  collection: 'company_docs',
  // Do not hardcode production API keys in a distributed mobile app.
);

final rag = RagService(
  embeddingProvider: RagCallbackEmbeddingProvider(
    (text) async {
      // Replace this with a REAL embedding model/service.
      return yourEmbeddingService.embed(text);
    },
  ),
  vectorStore: qdrant,
);

final gpt = LocalLlmClient(ragService: rag);
await gpt.indexRagDocument(const RagDocument(
  id: 'manual-01',
  title: 'ERP manual',
  source: 'internal://erp-manual',
  text: 'Put the extracted text of your document here.',
));

await gpt.loadModel('/path/to/model.gguf');
final answer = await gpt.ragGenerateText('Explain the ERP manual.');
print(answer);

// Dispose the remote HTTP client when the host app shuts down.
qdrant.dispose();
```

Remote Qdrant stores send **document text, metadata and embedding vectors**
to the server. Use consent, HTTPS, access controls and an authenticated proxy;
an API key embedded in a mobile APK is not a safe secret. The package does
not bundle a PDF extractor or pretrained embedding model,
and does not automatically provision a Qdrant collection. Extract text from your PDF/Excel
or other data sources in the host app and index that text via RagDocument.

**Grounding is not fact verification.** RAG instructs the model to use
retrieved excerpts and cite numbered references; it does not independently
prove the response matches every cited statement. Use a separate verifier
for high-stakes factual claims.

## ✅ How to Enable Web Search

Web search is **optional**. Local GGUF inference still works without internet access.

To enable web search, follow these steps.

### 1. Use `flutter_gpt_engine: ^0.0.13`

```yaml
dependencies:
  flutter_gpt_engine: ^0.0.13
```

Then run:

```bash
flutter pub get
```

### 2. Add Android Internet Permission

Open:

```text
android/app/src/main/AndroidManifest.xml
```

Add this permission **before** the `<application>` tag:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Example:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:label="example"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">

        ...

    </application>

</manifest>
```

### 3. Enable Web Search in `LocalLlmClient`

Create the client with `WebSearchConfig`:

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    systemPrompt: 'You are a helpful AI assistant.',
    threads: 4,
    contextSize: 4096,
    maxTokens: 512,
  ),
  webSearchConfig: const WebSearchConfig(
    enabled: true,
    useWikipedia: true,
    useGoogle: true,
    directUrlFetch: true,
    useOfficialSourceHints: true,
    maxResults: 3,
    maxPageCharacters: 5000,
    maxTotalContextCharacters: 9000,
    timeout: Duration(seconds: 12),
  ),
);
```

The most important option is:

```dart
enabled: true
```

If `enabled` is `false`, web retrieval will not run.

### 4. Use a Web-Aware Generation Method

Recommended:

```dart
await for (final token in gpt.smartGenerate(
  'What is the latest stable version of Flutter?',
  searchMode: WebSearchMode.auto,
)) {
  print(token);
}
```

For a full response:

```dart
final answer = await gpt.smartGenerateText(
  'What is the latest stable version of Flutter?',
  searchMode: WebSearchMode.auto,
);

print(answer);
```

### `auto`, `always`, or `never`

Use:

```dart
WebSearchMode.auto
```

when you want the package to decide whether fresh web information is needed.

In auto mode, the decision is contextual rather than a raw keyword match. For
example, `latest Flutter version`, `Samsung S26 er price koto?`,
`OpenAI er CEO ke?`, `best WiFi printer under 20000 BDT`, nearby discovery,
and source/reference requests can trigger web retrieval. Stable questions such
as `Explain version control`, `What is source code?`, `Explain online learning`,
and `How do I update a database row in SQL?` stay local.

You can inspect the decision without performing a network request:

```dart
final decision = gpt.analyzeWebSearchIntent(
  '30 hazar takar moddhe best phone konta valo?',
);

print(decision.shouldSearch);
print(decision.score);
print(decision.reasons);
print(decision.searchQuery);
```

The sensitivity can be tuned with:

```dart
webSearchConfig: const WebSearchConfig(
  enabled: true,
  autoSearchThreshold: 4,
  appendCurrentYearToDynamicQueries: true,
),
```

Lower thresholds search more aggressively; higher thresholds keep more prompts
local. The normal `generate()` API still remains offline unless
`useWebSearch: true` is supplied.

Use:

```dart
WebSearchMode.always
```

when you want to force web retrieval:

```dart
final answer = await gpt.smartGenerateText(
  'What is the latest Flutter release?',
  searchMode: WebSearchMode.always,
);
```

Use:

```dart
WebSearchMode.never
```

when the current request must stay fully local:

```dart
final answer = await gpt.smartGenerateText(
  'Summarize this private internal note.',
  searchMode: WebSearchMode.never,
);
```

### Existing `generate()` API

The normal `generate()` method remains local by default:

```dart
await for (final token in gpt.generate(
  'Explain Flutter widgets.',
)) {
  print(token);
}
```

If you want to enable web-aware behavior through `generate()`, you can use:

```dart
await for (final token in gpt.generate(
  'What is the latest stable version of Flutter?',
  useWebSearch: true,
  searchMode: WebSearchMode.auto,
)) {
  print(token);
}
```

### Check Whether Web Search Is Running

```dart
gpt.addListener(() {
  print('Searching web: ${gpt.isSearchingWeb}');
  print('Status: ${gpt.status}');
});
```

You can also inspect the retrieved sources:

```dart
final result = gpt.lastWebSearchResult;

if (result != null) {
  for (final source in result.sources) {
    print('Title: ${source.title}');
    print('URL: ${source.url}');
  }
}
```

### Quick Enable Example

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    systemPrompt: 'You are a helpful AI assistant.',
  ),
  webSearchConfig: const WebSearchConfig(
    enabled: true,
  ),
);

final answer = await gpt.smartGenerateText(
  'What is the latest stable version of Flutter?',
  searchMode: WebSearchMode.auto,
);

print(answer);
```

That is enough to enable the package's web-aware generation flow.

If you also want human-like "I do not know, so search" fallback, enable:

```dart
webSearchConfig: const WebSearchConfig(
  enabled: true,
  fallbackOnLocalFailure: true,
),
```

This fallback is intentionally off by default because it buffers the first
local answer before deciding whether a web retry is needed.

---

## 🌐 Smart Web Search — New in v0.0.7

`Flutter_GPT_Engine` can now combine **local GGUF inference** with optional fresh public web information.

Normal questions can still run completely locally:

```dart
final answer = await gpt.generateText(
  'Explain inheritance in Java.',
);
```

For questions that may need current information, use `smartGenerate()` or `smartGenerateText()`.

### Configure web search

Create the client with `WebSearchConfig`:

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    systemPrompt: 'You are a helpful AI assistant.',
    threads: 4,
    contextSize: 4096,
    maxTokens: 512,
  ),
  webSearchConfig: const WebSearchConfig(
    enabled: true,
    useWikipedia: true,
    useGoogle: true,
    directUrlFetch: true,
    useOfficialSourceHints: true,
    maxResults: 3,
    maxPageCharacters: 5000,
    maxTotalContextCharacters: 9000,
    timeout: Duration(seconds: 12),
  ),
);
```

### Smart streaming response

```dart
await for (final token in gpt.smartGenerate(
  'What is the latest stable version of Flutter?',
  searchMode: WebSearchMode.auto,
)) {
  print(token);
}
```

### Smart full response

```dart
final answer = await gpt.smartGenerateText(
  'What is the latest Flutter release?',
  searchMode: WebSearchMode.auto,
);

print(answer);
```

### Web search modes

```dart
WebSearchMode.auto
WebSearchMode.always
WebSearchMode.never
```

#### `WebSearchMode.auto`

The package decides whether the prompt appears to need fresh information.

```dart
final answer = await gpt.smartGenerateText(
  'Flutter er latest stable version koto?',
  searchMode: WebSearchMode.auto,
);
```

Typical current-information queries include words such as:

```text
latest
current
today
now
recent
news
price
version
release
update
weather
score
schedule
```

#### `WebSearchMode.always`

Force web retrieval for the current request:

```dart
final answer = await gpt.smartGenerateText(
  'Tell me about Flutter.',
  searchMode: WebSearchMode.always,
);
```

#### `WebSearchMode.never`

Keep the current request fully local:

```dart
final answer = await gpt.smartGenerateText(
  'Explain SOLID principles.',
  searchMode: WebSearchMode.never,
);
```

This is useful for private, sensitive, or internal application data.

### Direct URL reading

```dart
final answer = await gpt.smartGenerateText(
  '''
Read this page and summarize the latest release information:

https://docs.flutter.dev/release
''',
  searchMode: WebSearchMode.auto,
);

print(answer);
```

The flow is:

```text
Public URL
   ↓
Fetch webpage
   ↓
Extract readable content
   ↓
Build fresh web context
   ↓
Local GGUF model
   ↓
Final answer
```

### Search the web without running the LLM

```dart
final result = await gpt.searchWeb(
  'Flutter latest stable release',
);

print('Query: ${result.query}');

for (final source in result.sources) {
  print('Title: ${source.title}');
  print('URL: ${source.url}');
  print('Text: ${source.text}');
}
```

This is useful when you want to build your own source list, citation UI, search preview, result ranking, or debug screen.

### Inspect sources after generation

```dart
final result = gpt.lastWebSearchResult;

if (result != null) {
  for (final source in result.sources) {
    print(source.title);
    print(source.url);
  }
}
```

You can also observe the web-search state:

```dart
gpt.addListener(() {
  print('Searching web: ${gpt.isSearchingWeb}');
  print('Status: ${gpt.status}');
});
```

### How web-aware generation works

```text
USER QUESTION
     │
     ▼
Does the request need fresh information?
     │
 ┌───┴────┐
 │        │
No       Yes
 │        │
 ▼        ▼
Local    Public Web
GGUF      Search / URL Fetch
 │        │
 │        ▼
 │     Fresh Context
 │        │
 └────┬───┘
      ▼
 Local GGUF Model
      │
      ▼
 Final Response
```

The LLM still runs locally. The internet is used only for retrieving public information when web search is enabled and triggered.

> **Important:** API-key-free web search depends on publicly accessible webpages. Search engines may change HTML, rate-limit requests, show CAPTCHA pages, or block automated requests. JavaScript-only pages may also be difficult to read.

---

## 🧠 Realtime Thinking — New in v0.0.6

`Flutter_GPT_Engine` can now separate model-emitted thinking from the final answer.

This is designed for compatible GGUF models that generate reasoning inside tags such as:

```text
<think>
...
</think>
```

or:

```text
<analysis>
...
</analysis>
```

The normal `Stream<String>` now emits **final-answer text only**. Thinking can be observed separately through `generationEvents`, `thinkingText`, and `isThinking`.

### Enable thinking

Enable it globally:

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    showThinking: true,
  ),
);
```

Or enable it for one request:

```dart
await for (final token in gpt.smartGenerate(
  'Explain this problem step by step.',
  showThinking: true,
)) {
  print(token); // final-answer tokens only
}
```

### Listen to realtime generation events

```dart
gpt.generationEvents.listen((event) {
  if (event.isThinking) {
    print('THINKING: ${event.text}');
  }

  if (event.isSearchingWeb) {
    print('SEARCHING WEB...');
  }

  if (event.isAnswer) {
    print('ANSWER: ${event.text}');
  }

  if (event.isDone) {
    print('DONE: ${event.text}');
  }
});
```

`event.text` contains the cumulative text for the current phase.

`event.delta` contains only the newly emitted text for that event.

Available phases:

```dart
LocalLlmGenerationPhase.thinking
LocalLlmGenerationPhase.searchingWeb
LocalLlmGenerationPhase.answer
LocalLlmGenerationPhase.done
```

The client also exposes:

```dart
gpt.isThinking
gpt.thinkingText
gpt.answerText
```

When the final answer begins, the engine clears the visible thinking state so your UI can replace the thinking view with the final answer.

Thinking text is not stored as the normal assistant answer in conversation history.

---

## 🌐 Automatic Web Fallback — New in v0.0.6

`smartGenerate()` can optionally try the local model first and automatically search the public web if the completed local answer clearly indicates that it cannot answer.

Enable it in `WebSearchConfig`:

```dart
final gpt = LocalLlmClient(
  webSearchConfig: const WebSearchConfig(
    enabled: true,
    fallbackOnLocalFailure: true,
  ),
);
```

Or override it for a single request:

```dart
final answer = await gpt.smartGenerateText(
  'Tell me about this recently released tool.',
  searchMode: WebSearchMode.auto,
  fallbackOnLocalFailure: true,
);
```

The flow is:

```text
User Question
    ↓
Try Local GGUF
    ↓
Can answer?
  ┌───┴────┐
 Yes      No
  │        │
  │        ▼
  │    Web Search
  │        │
  │        ▼
  │   Fresh Context
  │        │
  └────┬───┘
       ▼
 Local GGUF Model
       ↓
 Final Answer
```

When fallback checking is enabled, the first local candidate is buffered. If it clearly fails, that failed candidate is discarded before the web-grounded answer is generated.

> `fallbackOnLocalFailure` is `false` by default so existing applications keep their previous low-latency streaming behavior unless they explicitly enable this feature.

You can also customize failure detection:

```dart
webSearchConfig: const WebSearchConfig(
  enabled: true,
  fallbackOnLocalFailure: true,
  minLocalAnswerCharacters: 20,
  localFailurePhrases: <String>[
    "i don't know",
    "i'm not sure",
    'ami jani na',
    'আমি জানি না',
  ],
),
```

---

## 📱 Device Context — New in v0.0.6

Device Context lets the local GGUF model use optional live information from the device.

Supported context can include:

- Current date and time
- Timezone
- Locale
- Device model / manufacturer
- Android / OS information
- App version and build number
- Battery percentage and charging state
- Battery saver state
- Network connectivity
- Memory information
- Storage information
- Screen information
- Accelerometer
- Gyroscope
- Magnetometer
- Barometer, when available

Device Context is **disabled by default**.

### Enable Device Context

```dart
final gpt = LocalLlmClient(
  deviceContextConfig: const DeviceContextConfig(
    enabled: true,
    mode: DeviceContextMode.auto,

    includeDateTime: true,
    includeTimezone: true,
    includeLocale: true,

    includeDeviceInfo: true,
    includeOsInfo: true,
    includeAppInfo: true,

    includeBattery: true,
    includeNetwork: true,
    includeStorage: true,
    includeMemory: true,
    includeScreenInfo: true,

    includeSensors: false,
    includeBarometer: false,

  ),
);
```

### `DeviceContextMode.auto`

Recommended for most apps:

```dart
mode: DeviceContextMode.auto
```

In `auto` mode, the package tries to collect only the device context relevant to the current question.

For example:

```text
"What time is it?"
        ↓
Date / time

"Battery koto?"
        ↓
Battery

"Explain Java inheritance"
        ↓
No unnecessary device-context collection
```

### `DeviceContextMode.always`

```dart
mode: DeviceContextMode.always
```

This collects every enabled context category for every generation.

### Enable or disable Device Context at runtime

```dart
gpt.setDeviceContextEnabled(true);
```

Disable it:

```dart
gpt.setDeviceContextEnabled(false);
```

Update the full runtime configuration:

```dart
gpt.updateDeviceContextConfig(
  gpt.deviceContextConfig.copyWith(
    enabled: true,
  ),
);
```

### Location privacy

Starting with v0.0.11, `Flutter_GPT_Engine` does **not** collect device location and does **not** request Android/iOS location permission. The old location-related configuration fields and permission helper methods remain only for source compatibility; they are ignored or return `false`.

### Collect Device Context manually

```dart
final snapshot = await gpt.collectDeviceContext(
  prompt: 'Show my current device information',
);

print(snapshot.toPromptContext());
```

### Device Context cache

```dart
deviceContextConfig: const DeviceContextConfig(
  enabled: true,
  basicCacheDuration: Duration(minutes: 5),
  sensorTimeout: Duration(seconds: 2),
),
```

Clear cached device information:

```dart
gpt.clearDeviceContextCache();
```

### Location-backed weather

Location-backed weather collection was removed in v0.0.11 together with device-location access. Ordinary web search remains available and does not require device GPS permission.

---

## 🚀 Performance Tuning — New in v0.0.7

The engine can measure the actual device/model combination instead of assuming
that more CPU threads or GPU offload is always faster.

### Benchmark the current profile

```dart
final result = await gpt.benchmark();

print('TTFT: ${result.timeToFirstToken.inMilliseconds} ms');
print('Speed: ${result.tokensPerSecond.toStringAsFixed(2)} tok/s');
print('Threads: ${result.threads}');
print('GPU layers: ${result.gpuLayers}');
```

The benchmark does not add messages to normal chat history.

### Auto-tune CPU threads and GPU offload

```dart
final tuned = await gpt.autoTune();

print('Selected threads: ${tuned.threads}');
print('Selected GPU layers: ${tuned.gpuLayers}');
print('Speed: ${tuned.selected.tokensPerSecond.toStringAsFixed(2)} tok/s');
```

`autoTune()` tests a small set of CPU thread counts and, when Vulkan is
available, safe GPU layer candidates. It then reloads the model using the
highest measured score. Tuning is opt-in because it reloads the model several
times and runs short local generations.

You can inspect the currently active profile:

```dart
print(gpt.activeThreads);
print(gpt.activeGpuLayers);
print(gpt.hasRuntimePerformanceProfile);
```

For a conservative device-aware thread count without benchmarking, set:

```dart
LocalLlmConfig(
  threads: 0,
)
```

Conversation history is also bounded by both message count and character count:

```dart
LocalLlmConfig(
  maxHistoryMessages: 8,
  maxHistoryCharacters: 12000,
)
```

Set `maxHistoryCharacters: 0` to disable the character budget.

---

## ⚙️ 7. Configure Generation

You can customize model behavior through `LocalLlmConfig`.

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    systemPrompt:
        'You are a helpful offline assistant. '
        'Reply in the same language as the user when practical.',

    threads: 4,
    contextSize: 4096,

    // null = auto-detect GPU
    // 0    = CPU only
    gpuLayers: null,

    temperature: 0.60,
    topP: 0.90,
    topK: 40,
    repeatPenalty: 1.15,

    maxTokens: 512,
    maxHistoryMessages: 8,
    showThinking: false,
  ),
);
```

### 🧠 Context Size: Speed vs Memory

`contextSize` controls how much text the local model can keep inside its active
context window while generating a response.

The default is:

```dart
LocalLlmConfig(
  contextSize: 4096,
)
```

You can change it to any value supported by your GGUF model and device:

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    contextSize: 2048,
  ),
);
```

Or use a larger context:

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    contextSize: 8192,
  ),
);
```

#### Which value should I use?

| Context size | Best for | Speed / memory |
|---|---|---|
| `2048` | Fast mobile chat, short Q&A, commands | ⚡ Faster, lower RAM |
| `4096` | General-purpose chat | ✅ Balanced — default |
| `8192+` | Long conversations, large prompts, documents | 🧠 More context, more RAM, potentially slower |

A smaller context can reduce KV-cache memory usage and may improve response
startup time on mobile devices.

A larger context gives the model more room for conversation history, long
prompts, web-grounded context, or document content, but it requires more memory
and can increase prompt-processing time.

> **Recommended:** Keep `4096` unless you have a specific reason to change it.
> If response speed is the priority, try `2048`. If long-context quality is
> more important and the device has enough RAM, try `8192` or higher.

#### Important

`contextSize` is a maximum context capacity. Setting it to `4096` does **not**
mean the engine processes 4096 tokens for every request. A short prompt still
processes only the tokens it actually contains.

Very large values are not automatically better. The usable maximum depends on:

- the GGUF model
- available device RAM
- native backend support
- conversation history size
- prompt / web / device context size

For mobile apps, benchmark the real device instead of assuming that a larger
context is always better.

---

### Important options

| Option | Purpose |
|---|---|
| `systemPrompt` | Defines the assistant's behavior |
| `threads` | CPU thread count |
| `contextSize` | Model context window used by the engine |
| `gpuLayers` | GPU layer configuration |
| `temperature` | Controls randomness |
| `topP` | Nucleus sampling |
| `topK` | Limits token candidates |
| `repeatPenalty` | Reduces repetitive output |
| `maxTokens` | Maximum generated tokens |
| `maxHistoryMessages` | Number of previous messages included in context |
| `showThinking` | Exposes compatible model-emitted thinking through `generationEvents` / `thinkingText` |

---

## 🎮 GPU Detection and CPU Fallback

By default:

```dart
gpuLayers: null
```

means the engine will attempt to detect GPU capability automatically.

If GPU loading fails, `Flutter_GPT_Engine` automatically retries using:

```dart
gpuLayers: 0
```

which runs the model on CPU.

You can also force CPU-only mode:

```dart
final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    gpuLayers: 0,
  ),
);
```

---

## 📡 8. Observe Engine State

`LocalLlmClient` extends `ChangeNotifier`.

You can listen to state changes from any UI architecture you prefer:

```dart
gpt.addListener(() {
  print('Loading: ${gpt.isLoading}');
  print('Loaded: ${gpt.isLoaded}');
  print('Generating: ${gpt.isGenerating}');
  print('Searching Web: ${gpt.isSearchingWeb}');
  print('Thinking: ${gpt.isThinking}');
  print('Status: ${gpt.status}');
  print('Thinking Text: ${gpt.thinkingText}');
  print('Answer Text: ${gpt.answerText}');
});
```

Available state:

```dart
gpt.isLoading
gpt.isLoaded
gpt.isGenerating
gpt.isSearchingWeb
gpt.isThinking
gpt.status
gpt.model
gpt.messages
gpt.thinkingText
gpt.answerText
gpt.lastWebSearchResult
gpt.deviceContextConfig
```

This makes it easy to integrate with:

- `setState`
- Provider
- Riverpod
- BLoC
- Cubit
- GetX
- MobX
- any custom architecture

---

## 🧠 9. Conversation History

The engine automatically keeps user and assistant messages.

```dart
final messages = gpt.messages;

for (final message in messages) {
  print('${message.role}: ${message.text}');
}
```

A message contains:

```dart
message.role
message.text
message.createdAt
```

Your UI can render these however you want.

In `0.0.7`, model-emitted thinking is kept separate from the normal assistant answer and is not stored as the final conversation-history response.

---

## ⏹️ 10. Stop Generation

```dart
await gpt.stop();
```

Useful for your own GPT-style **Stop** button.

---

## 🧹 11. Clear the Conversation

```dart
await gpt.clearChat();
```

This clears stored conversation history and resets the model context used by the package.

---

## 📤 12. Unload the Model

```dart
await gpt.unloadModel();
```

Useful when switching models or freeing native resources.

---

## ♻️ 13. Dispose

When the client is no longer needed:

```dart
gpt.dispose();
```

For deterministic native cleanup:

```dart
await gpt.unloadModel();
gpt.dispose();
```

---

## 🧩 Minimal Example

```dart
import 'package:flutter_gpt_engine/flutter_gpt_engine.dart';

final gpt = LocalLlmClient(
  config: const LocalLlmConfig(
    systemPrompt: 'You are a helpful offline AI assistant.',
  ),
);

Future<void> startAi() async {
  final selected = await gpt.pickModel();

  if (!selected) {
    return;
  }

  await for (final token in gpt.generate('Hello!')) {
    print(token);
  }
}
```

That is enough to:

1. Open File Picker
2. Select a GGUF model
3. Load it locally
4. Run inference
5. Stream the answer

Your application handles everything visual.

---

## 🏗️ Architecture

```text
┌─────────────────────────────────────┐
│          YOUR FLUTTER APP           │
│                                     │
│  UI • Theme • Navigation • State    │
│  Chat bubbles • Input • Buttons     │
└──────────────────┬──────────────────┘
                   │
                   ▼
┌─────────────────────────────────────┐
│       Flutter_GPT_Engine            │
│                                     │
│  • Model selection                  │
│  • GGUF validation                  │
│  • Asset preparation                │
│  • GPU detection                    │
│  • CPU fallback                     │
│  • Streaming generation             │
│  • Conversation history             │
│  • Model lifecycle                  │
└──────────────────┬──────────────────┘
                   │
                   ▼
┌─────────────────────────────────────┐
│       llama_flutter_android         │
│                                     │
│        Local GGUF Inference         │
└─────────────────────────────────────┘
```

---

## 📱 Platform Support

Current inference backend:

```text
Android ✅
iOS     ❌ Not currently supported
Web     ❌
Windows ❌
macOS   ❌
Linux   ❌
```

The package currently uses `llama_flutter_android`, so it is Android-focused.

---

## ⚠️ Android Requirement

`llama_flutter_android` requires Android API 26 or newer.

In your Android app:

```kotlin
android {
    defaultConfig {
        minSdk = 26
    }
}
```

If your project uses:

```kotlin
minSdk = flutter.minSdkVersion
```

replace it with:

```kotlin
minSdk = 26
```

### Internet permission for web search

If you use the web-search features introduced in `0.0.4`, add this permission to:

```text
android/app/src/main/AndroidManifest.xml
```

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

### Location permissions

`Flutter_GPT_Engine` v0.0.11+ does not declare or request `ACCESS_COARSE_LOCATION` or `ACCESS_FINE_LOCATION`. Do not add those permissions for this package.

Normal local GGUF inference does not require internet access after the model is available on the device.


---

## 🪟 Windows Development Note

If your Flutter project is on one Windows drive and the Pub cache is on another drive, Kotlin incremental compilation can sometimes produce cache errors.

Example:

```text
Project:   D:\development\my_app
Pub Cache: C:\Users\User\AppData\Local\Pub\Cache
```

If that happens, add this to:

```text
android/gradle.properties
```

```properties
kotlin.incremental=false
```

Then clean and rebuild:

```bash
flutter clean
flutter pub get
flutter run
```

---


## 🤗 Download GGUF Models from Hugging Face

Need a model to get started?

You can download compatible **GGUF models** from Hugging Face:

👉 [Browse GGUF models on Hugging Face](https://huggingface.co/models?search=gguf)

For a small mobile-friendly model, you can start with:

👉 [Qwen2.5-0.5B-Instruct-GGUF](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF)

Example file:

```text
qwen2.5-0.5b-instruct-q4_k_m.gguf
```

After downloading the `.gguf` file, your app can let the user select it using:

```dart
final selected = await gpt.pickModel();
```

Or load it directly from a known path:

```dart
await gpt.loadModel(
  '/storage/emulated/0/Download/qwen2.5-0.5b-instruct-q4_k_m.gguf',
);
```

> **Tip:** For Android devices, smaller quantized models such as `Q4_K_M` are often a good starting point because they provide a practical balance between model size, memory usage, and response quality.

> Always check the model card and license on Hugging Face before redistributing or using a model in production.

---

## 🧠 Choosing a Model

`Flutter_GPT_Engine` does **not** bundle an AI model.

You provide the GGUF model yourself.

For mobile devices, smaller quantized models are generally more practical because model size, RAM usage, context size, and device performance directly affect inference speed.

Typical model file:

```text
*.gguf
```

Example:

```text
qwen2.5-0.5b-instruct-q4_k_m.gguf
```

Always verify the license and usage terms of any model you distribute or recommend.

---

## 🔐 Privacy

The inference engine is designed to run the model locally.

```text
Prompt
  ↓
Your Flutter App
  ↓
Flutter_GPT_Engine
  ↓
Local GGUF Model
  ↓
Generated Response
```

The package itself does not require a cloud LLM API for generation.

Your own application may still use networking for other features, so overall privacy depends on how you build your app.

When web-aware generation is enabled and triggered, the search query or requested public URL is sent over the network so public web content can be retrieved. The final LLM generation still runs through the local GGUF model.

For sensitive or internal information, disable web retrieval for that turn:

```dart
searchMode: WebSearchMode.never
```

When Device Context is enabled, the host application controls which device-data categories are available to the engine. Device Context is disabled by default.

Device-location collection and location-backed weather were removed in v0.0.11. The package no longer requests or requires location permission.


---

## 💡 Use Cases

You can use `Flutter_GPT_Engine` to build:

- Offline AI assistants
- Private enterprise assistants
- Educational AI apps
- Field-service assistants
- Local productivity tools
- Offline Q&A apps
- AI-powered ERP/mobile tools
- Personal assistants
- Experimental on-device LLM apps
- Offline-first assistants with fresh web knowledge
- Public URL summarizers
- Documentation assistants
- Current-information assistants
- Device-aware local AI assistants
- On-device troubleshooting assistants
- Local AI apps with realtime thinking UI

---

## ❓ Frequently Asked Questions

### Can I run a GGUF LLM offline inside a Flutter Android app?

Yes. The package runs compatible GGUF language models on Android using local inference. Download or provide the model file first, load it with `LocalLlmClient`, and use `generate()` for streaming or `generateText()` for the complete result. Local inference does not require a cloud LLM API.

### Does Flutter GPT Engine support offline RAG and vector databases?

Yes, as an **optional feature in the RAG development branch**. `RagService` supports document chunking and retrieval with `RagInMemoryVectorStore` or a persistent `RagSqliteVectorStore`. On-device SQLite vectors can be reused after a normal app restart. See the [RAG setup guide](#-optional-rag-and-vector-database-integration).

### Can I connect Qdrant or use my own embedding model?

Yes. `RagQdrantVectorStore` connects to an existing Qdrant collection. `RagEmbeddingProvider` and `RagCallbackEmbeddingProvider` allow an application to supply embeddings from its own compatible model. The built-in keyword-hash provider is a **lexical demo**, not a trained semantic embedding model.

### Does the package offer streaming AI chat and conversation history?

Yes. It supports token streaming, chat history, configurable GGUF inference, and CPU/GPU fallback on compatible Android devices. The engine is headless; you build your own Flutter chat UI.

### Is internet access or a paid AI API required?

No for local GGUF inference and fully local RAG. Internet is required if you enable public web search, use cloud embeddings, or connect to an online Qdrant server. Offline RAG also requires an offline embedding provider.

### Does RAG guarantee accurate or hallucination-free answers?

No. Retrieved passages help ground the model's response, but do not guarantee correctness. Use source verification and appropriate human review for high-stakes information.

### Which package version includes the new SQLite RAG functionality?

The RAG and persistent SQLite examples reflect the source-code updates on GitHub `master`. The existing `0.0.13` pub.dev version may not include these APIs until a new package release is published. Use the Git dependency above in the meantime.

---
## 🎯 Design Philosophy

The goal is simple:

> **The package should handle local AI inference.  
> The developer should control everything else.**

No forced UI.  
No forced architecture.  
No cloud API dependency for inference.

Just a reusable Flutter engine for running compatible GGUF language models locally.

With `0.0.9`, the engine added optional fresh public web retrieval. With `0.0.9`, it can also expose model-emitted thinking, automatically fall back to web retrieval when the local model cannot answer, and optionally provide device-aware context while keeping the host application in control.

---

## 🤝 Contributions

Issues, suggestions, improvements, and pull requests are welcome.

If you report a bug, please include:

- Flutter version
- Android version
- Device model
- GGUF model name
- Package version
- Relevant logs
- Whether web search / fallback is enabled
- Whether Device Context is enabled

---

## 📄 License

See the `LICENSE` file included with this package.

---

## ⭐ Support

If this package helps your project, consider giving the repository a star and sharing it with other Flutter developers.

**Build your UI. Choose your model. Run AI locally.**
---

## 👨‍💻 Developer

**Nafim Ahmed**

🌐 **Portfolio:** [https://nafimahmed.github.io](https://nafimahmed.github.io)  
📧 **Email:** [recentnafimahmed@gmail.com](mailto:recentnafimahmed@gmail.com)

