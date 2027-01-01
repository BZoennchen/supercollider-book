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

(sec-percussive-sound)=
# Percussive Sound

```{code-cell} python3
:tags: [remove-input]
import numpy as np
import matplotlib.pyplot as plt
import librosa
import librosa.display
import IPython.display as ipd
```

A vibrating string is one of the main examples of a harmonic oscillator.
Many instruments can be modelled by using and manipulating the harmonic series---theoretically all possible instruments.
But practically we run out of computation power.

There is an important class of musical oscillators that do not fit the simple harmonic model.
These *non-harmonic* or *inharmonic* oscillators are just as important as their harmonic cousins, but they do not conform to the same set of rules.
Examples of these include drums, timpani, and many of the ethnic instruments now used as sound effects to spice up western music.
So why do these sound different and, more importantly, how can we imitate them efficiently?

## The Physics of a Drum

Imagine a drum skin fixed at all points around its circumference.
Let's assume a perfect world in which the tension at all points on the surface of the skin is equal.
This drum skin or membrane can be interpreted as an oscillator.

The most important difference (with respect to the acoustic nature) between a string and a membrane is that a membrane is a two-dimensional object while the string is one-dimensional---at least we can assume that it is!
It is a surface rather than a line.

Let us imagine we hit the circular membrane at its center.
Clearly, at the points where the membrane is fixed it can not move up and down, i.e., it can not oscillate there.
If we look at a perpendicular slice (we reduce the dimension to one) of the membrane we would see a very similar motion compared to a string.

However, we cannot just place our finger one-third of the way from the center to the rim to create an overtone of exactly three times the frequency of the fundamental.
It is not that simple!
Instead, the so called *Bessel function* tells us that the first zero point is 43.6 percent of the distance from the center to the rim.
The next odd harmonic of the vibrating string has five equally spaced sections, and oscillates at exactly five times the fundamental frequency.
The equivalence for the circular drum skin has zero points at 27.8 percent and 63.8 percent of distance from the center to the rim, and it oscillates at a frequency 3.6 times that of the fundamental.

If, for some reason, we do not hit the drum exactly at the center---how dare we--- it vibrates in completely different ways.
Hitting a drum will result in a number of simultaneously different oscillation modes.
However, they will all have different amplitudes and decay rates.
The figure shows the first six modes of an ideal membrane and their frequencies relative to the fundamental.
None of the ratios is an integer, which is why a drum has no clear pitch:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-membrane-modes
    caption: The first six modes of a circular membrane. Red areas move up while blue areas move down, white lines and circles do not move at all.
---
from scipy.special import jv, jn_zeros
modes = [(0, 1), (1, 1), (2, 1), (0, 2), (3, 1), (1, 2)]
rad, phi = np.meshgrid(np.linspace(0, 1, 120), np.linspace(0, 2*np.pi, 240))
base = jn_zeros(0, 1)[0]
fig, axs = plt.subplots(1, 6, figsize=(12, 2.6))
for ax, (m, n) in zip(axs, modes):
    k = jn_zeros(m, n)[-1]
    z = jv(m, k*rad)*np.cos(m*phi)
    lim = np.abs(z).max()
    ax.pcolormesh(rad*np.cos(phi), rad*np.sin(phi), z, cmap='RdBu_r', vmin=-lim, vmax=lim, shading='gouraud')
    ax.plot(np.cos(phi[:, 0]), np.sin(phi[:, 0]), color='black', linewidth=1.5)
    ax.set_aspect('equal')
    ax.axis('off')
    ax.set_title(f'{k/base:.2f}')
fig.tight_layout();
```

This makes the drum's sound enormously complex and practically impossible to emulate using the types of waveforms produced by a simple harmonic oscillator.
To make things even more difficult, a real drum skin will have slight variations in tension across its surface.
Hitting a drum harder will result in a higher pitch.
Therefore, the fundamental frequency is in some way related to the displacement of the membrane.

So what shall we do?
Admit defeat and concede?
Well, yes and no!
We can not emulate a drum by recreating each and every one of its modes, for example by using [additive synthesis](sec-additive-synthesis)---there are far too many of them.
But we do not have to: a few modes are enough for the body of the sound, and for the dense rest we use noise!



## Examples

### Drums

To generate a drum-like sound we start with the following components:

1. a noise generator,
2. a sine wave,
3. a percussive envelope, and
4. additional filters (optional)

Let's start with a ``WhiteNoise`` and let us control the release and a low pass filter by the position of our mouse cursor.

```isc
(fork{
    loop{
    {
        var env = Env.perc(
            0.00001, 
            MouseY.kr(1, 0.1, 1)
        ).ar(doneAction:Done.freeSelf);
        var sig = LPF.ar(WhiteNoise.ar(1), MouseX.kr(200,20000, 1));
        (sig * env * 0.5)!2;
    }.play;
    0.5.wait;
    }
})
```

In the recording, the cutoff frequency rises from 200 to 20000 Hz while the release time falls from 1 to 0.1 seconds.
You can hear a dull boom turning into a hi-hat:

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-noise.mp3')
```

