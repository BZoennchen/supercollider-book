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

(sec-soundscapes)=
# Soundscapes

```{code-cell} python3
:tags: [remove-input]
import numpy as np
import matplotlib.pyplot as plt
import librosa
import librosa.display
import IPython.display as ipd
```

*Ambience* is the opposite of *silence*.
Every location has its own subtle sounds: rain, wind, running water, crickets, birds, traffic, or the hum of a fan.
Often we want to remove these sounds from a recording.
Here we do the opposite: we create them from scratch, without a single sample.

For each sound we ask the same question: **what happens physically?**
A few simple observations are enough to get surprisingly far.
Most natural sounds are not tones but the sum of many small random events: drops, bubbles, crackles, gusts.
So our most important tools are [noise](sec-noise), random triggers such as [Dust](https://doc.sccode.org/Classes/Dust.html), and [filters](sec-filters).
If you want to dig deeper, I recommend the book *Designing Sound* by Andy Farnell {cite}`farnell:2010`, which follows this approach through dozens of examples.

I use an [Ndef](sec-node-proxies) for each continuous sound.
This allows us to fade the sounds in and out and to combine all of them into one scene [at the end](sec-summer-night).

## Wind

The wind itself is silent.
We only hear it when it meets an obstacle.
A tree or a house creates turbulence, that is, noise.
A thin object like a wire or a gap in the window creates a whistling tone whose frequency is proportional to the speed of the wind.

So everything depends on **one** quantity: the speed of the wind.
We create a slow random signal ``speed`` and let it control all the others.
If the wind gets faster, the noise gets louder *and* brighter, and the whistling gets higher.

```isc
(
Ndef(\wind, {
    var speed, body, whistle;
    // slow gusts multiplied by faster fluctuations
    speed = LFNoise2.kr(0.25).range(0.1, 1) * LFNoise2.kr(1.5).range(0.6, 1);
    speed = speed.clip(0.05, 1);

    body = BPF.ar(PinkNoise.ar(1!2), speed.linexp(0.05, 1, 150, 900), 0.9) * speed * 1.5;
    whistle = BPF.ar(
        PinkNoise.ar(1!2), 
        speed.linexp(0.05, 1, [300, 380], [1100, 1400]), 
        0.03
    );
    whistle = whistle * speed.squared * 6;

    (body + whistle) * 2;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-wind.mp3')
```

The connection between the parameters makes the difference.
Try to replace ``speed`` in the last line of ``whistle`` by an independent ``LFNoise2.kr(0.25).range(0, 1)``: the illusion falls apart immediately.

## Rain

A single drop is just a short click.
[Dust](https://doc.sccode.org/Classes/Dust.html) gives us random impulses with random amplitudes, and its argument is the average number of impulses per second.
A band-pass filter turns each impulse into a little "tick".

What is the difference between a few drops and heavy rain?
Only the density!
Move your mouse slowly from the left to the right:

```isc
(
Ndef(\drops, {
    var density = MouseX.kr(5, 5000, 1);
    var sig = Dust.ar(density!2);
    sig = BPF.ar(sig, 3500, 0.8);
    // more drops are louder, so we compensate a little
    sig * density.expexp(5, 5000, 3, 0.3);
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-drops.mp3')
```

At some point, your ear stops counting drops and starts to hear noise.
This is a nice way to understand what noise is: so many independent events that we can no longer separate them.

For a convincing rain we combine both: a dense carpet for all the drops far away and a few individual drops close to us.
The drops nearby hit different surfaces, so each of them gets its own pitch and position.
[TExpRand](https://doc.sccode.org/Classes/TExpRand.html) returns a new random number whenever it is triggered.

```isc
(
Ndef(\rain, {
    var far, roof, near;
    far = LPF.ar(HPF.ar(Dust.ar(4000!2), 1000), 9000) * 0.2;
    roof = LPF.ar(BrownNoise.ar(1!2), 400) * 0.025;

    near = Mix.fill(12, {
        var trig = Dust.ar(2.5);
        var freq = TExpRand.ar(900, 6000, trig);
        var amp = TExpRand.ar(0.05, 0.5, trig);
        var drop = SinOsc.ar(freq) * Decay2.ar(trig > 0, 0.0005, 0.012) * amp;
        Pan2.ar(drop, Rand(-1.0, 1.0));
    });

    far + roof + near;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-rain.mp3')
```

## A Brook

Why does running water sound so different from rain even though both consist of water?
Because of **bubbles**.
Water itself hardly makes any sound, but the air bubbles inside of it do.
Each bubble oscillates like a tiny bell, and the smaller it is, the higher its pitch: a bubble with a radius of 3 mm sounds at roughly 1000 Hz.
While the bubble rises to the surface, its pitch rises as well.
This short upward glide is what our ear recognizes as "liquid".

So one bubble is a sine wave with a short decay and a rising frequency.
[Sweep](https://doc.sccode.org/Classes/Sweep.html) gives us the time since the last trigger, which we use to raise the pitch.
A brook is simply a lot of bubbles:

```isc
(
Ndef(\brook, {
    var bubbles = Mix.fill(24, {
        var trig = Dust.ar(3);
        var freq = TExpRand.ar(350, 2200, trig);
        var amp = TExpRand.ar(0.03, 0.4, trig);
        var rise = 1 + (Sweep.ar(trig, 1) * TRand.ar(1, 8, trig)).clip(0, 1);
        // large (low) bubbles ring longer than small ones
        var env = Decay2.ar(trig > 0, 0.003, 60 / freq);
        Pan2.ar(SinOsc.ar(freq * rise) * env * amp, Rand(-0.9, 0.9));
    });
    var stream = BPF.ar(PinkNoise.ar(1!2), 900, 1.2) * 0.06;
    FreeVerb2.ar(bubbles[0], bubbles[1], 0.2, 0.4, 0.5) + stream;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-brook.mp3')
```

Remove ``* rise`` and listen again: the water turns into a strange little machine.

## Thunder

A lightning bolt is several kilometers long, and its sound reaches us from all its parts at different times.
Therefore, we hear a long irregular rumble even though the lightning only takes a fraction of a second.

The most important parameter is the **distance**:

+ The air absorbs high frequencies, so a distant thunder is dull while a close one starts with a sharp crack.
+ The farther away it is, the quieter it is, and the more slowly it builds up.
+ Sound travels 343 meters per second. If you see a lightning bolt 3 seconds before you hear the thunder, it is about one kilometer away.

```isc
(
SynthDef(\thunder, {
    arg out = 0, distance = 1000, amp = 0.7;
    var near, cutoff, crack, rumble, sig, env;
    near = distance.explin(100, 6000, 1, 0);              // 1: very close, 0: far away
    cutoff = distance.explin(100, 6000, 5000, 180);

    // the crack: rapid random bursts right at the beginning
    crack = WhiteNoise.ar(1!2) * Decay.ar(Dust.ar(35!2) * Line.kr(1, 0, 0.6), 0.09);
    crack = HPF.ar(crack, 300) * near.squared;

    // the rumble: low noise with an irregular amplitude, getting duller over time
    rumble = BrownNoise.ar(1!2) * LFNoise2.kr(7!2).range(0.1, 1);
    rumble = LPF.ar(rumble, XLine.kr(cutoff, 90, 5));

    env = EnvGen.kr(Env(
        [0, 1, 0.45, 0.7, 0], 
        [near.linlin(0, 1, 1.2, 0.01), 0.8, 0.7, 5.5], 
        [2, -2, 0, -3]));

    sig = HPF.ar((rumble * 1.5) + crack, 30) * env * near.linlin(0, 1, 0.5, 1) * amp;
    sig = FreeVerb2.ar(sig[0], sig[1], 0.3, 0.9, 0.6);
    DetectSilence.ar(sig.sum, doneAction: Done.freeSelf); // wait for the reverb
    Out.ar(out, sig.tanh);
}).add;
)

Synth(\thunder, [distance: 200]);
Synth(\thunder, [distance: 4000]);
```

First you hear a close thunder, and then one that is 4 kilometers away:

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-thunder.mp3')
```

## Waves at the Beach

A breaking wave is noise again: millions of bubbles and drops.
What makes it a wave is its shape over time.
It builds up slowly, breaks, and then runs back with a long hiss.
As with the wind, loudness and brightness belong together, so I use the same envelope for the amplitude and for the cutoff frequency of a low-pass filter.

One wave alone sounds like a machine.
Three waves with slightly different periods (9, 11 and 13 seconds) overlap in ever new ways:

```isc
(
Ndef(\ocean, {
    var waves, deep;
    waves = [9, 11, 13].collect({ |period, i|
        var trig = Impulse.kr(period.reciprocal, i / 3);
        var env = EnvGen.kr(
            Env(
                [0, 1, 0.5, 0], 
                [2.5, 1.2, 5.5], 
                [3, -2, -2]
            ), 
        trig);

        var wave = LPF.ar(
            HPF.ar(PinkNoise.ar(1!2), 120), 
            env.linexp(0, 1, 300, 8000)
        );

        Balance2.ar(wave[0], wave[1], [-0.4, 0.4, 0][i]) * env;
    }).sum;
    deep = LPF.ar(BrownNoise.ar(1!2), 120) * 0.015;
    (waves * 1.8) + deep;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-ocean.mp3')
```

## Fire

A camp fire consists of three layers.
Each of them is easy to build, and none of them sounds like fire on its own:

1. **Flames:** a low, restless rumbling caused by the burning gas.
2. **Hissing:** high noise that flares up now and then when moisture escapes.
3. **Crackling:** short random pops of the wood.

```isc
(
Ndef(\fire, {
    var flames, hiss, crackle;
    flames = 
        BPF.ar(BrownNoise.ar(1!2), 90, 1.5) * 
        LFNoise1.kr(6!2).range(0.3, 1) * 0.1;

    // the power of 4 makes loud moments rare
    hiss = 
        HPF.ar(WhiteNoise.ar(1!2), 3500) * 
        (LFNoise1.kr(2!2).range(0, 1) ** 4) * 0.08;

    crackle = Mix.fill(6, {
        var trig = Dust.ar(LFNoise1.kr(0.5).exprange(0.3, 5));
        var pop = WhiteNoise.ar * Decay2.ar(trig > 0, 0.0003, 0.012);
        pop = 
            BPF.ar(pop, TExpRand.ar(700, 6000, trig), 0.6) * 
            TExpRand.ar(0.2, 2.5, trig);

        Pan2.ar(pop, Rand(-0.7, 0.7));
    });

    flames + hiss + crackle;
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-fire.mp3')
```

## Crickets

Now let us add some animals.
A cricket rubs its wings together.
Each stroke is a short pulse of an almost pure tone between 4000 and 5000 Hz, and a chirp consists of a few of these pulses, here three.

Crickets chirp faster if it is warm.
In 1897, Amos Dolbear turned this into a formula.
A common version for the temperature $C$ in degrees Celsius and the number of chirps per minute $N$ is

$$C \approx 10 + \frac{N - 40}{7} \quad \iff \quad N \approx 7 (C - 10) + 40.$$

This gives us the most charming parameter of this chapter: the temperature.

```isc
(
Ndef(\crickets, {
    var temperature = 22; // in degrees Celsius
    var rate = (7 * (temperature - 10) + 40) / 60; // chirps per second
    Mix.fill(6, {
        var trig, time, pulses, tone;
        trig = Impulse.ar(rate * Rand(0.93, 1.07), Rand(0, 1));
        time = Sweep.ar(trig, 1);
        // three pulses, 30 per second
        pulses = (time * 30 * pi).sin.squared * (time < 0.1);
        tone = SinOsc.ar(Rand(4100, 4900)) * pulses;
        Pan2.ar(tone, Rand(-1.0, 1.0)) * ExpRand(0.03, 0.25);
    });
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-crickets.mp3')
```

Try 12 and 35 degrees.

## Birds

Many bird calls are close to a pure tone with a rapidly changing pitch, so we are in the domain of [frequency modulation](sec-fm).
A single syllable is a sine wave that glides up or down, sometimes with a fast trill:

```isc
(
SynthDef(\bird, {
    arg out = 0, 
        freq = 3000, 
        sweep = 1.5, 
        trill = 30, 
        sustain = 0.1, 
        pan = 0, 
        amp = 0.3;
    var env, pitch, sig;
    env = EnvGen.kr(Env.sine(sustain));

    pitch = 
        freq * 
        XLine.kr(1, sweep, sustain) * 
        SinOsc.kr(trill).range(0.94, 1.06);

    sig = SinOsc.ar(pitch) * env * amp;
    sig = Pan2.ar(sig, pan);
    sig = FreeVerb2.ar(sig[0], sig[1], 0.15, 0.6, 0.5);
    DetectSilence.ar(sig.sum, doneAction: Done.freeSelf); // wait for the reverb
    Out.ar(out, sig);
}).add;
)
```

One syllable is not yet a song.
The magic comes from **repetition**: a bird chooses a syllable, repeats it a few times, pauses, and chooses another one.
This is easy to imitate with a [Routine](sec-routines-tasks):

```isc
(
~birds = fork {
    loop {
        var freq = exprand(2200, 5000), sweep = [0.6, 0.8, 1.3, 1.6].choose;
        var trill = [0, 0, 30, 60].choose, 
            dur = exprand(0.07, 0.25), 
            pan = rrand(-0.8, 0.8);

        rrand(2, 9).do {
            Synth(\bird, [
                    freq: freq, 
                    sweep: sweep, 
                    trill: trill, 
                    sustain: dur * 0.8, 
                    pan: pan
                ]
            );
            dur.wait;
        };
        rrand(0.3, 1.2).wait;
    }
};
)

~birds.stop;
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-birds.mp3')
```

## What the Spectrum Tells Us

The [spectrograms](sec-spectrogram) show how different these sounds are.
Rain, waves and fire fill large areas because they are based on noise.
In the rain you can see individual drops as vertical lines, and in the ocean the brightness follows the loudness of each wave.
The bubbles of the brook, the crickets and the birds are thin lines instead: they are close to pure tones.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-soundscapes-spectra
    caption: Spectrograms of the first seconds of each sound. Brighter areas are louder.
---
names = ['wind', 'rain', 'brook', 'thunder', 'ocean', 'fire', 'crickets', 'birds']
seconds = [8, 3, 3, 6, 16, 4, 3, 6]
fig, axs = plt.subplots(2, 4, figsize=(16, 7))
for ax, name, sec in zip(axs.flatten(), names, seconds):
    y, sr = librosa.load(f'../../../sounds/soundscape-{name}.mp3', sr=None, duration=sec)
    C = np.abs(librosa.stft(y, n_fft=1024, hop_length=256))
    librosa.display.specshow(librosa.amplitude_to_db(C, ref=np.max, top_db=70), sr=sr, hop_length=256, x_axis='time', y_axis='linear', cmap='magma', ax=ax)
    ax.set_ylim(0, 10000)
    ax.set_title(name)
    ax.set_xlabel('Time (s)')
    ax.set_ylabel('Frequency (Hz)' if name in ('wind', 'ocean') else '')
fig.tight_layout();
```

(sec-summer-night)=
## A Summer Night

Finally, let us put everything together.
We sit at a brook, crickets are chirping, some wind comes up, and a thunderstorm is approaching.

First evaluate the code of ``\crickets``, ``\brook``, ``\wind`` and ``\thunder`` above.
Then play the scene, which first stops the three continuous sounds and then lets them enter one after the other:

```isc
(
fork {
    [\wind, \brook, \crickets].do { |name| Ndef(name).stop };
    1.wait;
    Ndef(\crickets).play(vol: 0.3, fadeTime: 3);
    Ndef(\brook).play(vol: 0.5, fadeTime: 3);
    4.wait;
    Ndef(\wind).play(vol: 0.5, fadeTime: 4);
    8.wait;
    Synth(\thunder, [distance: 5000]);
    9.wait;
    Synth(\thunder, [distance: 2500]);
    7.wait;
    [\wind, \brook, \crickets].do { |name| Ndef(name).stop(fadeTime: 4) };
};
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/soundscape-night.mp3')
```

Two things help if you build your own scene.
First, think about the **distance** of each sound: quiet, dull sounds with more reverb move to the background, while loud, bright and dry sounds come to the front.
Second, leave some **space**: a scene with three sounds you can tell apart is more convincing than one in which eight sounds compete with each other.

Some ideas to go on:

+ Let the wind and the rain depend on the same variable such that gusts drive the rain.
+ Let the thunderstorm approach: decrease the distance with every thunder, and let the crickets fall silent when the rain starts.
+ Leave realism behind. What happens if the bubbles only use the frequencies of a scale, if it is 200 degrees Celsius, or if the waves break ten times per second?
