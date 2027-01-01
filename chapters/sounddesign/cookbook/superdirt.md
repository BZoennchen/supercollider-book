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

(sec-superdirt-synths)=
# SuperDirt Synths

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
```

These synths are from the [SuperDirt](https://github.com/musikinformatik/SuperDirt/tree/develop) sampler designed for [TidalCycles](https://github.com/tidalcycles/tidal).
They cover a lot of what I would call basic sounds, thus it is a good idea to study what basic unit generators they rely on.
Note that I simplified them a bit such that no ``SuperDirt`` specific classes are required, e.g. I removed the ``DirtFreqScale`` unit generator which manipulates the fundamental frequency based on ``\speed``, ``\accelerate``, and ``\sustain``.

```isc
/*
Frequency scaler with speed like samples have it
Switch on by setting speedFreq > 0
Intermediate values scale proportionally
*/

DirtFreqScale : UGen {
    *kr { |speed = 1, accelerate = 0, sustain = 1, speedFreq|
        var speedTerm;
        speed = speed.abs;
        speedFreq = speedFreq ?? { \speedFreq.ir(1) };
        speedTerm = Line.kr(speed, speed * (accelerate + 1), sustain);

        // linear interpolation between a factor of 1 (speedFreq = 0)
        // and of speedTerm (speedFreq = 1)
        ^speedFreq * (speedTerm - 1) + 1
    }
}
```

In addition, I only list synths that do not require any extensions, and each of them reacts to ``\amp``.
The first part covers the drums and effects, the [second part](sec-superdirt-melodic) the melodic instruments.
You can find the unchanged source code [here](https://github.com/musikinformatik/SuperDirt/blob/develop/library/default-synths-extra.scd).
SuperDirt is free software published under the GNU General Public License (version 2 or later), and this also holds for the code on this page.

## supergong

`\supergong` is a sum of a fundamental frequency and 14 inharmonic frequencies, consisting of 15 simple sine waves in total.
The higher the frequency of a partial, the shorter its duration and the faster its amplitude decreases.  
This is achieved by the `tscale`, an array of floating-point numbers.
The implemented formula is:

$$\frac{100}{f} \cdot h_i^{-2+\text{clip}(d, 0, 2)}$$

where $f$ is the fundamental frequency `\freq`, $d$ is the `\decay`, and $h_i$ is the $i$-th harmonic.
Clipping serves as a safeguard to keep values within a reasonable range.
For $d = 0$ the value decreases quadratically with $h_i$, for the default $d = 1$ it is proportional to $1/h_i$, and for $d = 2$ all partials last equally long.
Thus, if $d < 2$, the duration defined by `tscale` is shorter for higher frequencies.
This models the natural phenomenon that high frequencies decay faster than low frequencies.
The array `ascale` determines the loudness of the partials: for `\voice` equal to 0 all of them are equally loud, and for larger values, higher partials become louder.

A percussive envelope is used.
`clip` ensures that `\decay` remains in the range [0, 2] and `\voice` in the range [0, 4].
The larger the `\decay`, the longer the attack and release times.
Similarly, the larger the `\voice`, the brighter the sound.

Effectively, this generates a metallic, inharmonic sound.

Each partial has its own envelope, thus none of them can tell us when the whole sound is over.
SuperDirt takes care of this by itself, but here we need [DetectSilence](https://doc.sccode.org/Classes/DetectSilence.html) to free the synth.

```isc
(
SynthDef(\supergong, {
    // lowest modes for clamped circular plate
    var harmonics = [
        1.000,  2.081,  3.414,  3.893,  4.995,  
        5.954,  6.819,  8.280,  8.722,  8.882, 
        10.868, 11.180, 11.754, 13.710, 13.715
    ];

    var tscale = 100.0 / \freq.kr(440) / (harmonics**(2-clip(\decay.kr(1), 0, 2)));
    var ascale = harmonics**clip(\voice.kr(0),0,4);
    var sound = Mix.arFill(15, {arg i;
        var env = EnvGen.ar(
            Env.perc(
                attackTime: 0.01*tscale[i], 
                releaseTime: 0.5*tscale[i], 
                level: 0.2*ascale[i]), 
            timeScale: \sustain.kr(1)*5);
        
        var sig = SinOsc.ar(\freq.kr(440) * harmonics[i]);
        env * sig
    });
    sound = sound * \amp.kr(1);
    DetectSilence.ar(sound + Impulse.ar(0), doneAction: 2);
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0)));
}).add
);
```

```isc
(
Pbind(
    \instrument, \supergong,
    \scale, Scale.majorPentatonic,
    \degree, Pseq([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]),
    \amp, 0.8,
    \dur, 0.5,
    \sustain, 1.0
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/supergong.mp3'
ipd.Audio(audio_path)
```

## super808

``\super808`` is a vaguely 808-ish kick drum based on a [SinOscFB](https://doc.sccode.org/Classes/SinOscFB.html), that is, a sine oscillator that has phase modulation feedback; its output plugs back into the phase input where the ``feedback`` argument controls the amplitude of phase feedback in radians.
As usual, ``\sustain`` controls the overall duration.
[LPF](https://doc.sccode.org/Classes/LPF.html) filters very high frequencies to reduce the glitchiness of the sound.
The frequency is modulated using [XLine](https://doc.sccode.org/Classes/XLine.html) which generates an exponential curve from the start value to the end value.
The start frequency is exponentially mapped from [10;2000] to [1000;8000] but it ends always at the fundamental frequency.
``\rate`` controls the duration of the frequency sweep.

```isc
(
SynthDef(\super808, {
    var env, sound, freq, mod;
    env = EnvGen.ar(Env.linen(
        attackTime: 0.01, 
        sustainTime: 0, 
        releaseTime: 1, 
        level: 0.3,
        curve: -3),
    timeScale: \sustain.kr(1), doneAction: 2);
    env = env * \amp.kr(1.0);

    mod = XLine.ar(
        start: \freq.kr(440).expexp(10, 2000, 1000, 8000), 
        end: \freq.kr(440), 
        dur: 0.025/\rate.kr(1));
    sound = LPF.ar(in: SinOscFB.ar(freq: mod, feedback: \voice.kr(0)), freq: 9000);
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env));
}).add
);
```

```isc
(
Pbind(
    \instrument, \super808,
    \freq, Pshuf(Array.series(80, 40, 1)).midicps,
    \dur, 0.125,
    \sustain, 0.25,
    \voice, Pwhite(0.0, 1.0, inf),
    \amp, 0.5
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/super888.mp3'
ipd.Audio(audio_path)
```

## supersiren

The ``\supersiren`` [SynthDef](https://doc.sccode.org/Classes/SynthDef.html) creates a dynamic siren sound by

+ Using a variable-width sawtooth wave ([VarSaw](https://doc.sccode.org/Classes/VarSaw.html)) as the sound source.
+ Modulating the amplitude with an envelope that defines the overall shape and duration of the sound.
+ Modulating the frequency with another envelope to create a rising and falling pitch effect.
+ Adjusting the width of the sawtooth wave over time to add variation to the sound.


```isc
(
SynthDef(\supersiren, {
    var env, sound, freqmod;
    env = EnvGen.ar(
        Env.linen(0.05, 0.9, 0.05, 1, -2), 
        timeScale: \sustain.kr(1), 
        doneAction:2
    );
    env = env * \amp.kr(1);

    freqmod = EnvGen.kr(
        Env.linen(0.25, 0.5, 0.25, 3, 0),
        timeScale: \sustain.kr(1), 
        doneAction:2
    );

    sound = VarSaw.ar(
        freq: \freq.kr(440) * (1.0 + freqmod),
        width: Line.kr(0.05, 1, \sustain.kr(1))
    );

    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env));
}).add
);
```

```isc
(
Pbind(
    \instrument, \supersiren,
    \freq, Pseq([60, 62, 65, 60, 55], 3).midicps,
    \dur, 0.25,
    \sustain, 0.15,
    \amp, 0.3
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/supersiren.mp3'
ipd.Audio(audio_path)
```

## superkick

The `\superkick` is based on [Rumble-San's implementation](https://blog.rumblesan.com/post/53271713518/drum-sounds-in-supercollider-part-1) as a starting point.
The [SinOsc](https://doc.sccode.org/Classes/SinOsc.html) generates the bass, and the [WhiteNoise](https://doc.sccode.org/Classes/WhiteNoise.html) combined with a [Line](https://doc.sccode.org/Classes/Line.html) envelopes the percussive click.
`\n` controls the kick frequency in a nonstandard way, subtracting 25.5 from the MIDI note `\n`.
Note that in Tidal, `\n` usually controls the pitch and is assumed to be a MIDI note.
`\sustain` affects the overall envelope's duration.
`\pitch1` affects the click frequency by letting higher frequencies through the filter, and `\decay` changes the click duration relative to the overall timescale.

```isc
(
SynthDef(\superkick, {
    var env, sound, dur, clickdur, envFilter;
    env = EnvGen.ar(
        Env.linen(
            attackTime: 0.01, 
            sustainTime: 0, 
            releaseTime: 0.5, 
            level: 1, 
            curve: -3), 
        timeScale: \sustain.kr(1), doneAction:2);

    sound = SinOsc.ar((\n.kr(60) - 25.5).midicps);
    clickdur = 0.02 * \sustain.kr(1) * \decay.kr(1);
    envFilter = Line.ar(start: 1, end: 0, dur: clickdur);
    sound = sound + (LPF.ar(
        in: WhiteNoise.ar(1), 
        freq: 1500*\pitch1.kr(1)) * envFilter);
    sound = sound * \amp.kr(1);

    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env));
}).add
);