The noise generator approximates the complex sound of the wobbling drum membrane while the sine wave adds the typical *bass of the impact*.
Using *gray noise* combined with a low frequency ``SinOsc`` controlled by a percussive envelope, we already achieve a quite convincing sound of a drum:

```isc
(
Ndef(\drum1, {
    var sig, env;
    env = EnvGen.kr(Env.perc(0.01, 0.5, 1.0, -8.0), doneAction: Done.freeSelf);
    sig = SinOsc.ar(140!2) * 0.6;
    sig = GrayNoise.ar(0.08!2) + sig;
    sig = sig * env;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-drum1.mp3')
```

Changing the noise generator leads to a different timbre.
For example, compare this to the ``WhiteNoise``:

```isc
(
Ndef(\drum2, {
    var sig, env;
    env = EnvGen.kr(Env.perc(0.01, 0.5, 1.0, -8.0), doneAction: Done.freeSelf);
    sig = SinOsc.ar(140!2) * 0.6;
    sig = WhiteNoise.ar(0.08!2) + sig;
    sig = sig * env;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-drum2.mp3')
```

This is a good start, but nobody would mistake it for a real drum.
In the section [A Drum Kit](sec-drum-kit) we will do better.

### A Stormy Night

The natural way to work with noise is to apply filters.
In the following, I use a resonant low pass filter ``RLPF`` to filter *pink noise*.
The cutoff frequency and the quality of the resonance is controlled via ``LFNoise2`` at a low frequency.
The result sounds like a stormy night:

```isc
// Storm simulation
(
Ndef(\breeze, {
    var sig, cut, res;
    sig = PinkNoise.ar() * 0.7;
    cut = LFNoise2.kr(1).range(600, 1200);
    res = LFNoise2.kr(1).range(0.001, 1.0);
    sig = RLPF.ar(sig, cut, res);
    sig = Pan2.ar(sig, LFNoise2.ar(0.5).range(-0.5, 0.5));
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-storm.mp3')
```

You find a more elaborate version of the wind, and also rain and thunder, in the section [Soundscapes](sec-soundscapes).

### Bells

Very different from string and wind instruments, bells consist of many inharmonic partials.
In the section [additive synthesis](sec-additive-synthesis), we already constructed the sound of a bell using the sum of multiple sine waves ``SinOsc``:

```isc
(
Ndef(\bell_additive, {
    var sig, inharmonics, env, partials = 10;
    env = EnvGen.ar(Env.perc(
        attackTime: 0,
        releaseTime: {rrand(1.0, 3.0)}!partials,
        level: {rrand(0.3, 1.0)}!partials),
    gate: Impulse.kr(1)
    );

    inharmonics = Array.fill(partials, {rrand(100, 1200)});
    sig = SinOsc.ar(inharmonics) * partials.reciprocal * env;
    Splay.ar(sig) * 3;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-bell-additive.mp3')
```

