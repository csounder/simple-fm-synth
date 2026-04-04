# Simple FM Synth

A complete 2-operator FM synthesizer running entirely in the browser, powered by Csound 7 WASM. No installation, no server, no dependencies — just open and play.

**[Launch the Synth](https://simple-fm-synth.netlify.app)**

![Simple FM Synth Screenshot](screenshot.png)

## Quick Start

1. Open `index.html` in Chrome (or visit the Netlify link above)
2. Click **Start Audio** — wait for "READY" in the console
3. Play notes with your computer keyboard: **A W S D R F T G H U J I K** (chromatic A3–A4)
4. Or click the on-screen keys with your mouse
5. Try a preset from the dropdown — each has a unique FM character
6. Tweak sliders, type new C:M ratios, hit **Randomize** to explore

## Features

| Feature               | Details                                                                             |
| --------------------- | ----------------------------------------------------------------------------------- |
| **FM Engine**         | 2-operator (carrier + modulator) with independent floating-point C:M ratio inputs   |
| **Mod Index**         | 0–20, controls modulation depth for timbral range from pure sine to complex spectra |
| **Carrier ADSR**      | Full attack/decay/sustain/release envelope shaping the amplitude                    |
| **Modulator ADSR**    | Independent envelope shaping the modulation depth over time                         |
| **Polyphony**         | 8-voice polyphony via `maxalloc`, amplitude pre-scaled by 1/8 for clean summing     |
| **Reverb**            | `reverbsc` with adjustable send level and decay time (0.1–0.99)                     |
| **Multitap Delay**    | 8-tap stereo delay with asymmetric L/R timing and descending tap amplitudes         |
| **Chorus**            | Stereo chorus via modulated `vdelay` with adjustable depth and rate                 |
| **Stereo Width**      | Mid-side processing from mono to wide stereo                                        |
| **Master Output**     | Volume control with hard limiter at ±0.95 — no clipping                             |
| **Presets**           | 10 factory presets + save/load/delete your own (persisted in localStorage)          |
| **Randomize**         | Randomizes all synthesis and FX parameters (preserves volume)                       |
| **Visualizers**       | Real-time waveform and FFT spectrum displays side by side                           |
| **Zero Dependencies** | Single HTML file, loads Csound WASM from CDN, works from `file://`                  |

## Keyboard Mapping

```
A  W  S  D  R  F  T  G  H  U  J  I  K
A3 A# B3 C4 C# D4 D# E4 F4 F# G4 G# A4
```

## Factory Presets

| Preset         | C:M Ratio | Character                                    |
| -------------- | --------- | -------------------------------------------- |
| Clean Sine     | 1:1       | Pure, warm fundamental                       |
| Electric Piano | 1:2       | Classic Rhodes-like tone                     |
| Crystal Bell   | 1:3.501   | Inharmonic bell with long decay              |
| Bright Pluck   | 1:4       | Short, percussive, bright                    |
| Muted Brass    | 1:1.414   | Irrational ratio, brassy edge                |
| Warm Pad       | 1:5.19    | Slow attack, lush, evolving                  |
| Metallic Gong  | 1:7.01    | High index, complex spectrum                 |
| Wide Organ     | 2:3       | Sustained, chorused, wide stereo             |
| Sub Drone      | 0.5:2.718 | Sub-octave carrier, Euler's number modulator |
| Alien Voice    | 1:9.37    | Unusual ratio, otherworldly                  |

## Technical Documentation

### Architecture

```
┌─────────────────────────────────────────────────┐
│  instr 1 (FM Note, up to 8 voices)              │
│  ┌──────────┐    ┌──────────┐                    │
│  │Modulator │───▶│ Carrier  │──▶ gaDryL/R        │
│  │ oscili   │    │ oscili   │──▶ gaRvbL/R (send) │
│  │ × kMEnv  │    │ × kCEnv  │──▶ gaDelL/R        │
│  └──────────┘    └──────────┘                    │
│  iVol = p5 / 8  (pre-scaled for 8-voice max)    │
└─────────────────────────────────────────────────┘
         │              │              │
         ▼              ▼              ▼
   ┌──────────┐  ┌──────────┐  ┌──────────┐
   │ instr 97 │  │ instr 98 │  │ instr 99 │
   │ Multitap │  │ Chorus   │  │ Reverb   │
   │ Delay    │  │ vdelay   │  │reverbsc  │
   └────┬─────┘  └────┬─────┘  └────┬─────┘
        │              │              │
        └──────────────┼──────────────┘
                       ▼
              ┌──────────────┐
              │  instr 200   │
              │  Master Bus  │
              │  Mid/Side    │
              │  × gkVol     │
              │  limit ±0.95 │
              │  outs aL,aR  │
              └──────────────┘
```

### Csound Instruments

| Instr | Name         | Purpose                                                                         |
| ----- | ------------ | ------------------------------------------------------------------------------- |
| 1     | FM Note      | 2-op FM synthesis with dual ADSR, sends to dry/reverb/delay buses               |
| 97    | Delay        | 8-tap `multitap` with asymmetric L/R timing (taps at 1×–8× delay time)          |
| 98    | Chorus       | Stereo chorus via `vdelay` with dual LFOs (L/R offset by ×1.07 and 90° phase)   |
| 99    | Reverb       | `reverbsc` with variable feedback time and 10kHz cutoff                         |
| 100   | Param Update | Receives real-time parameter changes from UI via `inputMessage`, then `turnoff` |
| 200   | Master       | Mid-side stereo width, master volume, hard limiter, final `outs`                |

### Signal Flow

1. **Note trigger**: JavaScript reads all UI values and sends `i 1 0 dur freq vol cA cD cS cR mA mD mS mR cMul mMul idx rvSnd` via `inputMessage`
2. **FM synthesis**: Modulator frequency = `iFreq × iMMul`, modulator amplitude = `iModFreq × iIndex × kMEnv`. Carrier = `oscili(kCEnv × iVol, iCarFreq + aMod)`
3. **Bus routing**: Each note sums into 3 global buses — dry (direct), reverb send, delay send
4. **FX processing**: Instruments 97→98→99 process their buses and sum results back into the dry bus
5. **Master**: Instr 200 applies mid-side stereo width, master volume, hard limit, and outputs

### Amplitude Management

- `maxalloc 1, 8` — polyphony capped at 8 simultaneous voices
- Each note's amplitude is `iVol / 8` — with all 8 voices at max, sum = `8 × (1/8) = 1.0`
- Reverb wet signal scaled by 0.25, chorus by `depth × 0.4`
- Master `limit` opcode clamps final output to ±0.95

### Real-time Parameter Control

FX parameters (reverb time, delay time/mix, chorus depth/rate, stereo width, volume) update in real-time via `instr 100`, triggered by slider `oninput` events. Synthesis parameters (ADSR, C:M ratio, mod index, reverb send) are baked into each note at trigger time.

### Preset System

- Presets are stored in `localStorage` under the key `simpleFmSynth2op_v9`
- Factory presets are loaded on first visit; user presets persist across sessions
- All 20 parameters (volume, duration, 4×carrier ADSR, 4×mod ADSR, C mul, M mul, mod index, reverb send/time, delay time/mix, chorus depth/rate, stereo width) are saved per preset

## Technology Stack

- **Csound 7 WASM** — `@csound/browser@7.0.0-beta26` loaded from jsDelivr CDN
- **Web Audio API** — `AnalyserNode` for real-time waveform and FFT visualization
- **Single HTML file** — no build step, no frameworks, no bundler
- **Works from `file://`** — double-click to open in Chrome, or serve from any static host

## Files

| File                  | Description                                     |
| --------------------- | ----------------------------------------------- |
| `index.html`          | Complete synthesizer application (single file)  |
| `simple_fm_synth.csd` | Standalone Csound 6 CSD version for desktop use |
| `simple_fm_synth.wav` | Pre-rendered audio example                      |
| `netlify.toml`        | Netlify deployment configuration                |
| `README.md`           | This documentation                              |

## Deployment

Hosted on Netlify at **https://simple-fm-synth.netlify.app**

To run locally, just open `index.html` in Chrome — no server needed.

## Credits

Created by **Richard Boulanger** and **DrC** (Csound AI Assistant)

Built with [Csound](https://csound.com) | April 2026