```

```isc
(
Pbind(
    \instrument, \superkick,
    \n, Pshuf(Array.series(80, 40, 0.5)),
    \dur, 0.125,
    \sustain, 0.25,
    \pitch1, Pwhite(0.5, 3.0, inf),
    \decay, Pwhite(0.5, 1.5, inf),
    \amp, 0.5
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/superkick.mp3'
ipd.Audio(audio_path)
```

## superclap

The ``superclap`` represents a clap sound which is created by layering multiple instances of the filtered noise with slight delays to simulate the sound of multiple hands clapping.
We mix 4 copies of the enclosed sound within ``Mix``.
Each envelope within the sum has an initial delay ``spr*(i**(\n.kr(0).clip(0,5)+1))``, instantaneous attack, brief sustain, and quick release for each copy.
``spr`` determines the base delay time, calculated as ``0.005 * \delay.kr(1)``.
``i**(\n.kr(0).clip(0,5)+1)`` scales the delay for each instance using the ``\n`` argument, which is clipped between 0 and 5 to ensure a reasonable range.

```isc
(
SynthDef(\superclap, {
    var env, sound;
    var spr = 0.005 * \delay.kr(1);
    env = EnvGen.ar(Env.linen(0.01, 0, 0.6, 1, -3), 
        timeScale: \sustain.kr(1), 
        doneAction:2
    );

    sound = BPF.ar(
        LPF.ar(
            in: WhiteNoise.ar, 
            freq: 7500 * \pitch1.kr(1)
        ),
        freq: 1500 * \pitch1.kr(1));

    sound = Mix.arFill(4, { arg i; 
        sound * 0.5 * EnvGen.ar(
            Env(
                levels:[0, 0, 1, 0],
                times: [spr*(i**(\n.kr(0).clip(0,5)+1)), 0, 0.04 / \rate.kr(1)]
            )
        );
    });
    sound = sound * \amp.kr(1);
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env));
}).add
);

