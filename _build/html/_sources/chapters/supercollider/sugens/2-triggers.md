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

(sec-demand-ugens)=
# Demand UGens

In this section, I wish to discuss the ability to modify (discrete) arguments directly on the **audio server**.

We've learned about instantiating [Synths](https://doc.sccode.org/Classes/Synth.html) using either (1) [patterns](sec-playing-pattern) in conjunction with [Pbind](https://doc.sccode.org/Classes/Pbind.html) or [Pbindef](https://doc.sccode.org/Classes/Pbindef.html), or (2) other [scheduling techniques](sec-scheduling) like [Routine](https://doc.sccode.org/Classes/Routine.html) while communicating with the audio server, for example:

```isc
x = Synth(\default, [\freq: 64.midicps]);
...
x.set(\gate, 0);
...
x = Synth(\default, [\freq: 80.midicps]);
```

However, if we don't need control over the changes via the client-side  ``sclang`` -- meaning, if all required algorithms can be implemented through server-side code -- we can utilize *triggers* and *demand unit generators* to make discrete changes, such as altering the frequency of a running synth.
Many may find this method of programming less than desirable, and as far as I know, there's nothing you can't do without this method.
However, this largely boils down to personal aesthetic preference.
Moreover, if you stumble across code that utilizes *demand unit generators*, you might want to understand what is going on.

In principle, we can actually employ "server-side pattern" such as [Dseq](https://doc.sccode.org/Classes/Dseq.html), [Dxrand](https://doc.sccode.org/Classes/Dxrand.html), and so on.
For many pattern ``Pname``, there is a server-side version called ``Dname``.

Let's consider an example:

```isc
(
{
    var trig, sig, freqs = [500, 400, 300, 200];
    trig = Impulse.kr(10);
    SinOsc.ar(Demand.kr(
        trig: trig, 
        reset: 0, 
        demandUGens: Dxrand(freqs, inf))
    ) * 0.5!2;
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/demand-dxrand.mp3'
ipd.Audio(audio_path)
```

In this case, I use [Dxrand](https://doc.sccode.org/Classes/Dxrand.html) to select from four different frequencies, with the guarantee that two consecutive chosen frequencies will be different. 
Whenever the trigger changes its value from zero or lower to a positive value, [Demand](https://doc.sccode.org/Classes/Demand.html) gets activated. 
It asks its *demand unit generators* for the next value and then outputs it.

Instead of using a trigger, we can use durations in combination of the [Duty](https://doc.sccode.org/Classes/Duty.html) unit generator.
The following code leads to the same result.

```isc
(
{
    var sig, freqs = [500, 400, 300, 200];
    SinOsc.ar(Duty.kr(
        dur: 10.reciprocal, 
        reset: 0, 
        level: Dxrand(freqs, inf)).poll
    ) * 0.5!2;
}.play;
)
```

[TDuty](https://doc.sccode.org/Classes/TDuty.html) works similarly but outputs each ``level`` value as a single trigger instead of holding it. Setting its argument ``gapFirst`` to 1 introduces a delay before the first ``level`` value gets polled.
You can use ``Duty(...).poll`` to see the values that are generated.

The following code achieves almost the same except that consecutive frequencies might be equal.
Here I use the [Select](https://doc.sccode.org/Classes/Select.html) *unit generator*.
[TIRand](https://doc.sccode.org/Classes/TIRand.html) picks an integer from $\{0,1,2,3\}$ at random whenever ``trig`` gets activated.
This number acts as an *index* ``i`` used by [Select](https://doc.sccode.org/Classes/Select.html) to pick ``freqs[i]``.

```isc
(
{
    var trig, sig, freqs = [500, 400, 300, 200];
    trig = Impulse.kr(10);
    SinOsc.ar(Duty.kr(
        dur: 10.reciprocal, 
        reset: 0, 
        level: Select.kr(TIRand.kr(0, 3, trig), freqs)).poll
    ) * 0.5!2;
}.play;
)
```

There are many more *demand unit generators* to explore. 
Given that these are quite similar to existing client-side control structures and patterns, I won't delve into further details here.

## Exercises

1. Change the first example into an arpeggio that always plays the notes of a C major chord from low to high.
2. Play a melody with a rhythm and with an envelope for each note, all in a single synth.
   Take 3 different durations and 4 different notes.
   After how many notes does everything repeat?
   Hint: ``TDuty`` turns durations into triggers.
3. Make the speed of your arpeggio an argument, and change it while the synth is playing.
   Then let each note slide into the next one.
4. Build a drum machine with 8 steps: a hi-hat on every step, and a kick drum that follows a list of zeros and ones.
5. Translate this pattern into demand unit generators:

   ```isc
   Pseq([Pseq([60, 64, 67], 2), Prand([72, 74], 1)], inf)
   ```
6. With a ``Pbind``, long notes can overlap.
   Why can't they do this in the examples above?

````{admonition} Solutions
:class: dropdown

**1.** ``Dseq`` is the server version of ``Pseq``.

```isc
(
{
    var trig = Impulse.kr(8);
    var freq = Demand.kr(trig, 0, Dseq([60, 64, 67, 72].midicps, inf));
    SinOsc.ar(freq) * 0.3 ! 2
}.play;
)
```

**2.** ``TDuty`` sends one trigger per note.
The same trigger asks for the next frequency and restarts the envelope.

```isc
(
{
    var trig = TDuty.kr(Dseq([0.375, 0.375, 0.25], inf));
    var freq = Demand.kr(trig, 0, Dseq([60, 63, 67, 70].midicps, inf));
    var env = EnvGen.kr(Env.perc(0.01, 0.4), trig);
    LFTri.ar(freq) * env * 0.3 ! 2
}.play;
)
```

The rhythm repeats after 3 notes and the melody after 4.
Both start together again after 12 notes, here after 4 seconds.

**3.** ``Lag`` needs 0.1 seconds to get to each new frequency.

```isc
(
x = {
    var trig = Impulse.kr(\rate.kr(4));
    var freq = Demand.kr(trig, 0, Dseq([60, 64, 67, 72].midicps, inf));
    SinOsc.ar(Lag.kr(freq, 0.1)) * 0.3 ! 2
}.play;
)

x.set(\rate, 7);
x.free;
```

**4.** ``Demand`` reads the list.
A trigger multiplied by 0 is no trigger any more, so the kick is silent on these steps.

```isc
(
{
    var trig = Impulse.kr(6);
    var steps = Demand.kr(trig, 0, Dseq([1, 0, 0, 1, 0, 0, 1, 0], inf));
    var hat = HPF.ar(WhiteNoise.ar(0.2), 7000) * Decay.kr(trig, 0.05);
    var kick = SinOsc.ar(55) * Decay.kr(trig * steps, 0.3) * 0.6;
    hat + kick ! 2
}.play;
)
```

**5.** You only have to replace the first letter: ``P`` becomes ``D``.

```isc
(
{
    var notes = Dseq([Dseq([60, 64, 67], 2), Drand([72, 74], 1)], inf);
    var trig = Impulse.kr(6);
    var freq = Demand.kr(trig, 0, notes).midicps;
    SinOsc.ar(freq) * 0.3 ! 2
}.play;
)
```

**6.** A ``Pbind`` creates a new synth for every note, and each synth has its own oscillator and its own envelope.
Here a single synth plays all notes with only one oscillator.
When the next note comes, this oscillator changes its frequency, and the old note is gone.
For a chord or for overlapping notes you need several oscillators, or you go back to a ``Pbind``.
````
