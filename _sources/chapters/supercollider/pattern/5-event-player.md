---
jupytext:
  formats: md:myst
  text_representation:
    extension:
    format_name: myst
kernelspec:
  display_name: Python 3
  language: python
  name: python3
---

(sec-event-player)=
# Event Player

Let us have a look at a first, very simple composition.
We finally make use of [Pbind](https://doc.sccode.org/Classes/Pbind.html) to construct a *discrete musical event simulation*.

```isc
(
Pbind(
    \instrument, \default,
    \freq, Pseq([440, 220, 330], 4),
    \dur, 0.4,
    \sustain, 0.1 
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/event-player-ex1.mp3'
ipd.Audio(audio_path)
```

As already mentioned, [Pbind](https://doc.sccode.org/Classes/Pbind.html) is a unique [Pattern](https://doc.sccode.org/Classes/Pattern.html) that generates a [Stream](https://doc.sccode.org/Classes/Stream.html) that spits out (musical) [Events](https://doc.sccode.org/Classes/Event.html).
By using the ``play`` method on the [Pbind](https://doc.sccode.org/Classes/Pbind.html) pattern, we play all the events the (event) stream gives us.
In the above example we play a sequence of three notes 4 times on the ``\default`` instrument each separated by ``0.4`` beats sustaining ``0.1`` beats.

``dur`` determines the waiting time between two successive events.
Thereby, we do not play all events instantly.
Instead we create a rhythm.

```{admonition} Legato and Duration
:name: remark-legato-duration
:class: remark
If the sound sustains longer than ``dur`` we get overlapping sounds, i.e., [legato](sec-legato).
```

Legato is nice to control the amount of overlap relative to the duration of the event. For example:

```isc
(
p = Pbind(
    \instrument, \default,
    \freq, Pseq([440, 220, 330], 4),
    \dur, 0.25,
    \sustain, 0.5
).play;
)
```

The same can be achieved by using the ``legato`` parameter:

```isc
(
p = Pbind(
    \instrument, \default,
    \freq, Pseq([440, 220, 330], 4),
    \dur, 0.25,
    \legato, 2.0 // sustain is two times dur
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/event-player-legato.mp3'
ipd.Audio(audio_path)
```

We can call ``stop`` on the [Stream](https://doc.sccode.org/Classes/Stream.html) (not the [Pattern](https://doc.sccode.org/Classes/Pattern.html)!) to stop it (or we can hit ``CMD`` + ``.`` / ``Ctrl`` + ``.`` as always).

Now you might ask: what do the events actually look like?
As already mentioned, each event is filled with default arguments if they are not defined.
For each defined argument, in our case, ``instrument``, ``freq``, ``dur``, and ``legato``, the method ``next`` is called on the value referenced by the corresponding name.
As we learned, if this value is a number, the number itself is returned.
If it is a pattern, it was already transformed into a stream when ``play`` was called and will return what the recursive evaluation of ``next`` gives us.

## Argument Dependence

Since we combine multiple [Streams](https://doc.sccode.org/Classes/Stream.html), we may want to influence one value stream by the other.
For example, we might want that the ``amp`` depends on the frequency such that we can reduce the amplitude for higher pitches.
There are multiple ways to do so.
One is by using one of the most powerful [Pattern](https://doc.sccode.org/Classes/Pattern.html), that is [Pfunc](https://doc.sccode.org/Classes/Pfunc.html).
[Pfunc](https://doc.sccode.org/Classes/Pfunc.html) expects a function as an argument and this function is called whenever the respective [Stream](https://doc.sccode.org/Classes/Stream.html) generates its next value.
The argument of the ``next`` call is passed to the function.

```isc
(
var pattern = Pfunc({arg val; val*val;});
var square = pattern.asStream();
square.next(5); // 25
)
```

[Pbind](https://doc.sccode.org/Classes/Pbind.html) passes the whole event to this function.
Therefore, we can look inside the event, and use the information to compute our value.
In the following code snippet, we print the ``amp`` so you can see the effect.

```isc
(
p = Pbind(
    \instrument, \default,
    \freq, Pseq([440, 220, 330], inf),
    \dur, 0.25,
    \legato, 0.2,
    \amp, Pfunc({|e| min(1.0, e[\freq].linexp(100, 500, 1.0, 0.2)).postln;})
).play;
)
```

[Pfunc](https://doc.sccode.org/Classes/Pfunc.html) can do a lot of other things and there is a pattern that is specifically designed for our case.
It is called [Pkey](https://doc.sccode.org/Classes/Pkey.html).
Furthermore, we can use [utility function](sec-utility-debugging) ``trace`` to post the numbers a pattern spits out.
The following code creates exactly the same sound.

```isc
(
p = Pbind(
    \instrument, \default,
    \freq, Pseq([440, 220, 330], inf),
    \dur, 0.25,
    \legato, 0.2,
    \amp, Pkey(\freq).linexp(100, 500, 1.0, 0.2).trace
).play;
)
```

The third way to do this is to use a global variable.
However, this seems to be a really dirty method which I do not recommend.
I think, using [Pkey](https://doc.sccode.org/Classes/Pkey.html) is the cleanest way to do things.

## Cascading Pbinds

We can, of course, use multiple [Pbinds](https://doc.sccode.org/Classes/Pbind.html).

```isc
(
var intro, middle, outro;
intro = Pbind(
    \instrument, \default,
    \freq, Pseq([440, 220, 330], 3),
    \dur, 0.25,
    \sustain, 0.3,
    \amp, Pkey(\freq).linexp(100, 500, 1.0, 0.2)
);

middle = Pbind(
    \instrument, \default,
    \freq, Pseq([233, 321, 344], 3),
    \dur, 0.25,
    \sustain, 0.3,
    \amp, Pkey(\freq).linexp(100, 500, 1.0, 0.2)
);

outro = Pbind(
    \instrument, \default,
    \freq, Pseq([440, 320, 430], 3),
    \dur, 0.25,
    \sustain, 0.3,
    \amp, Pkey(\freq).linexp(100, 500, 1.0, 0.2)
);

p = Pseq(list: [intro, middle, outro], repeats: 2);
q = p.play;
)
```

What a masterpiece ;).
We can generate the same piece using only one [Pbind](https://doc.sccode.org/Classes/Pbind.html):

```isc
(
p = Pbind(
    \instrument, \default,
	\freq, Pseq([
		Pseq([440, 220, 330], 3), 
		Pseq([233, 321, 344], 3),
		Pseq([440, 320, 430], 3)
	], repeats: 2),
    \dur, 0.25,
    \sustain, 0.3,
    \amp, Pkey(\freq).linexp(100, 500, 1.0, 0.2)
);
q = p.play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/event-player-pbind-comb.mp3'
ipd.Audio(audio_path)
```

We can also play multiple [Pbinds](https://doc.sccode.org/Classes/Pbind.html) in parallel.
We can imagine that each [Pbind](https://doc.sccode.org/Classes/Pbind.html) represents one musician in our ensemble.
[Ppar](http://doc.sccode.org/Classes/Ppar.html) is a pattern that allows us to play multiple [Pbinds](https://doc.sccode.org/Classes/Pbind.html) in parallel.
In this example I use a fixed ``dur`` and [Rest](http://doc.sccode.org/Classes/Rest.html) to adjust the actual duration.
You can use any symbol to create a [Rest](http://doc.sccode.org/Classes/Rest.html) (i.e. to do nothing).

```isc
(
SynthDef(\snare,{arg hcutoff = 9000, lcutoff = 5000, amp = 1.4;
    var env, hat, bass, sig, cutoff = 5000;
    env = Env.perc(0.01, 0.15).kr(doneAction: Done.freeSelf);
    hat = {PinkNoise.ar()}!2;
    hat = HPF.ar(hat, XLine.ar(lcutoff/4, lcutoff, 0.2));
    hat = LPF.ar(hat, hcutoff);
    bass = LFTri.ar(XLine.kr(150, 10, 0.21))*0.2;
    sig = (hat + bass) * env * amp;
    Out.ar(0, sig);
}).add;
)

(
var melody = Pbind(
    \instrument, \default,
    \scale, Scale.minor,
    \octave, 5,
    \degree, Pseq([
        3, 4, 3, \r,
        1, \r, 6, \r,
    ], inf),
    \dur, 1/4,
    \sustain, 0.2
);

var rythm = Pbind(
    \instrument, \snare,
    \dur, 1/8,
    \amp, Pseq([
        0.9, 1.2, \r, \r, 
        0.8, \r, 1.3, \r,
    ], inf)*0.2
);

Ppar([rythm, melody], inf).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/event-player-ppar.mp3'
ipd.Audio(audio_path)
```

Another way to sequence [Pbinds](http://doc.sccode.org/Classes/Pbind.html) and [Pattern](http://doc.sccode.org/Classes/Pattern.html) is to use [Pspawner](https://doc.sccode.org/Classes/Pspawner.html).
It allows you to play patterns in parallel or in sequence, via a callback function.

```isc
(
var melody = Pbind(
    \instrument, \default,
    \scale, Scale.minor,
    \octave, 5,
    \degree, Pseq([
        3, 4, 3, \r,
        1, \r, 6, \r,
    ]),
    \dur, 1/4,
    \sustain, 0.2
);
var rythm = Pbind(
    \instrument, \snare,
    \dur, 1/8,
    \amp, Pseq([
        0.9, 1.2, \r, \r, 
        0.8, \r, 1.3, \r,
    ])*0.2
);

Pspawner({ arg sp;
    3.do {
        sp.par(melody);
        sp.seq(rythm);
        sp.seq(rythm);
    };
    sp.seq(rythm);
    sp.seq(melody);
}).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/event-player-pspawner.mp3'
ipd.Audio(audio_path)
```

## Dynamic Changes

Ok, so we can define a pattern of events, i.e., a [Pbind](http://doc.sccode.org/Classes/Pbind.html) and play it.
But would it not be nice to change the pattern while playing it?
SuperCollider supports live programming via its powerful [Just In Time programming library (JITLib)](https://doc.sccode.org/Overviews/JITLib.html).
I will discuss live programming in detail in section [Live Coding](sec-live-coding), but here, I want to mention the [Pbindef](https://doc.sccode.org/Classes/Pbindef.html) class.

[Pbindef](http://doc.sccode.org/Classes/Pbindef.html) keeps a reference to a [Pbind](http://doc.sccode.org/Classes/Pbind.html) in which single keys can be replaced.
It plays on when the old stream ends and a new stream is set and schedules the changes to the beat.
Basically, this means that we can:

1. change our pattern
2. re-evaluate the code 

and the change will appear soon after without ever stopping the pattern.
The only difference to [Pbind](http://doc.sccode.org/Classes/Pbind.html) is that a [Pbindef](http://doc.sccode.org/Classes/Pbindef.html)  requires a unique name.
Use the following [Pbindef](http://doc.sccode.org/Classes/Pbindef.html) to change the frequencies and re-evaluate the code.
Listen to what happens!

```isc
(
Pbindef(\melody,
    \instrument, \default,
    \freq, Pseq([440, 220, 330], inf),
    \dur, 0.4,
    \sustain, 0.1 
).play;
)
```

There is, however, a pitfall.
If you are using [Pbindef](http://doc.sccode.org/Classes/Pbindef.html)  and you change your style of defining pitch, you might run into problems.
Once you define ``\freq``, there is no way to use any other argument that determines the frequency since it will always be overwritten by ``\freq``.
For example, try ``\midinote`` in the above example. 
You will notice that it does not work.
If you change the name of the [Pbindef](http://doc.sccode.org/Classes/Pbindef.html)  it will work as long as you do not define the ``\freq`` argument!
Another solution is to set ``\freq`` to ``nil``.

```{admonition} Overwriting Arguments
:name: attention-overwriting-args
:class: attention
Once you use an argument within a ``Pbindef`` you can only unuse it by overwriting it or by setting it to ``nil``!
```

## Naming Conventions

As mentioned in section [Value Conversions](sec-value-conversion), behind the scenes SuperCollider's event player helps us transform different values into other values.
For example, we can play ``\midinote`` instead of ``\freq``.
The player will convert the pitch to the correct frequency.

However, we can only take advantage of this support if we name the arguments of the function defined in the [SynthDef](http://doc.sccode.org/Classes/SynthDef.html) appropriately.

```{admonition} Naming Conventions
:name: attention-naming-convention
:class: attention
Always use the appropriate names, such as ``amp`` and ``freq`` for your ``SynthDef`` arguments!
```

## Exercises

Exercise 2 needs the synth ``\snare`` from this page.

1. Play the C major scale up and down again, twice in a row. The highest and the lowest note should not be repeated. *Hint:* ``++`` joins two arrays.
2. Play this rhythm with the ``\snare``, over and over again. Each ``x`` is a hit, and each ``-`` is a rest. All steps have the same length.

   ```
   x - - x - - x -
   ```

3. Play random notes between the degrees 0 and 7. The higher a note, the shorter it should be held.
4. *Frère Jacques* is a round: all voices sing the same melody, but each one starts 8 beats after the one before. Here are the degrees and the durations of the melody:

   ```isc
   (
   ~degrees = [0, 1, 2, 0,  0, 1, 2, 0,  2, 3, 4,  2, 3, 4]
       ++ [4, 5, 4, 3, 2, 0,  4, 5, 4, 3, 2, 0,  0, -3, 0,  0, -3, 0];
   ~durs = [1, 1, 1, 1,  1, 1, 1, 1,  1, 1, 2,  1, 1, 2]
       ++ [0.5, 0.5, 0.5, 0.5, 1, 1,  0.5, 0.5, 0.5, 0.5, 1, 1,  1, 1, 2,  1, 1, 2];
   )
   ```

   First play the melody with one voice. Then let three voices play the round, each in another octave. *Hint:* ``Ptpar([0, a, 8, b])`` starts the pattern ``a`` at once, and ``b`` after 8 beats.
5. Start the ``Pbindef`` of this page. While it plays, make it twice as fast. Then let it play the degrees 0, 2, 4, and 7 instead of the frequencies, without ever stopping it.
6. Why does the sound go on after the last line, and how do you stop it?

   ```isc
   p = Pbind(\degree, Pseq([0, 2, 4], inf), \dur, 0.25);
   p.play;
   p.stop;
   ```

````{admonition} Solutions
:class: dropdown
**1.** The way down begins with the second highest note, and ends before the lowest one. Only the very last note is missing now. You can add it if you put the whole pattern into another one: ``Pseq([Pseq(..., 2), 0])``.

```isc
(
Pbind(
    \degree, Pseq((0..7) ++ [6, 5, 4, 3, 2, 1], 2),
    \dur, 0.25
).play;
)
```

**2.** Any symbol makes a rest.

```isc
(
Pbind(
    \instrument, \snare,
    \amp, Pseq([0.3, \r, \r, 0.3, \r, \r, 0.3, \r], inf),
    \dur, 1/8
).play;
)
```

You can also describe the distances between the hits. Then you need no rests at all:

```isc
(
Pbind(
    \instrument, \snare,
    \amp, 0.3,
    \dur, Pseq([3/8, 3/8, 2/8], inf)
).play;
)
```

**3.** ``Pkey`` reads the degree of the current note. It has to come after ``\degree``.

```isc
(
Pbind(
    \degree, Prand((0..7), inf),
    \legato, Pkey(\degree).linlin(0, 7, 1.5, 0.1),
    \dur, 0.25
).play;
)
```

**4.** A function saves us from writing the melody three times. The clock makes the song twice as fast.

```isc
(
~voice = {|octave|
    Pbind(
        \degree, Pseq(~degrees),
        \dur, Pseq(~durs),
        \octave, octave,
        \amp, 0.1
    );
};
)

~voice.(5).play(TempoClock(2));

Ptpar([0, ~voice.(5), 8, ~voice.(6), 16, ~voice.(4)]).play(TempoClock(2));
```

**5.** We only have to write what changes. Since ``\freq`` is stronger than ``\degree``, we have to remove it with ``nil``.

```isc
Pbindef(\melody, \dur, 0.2);
Pbindef(\melody, \freq, nil, \degree, Pseq([0, 2, 4, 7], inf));
Pbindef(\melody).stop;
```

**6.** ``p`` is only the pattern, and a pattern never plays. ``p.play`` returns the player, but nobody remembers it. ``p.stop`` does nothing, and it does not even complain. You can still press ``CMD`` + ``.``, but it is better to store the player:

```isc
q = p.play;
q.stop;
```
````
