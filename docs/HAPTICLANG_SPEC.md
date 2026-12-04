# HapticLang v1 Formal Specification

**Schema Version:** `1.0`

## 1. Deterministic Compilation Pipeline
```text
Structured Semantic Message (JSON)
  → Schema & Domain Validation
  → Semantic Encoding (List<GlyphToken>)
  → User Personalisation (tempo T, intensity floor/ceiling, confusion contrast boosts)
  → Context Adaptation (Quiet / Pocket / Walking / Noisy)
  → Hardware-Tier Compilation (Rich / Amplitude / Binary)
  → Native Android VibrationEffect Playback
```

## 2. Grammar & Message Boundaries
Every message is structured into **2 to 4 orthogonal slots** separated by a fixed **inter-field gap (`3.2 × T`)**:
- **Confirmation (2 slots):** `[Urgency]` · `[Positive / Negative]`
- **Notification (3 slots):** `[Urgency]` · `[EventType]` · `[SenderTier]`
- **Navigation (4 slots):** `[Urgency]` · `[Direction]` · `[DistanceBand]` · `[ArrivalConfirm]`

### Timing Rules
- Base unit `T`: default `70 ms` (calibrated range `45–110 ms`; Binary tier enforces `>= 60 ms` minimum pulse).
- Short pulse (`S`): `0.85 × T` (~60 ms crisp tap)
- Long pulse (`L`): `3.2 × T` (~224 ms sustained buzz — ~3.8× perceptual contrast ratio, tuned from real OnePlus 10R hardware testing)
- Intra-glyph gap: `1.35 × T`
- Inter-field gap: `3.6 × T`
- Default total pattern duration cap: `<= 3000 ms` across all 114 valid messages.

## 3. Codebook (Tacton-Grounded Compact Alphabets)
| Slot | Values & Rhythms |
|---|---|
| Urgency | Low (`S`), Normal (`L`), High (`S-S-S`) |
| Direction | Ahead (`L`), Left (`S-L`), Right (`L-S`), Behind (`L-L`) |
| Distance Band | Near `<20m` (`S`), Mid `20–100m` (`S-S`), Far `>100m` (`S-S-S`) |
| Nav Confirm | In Progress (`S`), Arrived/Confirmed (`S-L`) |
| Notify Event | Message (`S-S`), Call (`L-L`), Calendar (`S-L`), Alert (`L-S`) |
| Sender Tier | Favourite (`L-S`), Known (`L`), Other (`S`) |
| Standalone Confirm | Positive (`S-L`), Negative (`L-S`) |

## 4. Four Distinct Levels of Decoding
- **Level A — Symbolic Decoding:** `HapticSymbolicCodec.decode(List<GlyphToken>)` inverts `encode()`.
- **Level B — Compiled-Pattern Decoding:** `CompiledPatternDecoder.decode(HapticPattern)` parses raw `(startMs, durationMs)` segments using threshold `2.2 × T` for slot boundaries and `1.7 × T` for `S` vs `L` pulses, **without reading any symbolic metadata**. Exhaustively unit-tested across all 114 messages × 3 tiers × 4 contexts × adapted profiles.
- **Level C — Physical Vibration Decoding (Experimental / P2):** Accelerometer-based Haptic Echo or tap-back rhythm decoding (only enabled if sensor validation succeeds).
- **Level D — Human Recognition:** Blind interactive trials with real participants (`P01`–`P04`), measured via accuracy, 95% Wilson CI, response time, confusion matrices, and Shannon Information Transfer (bits).
