---
jupytext:
  formats: md:myst
  text_representation:
    extension: .md
    format_name: myst
kernelspec:
  display_name: Python 3
  language: python
  name: python3
---

(sec-basses-leads)=
# Basses and Leads

```{code-cell} python3
:tags: [remove-input]
import numpy as np
import matplotlib.pyplot as plt
import librosa
import librosa.display
import IPython.display as ipd
```

[Pads](sec-pads-strings) stay in the background.
In this section, we build the sounds that want to be in front: the bass, which carries the rhythm and the harmony, and the lead, which plays the melody.

Pads get their life from slow, random movement.
Basses and leads get it from **gestures**: a filter that snaps shut, a note that slides into the next one, a vibrato that sets in late.
Most of them play only one note at a time, and what happens *between* two notes is as important as the notes themselves.

We look at five recipes and combine them to a small track:

1. **sub bass:** how to make low notes audible,
2. **acid bass:** a resonant filter, accents, and slides,
3. **wobble bass:** a filter that moves in time with the music,
4. **FM bass:** a short, percussive burst of overtones, and
5. **leads:** glide, vibrato, echo, and hard sync.

## Sub Bass

The simplest bass is a [sine wave](sec-sine-wave) at a low frequency.
On a big sound system you feel it in your stomach.
On a laptop or a phone you hear **nothing**, because small speakers can hardly reproduce frequencies below 200 Hz.

The solution is to add [harmonics](sec-harmonic-series).
Our brain is used to sounds with many harmonics, and if the lowest one is missing, it fills the gap: from the partials at 110, 165, and 220 Hz we infer a tone at 55 Hz.
This effect is known as the *missing fundamental*.

A cheap way to get harmonics out of a sine wave is *saturation*: we amplify the signal and squeeze it through the function $\tanh$, which flattens the peaks.
Since $\tanh$ is symmetric, this gives us only odd harmonics.
If we shift the signal a little bit before we squeeze it, we get the even ones too:

```isc
(
SynthDef(\sub, {
    arg out = 0, 
        freq = 55, 
        drive = 2, 
        attack = 0.005, 
        release = 0.08, 
        gate = 1, 
        amp = 0.3;
    var sig, env;
    sig = SinOsc.ar(freq);
    sig = ((sig * drive) + (drive * 0.2)).tanh; // the shift creates even harmonics
    sig = LeakDC.ar(sig) / drive.tanh;          // remove the shift, balance the volume
    env = EnvGen.kr(Env.asr(attack, 1, release), gate, doneAction: Done.freeSelf);
    Out.ar(out, (sig * env * amp)!2);
}).add;
)
```

The same line three times, with a ``drive`` of 0.1 (an almost pure sine wave), 2, and 8.
Listen to it with headphones **and** with the speakers of your laptop:

```isc
(
Pbind(
    \instrument, \sub,
    \midinote, Pseq([33, 33, 36, 31], 3),
    \drive, Pdup(4, Pseq([0.1, 2, 8])),
    \dur, 0.6,
    \legato, 0.8,
    \amp, 0.4
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/bass-sub.mp3')
```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-sub-spectrum
    caption: Spectrum of the sub bass at 55 Hz for three values of drive. Small speakers can hardly reproduce the gray area.
---
y, sr = librosa.load('../../../sounds/bass-sub.mp3', sr=None)
fig, axs = plt.subplots(1, 3, figsize=(10, 3), sharey=True)
for i, (ax, label) in enumerate(zip(axs, ['drive: 0.1', 'drive: 2', 'drive: 8'])):
    start = 0.1 + i*2.4 + 0.1
    part = y[int(start*sr):int((start+0.36)*sr)]
    n_fft = 2**17
    Y = np.abs(np.fft.rfft(part*np.hanning(len(part)), n_fft))
    f = np.fft.rfftfreq(n_fft, 1/sr)
    m = f < 800
    ax.axvspan(0, 200, color='0.9')
    ax.plot(f[m], 20*np.log10(Y[m]/np.max(Y) + 1e-6))
    ax.set_ylim(-60, 3)
    ax.set_xlim(0, 800)
    ax.set_title(label)
    ax.set_xlabel('Frequency (Hz)')
