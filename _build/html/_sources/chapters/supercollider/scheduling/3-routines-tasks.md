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

(sec-routines-tasks)=
# Routines & Tasks

A [Routine](https://doc.sccode.org/Classes/Routine.html) is like a function that you can evaluate only partly at a time.
Routines and functions can be used almost interchangeably but routines can be scheduled/played on a clock.
Within a routine, you use the ``yield`` method to return a value and pause its execution.
The next time you evaluate the routine, it picks up where it left off.
In that sense, a routine is similar to a [stream](sec-stream) but it does not only return values but can do stuff, i.e., realize *side effects*.

```isc
(
r = Routine({
    1.yield;
    2.yield;
    3.yield;
});
r.next.postln; // 1
r.next.postln; // 2
r.next.postln; // 3
r.next.postln; // nil
)
```

Routines that return numeric values can be scheduled on a *clock*.
If we ``play`` the routine, it will be automatically scheduled on the default clock.

```isc
(
r = Routine({
    "1".postln;
    1.yield;
    "2".postln;
    2.yield;
    "3".postln;
    3.yield;
    "4".postln;
});
r.play;
)
```

We can schedule the routine on a specific clock ``t`` by providing it via ``r.play(t)``

*Forking* a function via the ``fork`` keyword will transform the function into a routine and *play* it immediately.

```isc
(
{
    "1".postln;
    1.yield;
    "2".postln;
    2.yield;
    "3".postln;
    3.yield;
    "4".postln;
}.fork;
)
```

A [Task](https://doc.sccode.org/Classes/Task.html) is a pausable process.
It can only be played in combination with a *clock*.
In contrast to a routine, a task can be *paused*.
In addition, it prevents you from playing it multiple times.

The following example is from *The SuperCollider Book* {cite}`wilson:2011`.
Note that when the *task* reaches the line ``nil.yield`` it will *pause*.
If you evaluate ``t.resume(0)``, it will *resume*.
The example uses the *gated* [default instrument](sec-default-instrument).

```isc
(
t = Task {
    loop {
        [56, 66, 60, 64].do { |midi|
            x = Synth(\default, [\freq: midi.midicps]);
            0.25.wait;
            x.set(\gate, 0);
        };
        x = Synth(\default, [\freq: 64.midicps]);
        1.wait;
        x.set(\gate, 0);
        "Waiting".postln;
        nil.yield
    };
};
)

t.play;
t.resume(0);
```

Routines and tasks wait by a measure of beats not seconds!
Therefore, to double the tempo we just have to schedule the routine/task on a clock with double the tempo.
We can also change the tempo of the clock while playing.

```isc
(
t = TempoClock(1);
{
    2.do {
        (60..90).do{ |midi|
            x = Synth(\default, [\freq: midi.midicps]);
            0.25.wait;
            x.set(\gate, 0);
            t.tempo = t.tempo + 0.1;
        };
    };
}.fork(t);
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/routine-clock-change.mp3'
ipd.Audio(audio_path)
```

Until now, we played the synth using [Synth](https://doc.sccode.org/Classes/Synth.html), which gets translated into an [OSC message](sec-osc), which tells the server to start the synth immediately.
Most of the time, this is not what we actually want since the timing can be off.
Instead, one should use

```isc
s.bind { Synth(...) }
```

and also 

```isc
s.bind { synth.set(...) }
```

If you notice inaccurate timings, this might be the problem.
A more elaborate explanation written by [Nathan Ho](https://nathan.ho.name/) can be found [here](https://scsynth.org/t/why-you-should-always-wrap-synth-and-synth-set-in-server-default-bind/7310/13).
When we play [events](sec-playing-events) this problem does not appear because the pattern/event library takes care of using ``s.bind``.

Nathan is also quite opinionated when it comes to [pattern](sec-pattern).
Interestingly, he prefers to stay away from them.

>I haven't used Patterns in years. If they don't appeal to you for whatever reason then you can always use Routine and Synth. -- Nathan Ho

## Exercises

1. What does the last line of each pair return?
   Think first, then try it out.

   ```isc
   r = Routine({ 3.do { |i| (i * 10).yield }; "end".yield });
   5.collect { r.next };

   r.reset;
   r.next;
   ```
2. Why does the line ``1.wait; "Hello".postln;`` cause an error?
   Repair it.
3. Write a routine that returns an endless melody: each note is one step higher or lower than the one before, but always between 0 and 7.
   Play the melody with a second routine.
4. Play a melody and a bass line at the same time.
   What happens if you write both into one routine, one after the other?
5. Start a ``Task`` that plays a scale, and call ``pause`` in the middle.
   What do you hear after ``resume``?
   How do you begin again with the first note?
6. In the examples above, the variable ``x`` always holds only one synth.
   Play a broken chord in which a new note starts every quarter beat, but each note is held for 2 beats.
   Why is ``x`` not enough any more?

````{admonition} Solutions
:class: dropdown

**1.** The first line returns ``[0, 10, 20, end, nil]``: after the last ``yield`` the routine is finished and only returns ``nil``.
``reset`` takes it back to the beginning, so the next value is ``0``.

**2.** ``wait`` pauses a routine, but here there is no routine that could be paused.
So SuperCollider complains: ``yield was called outside of a Routine``.
With ``fork`` there is one.

```isc
fork { 1.wait; "Hello".postln; };
```

**3.** ``clip`` keeps the value between 0 and 7.
Because of it, the melody sometimes repeats a note at the edges.

```isc
(
~walk = Routine {
    var degree = 4;
    loop {
        degree.yield;
        degree = (degree + [-1, 1].choose).clip(0, 7);
    }
};

~player = fork {
    loop {
        (degree: ~walk.next, dur: 0.25).play;
        0.25.wait;
    }
};
)

~player.stop;
```

**4.** In one routine, the bass would begin when the melody is over, because a routine does one thing after another.
For two things at the same time you need two routines.

```isc
(
t = TempoClock(2);

fork({
    [4, 5, 7, 4, 2, 4, 0, 1].do { |degree|
        (degree: degree, dur: 0.5).play;
        0.5.wait;
    }
}, t);

fork({
    [0, 3].do { |degree|
        (degree: degree, octave: 3, dur: 2).play;
        2.wait;
    }
}, t);
)
```

**5.** After ``resume`` the scale goes on where it stopped.
``reset`` takes the task back to the first note.

```isc
(
~scale = Task {
    (0..14).do { |degree|
        (degree: degree, dur: 0.25).play;
        0.25.wait;
    }
};
)

~scale.play;
~scale.pause;
~scale.resume;

~scale.reset; // again from the first note
~scale.stop;
```

**6.** The notes overlap, so several synths are playing at the same time.
``x`` only knows the newest one, and the older ones would never end.
Here each note gets its own routine with its own variable ``synth``.

```isc
(
fork {
    [48, 55, 60, 64, 67, 72, 67, 64].do { |midi|
        fork {
            var synth;
            s.bind { synth = Synth(\default, [\freq: midi.midicps]) };
            2.wait;
            s.bind { synth.set(\gate, 0) };
        };
        0.25.wait;
    }
};
)
```
````