We can achieve the same by using a special *unit generator* that is built to generate the sum of sine waves.
[Klank](http://doc.sccode.org/Classes/Klank.html) is a bank of resonators that takes arrays of frequencies, amplitudes and ring times as arguments.
It allows us to specify a set of frequencies to be filtered and **resonated**, matching amplitudes, and decay rates.
This is part of *physical modelling* where we try not to replicate the sound directly but indirectly by modelling the bodies that generate it.


```isc
(
Ndef(\bell_physical, {
    var chime, freqSpecs, sig, sigBurst, totalHarm = 10;
    var envBurst, burstLength = 0.0001;

    envBurst = EnvGen.kr(
        Env.perc(
            attackTime: 0, 
            releaseTime: burstLength), 
        gate: Impulse.kr(1)
    );
    sigBurst = PinkNoise.ar() * envBurst; // scale factor multiplied by all frequencies at init time

    freqSpecs = `[
        {rrand(100, 1200)}.dup(totalHarm),                         // freqs
        {rrand(0.3, 1.0)}.dup(totalHarm).normalizeSum.round(0.01), // amps
        {rrand(1.0, 3.0)}.dup(totalHarm)];                         // ring times (decaying)

    sig = Klank.ar(freqSpecs, sigBurst) * 0.3;
    sig!2;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-bell-physical.mp3')
```

Both versions sound quite similar.
Since all numbers are chosen randomly, you get a new bell each time you evaluate the code.

(sec-drum-kit)=
## A Drum Kit

Now we build a complete drum kit: tom, kick, snare, hi-hat, and clap.
Each of the instruments follows the same idea: a **body** with a pitch and a **noise** part, each with its own envelope.
The differences lie in the proportions.

All synths have an argument ``vel`` between 0 and 1, the *velocity* of the stroke.
A drum that is hit harder is not only louder but also brighter.
This makes the difference between a drum machine and a drummer, as we will hear at the end.

If you are interested in the famous drums of the live coding world, have a look at the [kick](superdirt.md), clap, hi-hat, and snare of SuperDirt as well.

### Tom

For the tom, we take the theory from above seriously.
We use the first six modes of the membrane, with higher modes being quieter and dying away faster.
In addition, the pitch depends on the displacement: at the beginning, the membrane is stretched the most and the pitch is a little higher, and the harder we hit, the greater the effect.

```isc
(
SynthDef(\tom, {
    arg out = 0, freq = 100, vel = 1, decay = 0.6, pan = 0, amp = 0.5;
    var ratios, tension, body, stick, sig;

    ratios = [1, 1.59, 2.14, 2.30, 2.65, 2.92];
    tension = 1 + (EnvGen.ar(Env.perc(0, 0.12)) * 0.4 * vel);

    body = ratios.collect({ |ratio, i|
        var env = EnvGen.ar(Env.perc(0.001, decay / ratio));
        SinOsc.ar(freq * ratio * tension) * env * (vel ** (i * 0.3)) / (i + 1);
    }).sum;

    stick = 
        LPF.ar(PinkNoise.ar(1), 1000 + (4000 * vel)) * 
        EnvGen.ar(Env.perc(0.001, 0.03));

    sig = (body + (stick * vel)) * vel * 0.6;

    DetectSilence.ar(sig, doneAction: Done.freeSelf);
    Out.ar(out, Pan2.ar(sig, pan) * amp);
}).add;
)
```

Four strokes from soft to hard, followed by a fill:

```isc
(
Pbind(
    \instrument, \tom,
    \freq, Pseq([110, 110, 110, 110, 165, 165, 130, 130, 98, 98, 73]),
    \vel,  Pseq([0.25, 0.5, 0.75, 1, 0.9, 0.7, 0.9, 0.7, 0.9, 0.7, 1]),
    \pan,  Pseq([0, 0, 0, 0, -0.4, -0.4, 0, 0, 0.4, 0.4, 0]),
    \dur,  Pseq([0.6, 0.6, 0.6, 1, 0.15, 0.15, 0.15, 0.15, 0.15, 0.15, 1.5]),
    \amp, 0.8
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-tom.mp3')
```

### Kick

A kick drum lives from its **pitch envelope**.
A sine wave at 50 Hz alone is hardly more than a hum.
But if it starts much higher and falls within a few milliseconds, our ears hear a stroke.
The sweep of the tom is a subtle physical effect, and here we exaggerate it shamelessly.
A tiny click of noise adds the beater, and saturation makes the kick audible on small speakers, see [Sub Bass](sec-basses-leads).

```isc
(
SynthDef(\bd, {
    arg out = 0, tune = 50, vel = 1, sweep = 6, click = 1, decay = 0.4, amp = 0.5;
    var pitch, body, noise, sig;
    pitch = tune * (1 + (sweep * EnvGen.ar(Env.perc(0, 0.09, curve: -7))));
    body = SinOsc.ar(pitch) * EnvGen.ar(Env.perc(0.001, decay, curve: -3));
    noise = 
        HPF.ar(WhiteNoise.ar(1), 1500) * 
        EnvGen.ar(Env.perc(0.0005, 0.012)) * 
        click * 0.4;

    sig = ((body * 1.8) + noise).tanh * vel;
    DetectSilence.ar(sig, doneAction: Done.freeSelf);
    Out.ar(out, (sig * amp)!2);
}).add;
)
```

```{admonition} Why tune and not freq?
:class: warning
If we play a synth with a ``Pbind``, each [event](sec-playing-events) brings its own default values, and one of them is ``freq``: middle C, i.e., 261.6 Hz.
It silently replaces the default value of the ``SynthDef``, and our kick would be more than two octaves too high.
By calling the argument ``tune``, we avoid this trap.
```

Two strokes without a sweep, two with the sweep, and two with the sweep and the click:

```isc
(
Pbind(
    \instrument, \bd,
    \sweep, Pseq([0, 0, 6, 6, 6, 6]),
    \click, Pseq([0, 0, 0, 0, 1, 1]),
    \dur, 0.7,
    \amp, 0.8
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-kick.mp3')
```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-kick
    caption: The first 120 milliseconds of the kick drum without sweep, with sweep, and with sweep and click.
---
y, sr = librosa.load('../../../sounds/perc-kick.mp3', sr=None)
fig, axs = plt.subplots(1, 3, figsize=(10, 2.8), sharey=True)
for ax, i, label in zip(axs, [0, 2, 4], ['no sweep', 'sweep', 'sweep and click']):
    start = int((0.095 + i*0.7)*sr)
    part = y[start:start + int(0.12*sr)]
    ax.plot(np.arange(len(part))/sr*1000, part, linewidth=1)
    ax.set_title(label)
    ax.set_xlabel('Time (ms)')
axs[0].set_ylabel('Amplitude')
fig.tight_layout();
```

### Snare

Below a snare drum, there are thin metal wires which rattle against the lower membrane.
So in this case, the noise is as important as the body, and it lasts longer.
For the body we use only the two lowest modes:

```isc
(
SynthDef(\sd, {
    arg out = 0, tune = 185, vel = 1, body = 1, snares = 1, decay = 0.2, amp = 0.5;
    var tension, drum, wires, sig;
    tension = 1 + (EnvGen.ar(Env.perc(0, 0.04)) * 0.5);
    drum = SinOsc.ar(tune * tension * [1, 1.59], 0, [1, 0.6]).sum;
    drum = drum * EnvGen.ar(Env.perc(0.001, 0.13));
    wires = HPF.ar(WhiteNoise.ar(1!2), 1200);
    wires = LPF.ar(wires, vel.linexp(0, 1, 3000, 12000));
    wires = wires * EnvGen.ar(Env.perc(0.001, decay * vel.linlin(0, 1, 0.5, 1)));
    sig = ((drum * body * 0.8) + (wires * snares * 0.7)).tanh * vel;
    DetectSilence.ar(sig.sum, doneAction: Done.freeSelf);
    Out.ar(out, sig * amp);
}).add;
)
```

The body alone, the wires alone, and both together:

```isc
(
Pbind(
    \instrument, \sd,
    \body,   Pseq([1, 1, 0, 0, 1, 1]),
    \snares, Pseq([0, 0, 1, 1, 1, 1]),
    \dur, 0.6,
    \amp, 0.8
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-snare.mp3')
```

### Hi-Hat

A hi-hat consists of two metal plates.
Metal has so many inharmonic partials that filtered white noise is not a bad approximation.
But there is a more characteristic solution, which was used in the famous Roland TR-808: six [square waves](sec-square-wave) whose frequencies do not fit together at all.
Each of them has a lot of harmonics, and everything below 7000 Hz is thrown away.
What is left is a dense, metallic hiss.

```isc
(
SynthDef(\hh, {
    arg out = 0, vel = 1, decay = 0.06, pan = 0.2, gate = 1, amp = 0.5;
    var metal, sig, choke;
    metal = Pulse.ar([205, 304, 370, 523, 540, 800] * 1.4).sum * 0.4;
    sig = metal + WhiteNoise.ar(0.4);
    sig = HPF.ar(HPF.ar(sig, 7000), 7000);
    sig = sig * EnvGen.ar(Env.perc(0.001, decay)) * vel;
    choke = EnvGen.kr(Env.asr(0, 1, 0.02), gate, doneAction: Done.freeSelf);
    Out.ar(out, Pan2.ar(sig * choke, pan) * amp);
}).add;
)
```

If the drummer opens the hi-hat with the foot, the plates ring much longer, and if they close it, the sound stops immediately.
For the first effect we use a longer ``decay``, and for the second one the ``gate``: when the event is over, the sound is *choked*.

```isc
(
Pbind(
    \instrument, \hh,
    \decay, Pseq([0.06, 0.06, 0.06, 0.8], 4),
    \vel, Pseq([1, 0.5, 0.8, 0.9], 4),
    \legato, 1,
    \dur, 0.25,
    \amp, 0.7
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-hat.mp3')
```

### Clap

If several people clap, they never clap at exactly the same time.
So we use a few very short bursts of noise, one after the other, and a longer tail, which imitates the room.
A band-pass filter around 1200 Hz gives us the typical sound of hollow hands:

```isc
(
SynthDef(\cp, {
    arg out = 0, vel = 1, decay = 0.2, amp = 0.5;
    var hands, room, sig;
    hands = EnvGen.ar(Env(
        [0, 1, 0, 0.8, 0, 0.9, 0],
        [0.001, 0.01, 0.001, 0.012, 0.001, 0.02], 
    -3));
    room = EnvGen.ar(Env([0, 0, 0.5, 0], [0.024, 0.001, decay], -4));

    sig = 
        BPF.ar(WhiteNoise.ar(1!2), 1200, 0.6) + 
        BPF.ar(WhiteNoise.ar(0.4!2), 3500, 0.5);

    sig = sig * (hands + room) * vel * 1.4;
    DetectSilence.ar(sig.sum + Impulse.ar(0), doneAction: Done.freeSelf);
    Out.ar(out, sig * amp);
}).add;
)
```

```isc
(
Pbind(
    \instrument, \cp,
    \dur, Pseq([0.6, 0.6, 0.6, 0.6]),
    \decay, Pseq([0.05, 0.05, 0.3, 0.3]),
    \amp, 0.8
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-clap.mp3')
```

### A Groove

A beat is easiest to read, and to write, as a *grid*.
Each character stands for a sixteenth note, and one row of 16 characters is a bar.
A dot is a rest, and a digit from 1 to 9 is a stroke with this velocity.
The following function translates such a grid into a pattern:

```isc
(
~beat = { |drum, grid, amp = 0.5, swing = 0, extra = #[]|
    var strokes = grid.collectAs({ |char|
        if(char == $.) { Rest(0) } { char.digit / 9 }
    }, Array);

    Pbind(*([
        \instrument, drum,
        \vel, Pseq(strokes),
        \dur, Pseq([0.25 + swing, 0.25 - swing], inf),
        \amp, amp
    ] ++ extra));
};
)
```

We start with a beat in which each stroke is played at full velocity and exactly in time:

```isc
(
Ppar([
    ~beat.(\hh, "9999999999999999", 0.5),
    ~beat.(\sd, "....9..9.9..9...", 0.38),
    ~beat.(\bd, "9......9..9.....", 0.5)
], 4).play(TempoClock(92/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-groove-stiff.mp3')
```

The notes are fine, but it sounds like a sewing machine.
Two changes bring it to life:

+ **Dynamics:** The hi-hat alternates between strong and weak strokes. Two of the snare strokes are almost inaudible; drummers call them *ghost notes*.
+ **Swing:** Every second sixteenth note comes a little bit too late. A ``swing`` of 0.04 beats is enough. We do not hear a delay, we just start to nod.

```isc
(
var swing = 0.04;
Ppar([
    ~beat.(\hh, 
        "8363836383638363" ++ 
        "83638363836383.." ++ 
        "8363836383638363" ++ 
        "83638363........", 0.6, swing),
   
    ~beat.(\hh, 
        "................" ++ 
        "..............8." ++ 
        "................" ++ 
        "................", 0.6, swing,
        [\decay, 0.8, \legato, 2]),

    ~beat.(\sd, 
        "....9..2.2..9..." ++ 
        "....9..2.2..9..2" ++ 
        "....9..2.2..9..." ++ 
        "....9..2........", 0.45, swing),

    ~beat.(\cp, 
        "................" ++ 
        "............7..." ++ 
        "................" ++ 
        "....7...........", 0.3, swing),

    ~beat.(\bd, 
        "9......6..9....." ++ 
        "9......6..9..5.." ++ 
        "9......6..9....." ++ 
        "9......6..9...9.", 0.6, swing),
    
    ~beat.(\tom, 
        "................" ++ 
        "................" ++ 
        "................" ++ 
        "........8.67.859", 0.45, swing,
        [
            \freq, Pseries(330, -4, 64), 
            \pan, Pseg([-0.5, -0.5, 0.5], [12, 4])]
    )
], 2).play(TempoClock(92/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/perc-groove.mp3')
```

Change a single character and listen.
Here are two more grids to start with, a house beat for 124 bpm and a drum and bass beat for 172 bpm:

```
house           hh  "..9...9...9...9."      drum and bass   hh  "8.6.8.6.8.6.8.6."
                cp  "....9.......9..."                      sd  "....9..2.2..9..."
                bd  "9...9...9...9..."                      bd  "9.........9....."
```

Some ideas to go on:

+ Read about meter, syncopation, swing, and Euclidean rhythms in the section [Rhythm](sec-rhythm), which plays this drum kit.
+ Let chance decide about the ghost notes: replace some digits by random numbers, or generate the whole grid by a [Markov chain](../../composing/algorithmic-composition/2-markov-chains.md).
+ Put a [bass line](sec-basses-leads) on top. Bass and kick are friends if they do not play the same frequencies at the same time.
+ Tune the drums to the key of your piece. Especially the kick and the toms profit from it.
