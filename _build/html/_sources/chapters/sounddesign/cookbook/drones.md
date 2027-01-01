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

(sec-drones)=
# Drones

```{code-cell} python3
:tags: [remove-input]
import numpy as np
import matplotlib.pyplot as plt
import librosa
import librosa.display
import IPython.display as ipd
```

A drone is a sound that stays.
There is no melody and no rhythm, sometimes for hours.
That sounds boring, but the opposite is true: as soon as nothing *happens* anymore, we begin to listen *into* the sound and discover how much is going on inside.

Drones are great building blocks.
They can stand on their own or be part of the background texture of our sound.
Due to multichannel expansion and *unit generator argument modulation*, SuperCollider is a powerful tool for creating all kinds of drones with a few lines of code.
I find it much more challenging to create an exciting melody than to construct interesting drones.

Still, there is a difference between a drone and a hum.
A good drone has

+ a **clear center**: its frequencies belong together,
+ **movement on several time scales**: a fast shimmer, a slow breath, and changes we only notice after a minute, and
+ **space**: a room that is larger than any room we know.

## Beating

A fundamental building block of drones is the *beating effect*.
If we add two waves with slightly different frequencies, they alternately reinforce and cancel each other.
The frequency of this beating is the difference of the two frequencies.
Take, for example, two slightly detuned [sine waves](sec-sine-wave):

```isc
{SinOsc.ar(90 * [1, 1.01]).sum * 0.4 ! 2}.play;
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-beating-sine.mp3')
```

The frequency difference is 1%.
We hear a *beating* of frequency $(1.01-1.0) \cdot 90 = 0.9$ Hz.

```{admonition} Do not forget the sum
:class: warning
Without ``.sum``, multichannel expansion would send the first wave to the left and the second one to the right speaker.
In a room they would still meet in the air, but on headphones each ear would hear a perfectly static tone.
```

Switching to a [sawtooth wave](sec-sawtooth-wave) makes the sound more drone-like, because now each pair of partials beats at its own speed.
The beating frequencies are
$f_{\Delta} \cdot k,$
where
$k \in \mathbf{N}$ and $f_{\Delta}$
is the difference between the two detuned fundamental frequencies:

```isc
{LPF.ar(Saw.ar(90 * [1, 1.01]).sum * 0.4, 90*6) ! 2}.play;
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-beating-saw.mp3')
```

The beating is still a regular pulse.
To improve the movement within the sound, we let the detuning itself wander.
Two percent are enough:

```isc
{LPF.ar(Saw.ar(90 * [1, 1.0 + LFNoise1.kr(0.3, 0.02)]).sum * 0.4, 90*6) ! 2}.play;
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-beating-noise.mp3')
```

This is the smallest possible drone.
Everything that follows is made of the same idea: things that are *almost* the same, and never exactly.

## Space