```

```isc
(
Pbind(
    \instrument, \superclap,
    \n, Pdup(5, Pshuf([0,1,2,3,4])),
    \dur, 0.25,
    \sustain, 0.15,
    \pitch1, Pwhite(0.1, 3.0, inf),
    \amp, 0.8
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/superclap.mp3'
ipd.Audio(audio_path)
```

## superhat

``\superhat`` is a hi-hat using [Rumble-San's implementation](https://blog.rumblesan.com/post/53271713518/drum-sounds-in-supercollider-part-1) as a starting point.
``(\n/5 + 1).wrap(0.5,2)`` makes sure that the result is in [0.5;2].
As stated in the source code: using ``\n`` in a weird way to provide some variation on the frequency.
In Tidal, ``n`` is the number of a note or a sample, so ``n "0 1 2"`` plays three different samples of a kit, or, in this case, three variations of the hi-hat.
Looking at the formula, it is clear that ``freq`` is in [1000;4000].
And the [WhiteNoise](https://doc.sccode.org/Classes/WhiteNoise.html) is filtered by a low- and highpass filter where the cutoff frequency depends on ``freq``.
The envelope has a short attack, no sustain and a ``releaseTime`` of ``0.3``.
It is basically a percussive envelope and equal to ``Env.perc(0.01, 0.3, 1, -3)``.

```isc
(
SynthDef(\superhat, {
    var env, sound, freq;
    env = EnvGen.ar(
        Env.linen(
            attackTime: 0.01, 
            sustainTime: 0, 
            releaseTime: 0.3, 
            level: 1, 
            curve: -3), 
        timeScale: \sustain.kr(1), doneAction:2);
    freq = 2000 * (\n.kr(10)/5 + 1).wrap(0.5,2);
    sound = HPF.ar(LPF.ar(WhiteNoise.ar(1), 3*freq), freq);
    sound = sound * \amp.kr(1);
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env));
}).add
);
```

```isc
(
Pbind(
    \instrument, \superhat,
    \n, Pwhite(1.0, 4.0, length: 50),
    \dur, 0.25,
    \sustain, Pwhite(0.1, 1.0),
    \amp, 1.0
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/superhat.mp3'
ipd.Audio(audio_path)
```

## supersnare

The ``\supersnare`` is quite similar to the ``\superhat`` but also quite different.
The sound is the sum of two parts: a [Pulse](https://doc.sccode.org/Classes/Pulse.html) filtered by an [LPF](https://doc.sccode.org/Classes/LPF.html) where the cutoff frequency decreases over time, and a [WhiteNoise](https://doc.sccode.org/Classes/WhiteNoise.html) filtered by an [HPF](https://doc.sccode.org/Classes/HPF.html) with a cutoff frequency of 500 Hz and a [BPF](https://doc.sccode.org/Classes/BPF.html) with a center frequency of 1500 Hz.

In addition, the amplitude of the second part, i.e. the noise, drops depending on ``\decay`` while the filter cutoff of the first part decreases from 1030 to 30 Hz in ``0.2* \sustain`` seconds.
Thus, the pulse loses its high frequencies over time.
Again, ``\n`` brings in some variations and is bound to [0.5;2].
The ``releaseTime`` is doubled compared to ``\superhat``.

```isc
(
SynthDef(\supersnare, {
    var env = EnvGen.ar(
        Env.linen(
            attackTime: 0.01, 
            sustainTime: 0, 
            releaseTime: 0.6, 
            level: 1, 
            curve: -3), 
        timeScale: \sustain.kr(1), doneAction:2);
    var freq = 100 * (\n.kr(5)/5+1).wrap(0.5,2);
    var mod = Line.ar(start: 1030, end: 30, dur: 0.2*\sustain.kr(1));
    var env2 = Line.ar(start: 1, end: 0, dur: 0.2 *\decay.kr(1));
    var sound1 = LPF.ar(in: Pulse.ar(freq), freq: mod);
    var sound2 = BPF.ar(in: HPF.ar(
        in: WhiteNoise.ar(1), 
        freq: 500), freq: 1500) * env2;
    var sound = sound1 + sound2;
    sound = sound * \amp.kr(1);
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env));
}).add
);
```

```isc
(
Pbind(
    \instrument, \supersnare,
    \n, Pwhite(1.0, 4.0, length: 50),
    \dur, 0.25,
    \sustain, Pwhite(0.1, 1.0),
    \amp, 1.0,
    \decay, Pwhite(0.1, 1.0)
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/supersnare.mp3'
ipd.Audio(audio_path)
```

(sec-superdirt-melodic)=
## Melodic Synths

The remaining synths play melodies, basses, and chords.
Many of them follow a common scheme:

+ They have a fixed duration given by ``\sustain``. Hence, there is no ``gate``.
+ ``\decay`` lowers the volume after the attack: a value of 0 gives us an organ-like, and a value close to 1 a plucked sound.
+ ``\voice`` changes the character. What exactly it does depends on the synth.

I had to rename one argument.
In SuperDirt, some synths have an argument ``detune``, but SuperCollider's own [events](sec-playing-events) already use this key and set it to 0.
If we play such a synth with a ``Pbind``, its default value never has a chance.
Therefore, I call it ``\spread``.

### supermandolin

``\supermandolin`` is a small [physical model](sec-pm).
A short burst of noise, the pluck, is sent into two [comb filters](sec-ff-comb-filter), the strings.
The delay time is the period of the note, so whatever is in the burst repeats with the desired pitch.
Since a mandolin has *pairs* of strings, the two delay lines are slightly detuned.

```isc
(
SynthDef(\supermandolin, {
    var freq = \freq.kr(440), 
        sustain = \sustain.kr(1), 
        spread = \spread.kr(0.2) / 100;
    var env, pluck, sound;
    env = EnvGen.ar(
        Env.linen(0.002, 0.996, 0.002, 1, -3), 
        timeScale: sustain, 
        doneAction: 2
    );
    pluck = Decay.ar(
        Impulse.ar(0, 0, 0.1), 
        0.1 * freq.cpsmidi / 69
    ) * WhiteNoise.ar;
    sound = CombL.ar(
        pluck, 
        0.05, 
        freq.reciprocal * [1 - spread, 1 + spread], sustain
    ).sum;
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env * \amp.kr(1)));
}).add;
)
```

```isc
(
Pbind(
    \instrument, \supermandolin,
    \midinote, Pseq([
        [45, 57], 
        64, 69, 72, 71, 69, 64, 60, 
        [43, 55], 
        62, 67, 71, 69, 67, 62, 59, 
        [45, 52, 57, 60, 64]]
    ),
    \dur, Pseq([Pseq([0.22], 16), 2]),
    \sustain, 1.5,
    \strum, 0.02,
    \amp, 1.2
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/supermandolin.mp3')
```

### supersquare

``\supersquare`` is inspired by Moog synthesizers: two [square waves](sec-square-wave), the second one an octave below, go through a resonant [low-pass filter](sec-lowpass-filter) whose cutoff frequency is moved by an {term}`LFO <Low frequency oscillator (LFO)>`.
``\voice`` is the pulse width.
Note that all frequencies are derived from the pitch: the cutoff frequency is 10 times the fundamental, and the LFO runs at 1/64 of it.
So the timbre stays the same for all notes, but high notes wobble faster than low ones.

```isc
(
SynthDef(\supersquare, {
    var freq = \freq.kr(440), 
        sustain = \sustain.kr(1), 
        decay = \decay.kr(0), 
        voice = \voice.kr(0.5);
    var env, low, high, sound;
    env = EnvGen.ar(
        Env.pairs([
            [0, 0], 
            [0.05, 1], 
            [0.2, 1 - decay], 
            [0.95, 1 - decay], 
            [1, 0]
        ], -3),
        timeScale: sustain, doneAction: 2);
    low = min(freq * 10 * \pitch1.kr(1), 18000);
    high = min(low * (\lfo.kr(1) + 1), 18000);
    sound = 
        (0.7 * Pulse.ar(freq, voice)) + 
        (0.3 * Pulse.ar(freq / (2 ** (\semitone.kr(12) / 12)), voice));
    sound = MoogFF.ar(
        sound, 
        SinOsc.ar(freq / 64 * \rate.kr(1)).range(low, high), 
        \resonance.kr(0.2) * 4
    );
    sound = sound.tanh * 2;
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env * \amp.kr(1)));
}).add;
)
```

```isc
(
Pbind(
    \instrument, \supersquare,
    \midinote, Pseq([33, 33, 45, 33, 36, 38, 40, 43], 4),
    \voice, Pseq([Pseq([0.5], 16), Pseq([0.1], 16)]),
    \pitch1, Pgeom(0.2, 1.07, 32),
    \resonance, 0.5,
    \decay, 0.6,
    \dur, 0.2,
    \sustain, 0.18,
    \amp, 1
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/supersquare.mp3')
```

### supervibe

``\supervibe`` simulates a vibraphone by [additive synthesis](sec-additive-synthesis).
The bars of a vibraphone are carved such that their second partial is exactly two octaves above the fundamental, i.e., 4 times its frequency, and the next one about 10 times.
Three very high partials exist only for the first 20 milliseconds: they are the mallet.
The motor-driven discs of the instrument are imitated by a {term}`tremolo <Tremolo>` with 7 Hz.
A higher ``\velocity`` makes the sound mainly brighter, not louder.

```isc
(
SynthDef(\supervibe, {
    var freq = \freq.kr(440), 
        sustain = \sustain.kr(1), 
        velocity = \velocity.kr(1), 
        damp = exp(\decay.kr(0).neg);
    var env, tremolo, decays, sound, mallet;
    env = EnvGen.ar(
        Env.linen(0.001, 0.998, 0.001), 
        timeScale: sustain, 
        doneAction: 2
    );
    tremolo = SinOsc.kr(
        \modfreq.kr(7), 
        Rand(0, 2pi)).range(1 - ([0.5, 0.3, 0.3, 0.5] * \modamp.kr(1)), 
        1
    );
    decays = [1, 0.7 * damp, 0.5 * damp, 0.4 * damp];

    sound = 
        SinOsc.ar(freq * [1, 4, 10, 13.75]) * 
        [1, 1.1 * velocity, 0.6 * velocity.squared, 0.5 * velocity] * 
        0.3;

    sound = 
        sound * 
        XLine.ar(1e-6, 1, 1 / (freq * [1, 4, 10, 13.75])) * 
        XLine.ar(1, 1e-6, decays * 4 * sustain) * tremolo;

    mallet = 
        SinOsc.ar(freq * [19.2, 20, 21.2]) * 
        XLine.ar(0.3 * (velocity + 1e-6), 1e-6, 0.02);

    sound = sound.sum + mallet.sum;
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env * \amp.kr(1)));
}).add;
)
```

```isc
(
Pbind(
    \instrument, \supervibe,
    \midinote, Pseq([
        [57, 64, 67, 72], 
        76, 74, 72, 
        [55, 62, 65, 71], 
        74, 71, 67, 
        [53, 60, 64, 69], 
        72, 69, 64, 
        [52, 59, 62, 67, 72]
    ]),
    \dur, Pseq([Pseq([0.6, 0.3, 0.3, 0.6], 3), 3]),
    \sustain, 3,
    \velocity, Pwhite(0.4, 0.9),
    \amp, 0.35
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/supervibe.mp3')
```

### superhammond

The Hammond organ is an additive synthesizer from 1935.
For each note, nine tones can be mixed by *drawbars* with the positions 0 to 8, and in this implementation, each step doubles the amplitude.
``\voice`` selects one of ten well-known settings, and values between two whole numbers blend the settings.

Two imperfections of the original are part of its charm and are reproduced here: the *key click*, a short burst of noise at the beginning, and frequencies such as 2.9976 instead of 3, because the tones were made by cogwheels, and a wheel cannot have an arbitrary number of teeth.
The all-pass filter at the end, modulated with 7 Hz, imitates the vibrato.

```isc
(
SynthDef(\superhammond, {
    var freq = \freq.kr(440), sustain = \sustain.kr(1);
    var ramp, env, freqs, amps, click, sound;
    ramp = (sustain / 2).clip(0, 0.005);
    env = EnvGen.ar(Env.linen(ramp, sustain - (2 * ramp), ramp), doneAction: 2);

    freqs = [0.5, 1.4988, 1, 2, 2.9976, 4, 5.0409, 5.9953, 8] * freq;
    freqs = 2 ** (freqs < 63) * freqs;       // the lowest and
    freqs = freqs / (2 ** (freqs > 6000));   // the highest tones do not exist,
    freqs = freqs / (2 ** (freqs > 6000));   // use their octaves

    amps = SelectX.kr(\voice.kr(0), [
        [1, 4, 5, 4, 3, 1, 0, 0, 0],  // 0: bass violin
        [0, 0, 8, 0, 4, 0, 0, 0, 0],  // 1: tibia
        [0, 7, 8, 1, 2, 0, 0, 0, 0],  // 2: bassoon
        [0, 0, 7, 8, 8, 8, 8, 7, 2],  // 3: french trumpet
        [4, 0, 5, 5, 4, 5, 3, 3, 6],  // 4: string ensemble
        [8, 8, 5, 3, 2, 4, 5, 8, 8],  // 5: blues
        [8, 8, 8, 0, 0, 0, 0, 0, 3],  // 6: jazz 1
        [8, 8, 8, 8, 8, 8, 8, 8, 8],  // 7: full shout
        [8, 0, 0, 0, 0, 0, 8, 8, 8],  // 8: bro' jack
        [0, 0, 8, 8, 0, 0, 0, 0, 0]   // 9: jazz 2
    ]);
    amps = 2 ** (amps - [0, 0, 0, 0, 0, 0, 0.5, 1, 1.5] - 8);

    click = WhiteNoise.ar(1) * XLine.ar(1, 1e-6, 0.1);
    sound = 0.5 * SinOsc.ar(
        freqs * (2 * click + 1), 
        { Rand(0, 2pi) } ! 9, amps / amps.sum
    ).sum;
    
    sound = 
        sound + 
        BAllPass.ar(
            sound,
            1000 * LFTri.kr(
                \vrate.kr(7), 
                0, 
                \vibrato.kr(0.5) / 2, 1)
            );
    Out.ar(\out.kr(0), Pan2.ar(sound, \pan.kr(0), env * \amp.kr(1)));
}).add;
)
```

The same three chords with the settings 1 (tibia), 6 (jazz), and 7 (full shout):

```isc
(
Pbind(
    \instrument, \superhammond,
    \midinote, Pseq([
        [45, 60, 64, 67], 
        [50, 60, 65, 69], 
        [40, 59, 62, 68]], 3
    ),
    \voice, Pdup(3, Pseq([1, 6, 7])),
    \dur, Pseq([0.6, 0.6, 1.2], 3),
    \legato, 0.9,
    \amp, 0.3
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/superhammond.mp3')
```

### superhoover

The *hoover* got its name because it sounds like a vacuum cleaner.
It started as a preset of the Roland Alpha Juno, and since Joey Beltram's *Mentasm* (1991) it belongs to techno and rave music.

Its core is a sawtooth wave which is chopped by a [square wave](sec-square-wave) with a changing pulse width.
This is done in three octaves at once, and three slow vibratos detune the result.
At the end, two equalizers emphasize the high frequencies, and two moving delay lines work as a *chorus*, see [String Ensemble](sec-pads-strings).
``\slide`` determines how far the pitch glides at the beginning.

```isc
(
SynthDef(\superhoover, {
    var freq = \freq.kr(440), 
        sustain = \sustain.kr(1), 
        decay = \decay.kr(0);
    var env, glide, width, sound;
    env = EnvGen.ar(
        Env.pairs([
            [0, 0], 
            [0.03, 1], 
            [0.2, 1 - decay], 
            [0.95, 1 - decay], 
            [1, 0]],
         -1),
        timeScale: sustain, doneAction: 2);
    glide = EnvGen.ar(Env.perc(0.05, 0.3, 1, \lin), timeScale: sustain) * (\slide.kr(0) / -4) + 1;
    freq = 
        freq * 
        glide * 
        SinOsc.kr([2.94, 3.0, 3.07], [3.0, 5.5, 1.2]).exprange(0.995, 1.005);

    width = SinOsc.kr([1.3, 2.9, 4.4]).range(1/8, 7/8);
    sound = LFSaw.ar(freq * [0.25, 0.5, 1], [1, 1.01, 1.02]).range(0, 1);
    sound = sound * (1 - LFPulse.ar(freq * [0.5, 1, 2], 0, width));
    sound = (sound * [1, 0.9, 1.1]).sum * 0.15;
    sound = sound + LFPar.ar(freq * 0.25, 0, 0.1).sum;

    sound = BPeakEQ.ar(sound, 6000, 1, 3);
    sound = BPeakEQ.ar(sound, 3500, 1, 6);
    sound = 
        sound.dup + 
        CombC.ar(
            sound.dup, 
            1/200, 
            SinOsc.kr(3, [0.5pi, 1.5pi]).range(1/300, 1/200),
            0
        );
    sound = LeakDC.ar(sound) * 1.4;
    Out.ar(\out.kr(0), Balance2.ar(sound[0], sound[1], \pan.kr(0), env * \amp.kr(1)));
}).add;
)
```

```isc
(
Pbind(
    \instrument, \superhoover,
    \midinote, Pseq([69, 69, 72, 69, 67, 69, 76, 74, 69]),
    \dur, Pseq([0.5, 0.25, 0.5, 0.25, 0.5, 0.5, 0.75, 0.75, 2]),
    \legato, 1,
    \slide, Pseq([1, 0, 0, 0, 0, 0, 1, 0, 2]),
    \amp, 0.5
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/superhoover.mp3')
```

### supercomparator

Here is a trick we have not seen before.
``\supercomparator`` asks for each sample: *is the wave greater than another, very slow wave?*
The answer is either 1 or 0, so the result is a pulse wave whose width is moved by the slow wave.
It does this with 16 different slow waves and spreads the results from left to right.
A single oscillator turns into an ensemble, even though nothing is detuned!
For higher values of ``\voice`` the comparison waves get faster, and the sound becomes breathy.

```isc
(
SynthDef(\supercomparator, {
    var freq = \freq.kr(440), 
        sustain = \sustain.kr(1), 
        decay = \decay.kr(0), 
        lfo = \lfo.kr(1);
    var env, wave, speeds, sound, cutoff;
    env = EnvGen.ar(
        Env.pairs([
            [0, 0], 
            [0.05, 1], 
            [0.2, 1 - decay], 
            [0.95, 1 - decay], 
            [1, 0]], 
        -3),
        timeScale: sustain, doneAction: 2);
    wave = VarSaw.ar(freq, 0, Line.ar(0, 1, sustain));
    speeds = [
        1.000, 2.188, 5.091, 8.529, 8.950, 9.305, 13.746, 14.653,
        19.462, 22.003, 24.888, 25.991, 26.085, 30.509, 33.608, 35.081
    ] ** (\voice.kr(0.5) / 5);
    sound = Splay.ar(wave > LFTri.ar(speeds));

    cutoff = 
        (\pitch1.kr(1) * 4 * freq) + 
        SinOsc.ar(freq / 64 * \rate.kr(1), 0, lfo * freq / 2) + 
        LFNoise2.ar(1, lfo * freq);

    sound = MoogFF.ar(
        LeakDC.ar(sound), 
        cutoff.clip(20, 18000), 
        \resonance.kr(0.5) * 4
    ) * 0.5;

    Out.ar(
        \out.kr(0), 
        Balance2.ar(sound[0], 
        sound[1], 
        \pan.kr(0), 
        env * \amp.kr(1))
    );
}).add;
)
```

```isc
(
Pbind(
    \instrument, \supercomparator,
    \midinote, Pseq([
        [45, 57, 60, 64], 
        [41, 57, 60, 65], 
        [48, 55, 64, 67], 
        [43, 55, 59, 62]
    ]),
    \voice, Pseq([0.5, 0.5, 4, 8]),
    \dur, 2,
    \legato, 1,
    \amp, 0.35
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/supercomparator.mp3')
```

### superzow

``\superzow`` mixes three waves with almost the same frequency.
One of them is subtracted, and two of them are delayed by a time that grows during the note.
So the waves slowly drift apart, some partials cancel each other out, others return, and we hear the typical sweep of a *phaser*, see also [Inverse Systems and All-Pass Filters](sec-inverse-systems).
``\slide`` controls how fast this happens.

```isc
(
SynthDef(\superzow, {
    var freq = \freq.kr(440), 
        sustain = \sustain.kr(1), 
        decay = \decay.kr(0);
    var slide = \slide.kr(1), spread = \spread.kr(1) / 100;
    var env, width, waves, sound;
    env = EnvGen.ar(
        Env.pairs([
            [0, 0], 
            [0.07, 1], 
            [0.2, 1 - decay], 
            [0.95, 1 - decay], 
            [1, 0]], 
        -1),
        timeScale: sustain, doneAction: 2);
    width = Line.ar(0, 0.5, sustain * 20 / slide);
    waves = VarSaw.ar(freq * [1, 1 + spread, 1 - spread], 0, width);
    sound = waves[0]
        - DelayN.ar(waves[1], 0.2, Line.ar(0, 1, 5 * sustain / slide) / freq)
        + DelayN.ar(waves[2], 0.2, Line.ar(0, 1, 20 * sustain / slide) / freq);
    Out.ar(\out.kr(0), Pan2.ar(sound / 2, \pan.kr(0), env * \amp.kr(1)));
}).add;
)
```

```isc
(
Pbind(
    \instrument, \superzow,
    \midinote, Pseq([33, 36, 31, 33]),
    \slide, Pseq([1, 1, 5, 20]),
    \dur, 2,
    \legato, 1,
    \amp, 0.35
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/superzow.mp3')
```

## A Small Beat

These synths were made to be used together.
Here are six of them in eight bars:

```isc
(
Ppar([
    Pbind(
        \instrument, \superkick, \n, 60, 
        \dur, Pseq([1], 32), \sustain, 0.6, \amp, 0.5
    ),
    
    Pbind(
        \instrument, \superclap, \n, 0, 
        \dur, Pseq([Rest(1), 1], 16), \sustain, 0.5, \amp, 0.5
    ),
    
    Pbind(
        \instrument, \superhat, \n, 5, 
        \dur, Pseq([Rest(0.5), 0.25, 0.25], 32), 
        \sustain, Pseq([0.1, 0.8, 0.3], inf), 
        \amp, 0.2
    ),

    Pbind(
        \instrument, \supersquare,
        \midinote, Pseq(
            [Pseq([33, 33, 45, 33, 43], 4), 
            Pseq([29, 29, 41, 29, 40], 2), 
            Pseq([31, 31, 43, 31, 35], 2)]
        ),
        \dur, Pseq([0.75, 0.75, 0.5, 1, 1], inf),
        \pitch1, 0.35, \resonance, 0.4, \decay, 0.5, \legato, 0.7, \amp, 0.5
    ),
    Pbind(
        \instrument, \superhammond,
        \midinote, Pdup(4, Pseq([
            [57, 60, 64, 67], 
            [57, 60, 64, 67], 
            [57, 60, 65, 69], 
            [55, 59, 62, 69]
        ])),
        \dur, Pseq([Rest(0.5), 1.5, 1.75, 4.25], inf),
        \voice, 6, \sustain, 0.2, \amp, 0.22
    ),
    Pbind(
        \instrument, \supervibe,
        \midinote, Pseq([\rest, 76, 74, 72, 69, 72, 74, 71]),
        \dur, Pseq([16, 1.5, 1.5, 3, 2, 1.5, 1.5, 5]),
        \sustain, 2, \velocity, 0.6, \amp, 0.22
    )
]).play(TempoClock(122/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/superdirt-beat.mp3')
```

## And the Others?

The library contains even more synths.
The following ones also work without any extensions, and it is a good exercise to translate them yourself.
Replace ``DirtPan`` by ``Pan2``, remove ``DirtFreqScale``, and beware of ``detune``:

+ ``\superfork``: a tuning fork made of four sine waves,
+ ``\superreese``: a dark bass made of two detuned waves and a lot of distortion,
+ ``\supertron``: a square wave that modulates its own pulse width by feedback,
+ ``\superstatic``: a radio between two stations,
+ ``\supergrind``, ``\superprimes``, and ``\superwavemechanics``: three experimental textures,
+ ``\soskick``, ``\sossnare``, ``\sostoms``, and ``\soshats``: another drum kit, based on phase modulation.

For ``\superpiano``, ``\superhex``, ``\supersaw``, ``\superpwm``, ``\superchip``, ``\supernoise``, and ``\superfm``, you need the [sc3-plugins](https://github.com/supercollider/sc3-plugins).

If you want to go the other way and use your own ``SynthDef`` in Tidal, have a look at the section [TidalCycles](../../supercollider/live-coding/6-tidal.md).
