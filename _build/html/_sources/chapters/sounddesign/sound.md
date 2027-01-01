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

(sec-sound)=
# What Is Sound?

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
```

Before we design sounds, we should know what we are designing.
A sound has two sides.
On the one side, there is something physical that we can measure: air that moves.
On the other side, there is somebody who hears it.
Many words come in pairs because of this, one for each side:

| What we measure | What we hear |
|:----------------|:-------------|
| frequency | pitch |
| amplitude, intensity | loudness |
| spectrum | timbre |

The two sides are related, but they are never the same.

(sec-sound-waves)=
## Sound Waves

In nature, *sound* is produced by a vibrating object.
These vibrations cause air molecules to oscillate.
They bump into each other at some areas (compression) and tend to leave other areas (rarefaction).
A pattern of lower and higher molecule density emerges.

```{figure} ../../figs/sounddesign/terms/molecules-dark.png
---
width: 400px
name: fig-molecules
---
A pattern of lower and higher molecule density.
```

On a larger scale, this change in air pressure is a mechanical wave that travels from the vibrating object, called *oscillator*, to other objects.
The molecules themselves do not travel, they only swing back and forth.
What moves through the air is energy.

(sec-hearing-range)=
## The Hearing Range

The *hearing range* is the range of frequencies that a being can perceive.
For humans, it reaches from about 20 Hz to 20 kHz, and the upper limit falls with age.
Cats hear up to 75 kHz and bats up to 200 kHz.

Below 20 Hz, we no longer hear a continuous tone.
If the waveform has edges, we perceive separate beats or clicks instead.
Experimenting with low frequencies can be very fun!

```isc
// a triangle wave below the human hearing range
{ LFTri.ar(10 ! 2) * 0.25 }.play;
```

(sec-waveform)=
## Signals and Waveforms

A *signal* is a function that conveys information about a phenomenon.
In our case, it tells how the air pressure, or the position of the loudspeaker, changes over time.

The *waveform* of a signal is the shape of its graph.
Waveforms can be *periodic* or *aperiodic*.
A periodic waveform can be *simple* (a single sine wave) or *complex*, and an aperiodic waveform can be *continuous* (e.g. noise) or *transient* (e.g. an impulse).

The simplest and most fundamental waveform is a **sinusoid**

\begin{equation}
    y(t) = A \cdot \sin(2\pi \cdot (f \cdot t + \phi)).
\end{equation}

It has three parameters:

+ The **frequency** $f$ tells how often the waveform repeats itself per second. It is measured in hertz (Hz). The time of one repetition is the *period* $T = 1/f$.
+ The **amplitude** $A$ tells how far the waveform moves away from zero.
+ The **phase** $\phi$ tells at which point of the cycle the waveform starts.

(sec-pitch)=
## Pitch

The frequency of a waveform determines the *pitch* that we perceive.
The higher the frequency, the higher the pitch.

But we do not hear differences between frequencies, we hear *ratios*.
From 220 Hz to 440 Hz is one octave, and from 440 Hz to 880 Hz is also one octave, although the second step is twice as large.
Two tones that are one or more octaves apart sound so similar that we give them the same name.
To increase the pitch by $n$ octaves, we have to multiply the frequency by $2^n$.

More about this can be found in the section [Intervals](sec-intervals).

(sec-intensity)=
## Power, Intensity, and Decibels

The *sound power* is the energy per unit of time emitted by a sound source in all directions.
It is measured in watt (W), and it is surprisingly small.
A normal conversation has roughly the power of $10^{-5}$ watt, and even a complete concert orchestra emits only a few watts.

The *sound intensity* is sound power per unit area, i.e., watt per square meter.
The quietest sound we can perceive, the *threshold of hearing*, has an intensity of

\begin{equation}
    I_{TOH} = 10^{-12} \,\text{W/m}^2.
\end{equation}

At the other end, at the *threshold of pain*, we start suffering:

\begin{equation}
    I_{TOP} = 10 \,\text{W/m}^2.
\end{equation}

The second number is ten trillion times as large as the first one.
Nobody wants to calculate with such numbers, and our ears do not work like this either.
Therefore, we use a logarithmic scale and measure in *decibels* (dB):

\begin{equation}
    \text{dB}(I) = 10 \cdot \log_{10}\left( \frac{I}{I_{TOH}} \right).
\end{equation}

A decibel always compares two values.
Here, we compare with the threshold of hearing, so this threshold is at 0 dB:

| Sound | Level (approximately) |
|:------|:------|
| threshold of hearing | 0 dB |
| whispering | 15 dB |
| a library | 45 dB |
| a normal conversation | 60 dB |
| a toilet flushing | 75--85 dB |
| a noisy restaurant | 90 dB |
| a baby crying | 110 dB |
| a jet engine | 120 dB |
| a balloon popping next to your ear | 157 dB |

**Every increase of 3 dB represents a doubling of the sound intensity.**
However, this does not double the perceived loudness: as a rule of thumb, we need about 10 dB to perceive a sound as twice as loud.

### Decibels in SuperCollider

SuperCollider does not know how far you have turned up your loudspeakers.
Therefore, it compares with something else: 0 dB is an amplitude of 1, the largest value the sound card can play.
All sensible levels are *below* it and thus negative.

``dbamp`` converts decibels to an amplitude, and ``ampdb`` does the reverse:

```isc
0.dbamp;      // 1
(-3).dbamp;   // 0.70794578438414
(-6).dbamp;   // 0.50118723362727
(-20).dbamp;  // 0.1
0.5.ampdb;    // -6.0205999132796
```

Why does half the amplitude correspond to -6 dB and not to -3 dB?
Because the intensity grows with the *square* of the amplitude: half the amplitude gives only a quarter of the intensity.

Listen to the same tone four times.
It starts at -10 dB, then we go down by 3, by 10, and by 20 dB:

```isc
(
fork {
    [-10, -13, -20, -30].do { |level|
        {
            SinOsc.ar(400 ! 2) * level.dbamp * EnvGen.kr(Env.linen(0.02, 0.8, 0.05), doneAction: Done.freeSelf);
        }.play(fadeTime: 0);
        1.2.wait;
    };
};
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/sound-decibel.mp3')
```

The second tone has half the intensity of the first one, and yet it is only a little quieter.

(sec-loudness)=
## Loudness

*Loudness* is the subjective perception of sound intensity.
It also depends on the frequency and the duration of a sound, and on the age of the listener.
We perceive very low and very short sounds as less loud than others with the same intensity.
Our ears are most sensitive between 2 and 5 kHz, the range in which babies cry.

Therefore, two sounds can have the same amplitude but a very different loudness.
The loudness level is measured in *phon*.
If you balance the instruments of a piece, trust your ears more than the numbers, see [Mixing and Exporting](sec-mixing).

(sec-timbre)=
## Timbre

There is no single number that measures *timbre*, and it is hard to define it formally.
It is often referred to as the *color of a sound*, which does not explain anything but gives us an intuition.

Two different instruments can play the same note equally loud, and still we easily recognize which is which.
We may say that one of them sounds harsh, soft, or dull.
This is even true for two instruments of the same type, such as two violins.
What remains different when pitch, loudness, and duration are the same, is the timbre.

Most of it can be explained by the {term}`spectrum <Spectrum>` and how it changes over time.
Let us imagine that a signal is composed of a {term}`fundamental <Fundamental>` and many {term}`harmonics <Harmonics>` and inharmonics.
Each of them is a sine wave $h_i(t)$ with its own amplitude $A_i(t)$, which is a function over time.
The signal is the **superposition**, i.e., the sum, of all $h_i(t)$ for $i = 0, 1, \ldots$
There are infinitely many ways to choose the amplitudes, thus infinitely many different sounds that represent the same note.

For example, both of the following synths play the same note with the same envelope but have very different timbres:

```isc
{ SinOsc.ar(220 ! 2) * 0.5 * EnvGen.ar(Env.perc(0.01, 1.5), doneAction: Done.freeSelf) }.play(fadeTime: 0);
{ LFSaw.ar(220 ! 2) * 0.2 * EnvGen.ar(Env.perc(0.01, 1.5), doneAction: Done.freeSelf) }.play(fadeTime: 0);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/sound-timbre.mp3')
```

If we synthesize sound, we can achieve different timbres through:

1. the number and kind of harmonics or inharmonics of the signal, see [additive synthesis](sec-additive-synthesis),
2. [filters](sec-filters) and [resonance](sec-resonance), which weaken or strengthen parts of a rich signal,
3. [amplitude modulation (AM)](sec-am) and [frequency modulation (FM)](sec-fm), which create new {term}`partials <Partial>`, and
4. [envelopes](sec-envelopes), which change all of this during the note.

The following chapters are about nothing else.

## Exercises

1. Find the limits of your own hearing with ``{ SinOsc.ar(MouseX.kr(20, 20000, \exponential).poll ! 2) * 0.05 }.play``. Begin in the middle, and do not turn up the volume if you hear nothing.
2. Play a sine wave with 60 Hz and one with 3000 Hz, both with an amplitude of 0.1. Which one is louder? Does your answer change if you use headphones instead of the loudspeakers of your laptop?
3. By how many decibels do you have to reduce a tone until *you* find it half as loud?
4. Describe the timbre of three objects in your room without naming them. Can someone else guess what they are?