Reverberation is for a drone what air is for a flute.
[FreeVerb](https://doc.sccode.org/Classes/FreeVerb.html) is fine for a small room, but we want a cathedral.
So we build our own, a *feedback delay network*.

The idea is simple.
Sound that enters a hall is reflected between the walls again and again, and each time it loses a bit of its energy, the high frequencies more than the low ones.
We take eight [delay lines](sec-ff-comb-filter), our "walls".
Whatever comes out of one of them is sent back into **all** of them.
After a few rounds there are so many echoes that we cannot tell them apart anymore.

```isc
(
SynthDef(\space, {
    arg out = 0, mix = 0.5, decay = 9, bright = 4000;
    var dry, wet, times, tank;
    dry = In.ar(out, 2);

    // smear the sound before it enters the hall
    wet = HPF.ar(dry, 50);
    [0.0137, 0.0211, 0.0329].do({ 
        |time| wet = AllpassN.ar(wet, 0.05, time * [1, 1.09], 0.4)
     });

    // eight walls, moving a tiny bit
    times = [0.0531, 0.0619, 0.0737, 0.0797, 0.0893, 0.0971, 0.1087, 0.1193];
    tank = LocalIn.ar(8) + (wet ! 4).flat;
    tank = DelayC.ar(
        tank, 
        0.2, 
        times + SinOsc.kr({ Rand(0.1, 0.4) } ! 8, 0, 0.0003) - ControlDur.ir);
    
    tank = LPF.ar(tank, bright) * (0.001 ** (times / decay));
    LocalOut.ar(tank - (tank.sum / 4));

    wet = tank.clump(2).sum * 0.35;
    ReplaceOut.ar(out, (dry * (1 - mix)) + (wet * mix));
}).add;
)
```

Two details are worth a closer look:

+ ``0.001 ** (times / decay)`` is the loss per round. It is chosen such that the sound has lost 60 dB after ``decay`` seconds, no matter how long the delay line is.
+ ``tank - (tank.sum / 4)`` mixes the eight signals without changing their total energy. Therefore, the network can not explode, even if the decay time is very long.

If you want to know more about the theory, see [Reverb](sec-reverb).

We start the hall **once**, and it processes everything that follows.
It runs until you press *Cmd* + *.* (or *Ctrl* + *.*); then you have to start it again.

```isc
~space = Synth(\space, addAction: \addToTail);
```

Since a drone has no end, all the synths below have a ``gate``.
You start one of them with ``~drone = Synth(...)``, listen as long as you like, and fade it out with

```isc
~drone.release;
```

## Pure Ratios

Which frequencies belong together?
On a piano, the octave is divided into 12 equal steps.
This is practical, but except for the octave, no interval is perfectly in tune.
In a fast piece nobody notices.
In a drone, we have all the time in the world to hear it.

The alternative is called *just intonation*: we use frequencies whose ratios are small whole numbers, i.e., frequencies which are part of one [harmonic series](sec-harmonic-series).
Then many partials coincide exactly, and the chord melts into a single sound.

```isc
(
SynthDef(\pure, {
    arg out = 0, freq = 110, gate = 1, amp = 0.1;
    var sig, env;
    sig = Array.fill(8, { |i| SinOsc.ar(freq * (i + 1), 0, 1 / (i + 1)) }).sum;
    env = EnvGen.kr(Env.asr(0.5, 1, 1, \sine), gate, doneAction: Done.freeSelf);
    Out.ar(out, (sig * env * amp)!2);
}).add;
)
```

First you hear a major chord as it is played on a piano, and then the same chord with the ratios $1 : \frac{5}{4} : \frac{3}{2}$:

```isc
(
Pbind(
    \instrument, \pure,
    \freq, Pseq([110 * [0, 4, 7].midiratio, 110 * [1, 5/4, 3/2]]),
    \dur, 6,
    \legato, 0.85,
    \amp, 0.12
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-pure-ratios.mp3')
```

The first chord is restless, the second one stands still like a rock.
We can see it in the volume of the partials around 550 Hz.
The fifth partial of the root (550 Hz) and the fourth partial of the third (554.4 Hz) are 4.4 Hz apart in the first chord, but identical in the second one:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-just-intonation
    caption: Volume of the partials around 550 Hz. In equal temperament they beat more than four times per second, in just intonation they do not beat at all.
---
from scipy.signal import butter, sosfiltfilt, hilbert
y, sr = librosa.load('../../../sounds/drone-pure-ratios.mp3', sr=None)
band = sosfiltfilt(butter(4, [535, 570], 'band', fs=sr, output='sos'), y)
volume = np.abs(hilbert(band))
fig, axs = plt.subplots(1, 2, figsize=(10, 2.8), sharey=True)
for ax, start, label in zip(axs, [1.1, 7.1], ['equal temperament', 'just intonation']):
    part = volume[int(start*sr):int((start+3)*sr)]
    ax.plot(np.arange(len(part))/sr, part)
    ax.set_ylim(0, volume.max()*1.1)
    ax.set_title(label)
    ax.set_xlabel('Time (s)')
axs[0].set_ylabel('Volume')
fig.tight_layout();
```

The recipe of the following drones is therefore: put the *frequencies* into pure ratios and add the movement deliberately afterward.

## Singing Sawtooth Waves

Now we have everything for a big, warm drone.
We use seven voices with the frequencies

$$f_i(t) = f \cdot r_i \cdot (1+\epsilon_i(t)), \quad r_i \in \left\{\tfrac{1}{2}, 1, 1, \tfrac{3}{2}, 2, 3, 4\right\},$$

where $f$ is the fundamental frequency and $\epsilon_i(t)$ a slow random drift of at most 0.4 percent, less than a tenth of a semitone.

Each voice consists of two detuned sawtooth waves and has its own resonant low-pass filter that wanders slowly through the harmonics.
Whenever it passes one of them, this harmonic stands out for a moment.
It is the same technique as in overtone singing: the pitch stays, but a melody of harmonics appears above it.

```isc
(
SynthDef(\droneSaws, {
    arg out = 0, 
        freq = 55, 
        bright = 1,
        attack = 6, 
        release = 8, 
        gate = 1, 
        amp = 0.2;
    var sig, env;
    sig = [1/2, 1, 1, 3/2, 2, 3, 4].collect({ |ratio|
        var pitch = freq * ratio * LFNoise2.kr(Rand(0.05, 0.2), 0.07).midiratio;
        var voice = Saw.ar(pitch * [1, 1.003]).sum;
        var harmonic = LFNoise2.kr(Rand(0.06, 0.2)).exprange(1.5, 12) * bright;
        voice = RLPF.ar(voice, (pitch * harmonic).clip(40, 9000), 0.15);
        voice = 
            voice * 
            LFNoise1.kr(Rand(0.05, 0.15)).range(0.2, 1) / 
            ratio.max(1).sqrt;
        Pan2.ar(voice, LFNoise1.kr(0.1, 0.8));
    }).sum;
    sig = (sig * 0.4).tanh;
    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );
    Out.ar(out, sig * env * amp);
}).add;
)
```

```isc
~drone = Synth(\droneSaws, [\freq, 55, \amp, 0.35]);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-singing-saws.mp3')
```

## Tanpura

The most famous drone instrument is the Indian *tanpura*.
It has four strings which are plucked one after the other, over and over again, during the whole concert: the fifth, twice the tonic, and the tonic an octave below.

Its secret is the bridge.
It is not a sharp edge but slightly curved, and a thread is placed between bridge and string.
Therefore, the vibrating string touches the bridge again and again, and energy is moved to the higher partials.
What we hear is not a simple decay but a *cascade*: a buzzing peak that starts high and slowly travels down through the harmonics.

We imitate the cascade directly: [Blip](https://doc.sccode.org/Classes/Blip.html) gives us a wave with equally strong harmonics, and a band-pass filter glides through them from the top to the bottom.

```isc
(
SynthDef(\tanpura, {
    arg out = 0, freq = 146.8, pan = 0, amp = 0.2;
    var harmonics, string, peak, cascade, body, env, sig;
    harmonics = (7000 / freq).round;
    string = Blip.ar(freq * [1, 1.0012], harmonics).sum * harmonics;

    // the peak travels from the 20th down to the 3rd harmonic
    // (two filters in a row have steeper slopes)
    peak = XLine.kr(freq * 20, freq * 3, 5);
    cascade = BPF.ar(BPF.ar(string, peak, 0.25), peak, 0.25) * 1.6;
    body = LPF.ar(string, freq * 1.5) * 1.5;

    env = EnvGen.ar(Env.perc(0.02, 8, curve: -4), doneAction: Done.freeSelf);
    sig = LPF.ar(cascade + body, 2500) * env * 0.15;
    Out.ar(out, Pan2.ar(sig, pan) * amp);
}).add;
)
```

```isc
(
Pbind(
    \instrument, \tanpura,
    \freq, 146.8 * Pseq([3/4, 1, 1, 1/2], 5),
    \pan, Pseq([-0.3, -0.1, 0.1, 0.3], inf),
    \dur, Pseq([1.2, 1, 1, 1.8], inf) * Pwhite(0.97, 1.03),
    \amp, 0.3
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-tanpura.mp3')
```

In the spectrogram, you can see how the bright peak travels down after each stroke, most clearly for the lowest string (after 3.3, 8.4, and 13.3 seconds):

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-tanpura
    caption: Spectrogram of the tanpura. Each stroke is followed by a cascade of harmonics.
---
y, sr = librosa.load('../../../sounds/drone-tanpura.mp3', sr=None)
C = np.abs(librosa.stft(y[:int(16*sr)], n_fft=4096, hop_length=512))
fig, ax = plt.subplots(figsize=(10, 4))
librosa.display.specshow(librosa.amplitude_to_db(C, ref=np.max, top_db=35), sr=sr, hop_length=512, x_axis='time', y_axis='linear', cmap='magma', ax=ax)
ax.set_ylim(0, 3000)
ax.set_xlabel('Time (s)')
ax.set_ylabel('Frequency (Hz)')
fig.tight_layout();
```

## Breathing Metal

For the next drone we do not use a single oscillator.
We start with [pink noise](sec-pink-noise) and send it through extremely narrow band-pass filters.
What is left of the noise is almost a tone, but its volume and phase flicker randomly.
It sounds like wind that makes huge metal pipes resonate, or like a choir far away.

Each of the 16 filters has its own noise, its own place, and its own slow breath.

```isc
(
SynthDef(\breath, {
    arg out = 0, 
        freq = 55, 
        width = 0.004, 
        attack = 6, 
        release = 8, 
        gate = 1, 
        amp = 0.2;
    var ratios, sig, env;
    ratios = [1, 2, 2.997, 3, 4, 4.01, 5, 6, 7, 8, 9, 10.02, 12, 14, 16, 18];
    sig = ratios.collect({ |ratio|
        var pipe = BPF.ar(PinkNoise.ar, freq * ratio, width) / width.sqrt;
        var breath = LFNoise2.kr(Rand(0.08, 0.25)).range(0, 1).squared;
        Pan2.ar(pipe, Rand(-0.9, 0.9), breath / (ratio ** 0.3));
    }).sum * 7;

    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );

    Out.ar(out, sig * env * amp);
}).add;
)
```

```isc
~drone = Synth(\breath, [\freq, 73.4, \amp, 0.35]);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-breath.mp3')
```

``width`` changes everything: with 0.0005 you get glass, with 0.05 a storm.

## A Wall of Guitars

Not all drones are quiet.
Bands like Sunn O))) play them with electric guitars and a mountain of amplifiers.

