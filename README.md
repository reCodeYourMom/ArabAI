<div align="center">

# ArabAI

### Your oral AI Arab tutor

**محادثة عربية حقيقية — بصوتك، في الوقت الحقيقي**

*Learn to actually **speak** Arabic by having real, uninterrupted voice conversations
with an AI tutor that listens, answers out loud, and moves its lips while it talks.*

<br/>

[![Platform](https://img.shields.io/badge/platform-iOS%2016.6%2B-000000?style=for-the-badge&logo=apple&logoColor=white)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.0-F05138?style=for-the-badge&logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-Declarative-0071E3?style=for-the-badge&logo=swift&logoColor=white)](https://developer.apple.com/xcode/swiftui/)
[![License](https://img.shields.io/badge/license-MIT-22C55E?style=for-the-badge)](LICENSE)

[![Speech](https://img.shields.io/badge/STT-Apple%20Speech%20(ar--SA)-5856D6?style=flat-square)](https://developer.apple.com/documentation/speech)
[![Rive](https://img.shields.io/badge/Animation-Rive%206.15-FF5C39?style=flat-square)](https://rive.app)
[![Lottie](https://img.shields.io/badge/Animation-Lottie%204.5-00DDB3?style=flat-square)](https://airbnb.io/lottie/)
[![WebSocket](https://img.shields.io/badge/Transport-WebSocket-1E3A8A?style=flat-square)](https://developer.apple.com/documentation/foundation/urlsessionwebsockettask)

</div>

---

## ✨ What makes it different

Most language apps make you **tap**. ArabAI makes you **talk**.

You press *start* once. From then on the app behaves like a phone call with a patient
native speaker: it hears you stop talking, thinks, replies in your dialect, and if you
cut it off mid-sentence — it stops and listens. No push-to-talk. No send button.

| | |
|:--|:--|
| 🎙️ **Hands-free, always-on** | Continuous capture with RMS-based Voice Activity Detection — your turn ends when *you* stop, not when you tap. |
| ⚡ **Barge-in interruption** | Start speaking while the tutor is talking and playback halts instantly. Real conversations have interruptions. |
| 👄 **Phoneme-accurate lip sync** | The backend streams phoneme/timing alignment; a 60 FPS engine maps it to 11 Arabic visemes with 30 ms anticipation. |
| 🗣️ **Three dialects, live-switchable** | الفصحى (MSA) · مصري (Egyptian) · إماراتي (Emirati) — swap mid-conversation. |
| 🎓 **Learning mode** | Turns the tutor from a conversation partner into a corrective teacher. |
| 🌊 **Streaming audio** | TTS arrives in chunks and starts playing after ~500 ms of buffer instead of waiting for the full clip. |
| 🎨 **Fully Arabic, fully premium** | Native RTL UI, glassmorphism, animated gradients, drifting particles, breathing avatar. |

---

## 🏗️ Architecture

ArabAI is the **iOS client** of a two-part system. The app owns capture, playback and
animation; a separate backend owns transcription-to-answer intelligence and speech synthesis.
They speak over a single persistent WebSocket.

```mermaid
graph LR
    subgraph iOS["📱 ArabAI — iOS client (this repo)"]
        direction TB
        MIC["🎙️ AudioCaptureManager<br/><i>AVAudioEngine + SFSpeechRecognizer ar-SA</i>"]
        VAD["📊 SilenceDetector<br/><i>RMS VAD · 600 ms hangover</i>"]
        VM["🧠 ConversationViewModel<br/><i>orchestrator</i>"]
        WS["🔌 WebSocketClient<br/><i>auto-reconnect, exp. backoff</i>"]
        PLAY["🔊 AudioPlayer<br/><i>chunked streaming queue</i>"]
        LIP["👄 LipSyncEngine<br/><i>60 FPS viseme timeline</i>"]
        UI["🎨 SwiftUI · Rive · Lottie"]

        MIC --> VAD --> VM
        VM <--> WS
        VM --> PLAY
        VM --> LIP
        LIP --> UI
        PLAY -.->|playback events| LIP
    end

    WS <==>|"JSON over ws://"| BE

    subgraph BE["☁️ Conversation backend (separate service)"]
        direction TB
        LLM["🤖 LLM tutor<br/><i>dialect + learning-mode prompts</i>"]
        TTS["🗣️ Streaming TTS<br/><i>+ phoneme alignment</i>"]
        LLM --> TTS
    end

    style iOS fill:#0f172a,stroke:#312e81,color:#e2e8f0
    style BE fill:#1e1b4b,stroke:#312e81,color:#e2e8f0
```

### The conversation loop

```mermaid
sequenceDiagram
    autonumber
    participant U as 👤 Learner
    participant A as 📱 ArabAI
    participant B as ☁️ Backend

    U->>A: taps بدء المحادثة
    A->>B: start_conversation {learning_mode, dialect}
    B-->>A: avatar_state {listening}

    loop every turn
        U->>A: speaks Arabic
        Note over A: VAD detects 600 ms of silence → turn is over
        A->>B: user_speech {text, is_final: true}
        B-->>A: avatar_state {speaking}
        Note over A: mic transcription paused<br/>(so the tutor never hears itself)
        B-->>A: ai_response_text (streamed chunks)
        B-->>A: ai_response_alignment (phonemes + ms)
        B-->>A: ai_response_audio (base64 chunks)
        Note over A: buffer 10 chunks → play → lip sync starts
        alt learner interrupts
            U->>A: starts speaking
            Note over A: playback stopped immediately
        end
        A-->>A: playback finished → resume transcription
        B-->>A: avatar_state {listening}
    end
```

---

## 📡 WebSocket protocol

Endpoint: `ws://<host>:8000/ws/<session-uuid>`
Envelope: `{ "type": <string>, "data": { … }, "timestamp": <ISO-8601> }`

<table>
<tr><th align="left">📤 Client → Server</th><th align="left">Payload</th></tr>
<tr><td><code>start_conversation</code></td><td><code>learning_mode: Bool</code>, <code>dialect: "msa"｜"egyptian"｜"emirati"</code></td></tr>
<tr><td><code>user_speech</code></td><td><code>text</code>, <code>is_final</code>, <code>confidence?</code>, <code>client_timestamp_ms</code></td></tr>
<tr><td><code>change_dialect</code></td><td><code>dialect</code></td></tr>
<tr><td><code>stop_conversation</code></td><td>—</td></tr>
</table>

<table>
<tr><th align="left">📥 Server → Client</th><th align="left">Payload</th></tr>
<tr><td><code>avatar_state</code></td><td><code>state: "idle"｜"listening"｜"speaking"</code></td></tr>
<tr><td><code>ai_response_text</code></td><td><code>text</code> — streamed, client concatenates</td></tr>
<tr><td><code>ai_response_alignment</code></td><td><code>alignment: [{ phoneme, start_ms, end_ms }]</code></td></tr>
<tr><td><code>ai_response_audio</code></td><td><code>chunk_index</code>, <code>audio_data</code> (base64 MP3), <code>format</code></td></tr>
<tr><td><code>dialect_changed</code></td><td><code>dialect</code>, <code>dialect_name</code>, <code>dialect_name_arabic</code>, <code>success</code></td></tr>
<tr><td><code>status</code> · <code>error</code> · <code>ping</code></td><td><code>status</code>／<code>code</code>+<code>message</code>／heartbeat</td></tr>
</table>

> **Note** — this repository contains the iOS client only. Any backend that implements the
> contract above will drive the app. The protocol is intentionally small and transport-agnostic.

---

## 👄 The lip sync engine

The part that makes the tutor feel alive. The backend sends a phoneme timeline; the client
replays it against wall-clock time from the moment audio playback begins.

```
alignment: [{ phoneme: "M", start_ms: 0,   end_ms: 80  },
            { phoneme: "A", start_ms: 80,  end_ms: 210 },
            { phoneme: "R", start_ms: 210, end_ms: 290 }, …]
                              │
                              ▼
              ┌───────────────────────────────┐
              │  LipSyncEngine · 60 FPS timer │
              │  t_adjusted = t + 30 ms       │  ← anticipation: mouths
              └───────────────────────────────┘     move before sound
                              │
                              ▼
                    11 Arabic visemes
```

| Viseme | Arabic letters | Mouth shape |
|:---:|:---|:---|
| `a` | ا ع ح | open |
| `e` | ي إ | front / spread |
| `o` | و | rounded |
| `m` | ب م ف | bilabial closure |
| `s` | س ص ش | teeth |
| `t` | ت د ط | tongue-to-teeth |
| `k` | ك ق غ | throat |
| `r` | ر ل | liquid |
| `n` | ن | nasal |
| `h` | ه ح | aspirated |
| `rest` | — | neutral |

The **30 ms anticipation** is deliberate: in real speech the articulators move slightly
*before* the sound is produced. Without it, the animation reads as a fraction late.

---

## 🗂️ Project layout

```
ArabAI/
├── App/
│   ├── ArabAIApp.swift            @main · animated gradient + particle backdrop
│   └── ContentView.swift
├── Core/
│   ├── Audio/
│   │   ├── AudioCaptureManager    AVAudioEngine + SFSpeechRecognizer(ar-SA)
│   │   ├── SilenceDetector        RMS VAD — threshold .025, 600 ms hangover
│   │   └── AudioPlayer            chunked MP3 queue, 10-chunk pre-buffer
│   ├── Network/
│   │   ├── WebSocketClient        URLSessionWebSocketTask, 5 retries, exp. backoff
│   │   └── APIModels              message envelope, dialects, AnyCodable
│   ├── Animation/
│   │   └── LipSyncEngine          phoneme timeline → viseme, 60 FPS
│   ├── Avatar/
│   │   ├── AvatarAnimator         idle / listening / speaking state machine
│   │   ├── AvatarView(_Premium)   Lottie-backed avatar + breathing rings
│   │   └── LottieView             UIViewRepresentable bridge
│   └── Design/
│       └── PremiumDesignSystem    glassmorphism, gradients, micro-interactions
├── Features/
│   ├── Conversation/              ConversationViewModel + views (orchestration)
│   └── Character/                 Rive character + viseme binding
└── Resources/Animations/          avatar_idle · avatar_listening · avatar_speaking
```

**~4 000 lines of Swift**, no third-party networking, no analytics SDKs.

---

## 🚀 Getting started

### Requirements

- macOS with **Xcode 15+**
- A **physical iPhone** running iOS 16.6 or later
  *(the Simulator has no usable microphone input, and Apple's Arabic speech models are device-only)*
- A running instance of the conversation backend (see the protocol above)

### Run it

```bash
git clone https://github.com/reCodeYourMom/ArabAI.git
cd ArabAI
open ArabAI.xcodeproj
```

1. Swift Package Manager resolves **Lottie** and **Rive** on first open — let it finish.
2. Set your own signing team in *Signing & Capabilities*.
3. Point the app at your backend in [`ArabAIApp.swift`](ArabAI/ArabAI/ArabAI/App/ArabAIApp.swift):

   ```swift
   private let backendURL = "ws://192.168.1.42:8000"   // your machine's LAN IP
   ```

4. Build to a real device, grant **microphone** + **speech recognition**, and press
   **بدء المحادثة**.

> 💡 **iPhone can't reach your Mac?** Both must be on the same Wi-Fi, and `localhost`
> will not work from the device — use the Mac's LAN IP. `NSAllowsArbitraryLoads` is enabled
> for local development; **remove it and use `wss://` before shipping.**

---

## 🎛️ Tuning the feel

Conversation rhythm lives in a handful of constants. These are the ones worth touching:

| What | Where | Default | Effect |
|:--|:--|:--:|:--|
| Silence before turn ends | `SilenceDetector` | `0.6 s` | Lower = snappier, more false turn-ends |
| Speech RMS threshold | `SilenceDetector` | `0.025` | Raise it in noisy rooms |
| Min. speech duration | `SilenceDetector` | `0.2 s` | Guards against coughs and clicks |
| Pre-buffer before playback | `AudioPlayer` | `10 chunks` | Lower = faster reply, more risk of stutter |
| Viseme anticipation | `LipSyncEngine` | `30 ms` | Higher = mouth leads the audio more |
| Reconnect attempts | `WebSocketClient` | `5` | Backoff caps at 16 s |

---

## 🧭 Roadmap

- [ ] `wss://` + token auth for production backends
- [ ] Multiple characters — معلم · تاجر · صديق · راوي *(scaffolded in `CharacterType`)*
- [ ] On-device fallback STT for offline practice
- [ ] Pronunciation scoring from the phoneme alignment already on the wire
- [ ] Session history & spaced-repetition review of corrected phrases
- [ ] More dialects: شامي (Levantine), مغربي (Maghrebi)

---

## 🤝 Contributing

Issues and pull requests are welcome — especially from **native Arabic speakers**.
Dialect authenticity and viseme mapping are exactly the kind of thing that can't be
validated from a spec sheet.

---

## 📄 License

MIT — see [LICENSE](LICENSE).

<div align="center">
<br/>

**Built with ☕ and الصبر**

<sub>ArabAI · Your oral AI Arab tutor</sub>

</div>
