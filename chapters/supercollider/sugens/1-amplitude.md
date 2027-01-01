(sec-amplitude)=
# Amplitude

In the description of the [UGen](https://doc.sccode.org/Classes/UGen.html) called [Amplitude](https://doc.sccode.org/Classes/Amplitude.html) we find the following statement:

>Tracks the peak amplitude of a signal.

I had a hard time to understand what is going on here, especially how one should deal with the arguments ``attackTime`` and ``releaseTime``.
Why is this [UGen](https://doc.sccode.org/Classes/Amplitude.html)  even helpful?
Isn't the amplitude of a signal $y(t)$ defined by $|y(t)|$?

Well THE amplitude is not clearly defined at all.
Instead we are dealing with different kinds of amplitudes.
For example, we say that the following signal 

```isc
({
    var freq = 400;
    var attackTime = 0.1;
    var releaseTime = 0.2;
    var env = EnvGen.ar(Env.perc(attackTime: attackTime, releaseTime: releaseTime));
    var sig = SinOsc.ar(freq) * env;
    sig
}.plot(0.4);
)
```

has an amplitude of ``1.0``.

```{figure} ../../../figs/supercollider/ugens/amplitude-sine.png
---
width: 800px
name: fig-amplitude-sine
---
A modulated amplitude of a sine wave. We say that this signal has an amplitude of 1.0.
```

What we actually mean is the **maximum amplitude of the signal**:

\begin{equation}
\max\limits_{t \in ]-\infty; +\infty[ } |y(t)|.
\end{equation}

Ok, but there is more.
What about the perceived amplitude of a signal.
In the example above, we can perceive that the sound gets louder over a time of 0.1 seconds and decays away in 0.2 seconds.

For an increasing and decaying signal we could compute each local maxima and minima, take the absolute value and interpolate in between.
That is basically what [Amplitude](https://doc.sccode.org/Classes/Amplitude.html) does.
It computes the perceived loudness, i.e., local amplitude of a signal!

The following code generates another plot, that shows the difference.

```isc
({
    var freq = 400;
    var attackTime = 0.1;
    var releaseTime = 0.2;
    var env = EnvGen.ar(Env.perc(attackTime: attackTime, releaseTime: releaseTime));
    var sig = SinOsc.ar(freq) * env;
    [Amplitude.ar(sig, attackTime: attackTime, releaseTime: releaseTime), sig, abs(sig)]
}.plot(0.4);
)
```

```{figure} ../../../figs/supercollider/ugens/all-amplitude-sine.png
---
width: 800px
name: fig-all-amplitude-sine
---
A modulated amplitude of a sine wave. At the top the measured perceived loudness using [Amplitude](https://doc.sccode.org/Classes/Amplitude.html). In the middle the actual signal $y(t)$ and at the bottom $|y(t)|$.
```

Why is the measured curve lower than the peaks?
[Amplitude](https://doc.sccode.org/Classes/Amplitude.html) follows $|y(t)|$ with a delay.
If $|y(t)|$ is higher than the current value, the value rises, and ``attackTime`` says how fast.
If $|y(t)|$ is lower, the value falls, and ``releaseTime`` says how fast.
So these two arguments describe the speed of the measurement, not the envelope of the sound.

A sine wave reaches its peak only for a very short moment.
With a slow attack, the value has no time to get there.
This is what [Amplitude](https://doc.sccode.org/Classes/Amplitude.html) returns for a steady sine wave of 440 Hz with a maximum amplitude of 1.0:

| ``attackTime`` | ``releaseTime`` | result |
|---|---|---|
| 0.01 | 0.01 | about 0.64 |
| 0.1 | 0.2 | about 0.72 |
| 0.001 | 0.2 | about 0.98 |

To measure the peaks, choose a short ``attackTime`` and a ``releaseTime`` that is clearly longer than one period $1/f$ of the signal.
If both times are equal, as in the first row, you get the average of $|y(t)|$.
This is also what the default values do, because both are 0.01.
And if both times are much shorter than one period, the result is almost $|y(t)|$ itself.

```{admonition} Amplitude.kr is faster
:name: attention-amplitude-kr
:class: attention

These values are for ``Amplitude.ar``.
In SuperCollider 3.13, ``Amplitude.kr`` reacts 64 times faster than its arguments say.
With the default values, its result jumps up and down with the wave instead of staying at 0.64.
For this reason I use ``Amplitude.ar`` on this page.
```

**Note** that we are talking about a discrete signal even if we write $y(t)$.

Let's end with an example.
Here we cut the noisy sound if its amplitude measured by [Amplitude](https://doc.sccode.org/Classes/Amplitude.html) is below 0.1.

```isc
({ 
    var sig = WhiteNoise.ar(0.5!2) * 0.5 * SinOsc.kr(1);
    sig * (Amplitude.ar(sig) > 0.1);
}.play
)
```

As long as ``Amplitude.ar(sig) > 0.1`` is true, it returns (on the server-side) not true but 1.
Otherwise the expression is evaluated to 0.

## Exercises

Exercises 2, 3 and 6 use the voice that comes with SuperCollider:

```isc
b = Buffer.read(s, Platform.resourceDir ++ "/sounds/a11wlk01.wav");
```

1. Which value does ``Amplitude.ar(SinOsc.ar(440) * 0.5)`` return?
   And which one with an ``attackTime`` of 0.001 and a ``releaseTime`` of 0.2?
   Check your answer with ``poll``.
2. Let the voice control the loudness of a chord, so that the chord seems to speak.
3. Build a noise gate: it mutes the recording in the pauses between the words.
   Make sure that it doesn't click when it opens and closes.
4. In a lot of dance music, the pad gets quieter whenever the kick drum plays.
   Build this effect.
5. Play a saw wave with soft and loud notes, and let the loud ones sound brighter.
6. Let a bell ring each time the voice starts again after a short pause.

````{admonition} Solutions
:class: dropdown

**1.** With the default values you get the average of $|y(t)|$, about 0.32.
With a short attack and a long release you get almost the peak, about 0.49.

```isc
{ Amplitude.ar(SinOsc.ar(440) * 0.5).poll; Silent.ar }.play;
{ Amplitude.ar(SinOsc.ar(440) * 0.5, 0.001, 0.2).poll; Silent.ar }.play;
```

**2.** You only hear the chord, but it has the rhythm of the words.
With a longer ``releaseTime`` the words get blurred.

```isc
(
{
    var voice = PlayBuf.ar(1, b, BufRateScale.kr(b), loop: 1);
    var amp = Amplitude.ar(voice, 0.01, 0.1);
    var chord = Saw.ar([110, 165, 220, 277.2]).sum;
    LPF.ar(chord, 3000) * amp * 0.5 ! 2
}.play;
)
```

**3.** The comparison jumps between 0 and 1, and such a jump is a click.
``Lag`` turns the jump into a short fade.

```isc
(
{
    var voice = PlayBuf.ar(1, b, BufRateScale.kr(b), loop: 1);
    var isOpen = Amplitude.ar(voice, 0.01, 0.1) > 0.1;
    voice * Lag.ar(isOpen, 0.05) * 0.7 ! 2
}.play;
)
```

**4.** The louder the kick, the smaller the number with which the pad is multiplied.
``releaseTime`` says how slowly the pad comes back.

```isc
(
{
    var kick = SinOsc.ar(50) * Decay.kr(Impulse.kr(2), 0.2) * 0.6;
    var pad = LPF.ar(Saw.ar([110, 110.7, 164.8, 220]).sum, 1500) * 0.15;
    var duck = 1 - (Amplitude.ar(kick, 0.01, 0.2) * 3).clip(0, 1);
    kick + (pad * duck) ! 2
}.play;
)
```

**5.** The measured amplitude decides how far the filter opens.
Acoustic instruments behave in a similar way.

```isc
(
{
    var trig = Impulse.kr(4);
    var level = TExpRand.kr(0.05, 0.6, trig);
    var sig = Saw.ar(110) * Decay.kr(trig * level, 0.3);
    var amp = Amplitude.ar(sig, 0.01, 0.1);
    RLPF.ar(sig, amp.linexp(0, 0.3, 200, 6000), 0.3) * 0.7 ! 2
}.play;
)
```

**6.** When the amplitude rises above the limit, the comparison changes from 0 to 1, and this change triggers the envelope.
The long ``releaseTime`` prevents the bell from ringing on every syllable.

```isc
(
{
    var voice = PlayBuf.ar(1, b, BufRateScale.kr(b), loop: 1);
    var trig = Amplitude.ar(voice, 0.01, 0.2) > 0.08;
    var env = EnvGen.ar(Env.perc(0.005, 1), trig);
    var bell = SinOsc.ar(TExpRand.ar(500, 1500, trig)) * env;
    (voice * 0.5) + (bell * 0.2) ! 2
}.play;
)
```
````