If we distort a sum of several tones, we do not only get more harmonics but also new tones at the sums and differences of all frequencies.
For complicated chords, this is just mud.
That is why distorted guitars like *power chords*, the root and its fifth: with the ratio $\frac{3}{2}$, all new tones belong to one harmonic series, whose fundamental lies an octave *below* the root.

The second ingredient is **feedback**.
A guitar in front of a loud amplifier picks up its own sound, and one of its harmonics starts to howl.
We send the output of the amplifier back to its input, through a delay (the distance to the amplifier) and a band-pass filter (the harmonic that wins).
If you want to know why this does not explode: the $\tanh$ function never returns more than 1.

```isc
(
SynthDef(\wall, {
    arg out = 0, 
        freq = 55, 
        drive = 5, 
        feedback = 0.3, 
        attack = 0.05, 
        release = 6, 
        gate = 1, 
        amp = 0.2;
    var strings, howl, amplifier, sig, env;

    strings = [1, 3/2, 2].collect({ |ratio|
        Saw.ar(freq * ratio * (LFNoise2.kr([0.3, 0.3], 0.05)).midiratio);
    }).sum;
    strings = strings * EnvGen.kr(Env([0, 1, 0.5], [0.01, 10], -2));

    // the howling changes to another harmonic from time to time
    howl = DelayC.ar(
        LocalIn.ar(2), 
        0.05, 
        LFNoise1.kr([0.05, 0.07]).range(0.006, 0.009)
    );
    howl = BPF.ar(
        howl, 
        freq * TChoose.kr(
            Dust.kr(0.25),
            [4, 6, 8, 9, 12]
        ).lag(0.5),
        0.05
    );

    amplifier = ((strings * 0.5) + (howl * feedback)) * drive;
    amplifier = LeakDC.ar((amplifier + 0.2).tanh);
    LocalOut.ar(amplifier);

    // the loudspeaker does not reproduce very low and very high frequencies
    sig = LPF.ar(LPF.ar(HPF.ar(amplifier, 60), 3500), 5000);

    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );

    Out.ar(out, sig * env * amp);
}).add;
)
```

