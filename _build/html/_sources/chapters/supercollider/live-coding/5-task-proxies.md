(sec-task-proxies)=
# Task Proxy

[Sonic Pi](https://github.com/sonic-pi-net/sonic-pi) uses the concept of *live loops*, i.e., named threaded loops that can be synchronized and updated on the fly.
I found *live loops* extremely fun and useful, especially to explore new rhythms and melodies.
Is there something similar in SuperCollider?
The answer is yes!

[Tdef](https://doc.sccode.org/Classes/Tdef.html) is part of the SuperCollider's [Just In Time programming library (JITLib)](https://doc.sccode.org/Overviews/JITLib.html) and allows us to register *tasks* by key.
Registered tasks can be replaced with other tasks **while playing**.
The moment of the replacement can be quantized, e.g. to the beginning of the next bar.

Evaluate the following code, change the message and re-evaluate the code.
Observe the post window.

```isc
(
Tdef(\melody, {loop{
    "test".postln;
    0.25.wait;
}}).play;
)
```

This is great!
Let us combine ``Tdef`` with [Patterns](sec-pattern) to play a melody that we can change on the fly.
It uses the synth ``\beep`` from section [Proxy Space](sec-proxy-space):

```isc
(
Tdef(\melody, {
    var notes = Pseq([65, 70, 55, 63, 55, 70], inf).asStream;
    loop{
        Synth(\beep, [\freq: notes.next.midicps]);
        0.25.wait;
    }
}).play;
)
```

The same can be accomplished using a [TaskProxy](https://doc.sccode.org/Classes/TaskProxy.html).

```isc
~melody = TaskProxy().play;
(
~melody.source = {
    var notes = Pseq([65, 70, 55, 63, 55, 70], inf).asStream;
    loop{
        Synth(\beep, [\freq: notes.next.midicps]);
        0.25.wait;
    }
};
)
```

## Exercises

The exercises use the synth ``\beep`` from section [Proxy Space](sec-proxy-space).

1. Give the melody from above a rhythm: take the waiting times from a second pattern.
   Change the rhythm while the melody is playing.
2. Why must there be a ``wait`` inside the ``loop``?
   Better think about it than try it out!
3. Add a second ``Tdef`` with a bass note on every beat.
   Make sure that each change starts at the beginning of a bar of 4 beats.
4. Build a small drum machine with 16 steps.
   Write the kick and the hi-hat as two lists of zeros and ones, and use ``\beep`` with a low and a high frequency.
5. Every time you re-evaluate the melody from above, it starts again with the first note.
   Change the code so that it goes on where it was.

````{admonition} Solutions
:class: dropdown

**1.** Both streams are asked for their next value in each round of the loop.

```isc
(
Tdef(\melody, {
    var notes = Pseq([65, 70, 55, 63, 55, 70], inf).asStream;
    var durs = Pseq([0.5, 0.25, 0.25, 0.375, 0.375, 0.25], inf).asStream;
    loop {
        Synth(\beep, [\freq: notes.next.midicps]);
        durs.next.wait;
    }
}).play;
)

Tdef(\melody).stop;
```

Change the numbers in ``durs`` and evaluate the block again.

**2.** Without ``wait`` the loop never pauses.
It would create synths without end, in no time at all, and SuperCollider would freeze.
You would have to force it to quit, and unsaved code would be lost.

**3.** With ``quant`` both tasks wait for the next multiple of 4 beats.

```isc
Tdef(\melody).quant = 4;
Tdef(\bass).quant = 4;

(
Tdef(\melody, {
    var notes = Pseq([65, 70, 55, 63, 55, 70, 58, 62], inf).asStream;
    loop {
        Synth(\beep, [\freq: notes.next.midicps]);
        0.25.wait;
    }
}).play;
)

(
Tdef(\bass, {
    var notes = Pseq([34, 34, 39, 41], inf).asStream;
    loop {
        Synth(\beep, [\freq: notes.next.midicps, \amp: 0.5]);
        1.wait;
    }
}).play;
)

Tdef(\melody).stop;
Tdef(\bass).stop;
```

**4.** ``do`` counts the steps from 0 to 15, and ``if`` looks into the lists.

```isc
(
Tdef(\drums, {
    var kick = [1,0,0,0, 0,0,1,0, 0,0,1,0, 0,0,0,0];
    var hat  = [1,0,1,0, 1,0,1,1, 1,0,1,0, 1,1,1,0];
    loop {
        16.do { |i|
            if(kick[i] == 1) { Synth(\beep, [\freq: 60, \amp: 0.6]) };
            if(hat[i] == 1) { Synth(\beep, [\freq: 6000, \amp: 0.05]) };
            0.125.wait;
        }
    }
}).play;
)

Tdef(\drums).stop;
```

**5.** In the code above, each evaluation creates a new stream, and a new stream starts at the beginning.
Create the stream once, outside of the task.

```isc
~notes = Pseq([65, 70, 55, 63, 55, 70], inf).asStream;

(
Tdef(\melody, {
    loop {
        Synth(\beep, [\freq: ~notes.next.midicps]);
        0.25.wait;
    }
}).play;
)
```
````
