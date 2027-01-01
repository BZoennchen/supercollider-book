(sec-osc)=
# OSC

Open Sound Control (OSC) is a protocol for networking sound synthesizers, computers, and other multimedia devices for musical performance or show control purposes.

OSC is ingrained into SuperCollider.
It is its core element.
In fact, whenever we interact with the real-time audio server **scsynth**, for example, when we add a [SynthDef](https://doc.sccode.org/Classes/SynthDef.html) to the server, SuperCollider translates all the code into OSC messages.

Since OSC is a network protocol, the audio server could run on some other machine in our network.
This opens up sheer endless collaborative possibilities.
Via OSC we build connections to musicians, artists, devices and other software systems.
As long as the instance understands OSC, we can integrate it into our performance.

## Receiving Messages

In the following, I use a [Processing](https://processing.org/) sketch, which sends the position of a square, i.e., its $x$ and $y$ coordinates as OSC messages to the port.

```{figure} ../../../figs/supercollider/communication/processing-xy-input.png
---
width: 400px
name: fig-processing-xy-input
---
```

You can download the sketch [here](http://www.doc.gold.ac.uk/~mas01rf/WekinatorDownloads/wekinator_examples/all_source_zips/Simple_MouseXY_2Inputs.zip).
It was created by [Rebecca Fiebrink](https://researchers.arts.ac.uk/1594-rebecca-fiebrink/) to use it as an example for her incredible project of Creative Computing, i.e., making machine learning techniques more accessible for artists.
Her program [Wekinator](http://www.wekinator.org/) appears again in section [Machine Learning in the Middle](sec-wekinator).

We can see that messages are sent to ``/wek/inputs`` and port ``6448``.
If we do not specify a port, SuperCollider listens at

```isc
NetAddr.langPort; // default is 57120
```

If we start the [Processing](https://processing.org/) sketch and run the following code

```isc
(
OSCdef(
    \getCoords,
    {
        arg val; val.postln;
    },
    '/wek/inputs',
    recvPort: 6448
);
)
```

We can see messages like

```
[ /wek/inputs, 248.0, 185.0 ]
```

in the post window.
We receive an [Array](sec-array) of values.
The first value is the ``path`` of the receiver, the second is the $x$ and the third the $y$ coordinate of our square in the sketch.
Let's create a [SynthDef](https://doc.sccode.org/Classes/SynthDef.html) such that we can manipulate the arguments of a playing synth by moving our rectangle around:

```isc
(
SynthDef(\fireworks,{
    var sig;
    sig = Dust.ar([\density.kr(3), \density.kr(3)-0.5]);
    sig = Ringz.ar(sig, freq: \freq.kr(300), decaytime: 0.1) * 0.55;
    sig = FreeVerb.ar(sig, 0.6, 0.9, 0.8);
    sig = LPF.ar(in: sig, freq: \cutofffreq.kr(21000));
    Out.ar(0, sig);
}).add;
)

~fireworks = Synth(\fireworks);

(
OSCdef(
    \getCoords,
    {
        arg val; var x, y;
        x = val[1];
        y = val[2];
        ~fireworks.set(\density, x.linlin(0, 650, 0.6, 10));
        ~fireworks.set(\freq, y.linlin(0, 460, 100, 600));
    },
    '/wek/inputs',
    recvPort: 6448
);
)
```

Ok, nice but that is nothing special.
We could get the same effect by using the [MouseX](https://doc.sccode.org/Classes/MouseX.html) and [MouseY](https://doc.sccode.org/Classes/MouseY.html) ugens without using any explicit OSC communication.
However, this example shows how OSC opens up the space of possibilities because suddenly we are communicating with another program running in the network.

## Sending Messages

Using OSC we can send messages from the client to the server, the server to the client and the client to the client itself.
First we have to declare a [NetAddr](https://doc.sccode.org/Classes/NetAddr.html) of the receiver.
Let's send a message from the client to the client.

```isc
(
OSCdef(\self, {arg val; val.postln;},'/self');
)

~me = NetAddr("localhost", NetAddr.langPort);
~me.sendMsg('/self', 42);
```

After executing this code you should see the sent message

```
[ /self, 42 ]
```

in the post window.
Of course, the sender can be anyone in the network!

To send OSC messages from the server to the client we use the [SendReply](https://doc.sccode.org/Classes/SendReply.html) ugen.
In the following I use a very simple synth that sends its amplitude back to the client 30 times a second.
Again, we are listening via [OSCdef](https://doc.sccode.org/Classes/OSCdef.html).

```isc
({
    var amp;
    amp = SinOsc.ar(0.25).range(0,1);
    SendReply.kr(Impulse.kr(30), '/amp', amp);
    WhiteNoise.ar(0.2!2) * amp;
}.play;
)

(
OSCdef(\self, {arg val; val.postln;},'/amp');
)
```

You should see the following kind of messages in the post window.

```
[ /amp, 1083, -1, 0.60563856363297 ]
```

Note that the fourth value in the array is the actual amplitude.

(sec-wekinator)=
## Machine Learning in the Middle

In the example with the square, I decided by hand which coordinate changes which argument.
With [Wekinator](http://www.wekinator.org/) we can replace this decision by a small machine learning model.
You move the square to a few positions and choose the sound that you want to hear there.
From these examples, Wekinator learns what to do at all the positions in between.

Wekinator sits between the two programs and talks to both of them via OSC:

1. The sketch sends its 2 inputs to ``/wek/inputs`` on port ``6448``, as before.
2. Wekinator calculates 3 outputs, each between 0 and 1.
3. Wekinator sends them to ``/wek/outputs`` on port ``7448``, and SuperCollider listens there.

The number of inputs and outputs and the port for the outputs are set when you create a new Wekinator project.
Restart the interpreter of SuperCollider before you start Wekinator, because after the example above SuperCollider still occupies port ``6448``.

The code for the synth ``\fireworks`` stays the same.
Only the listener changes:

```isc
~fireworks = Synth(\fireworks);

(
OSCdef(
    \getOutputs,
    {
        arg val;
        ~fireworks.set(\density, val[1].linlin(0, 1, 0.6, 10));
        ~fireworks.set(\freq, val[2].linexp(0, 1, 100, 700));
        ~fireworks.set(\cutofffreq, val[3].linexp(0, 1, 200, 20000));
    },
    '/wek/outputs',
    recvPort: 7448
);
)
```

Two coordinates now control three arguments, and nobody had to write down a formula for it.
You can test the listener without Wekinator by sending the outputs yourself:

```isc
NetAddr("localhost", 7448).sendMsg('/wek/outputs', 0.8, 0.2, 0.5);
```

In my blog post [Replacing Code with ML Models](https://bzoennchen.github.io/Pages/2023/04/23/wekinator.html), I go through a larger version of this example with six outputs.
It also explains the idea of replacing code with a model in more detail.

## Exercises

You don't need a second computer or program: SuperCollider can send the messages to itself.
The exercises use the address ``~me`` from above.

1. Build a small instrument that listens to the address ``/note``.
   Each message contains a MIDI note and an amplitude.
   Then play a short melody by sending messages.
2. ``Synth(\default, [\freq, 300])`` is translated into an OSC message to the server.
   Send this message yourself, without using ``Synth``, then change the frequency and end the sound.
   Hint: the server calls these commands ``/s_new`` and ``/n_set``.
3. In the example with the square, ``linlin`` turns the position ``y`` into a frequency between 100 and 600 Hz.
   Which frequency do you get in the middle, at ``y = 230``?
   Which one do you get with ``linexp``, and why does it sound more like the middle?
4. Let the server give the beat: a synth sends a message at random moments, and for each message the client plays a random note of a pentatonic scale.
5. Play on a friend's computer: every key on your MIDI keyboard should sound there.
   What do you have to know about the other computer, and what does ``"localhost"`` mean?
6. Evaluate ``OSCFunc.trace(true)`` while the server is running.
   Which message arrives again and again, and how do you hide it?

````{admonition} Solutions
:class: dropdown

**1.** The first entry of ``msg`` is the address, so the values begin at index 1.

```isc
(
OSCdef(\note, { |msg|
    (midinote: msg[1], amp: msg[2], dur: 0.3).play;
}, '/note');
)

(
fork {
    [60, 64, 67, 72].do { |midi|
        ~me.sendMsg('/note', midi, 0.2);
        0.25.wait;
    }
};
)
```

**2.** ``/s_new`` needs the name of the synth, a free number for it, and the place where it is added: 0 means at the beginning, here of group 1.
Then follow the arguments.

```isc
x = s.nextNodeID;
s.sendMsg('/s_new', \default, x, 0, 1, \freq, 300);
s.sendMsg('/n_set', x, \freq, 400);
s.sendMsg('/n_set', x, \gate, 0);
```

**3.** ``linlin`` gives 350 Hz, and ``linexp`` gives about 245 Hz.
We hear pitch in ratios: from 100 to 245 Hz is the same interval as from 245 to 600 Hz.
350 Hz is much closer to the upper end for our ears.

```isc
230.linlin(0, 460, 100, 600); // 350.0
230.linexp(0, 460, 100, 600); // 244.94897427832
```

**4.** ``Dust`` creates pulses at random moments, and each pulse makes ``SendReply`` send a message.
The synth itself is silent.

```isc
(
OSCdef(\hit, {
    (scale: Scale.minorPentatonic, degree: rrand(0, 9), dur: 0.5).play;
}, '/hit');
)

(
~pulse = {
    SendReply.kr(Dust.kr(4), '/hit');
    Silent.ar;
}.play;
)

~pulse.free;
```

**5.** You need the IP address of the other computer in your network and the port on which its SuperCollider is listening.
Your friend finds the port with ``NetAddr.langPort``.
``"localhost"`` always means the computer itself.
Your friend also needs the ``OSCdef`` from exercise 1.

```isc
// use the address of the other computer here
~friend = NetAddr("192.168.1.23", 57120);

(
MIDIdef.noteOn(\send, { |val, num|
    ~friend.sendMsg('/note', num, val / 127 * 0.3);
});
)
```

If nothing arrives, a firewall is often the reason.

**6.** The server sends ``/status.reply`` more than once per second.
In this way the client knows that the server is still alive, and how busy it is.
The second argument hides these messages.

```isc
OSCFunc.trace(true);
OSCFunc.trace(false);

OSCFunc.trace(true, true); // without /status.reply
OSCFunc.trace(false);
```
````