```isc
~drone = Synth(\wall, [\freq, 55, \amp, 0.25]);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-wall.mp3')
```

## The Endless Rise

Can a sound rise forever?
Obviously not, sooner or later it would leave our hearing range.
But we can create the illusion.

We use nine sine waves with a distance of one octave, and all of them rise with the same speed.
A wave that reaches the top fades out, while a new one fades in at the bottom.
Because the waves are exactly one octave apart, they melt into one sound, and we do not notice the exchange.
After a whole octave the sound is the same as before, and still we have the feeling that it has been rising all the time.
The illusion was discovered by Roger Shepard, and its gliding version by Jean-Claude Risset.
You can regard it as the acoustic version of the endless staircases of M. C. Escher.

```isc
(
SynthDef(\rise, {
    arg out = 0, 
        seconds = 12, 
        direction = 1, 
        attack = 6, 
        release = 8, 
        gate = 1, 
        amp = 0.2;
    var num = 9, position, sig, env;

    // each voice travels from 0 to 1, "seconds" is the time per octave
    position = LFSaw.kr(direction / (seconds * num)).range(0, 1);

    sig = Array.fill(num, { |i|
        var place = (position + (i / num)).wrap(0, 1);
        var freq = 25 * (2 ** (place * num));
        var volume = sin(place * pi).squared / (1 + place);
        SinOsc.ar(freq * [1, 3/2] * [0.999, 1.001]) * volume;
    }).sum;
    sig = [sig[0] + (sig[1] * 0.5), sig[0] * 0.5 + sig[1]] * 0.3;

    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );
    Out.ar(out, sig * env * amp);
}).add;
)
```