axs[0].set_ylabel('Magnitude (dB)')
fig.tight_layout();
```

```{admonition} Keep the low end mono
:class: tip
Pads should be wide, but basses should come from the center.
If the left and the right channel differ at low frequencies, they can cancel each other out as soon as someone listens on a single speaker.
This is why the synth above simply duplicates its signal with ``!2``.
```

## Acid Bass

In 1981, Roland released the TB-303, a little silver box that was supposed to replace the bass player.
It sounded nothing like a bass player and was a commercial failure.
A few years later, musicians in Chicago bought used ones for little money, turned the knobs while the machine was playing, and *acid house* was born.

The recipe is short:

+ **one** [sawtooth](sec-sawtooth-wave) (or square) oscillator,
+ a low-pass filter with strong [resonance](sec-resonance) and a fast envelope on its cutoff frequency,
+ some notes with an **accent**: they are louder, and the filter opens further,
+ some notes connected by a **slide**: the pitch glides to the next note without a new attack.

```isc
(
SynthDef(\acid, {
    arg out = 0, freq = 55, cutoff = 400, res = 3.2, envmod = 2, decay = 0.25,
        accent = 0, slide = 0.06, gate = 1, amp = 0.2;
    var sig, filterEnv, env;

    // glide in semitones, such that slides sound the same everywhere
    freq = freq.cpsmidi.lag(slide).midicps;
    accent = accent.lag(0.01);
    sig = Saw.ar(freq);

    // the envelope opens the filter by "envmod" octaves, or by 1.5 more with an accent
    filterEnv = EnvGen.kr(Env.perc(0.003, decay), gate);
    cutoff = cutoff.lag(0.02) * 2.pow(filterEnv * (envmod + (accent * 1.5)));
    sig = MoogFF.ar(sig, cutoff.clip(30, 12000), res);

    sig = (sig * 3 * (1 + accent)).tanh;
    env = EnvGen.kr(Env.asr(0.003, 1, 0.03), gate, doneAction: Done.freeSelf);
    Out.ar(out, (sig * env * amp)!2);
}).add;
)
```

For the slides we need a new pattern.
[Pbind](https://doc.sccode.org/Classes/Pbind.html) starts a new synth for each event, so there is nothing that could glide.
[PmonoArtic](https://doc.sccode.org/Classes/PmonoArtic.html) decides for each note:

+ If ``\legato`` is **less than 1**, the note ends before the next one begins, and the next note gets a new synth with a new attack.
+ If ``\legato`` is **1 or greater**, the synth stays alive, and only its arguments are set to the values of the next note. The pitch slides.

Our line has 16 steps.
While it repeats, the cutoff frequency rises a tiny bit with each note, as if someone would slowly turn the knob:

```isc
(
PmonoArtic(
    \acid,
    \midinote, Pseq([ 33,  33,  45,  33,  36,  33,  33,  45,  43,  33,  33,  48,  33,  40,  45,  43], inf),
    \accent,   Pseq([  1,   0,   0,   0,   1,   0,   0,   1,   0,   0,   0,   1,   0,   0,   1,   0], inf),
    \legato,   Pseq([0.5, 0.5,   1, 0.5, 0.5, 0.5,   1, 0.5,   1, 0.5, 0.5,   1, 0.5,   1,   1, 0.5], inf),
    \cutoff, Pgeom(150, 1.018, 128),
    \dur, 0.25,
    \amp, 0.3
).play(TempoClock(128/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/bass-acid.mp3')
```

The notes never change, only the filter does.
Now play it yourself: replace the ``Pgeom`` by a number, and change ``res`` (from 0 to 4), ``envmod``, and ``decay``.

## Wobble Bass

In an acid bass, the filter moves once per note.
In a *wobble bass*, the sound of dubstep, it goes up and down several times while a **single** note is held.
The rhythm does not come from the notes anymore but from the filter.

The movement is made by an *LFO* (low-frequency oscillator), and two details make the difference:

1. **The LFO is in time.** We specify its speed in *wobbles per beat* and multiply it by the tempo (in beats per second) to get a frequency.
2. **The LFO starts closed.** Each note starts a new synth and thus a new LFO. With an initial phase of $3\pi/2$ the sine wave begins at its minimum, so all the wobbles are aligned with the beat.

Furthermore, we split the sound into two layers.
The filter works only on the upper layer, while a sine wave below stays constant.
Otherwise the bass would disappear each time the filter closes.

```isc
(
SynthDef(\wobble, {
    arg out = 0, freq = 44, rate = 4, top = 3500, gate = 1, amp = 0.2;
    var lfo, growl, sub, env;

    lfo = SinOsc.kr(rate, 3pi/2).range(0, 1);

    growl = Saw.ar(freq * [1, 1.006, 2.005, 1.994, 0.995, 1.001]);
    growl = Splay.ar(growl, 0.6);
    growl = RLPF.ar(growl, lfo.linexp(0, 1, 80, top), 0.3);
    growl = (growl * 4).tanh;
    growl = HPF.ar(growl, 90);  // leave the lowest frequencies to the sub

    sub = SinOsc.ar(freq);

    env = EnvGen.kr(Env.asr(0.005, 1, 0.05), gate, doneAction: Done.freeSelf);
    Out.ar(out, ((growl * 1.4) + (sub * 0.5)) * env * amp);
}).add;
)
```

The melody has just a few notes, but each of them has its own speed.
Note the change between even numbers (2, 4, 8) and multiples of three (3, 6), which is typical for the style:

```isc
(
var tempo = 70/60;
Pbind(
    \instrument, \wobble,
    \midinote, Pseq([29, 29, 29, 32, 29, 29, 27, 24], 2),
    \wobbles,  Pseq([ 2,  4,  3,  6,  2,  8,  3,  1,   2,  4,  6,  3,  4,  8,  6,  1]),
    \rate, Pkey(\wobbles) * tempo,
    \legato, 0.97,
    \amp, 0.3
).play(TempoClock(tempo));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/bass-wobble.mp3')
```

In the spectrogram, you can count the wobbles of each note:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-wobble
    caption: Spectrogram of the first eight notes of the wobble bass. The dashed lines mark the beats, the numbers are the wobbles per beat.
---
y, sr = librosa.load('../../../sounds/bass-wobble.mp3', sr=None)
beat = 60/70
offset = 0.1*beat
y = y[int(offset*sr):int((offset+8*beat)*sr)]
C = np.abs(librosa.stft(y, n_fft=2048, hop_length=256))
fig, ax = plt.subplots(figsize=(10, 4))
librosa.display.specshow(librosa.amplitude_to_db(C, ref=np.max, top_db=60), sr=sr, hop_length=256, x_axis='time', y_axis='linear', cmap='magma', ax=ax)
for i, w in enumerate([2, 4, 3, 6, 2, 8, 3, 1]):
    ax.axvline(i*beat, color='white', linestyle='--', linewidth=0.8)
    ax.text((i+0.5)*beat, 4600, str(w), color='white', ha='center', fontsize=13)
ax.set_ylim(0, 5000)
ax.set_xlabel('Time (s)')
ax.set_ylabel('Frequency (Hz)')
fig.tight_layout();
```

## FM Bass

The basses of many pop songs of the 1980s came from the Yamaha DX7 and similar synthesizers.
They have no filter at all.
Instead, they use [frequency modulation](sec-fm) with just two sine waves.

The *modulation index* determines how many overtones we hear.
If we give it a short envelope, the sound starts with a bright knock and immediately turns into a round, almost pure tone, just like a plucked string.

```isc
(
SynthDef(\fmBass, {
    arg out = 0, 
        freq = 110, 
        ratio = 1, 
        index = 5, 
        decay = 0.2, 
        release = 0.1, 
        gate = 1, 
        amp = 0.2;
    var mod, sig, env;
    mod = SinOsc.ar(freq * ratio) * (EnvGen.kr(Env.perc(0.001, decay)) * index + 0.3);
    sig = SinOsc.ar(freq, mod);

    env = EnvGen.kr(
        Env.adsr(0.003, 0.6, 0.4, release), 
        gate, 
        doneAction: Done.freeSelf
    );

    Out.ar(out, (sig * env * amp)!2);
}).add;
)
```

Strictly speaking, this is *phase modulation*: we do not add the modulator to the frequency but to the phase.
The DX7 does the same, and the result sounds alike.
The advantage is that ``index`` directly is the modulation index, for every note.

The ``ratio`` of the two frequencies determines **which** overtones we get:

+ ``ratio: 1`` gives us all harmonics, similar to a sawtooth wave,
+ ``ratio: 2`` only the odd ones, which sounds hollow like a [square wave](sec-square-wave), and
+ ``ratio: 1.41`` gives us [inharmonic](../additive-synthesis/3-inharmonics.md) partials, a bass made of metal.

```isc
(
Pbind(
    \instrument, \fmBass,
    \midinote, Pseq([33, 45, 33, 43, 45, 36, 38, 40], 3),
    \ratio, Pdup(8, Pseq([1, 2, 1.41])),
    \dur, Pseq([0.75, 0.25, 0.5, 0.5, 0.75, 0.25, 0.5, 0.5], inf),
    \legato, 0.7,
    \amp, 0.35
).play(TempoClock(105/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/bass-fm.mp3')
```

## A Singing Lead

A lead has to *sing*.
If we listen to a singer or a violinist, we notice two habits which most synthesizers lack by default:

+ They **glide** from one note to the next one instead of jumping.
+ They use **vibrato** only on long notes, and it does not start immediately. The note begins straight, and after a moment it starts to swing.

The first one we already know from the acid bass.
For the second one, we use an envelope that waits 0.3 seconds before it fades in the vibrato.
[Changed](https://doc.sccode.org/Classes/Changed.html) sends a trigger whenever the frequency changes, so the vibrato starts anew with each note, even within a slide.

```isc
(
SynthDef(\lead, {
    arg out = 0, 
        freq = 440, 
        glide = 0.05, 
        vibrato = 0.25, 
        bright = 6, 
        gate = 1, 
        amp = 0.1;
    var pitch, swing, sig, env;

    swing = EnvGen.kr(Env([0, 0, 1], [0.3, 0.5]), Changed.kr(freq) + Impulse.kr(0));
    pitch = freq.cpsmidi.lag(glide) + (SinOsc.kr(5.5) * swing * vibrato);
    freq = pitch.midicps;

    // two slightly detuned pulse waves with a changing width
    sig = Pulse.ar(freq * [0.997, 1.003], LFTri.kr([0.31, 0.23]).range(0.25, 0.5));
    sig = sig + (Saw.ar(freq) * 0.5);
    sig = MoogFF.ar(sig, (freq * bright).clip(100, 12000), 1.5); // the filter follows the pitch

    env = EnvGen.kr(Env.asr(0.01, 1, 0.2), gate, doneAction: Done.freeSelf);
    Out.ar(out, sig * env * amp);
}).add;
)
```

A dry lead sounds small.
The classic companion is an echo in time with the music.
But we do not want to put the echo onto everything: an echoing bass is just mud.
Therefore, we give the echo its own [bus](../../supercollider/synths/3-busses.md).
Only the synths that write to this bus, instead of directly to the output, will be repeated.

```isc
~echoBus = Bus.audio(s, 2);
```

The echo bounces between left and right.
Each repetition passes through two filters, so it gets thinner and darker each time:

```isc
(
SynthDef(\echo, {
    arg in = 0, out = 0, time = 0.4, feedback = 0.5, mix = 0.7;
    var dry, wet;
    dry = In.ar(in, 2);
    wet = LocalIn.ar(2);
    wet = [dry.sum * 0.5 + wet[1], wet[0]];  // swap the channels
    wet = DelayC.ar(wet, 2, time - ControlDur.ir);
    wet = LPF.ar(HPF.ar(wet, 300), 4000);
    LocalOut.ar(wet * feedback);
    Out.ar(out, dry + (wet * mix));
}).add;
)
```

The delay time is three quarters of a beat.
This *dotted* echo falls between the notes and fills the gaps.
Since the echo reads what the lead has written, it has to come after it, i.e., at the tail of the group.
It runs until you stop it with *Cmd* + *.* (or *Ctrl* + *.*).

```isc
(
var tempo = 100/60;
Synth(\echo, [\in, ~echoBus, \time, 0.75 / tempo], addAction: \addToTail);

PmonoArtic(
    \lead,
    \midinote, Pseq([ 69,  72,  76,  74,  72,  74,  67,  69,  72,  76,  79,  81]),
    \dur,      Pseq([  1, 0.5, 2.5, 0.5, 0.5,   2,   1,   1, 0.5, 0.5,   2,   4]),
    \legato,   Pseq([  1,   1, 0.9,   1,   1, 0.9,   1, 0.9,   1,   1,   1, 0.9]),
    \glide, 0.06,
    \out, ~echoBus,
    \amp, 0.3
).play(TempoClock(tempo));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/lead-glide.mp3')
```

## A Screaming Lead: Hard Sync

If you do not want to sing but to scream, try *hard sync*.
We take two sawtooth oscillators.
The first one, the *leader*, has the frequency of the note.
The second one, the *follower*, is faster, and it is the only one we hear.
But each time the leader starts a new period, it forces the follower to start again too, no matter where it is.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-hard-sync
    caption: Two periods of a hard-synced sawtooth wave for three ratios between the frequency of the follower and the leader. The dashed lines mark the restarts.
---
t = np.linspace(0, 2, 4000, endpoint=False)
fig, axs = plt.subplots(1, 3, figsize=(10, 2.5), sharey=True)
for ax, ratio in zip(axs, [1, 1.6, 3.3]):
    saw = 2*(((t % 1)*ratio) % 1) - 1
    ax.plot(t, saw)
    ax.axvline(1, color='gray', linestyle='--')
    ax.set_title(f'ratio: {ratio}')
    ax.set_xlabel('Periods of the leader')
axs[0].set_ylabel('Amplitude')
fig.tight_layout();
```

Because of the restarts, the result always repeats with the period of the leader.
Therefore, the **pitch stays the same** whatever the follower does.
What changes is the timbre: the harmonics close to the frequency of the follower are emphasized.
So if we sweep the frequency of the follower, we hear a strong peak moving through the harmonics.
It resembles a resonant filter but sounds much more aggressive.

SuperCollider offers [SyncSaw](https://doc.sccode.org/Classes/SyncSaw.html) which contains both oscillators:

```isc
(
SynthDef(\sync, {
    arg out = 0, freq = 220, sweep = 3, decay = 0.5, gate = 1, amp = 0.1;
    var ratio, sig, env;
    ratio = 1 + (sweep * EnvGen.kr(Env.perc(0.01, decay, curve: -2)));
    sig = SyncSaw.ar(freq * [0.998, 1.002], freq * ratio);
    sig = LPF.ar(LeakDC.ar(sig), 9000);
    env = EnvGen.kr(Env.asr(0.005, 1, 0.1), gate, doneAction: Done.freeSelf);
    Out.ar(out, sig * env * amp);
}).add;
)
```

The same riff without a sweep, with a small one, and with a large one:

```isc
(
Pbind(
    \instrument, \sync,
    \midinote, Pseq([57, 57, 60, 62, 57, 55], 3),
    \sweep, Pdup(6, Pseq([0, 2, 7])),
    \dur, Pseq([0.75, 0.75, 0.5, 0.75, 0.75, 0.5], inf),
    \legato, 0.85,
    \amp, 0.18
).play(TempoClock(120/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/lead-sync.mp3')
```

## A Small Track

Let us put our sounds on the dance floor.
For this, we need some drums.
How they work is explained in the section about [percussive sound](percussive-sound.md), here we only need three small ones:

```isc
(
SynthDef(\kick, {
    arg out = 0, amp = 0.5;
    var sig = SinOsc.ar(EnvGen.kr(Env([400, 110, 48], [0.015, 0.12], \exp)));

    sig = (sig * 1.5).tanh * EnvGen.kr(
        Env.perc(0.001, 0.35), 
        doneAction: Done.freeSelf
    );

    Out.ar(out, (sig * amp)!2);
}).add;

SynthDef(\hat, {
    arg out = 0, decay = 0.1, amp = 0.1;
    var sig = HPF.ar(WhiteNoise.ar(1!2), 8000);

    Out.ar(out, sig * EnvGen.kr(
        Env.perc(0.001, decay), 
        doneAction: Done.freeSelf
    ) * amp);

}).add;

SynthDef(\clap, {
    arg out = 0, amp = 0.2;
    // three short bursts and a longer tail
    var env = Env(
        [0, 1, 0, 1, 0, 1, 0], 
        [0.001, 0.01, 0.001, 0.01, 0.001, 0.18],
    -4);

    var sig = BPF.ar(WhiteNoise.ar(1!2), 1500, 0.7);
    Out.ar(out, sig * EnvGen.kr(env, doneAction: Done.freeSelf) * amp * 2);
}).add;
)
```

The track has 16 bars.
[Ptpar](https://doc.sccode.org/Classes/Ptpar.html) plays patterns in parallel like ``Ppar`` but lets each of them enter at a certain beat:

+ **Beat 0:** The kick and the acid bass start. The filter of the bass is almost closed and opens over the whole track.
+ **Beat 16:** Hi-hat and claps enter.
+ **Beat 32:** The lead plays its melody. Our FM bass gets a new job: played as a chord two octaves higher, it becomes a stab.

Only the lead and the stabs are sent to the echo.

```isc
(
var tempo = 126/60;
Synth(\echo, [\in, ~echoBus, \time, 0.75 / tempo], addAction: \addToTail);

Ptpar([
    0, Pbind(
        \instrument, \kick,
        \dur, Pseq([1], 65),
        \amp, 0.5
    ),
    0, PmonoArtic(
        \acid,
        \midinote, Pseq([ 33,  33,  45,  33,  36,  33,  33,  45,  43,  33,  33,  48,  33,  40,  45,  43], inf),
        \accent,   Pseq([  0,   0,   1,   0,   0,   0,   0,   1,   0,   0,   0,   1,   0,   0,   1,   0], inf),
        \legato,   Pseq([0.5, 0.5,   1, 0.5, 0.5, 0.5,   1, 0.5,   1, 0.5, 0.5,   1, 0.5,   1,   1, 0.5], inf),
        \cutoff, Pgeom(130, 1.012, 256),
        \dur, 0.25,
        \amp, 0.17
    ),
    16.5, Pbind(
        \instrument, \hat,
        \dur, Pseq([1], 47),
        \amp, 0.2
    ),
    17, Pbind(
        \instrument, \clap,
        \dur, Pseq([2], 24),
        \amp, 0.25
    ),
    32, Pbind(
        \instrument, \fmBass,
        \midinote, Pdup(3, Pseq([[57, 60, 64], [57, 60, 64], [57, 60, 65], [55, 59, 62]], 2)),
        \dur, Pseq([Rest(0.75), 1.5, 1.75], inf),
        \legato, 0.2,
        \index, 3,
        \out, ~echoBus,
        \amp, 0.15
    ),
    32, PmonoArtic(
        \lead,
        \midinote, Pseq([Pseq([76, 74, 72, 69, 72, 74, 76, 79, 74], 2), 69]),
        \dur, Pseq([1.5, 0.5, 2, 4, 1.5, 0.5, 2, 1.5, 2.5], inf),
        \legato, Pseq([1, 1, 1, 0.7, 1, 1, 1, 1, 0.9], inf),
        \out, ~echoBus,
        \amp, 0.17
    )
]).play(TempoClock(tempo));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/bass-track.mp3')
```

Some ideas to go on:

+ Set ``rate`` of the ``\wobble`` synth to 0.1 and play long notes. You get a *Reese bass*, the dark, slowly churning bass of drum and bass.
+ Replace the acid line by 16 random notes from a [scale](sec-scales) and repeat them. Try again until you like the result; this is how many acid lines were actually found.
+ Add a [warm pad](sec-pads-strings) at beat 32 and send it to the echo too.
+ Use the frequency of an envelope or an LFO for the ``sweep`` of the ``\sync`` lead and play a single long note.
