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

(sec-voices-machines)=
# Voices and Machines

```{code-cell} python3
:tags: [remove-input]
import numpy as np
import matplotlib.pyplot as plt
import librosa
import librosa.display
import IPython.display as ipd
```

A singer and a car engine do not seem to have much in common.
But for a sound designer, they are close relatives.
In both cases, something produces a fast series of pulses, the vocal folds or the explosions in the cylinders, and the pulses travel through a tube, the throat or the exhaust pipe.

This idea is called the *source-filter model*:

+ The **source** determines the pitch.
+ The **filter**, i.e., the [resonances](sec-resonance) of the tube, determines the character.

In this section, we use it to build vowels, a choir, robots, and an engine.
At the end, all of them meet on board of a spaceship.

## Vowels

Sing a long *aah* and change it slowly into an *eeh*, while you keep the pitch.
Your vocal folds do the same thing all the time.
What changes is the shape of your mouth, and with it the frequencies at which it resonates.
These resonances are called **formants**, and the first two or three are enough to recognize a vowel.

The following table contains typical values for a bass singer, taken from the manual of [Csound](https://csound.com).
For each vowel we have the frequencies of five formants, their volumes in decibels, and their bandwidths in Hertz:

```isc
(
~vowels = [
    [
        [350, 600, 2400, 2675, 2950], 
        [0, -20, -32, -28, -36], 
        [40, 80, 100, 120, 120]
    ],  // 0: u
    [
        [400, 750, 2400, 2600, 2900], 
        [0, -11, -21, -20, -40], 
        [40, 80, 100, 120, 120]
    ],  // 1: o
    [
        [600, 1040, 2250, 2450, 2750], 
        [0, -7, -9, -9, -20], 
        [60, 70, 110, 120, 130]
    ],    // 2: a
    [
        [400, 1620, 2400, 2800, 3100], 
        [0, -12, -9, -12, -18], 
        [40, 80, 100, 120, 120]
    ],  // 3: e
    [
        [250, 1750, 2600, 3050, 3340], 
        [0, -30, -16, -22, -28], 
        [60, 90, 100, 120, 120]
    ]  // 4: i
];
)
```

The order *u, o, a, e, i* is no accident: the mouth opens from *u* to *a* and gets wider from *a* to *i*.
So if we move through the list, neighboring vowels blend naturally.
[SelectX](https://doc.sccode.org/Classes/SelectX.html) does the blending for us, such that ``vowel: 1.5`` is something between *o* and *a*.

The source is a series of pulses, made by [Blip](https://doc.sccode.org/Classes/Blip.html).
In contrast to a [sawtooth wave](sec-sawtooth-wave), all of its harmonics are equally loud, so the volumes in our table alone determine the result.
We add a vibrato, some small random deviations, and a bit of breath.
The filter consists of five band-pass filters in parallel, one for each {term}`formant <Formant>`:

```isc
(
SynthDef(\voice, {
    arg out = 0, 
        freq = 110, 
        vowel = 2, 
        vibrato = 0.25, 
        breath = 0.5, 
        mouth = 1, 
        gate = 1, 
        amp = 0.2;
    var formants, levels, widths, pitch, harmonics, source, sig, env;

    vowel = vowel.lag(0.15);
    formants = SelectX.kr(vowel, ~vowels.collect(_[0]));
    levels = SelectX.kr(vowel, ~vowels.collect(_[1])).dbamp;
    widths = SelectX.kr(vowel, ~vowels.collect(_[2]));

    // nobody can sing a perfectly constant pitch
    pitch = freq * (LFNoise2.kr(4, 0.15) + SinOsc.kr(5.2, 0, vibrato)).midiratio;
    harmonics = 6000 / freq;  // all harmonics up to 6000 Hz
    source = Blip.ar(pitch, harmonics) * harmonics + WhiteNoise.ar(breath);

    sig = BPF.ar(source, formants, widths / formants, levels).sum * 0.4;
    sig = Select.ar(mouth, [source * 0.025, sig]);

    env = EnvGen.kr(Env.asr(0.08, 1, 0.15), gate, doneAction: Done.freeSelf);
    Out.ar(out, (sig * env * amp)!2);
}).add;
)
```

First you hear the source alone, a buzz without any character, and then the same source with the vowels *u, o, a, e, i*:

```isc
(
Pbind(
    \instrument, \voice,
    \midinote, 45,
    \mouth, Pseq([0, 1, 1, 1, 1, 1]),
    \vowel, Pseq([0, 0, 1, 2, 3, 4]),
    \dur, 1.5,
    \legato, 0.8,
    \amp, 0.4
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/voice-vowels.mp3')
```

The figure shows the source and two of the vowels.
The partials are always at the same positions, because the pitch is the same.
Only their volumes differ, and the hills follow the formants:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-vowel-spectra
    caption: Spectrum of the source and of the vowels a and i. The dashed lines mark the formant frequencies of the table.
---
y, sr = librosa.load('../../../sounds/voice-vowels.mp3', sr=None)
fig, axs = plt.subplots(3, 1, figsize=(10, 6.5), sharex=True, sharey=True)
panels = [(0, 'source', []), (3, 'vowel a', [600, 1040, 2250, 2450, 2750]), (5, 'vowel i', [250, 1750, 2600, 3050, 3340])]
for ax, (i, label, formants) in zip(axs, panels):
    start = 0.1 + i*1.5 + 0.3
    part = y[int(start*sr):int((start+0.8)*sr)]
    # average several short frames, otherwise the vibrato smears the partials
    n = 4096
    frames = np.abs(librosa.stft(part, n_fft=n, hop_length=1024, center=False)).mean(axis=1)
    f = np.fft.rfftfreq(n, 1/sr)
    m = f < 4000
    ax.plot(f[m], 20*np.log10(frames[m]/frames.max() + 1e-6))
    for F in formants:
        ax.axvline(F, color='gray', linestyle='--', linewidth=0.8)
    ax.set_ylim(-70, 3)
    ax.set_title(label)
    ax.set_ylabel('Magnitude (dB)')
axs[-1].set_xlabel('Frequency (Hz)')
fig.tight_layout();
```

## A Choir

A choir is a [supersaw](sec-pads-strings) made of people.
Each note is sung by several voices, and each voice has its own tuning, its own vibrato, and its own body.
The last point is easy to forget: a smaller head has higher formants, so we multiply all formant frequencies of a voice by a slightly different number.
Moreover, we shift the formants up for higher notes, since these are sung by smaller singers.

The choir gets its expression from the mouth: each chord starts with a closed ``from`` vowel and opens to the ``to`` vowel.

```isc
(
SynthDef(\choir, {
    arg out = 0, 
        freq = 220, 
        from = 0, 
        to = 2, 
        attack = 0.8, 
        release = 1.5, 
        gate = 1, 
        amp = 0.1;
    var vowel, formants, levels, widths, size, harmonics, sig, env;

    vowel = EnvGen.kr(Env([from, to], [2.5], \sine));
    formants = SelectX.kr(vowel, ~vowels.collect(_[0]));
    levels = SelectX.kr(vowel, ~vowels.collect(_[1])).dbamp;
    widths = SelectX.kr(vowel, ~vowels.collect(_[2]));
    size = freq.explin(80, 500, 0.95, 1.2);
    harmonics = 6000 / freq;

    sig = Array.fill(5, {
        var vibrato = SinOsc.kr(Rand(4.5, 6), Rand(0, 2pi), Rand(0.1, 0.25));
        var drift = LFNoise2.kr(3, 0.12) + Rand(-0.1, 0.1);

        var pulses = Blip.ar(
            freq * (vibrato + drift).midiratio, 
            harmonics) * harmonics;

        var bodies = formants * size * Rand(0.95, 1.06);

        BPF.ar(
            pulses + WhiteNoise.ar(1), 
            bodies, widths * 1.3 / formants, 
            levels
        ).sum;
    });

    // soft singing has fewer high partials
    sig = LPF.ar(Splay.ar(sig), 2500) * 0.6;  

    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );

    Out.ar(out, sig * env * amp);
}).add;
)
```

A choir also needs a church.
As in the last sections, a separate synth at the tail of the group adds the reverberation to everything:

```isc
(
SynthDef(\room, {
    arg out = 0, mix = 0.35, size = 0.9, damp = 0.4;
    var dry = In.ar(out, 2);
    var wet = HPF.ar(dry, 120);
    wet = AllpassN.ar(wet, 0.05, [0.031, 0.037], 1.5);
    wet = FreeVerb2.ar(wet[0], wet[1], 1, size, damp);
    ReplaceOut.ar(out, (dry * (1 - (mix * 0.5))) + (wet * mix));
}).add;
)
```

```isc
(
Synth(\room, [\mix, 0.6], addAction: \addToTail);

Pbind(
    \instrument, \choir,
    \midinote, Pseq([
        [45, 57, 60, 64],  // Am
        [41, 57, 60, 65],  // F
        [48, 55, 60, 64],  // C
        [43, 55, 59, 62],  // G
        [45, 52, 60, 64]   // Am
    ]),
    \from, Pseq([0, 0, 0, 1, 2]),
    \to,   Pseq([2, 1, 3, 2, 0]),
    \dur, Pseq([3.5, 3.5, 3.5, 3.5, 5]),
    \legato, 0.95,
    \amp, 0.25
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/voice-choir.mp3')
```

## Robots

How do we turn a human into a machine?
We need a human voice first.
Luckily, SuperCollider comes with a short and noisy recording of speech:

```isc
~speech = Buffer.read(s, Platform.resourceDir ++ "/sounds/a11wlk01.wav");
```

You can use a recording of your own voice instead, as long as it is a mono file.

### Ring Modulation

The first robot is the cheapest one.
We multiply the voice by a sine wave with a low frequency.
This is [ring modulation](sec-rm), and it replaces each partial at $f$ by two partials at $f - f_\text{mod}$ and $f + f_\text{mod}$.
The harmonic series of the voice is destroyed, and with it everything that sounds human.
With 30 Hz, the BBC created the voices of the Daleks for *Doctor Who* in 1963.

```isc
(
SynthDef(\human, {
    arg out = 0, buf, amp = 0.5;
    var voice = PlayBuf.ar(1, buf, BufRateScale.kr(buf), doneAction: Done.freeSelf);
    Out.ar(out, (voice * amp)!2);
}).add;

SynthDef(\ringRobot, {
    arg out = 0, buf, modFreq = 30, amp = 0.5;
    var voice = PlayBuf.ar(1, buf, BufRateScale.kr(buf), doneAction: Done.freeSelf);
    voice = (voice * SinOsc.ar(modFreq) * 3).tanh;
    Out.ar(out, (voice * amp)!2);
}).add;
)
```

### Vocoder

The second robot is based on the source-filter model.
If speech is a source and a moving filter, we can keep the filter and **replace the source**.
This is what a *vocoder* does.
It was invented in the 1930s at Bell Labs to transmit speech over telephone lines, and decades later it became the voice of Kraftwerk.

1. A bank of band-pass filters splits the voice into frequency bands.
2. For each band, we measure how loud it is at the moment. Together, these values describe the shape of the mouth.
3. A second, identical filter bank splits another sound, the *carrier*.
4. Each band of the carrier gets the volume of the corresponding band of the voice.

As a carrier we use a chord of sawtooth waves.
We add some noise, otherwise the consonants *s*, *t*, and *f* would get lost, because they are made of noise themselves.
To measure the loudness we need ``Amplitude.ar``, because ``Amplitude.kr`` [reacts too fast](sec-amplitude):

```isc
(
SynthDef(\vocoder, {
    arg out = 0, buf, amp = 0.5;
    var voice, carrier, bands, rq, levels, sig;

    voice = PlayBuf.ar(1, buf, BufRateScale.kr(buf), doneAction: Done.freeSelf);
    carrier = Saw.ar([45, 52, 57, 60, 64].midicps).sum * 0.3;
    carrier = carrier + WhiteNoise.ar(0.15);

    bands = Array.geom(24, 120, 1.18);  // 24 bands from 120 to 5400 Hz
    rq = 0.12;
    levels = Amplitude.ar(BPF.ar(voice, bands, rq), 0.005, 0.04);
    sig = BPF.ar(carrier, bands, rq) * levels;

    // neighboring bands to different speakers
    sig = Splay.ar(sig.clump(2).flop.flatten, 0.6) * 130;
    Out.ar(out, sig.tanh * amp);
}).add;
)
```

You hear the original, the ring modulation, and the vocoder:

```isc
(
Pbind(
    \instrument, Pseq([\human, \ringRobot, \vocoder]),
    \buf, ~speech,
    \dur, 4.7,
    \amp, 0.5
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/voice-robot.mp3')
```

Compare the original and the vocoder in the spectrogram.
The rough distribution of the energy over time is the same.
But the melody of the voice is gone, instead we see the constant partials of the chord:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-vocoder
    caption: Spectrogram of the original recording (top) and of the vocoder (bottom).
---
y, sr = librosa.load('../../../sounds/voice-robot.mp3', sr=None)
fig, axs = plt.subplots(2, 1, figsize=(10, 6), sharex=True)
for ax, i, label in zip(axs, [0, 2], ['original', 'vocoder']):
    part = y[int((0.1+i*4.7)*sr):int((0.1+i*4.7+4.2)*sr)]
    C = np.abs(librosa.stft(part, n_fft=2048, hop_length=256))
    librosa.display.specshow(librosa.amplitude_to_db(C, ref=np.max, top_db=60), sr=sr, hop_length=256, x_axis='time', y_axis='linear', cmap='magma', ax=ax)
    ax.set_ylim(0, 4000)
    ax.set_title(label)
    ax.set_xlabel('Time (s)')
    ax.set_ylabel('Frequency (Hz)')
axs[0].set_xlabel('')
fig.tight_layout();
```

If you want to speak to the robot yourself, replace ``PlayBuf.ar(...)`` by ``SoundIn.ar(0)``.
Use headphones, otherwise you get a loud feedback!

## An Engine

Now to our second tube.
In a four-stroke engine, each cylinder fires once in two turns of the crankshaft.
So an engine with four cylinders fires twice per turn.
At 900 rpm (revolutions per minute) this makes 30 explosions per second, at 6000 rpm we get 200.
In other words, an idling engine is a rhythm, and an accelerating engine is a rhythm that turns into a tone.

Three observations are important:

1. Each explosion is a short pulse of pressure with a bit of noise.
2. The cylinders are **not identical**. If they were, we would hear a clean synthesizer tone. Small differences give the engine its typical rumble, because the pattern repeats only after all four of them have fired.
3. The exhaust pipe is a tube with resonances. We model it by a [comb filter](sec-ff-comb-filter), i.e., by the echo between its two ends.

```isc
(
SynthDef(\engine, {
    arg out = 0, rpm = 900, ramp = 0.5, gate = 1, amp = 0.3;
    var speed, phase, cylinders, sig, env;

    speed = VarLag.kr(rpm, ramp);

    // one cycle = two turns, never perfectly regular
    phase = LFSaw.ar(speed / 120 * LFNoise2.kr(10).range(0.985, 1.015)).range(0, 1);

    cylinders = [1, 0.75, 0.9, 0.6].collect({ |strength, i|
        var position = (phase + (i / 4)) % 1;
        (position * -28).exp * (position * 300).clip(0, 1) * strength;
    }).sum;

    sig = cylinders + (cylinders * PinkNoise.ar(1.5));
    sig = LeakDC.ar(sig);

    // the exhaust pipe, slightly different for left and right
    sig = 
        sig + 
        CombC.ar(sig, 0.05, [0.0083, 0.0089], 0.06) + 
        CombC.ar(sig, 0.05, [0.0031, 0.0034], 0.03);

    sig = LPF.ar(sig, speed.linlin(600, 6000, 700, 4500));
    sig = (sig * 1.5).tanh * speed.linlin(600, 6000, 0.6, 1);

    env = EnvGen.kr(Env.asr(0.3, 1, 1), gate, doneAction: Done.freeSelf);
    Out.ar(out, sig * env * amp);
}).add;
)
```

To drive the car, we use [Pmono](https://doc.sccode.org/Classes/Pmono.html).
It starts a single synth and only changes its arguments, just like ``PmonoArtic`` in the section about [basses](sec-basses-leads).
``ramp`` is the time it takes to reach the new speed: accelerating takes seconds, but when we shift up, the engine slows down almost immediately.

```isc
(
Pmono(
    \engine,
    \rpm,  Pseq([900, 5500, 3000, 5200, 3300, 5000, 900]),
    \ramp, Pseq([0.1,  2.2,  0.3,  2.8,  0.3,  3.5, 2.5]),
    \dur,  Pseq([2.5,  2.2, 0.35,  2.8, 0.35,  3.6, 4.5]),
    \amp, 0.4
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/machine-engine.mp3')
```

In the spectrogram, you can see the idling engine, three gears, and the slowing down at the end:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-engine
    caption: Spectrogram of the engine. All partials move together, because they belong to the same series of pulses.
---
y, sr = librosa.load('../../../sounds/machine-engine.mp3', sr=None)
C = np.abs(librosa.stft(y, n_fft=4096, hop_length=512))
fig, ax = plt.subplots(figsize=(10, 4))
librosa.display.specshow(librosa.amplitude_to_db(C, ref=np.max, top_db=55), sr=sr, hop_length=512, x_axis='time', y_axis='linear', cmap='magma', ax=ax)
ax.set_ylim(0, 1200)
ax.set_xlabel('Time (s)')
ax.set_ylabel('Frequency (Hz)')
fig.tight_layout();
```

Try other vehicles: with ``rpm`` around 300 you get an old tractor, and above 12000 a racing motorcycle.

## Small Machines

Not every machine is loud.
The robots of the movies are characterized by two small sounds: the whirring of their joints and their chirping.

An electric motor has a pitch proportional to its speed.
A joint starts, moves, and stops, so its pitch goes up, stays there, and falls again.
The housing around the motor does not move, therefore its resonances stay constant.
Again, we have a source and a filter:

```isc
(
SynthDef(\servo, {
    arg out = 0, freq = 400, time = 0.6, pan = 0, amp = 0.2;
    var speed, pitch, sig;

    speed = EnvGen.kr(
        Env([0, 1, 0.95, 0], [0.12, time, 0.18], [-2, 0, 2]), 
        doneAction: Done.freeSelf
    );

    pitch = freq * speed.linlin(0, 1, 0.3, 1) * LFNoise1.kr(30).range(0.985, 1.015);
    sig = Pulse.ar(pitch, 0.3) + Saw.ar(pitch * 3.02, 0.4) + PinkNoise.ar(0.3);
    sig = BPF.ar(sig, [900, 1700, 3100], 0.25, [1, 0.8, 0.6]).sum;
    Out.ar(out, Pan2.ar(sig, pan) * speed * amp);
}).add;
)
```

The chirp is a sine wave that glides from one random frequency to another one.
A second sine wave [modulates](sec-fm) it, sometimes slowly, which gives us a trill, and sometimes fast, which gives us a metallic buzz.
We do not understand a word, but we immediately hear a personality:

```isc
(
SynthDef(\chirp, {
    arg out = 0, 
        freq = 1000, 
        target = 2000, 
        modFreq = 30, 
        depth = 0.1, 
        time = 0.15, 
        pan = 0, 
        amp = 0.2;
    var pitch, sig, env;
    pitch = XLine.kr(freq, target, time);
    pitch = pitch * (1 + SinOsc.ar(modFreq, 0, depth));
    sig = SinOsc.ar(pitch) + SinOsc.ar(pitch * 2, 0, 0.2);
    env = EnvGen.kr(Env.linen(0.005, time, 0.03), doneAction: Done.freeSelf);
    Out.ar(out, Pan2.ar(sig, pan) * env * amp);
}).add;
)
```

The droid speaks in short sentences: seven quick chirps and then a pause to think.

```isc
(
Ppar([
    Pbind(
        \instrument, \chirp,
        \freq, Pexprand(500, 3000, 28),
        \target, Pkey(\freq) * Pexprand(0.4, 2.5),
        \modFreq, Pwrand([1, 30, 150], [0.4, 0.4, 0.2], inf),
        \depth, Pwhite(0.03, 0.2),
        \time, Pexprand(0.04, 0.2),
        \dur, Pseq([Pwhite(0.08, 0.22, 6), 1], inf),
        \amp, 0.25
    ),
    Pbind(
        \instrument, \servo,
        \freq, Pseq([350, 420, 300, 520], inf),
        \time, Pseq([0.5, 0.25, 0.7, 0.3], inf),
        \dur, Pseq([Rest(1), 2, 0.5, 2.2, 1]),
        \pan, Pwhite(-0.5, 0.5),
        \amp, 0.7
    )
]).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/machine-small.mp3')
```

## A Small Scene

Time for our spaceship.
We only need one more sound, an alarm.
An alarm has to be heard over an engine, so it consists of short tones with many harmonics in the range between 1000 and 4000 Hz, where our ears are most sensitive.

```isc
(
SynthDef(\alarm, {
    arg out = 0, freq = 800, time = 0.25, amp = 0.1;
    var sig = LPF.ar(Pulse.ar(freq, 0.5), 5000);
    var env = EnvGen.kr(Env.linen(0.005, time, 0.05), doneAction: Done.freeSelf);
    Out.ar(out, (sig * env * amp)!2);
}).add;
)
```

The scene tells a little story:

+ **0 s:** The engine idles deep below us. The droid is checking its systems.
+ **5 s:** A message arrives.
+ **11 s:** Alarm! The joints of the ship start to move.
+ **15 s:** The engine speeds up.
+ **19 s:** We leave the atmosphere, and a choir welcomes us.
+ **29 s:** The engine is switched off. We float.

```isc
(
Synth(\room, [\mix, 0.45], addAction: \addToTail);

Ptpar([
    0, Pmono(
        \engine,
        \rpm,  Pseq([420, 5400, 5600,  200]),
        \ramp, Pseq([0.1,    8,    4,    4]),
        \dur,  Pseq([ 15,    8,    6,    3]),
        \amp,  Pseq([0.3, 0.32, 0.25, 0.06])
    ),
    1.5, Pbind(
        \instrument, \chirp,
        \freq, Pexprand(600, 3000),
        \target, Pkey(\freq) * Pexprand(0.4, 2.5),
        \modFreq, Pwrand([1, 30, 150], [0.4, 0.4, 0.2], inf),
        \depth, Pwhite(0.03, 0.2),
        \time, Pexprand(0.04, 0.2),
        \dur, Pseq([
            Pwhite(0.08, 0.22, 7), 
            7.5, 
            Pwhite(0.08, 0.2, 9), 
            19, 
            Pwhite(0.1, 0.25, 5)
        ]),
        \pan, -0.6,
        \amp, 0.09
    ),
    5, Pbind(
        \instrument, \vocoder,
        \buf, ~speech,
        \dur, Pseq([5]),
        \amp, 0.4
    ),
    11, Pbind(
        \instrument, \alarm,
        \freq, Pseq([880, 1175], 6),
        \dur, 0.4,
        \amp, Pgeom(0.09, 0.9)
    ),
    11.5, Pbind(
        \instrument, \servo,
        \freq, Pseq([260, 330, 220]),
        \time, Pseq([0.6, 0.3, 1.2]),
        \dur, Pseq([1.1, 0.7, 2]),
        \pan, 0.6,
        \amp, 0.5
    ),
    19, Pbind(
        \instrument, \choir,
        \midinote, Pseq([
            [45, 57, 60, 64], 
            [41, 57, 60, 65], 
            [48, 55, 64, 67], 
            [43, 55, 62, 71], 
            [45, 57, 64, 69]
        ]),
        \to, Pseq([2, 1, 2, 2, 1]),
        \dur, Pseq([3.5, 3.5, 3.5, 3.5, 5]),
        \legato, 1,
        \attack, 1.5,
        \release, 2.5,
        \amp, 0.14
    )
]).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/machine-scene.mp3')
```

Some ideas to go on:

+ Let the ``\voice`` synth sing a melody, and choose a random ``vowel`` for each note.
+ Use one of the [pads](sec-pads-strings) or the [ocean](sec-soundscapes) as a carrier for the vocoder. A talking ocean is quite spooky.
+ Build a diesel engine with six cylinders, or one with a broken cylinder: set its ``strength`` to zero.
+ Write your own scene. Start with the story and ask for each sound: what is the source, and what is the filter?