```isc
~drone = Synth(\rise, [\seconds, 10, \amp, 0.35]);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-rise.mp3')
```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-endless-rise
    caption: Spectrogram of the endless rise. The voices enter at the bottom and vanish at the top.
---
y, sr = librosa.load('../../../sounds/drone-rise.mp3', sr=None)
C = np.abs(librosa.stft(y, n_fft=8192, hop_length=1024))
fig, ax = plt.subplots(figsize=(10, 4))
librosa.display.specshow(librosa.amplitude_to_db(C, ref=np.max, top_db=60), sr=sr, hop_length=1024, x_axis='time', y_axis='log', cmap='magma', ax=ax)
ax.set_ylim(40, 8000)
ax.set_xlabel('Time (s)')
ax.set_ylabel('Frequency (Hz)')
fig.tight_layout();
```

With ``direction: -1`` you fall forever.

## Triangle Waves

Not every drone has to be beautiful.
The following one is nervous and strange, and it needs just a few lines.
The example, which I found on the [sccode website](https://sccode.org/1-4SS), multiplies four (low-frequency) [triangle waves](sec-triangle-wave), i.e., [LFTri](https://doc.sccode.org/Classes/LFTri.html).

```isc
(
{
    FreeVerb.ar(
        (1-LFTri.ar(Line.ar(147,5147,1200,1,0,2)))
        * (1-LFTri.ar(Line.ar(1117,17,1200,1,0,2)))
        * (1-LFTri.ar(100))
        * (1-LFTri.ar([55,55.1]))
        *0.05
        ,0.7
        ,1
    );
}.play
)
```

Since there is a lot of duplicated code we can simplify its implementation:

```isc
({
    h={|f| 1-LFTri.ar(f)};
    l={|s,e| Line.ar(s,e,1200,1,0,2)};
    FreeVerb.ar(
        h.(l.(147,5147)) *
        h.(l.(1117,17)) *
        h.(100) *
        h.([55,55.1]) *
        0.05,0.7
    ,1);
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drones-tri-waves.mp3')
```

The function $h(f)$ generates a signal $h(f)(t)$ that oscillates in a linear fashion, ascending from 0 to 2 and then descending back to 0, and so on.
$l(s,e)(t)$ on the other hand is a line that goes from $s$ to $e$ in 1200 seconds, i.e., 20 minutes.
Let us reduce this duration to 30 seconds and listen again:

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-tri-wave-short.mp3')
```

## Wavetable Morphing

Let us try something different.
Let's use different [wavetables](sec-wavetable) and let us morph from one waveform into another but slowly.
First we create multiple signals.
To do so, let us define a function that returns a random wavetable.

```isc
(
~funcRandSignal = {
    arg nLevels=12;
    var levels = [0]++ {
        var levs, peak;
        levs = {rrand(-1.0,1.0)}!(nLevels-2);
        peak = levs.abs.maxItem;
        levs = levs * peak.reciprocal;
    }.value ++ [0];

    Env(
        levels, 
        {exprand(0.01,1)}!(nLevels-1), 
        {exprand(0.1,4)}!(nLevels-1)
    )
}
)
```

Now we can create ``n`` wavetables and fill them into ``n`` consecutive buffers.
I use a [Routine](sec-routines-tasks), and if we evaluate the code multiple times, the old buffers will be freed.

```isc
(
n = 4;
fork {
    ~buffers.do(_.free);
    s.sync;
    ~buffers = Buffer.allocConsecutive(n, s, 1024);
    ~buffers.do({
        arg buf, i;
        // 512 samples in wavetable format require 1024 frames
        buf.loadCollection(~funcRandSignal.().asSignal(512).asWavetable);
    });
};
)
```

Using [VOsc](https://doc.sccode.org/Classes/VOsc.html) we can interpolate between multiple wavetable buffers if they are aligned consecutively and are all of the same size.
Here I use a simple synth definition with a fade-in and fade-out envelope, multiple detuned frequencies and multiple buffer positions randomly moving within ``[0;numBufs-1]``.
Random waveforms contain many harsh high partials, which we remove with a low-pass filter that follows the pitch.
Note that if, for example, [LFNoise1](https://doc.sccode.org/Classes/LFNoise1.html) goes from ``0`` to ``3`` we sweep across 4 different wavetables in the same period another [LFNoise1](https://doc.sccode.org/Classes/LFNoise1.html) might go from ``1`` to ``2``.
The more wavetables we use, the faster we sweep over them.

```isc
(
SynthDef(\vosc, {
    arg out=0, buf=0, numBufs=2, freq=60, amp=0.2;
    var sig, bufpos, detuneSig;

    detuneSig = LFNoise1.kr(0.2!8).bipolar(0.1).midiratio;
    // each of the eight voices has its own position
    bufpos = buf + LFNoise1.kr(0.2!8).range(0, numBufs-1.01);
    sig = VOsc.ar(bufpos, freq*detuneSig);
    sig = LPF.ar(sig, freq * 10);
    sig = Splay.ar(sig);
    sig = LeakDC.ar(sig);
    sig = sig * amp * Env([0,1,1,0], [6,14,8], \sine).ar(doneAction: Done.freeSelf);

    Out.ar(out, sig);
}).add;
)
```

Now let's use everything by starting multiple ``\vosc`` synths one after the other.
Their frequencies are multiples of 55 Hz, so they form a pure chord again:

```isc
(
fork {
    s.sync;
    [1, 3/2, 2, 3, 5].do {|ratio|
        Synth(\vosc, [
            \freq, 55 * ratio, 
            \buf, ~buffers[0].bufnum, 
            \numBufs, n, 
            \amp, 0.2 / ratio.sqrt]
        );
        3.wait;
    }
}
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-morphing.mp3')
```

## A Longer Piece

At last, we let the drones meet.
They all share the fundamental D, so whatever we combine will fit.
The form is a single arch of a little more than a minute: wind, warmth, strings, and in the middle the wall appears far away and disappears again.

```isc
(
var d = 36.7;  // D1
Ptpar([
    0, Pbind(
        \instrument, \breath, 
        \freq, d * 2, 
        \dur, Pseq([62]), 
        \legato, 1, 
        \attack, 8, 
        \release, 10, 
        \amp, 0.2
    ),
    8, Pbind(
        \instrument, \droneSaws, 
        \freq, d * 2, 
        \dur, Pseq([48]), 
        \legato, 1, 
        \attack, 14, 
        \release, 12, 
        \bright, 0.7, 
        \amp, 0.2
    ),
    18, Pbind(
        \instrument, \tanpura,
        \freq, d * 4 * Pseq([3/4, 1, 1, 1/2], 8),
        \pan, Pseq([-0.3, -0.1, 0.1, 0.3], inf),
        \dur, Pseq([1.3, 1.1, 1.1, 2], inf) * Pwhite(0.97, 1.03),
        \amp, Pseg([0.05, 0.22, 0.22, 0.05], [12, 18, 14])
    ),
    30, Pbind(
        \instrument, \wall, 
        \freq, d, 
        \dur, Pseq([16]), 
        \legato, 1, 
        \attack, 10, 
        \release, 12, 
        \feedback, 0.4, 
        \amp, 0.09
    ),
    34, Pbind(
        \instrument, \rise, 
        \seconds, 14, 
        \dur, Pseq([14]), 
        \legato, 1, 
        \attack, 8, 
        \release, 10, 
        \amp, 0.08
    )
]).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/drone-piece.mp3')
```

Some ideas to go on:

+ Listen to one of the drones for ten minutes. When does it start to become interesting?
+ Send a [soundscape](sec-soundscapes) or a single piano note through ``\space`` with a ``decay`` of 60 seconds.
+ Freeze one of the drones, as shown in the section about [frozen sounds](sec-pads-strings), and compare.
+ Play a melody on top of the tanpura using only pure ratios, for example $1, \frac{9}{8}, \frac{5}{4}, \frac{3}{2}, \frac{5}{3}$.
