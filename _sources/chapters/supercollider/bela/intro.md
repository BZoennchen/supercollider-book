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

(sec-bela)=
# Bela

Bela is an open-source platform for creating interaction with sensors and sound.
It’s a combination of hardware and software.
It can be used to create responsive, real-time interactive systems with audio and sensors thus new instruments.
While you can program the Bela-device using ``C/C++`` it also provides support for [Pure Data](https://puredata.info/), [Csound](https://csound.com/) and [SuperCollider](https://supercollider.github.io/).

Of course, I will only focus on SuperCollider.
I bought myself a *Bela Starter Kit*.
After connecting my device to my computer using an appropriate USB cable and waiting for round about 40 seconds I am ready to go.
A quick start tutorial can be found [here](https://learn.bela.io/get-started-guide/quick-start/).

As described in section [The Ecosystem](sec-ecosystem) SuperCollider consists of three components: the audio server **scsynth**, the language ``sclang`` and the IDE.
Bela replaces the IDE with a browser based IDE which you can access after connecting by typing ``http://bela.local/`` into your browser.
Furthermore, **scsynth** is running on the server in real-time and this can be controlled by analog and digital sensors connected to the system.

Because the SuperCollider architecture consists of an audio server and a client, there are two possible modes we can use the Bela device.
First is the *all on Bela* modus where the code execution of the ``sclang`` code (client) and the audio server **scsynth** runs on the Bela device.
We still communicate via [OSC](sec-osc) messages as usual.

The second option is called *remote control*, that is, the client code runs on our laptop or some other device.
Therefore, we establish the communication between our laptop and the Bela device via [OSC](sec-osc).
This provides a flexible coding approach for development, so you can continuously and fluidly experiment and try things out.
Once you've finalized your project you may want to run both ``sclang`` and **scsynth** on Bela to be able to run your program without live-coding interaction, for instance to make a stand-alone instrument running on battery.

It’s also possible to [live code](sec-live-coding) Bela from the SuperCollider IDE, see [below](sec-bela-remote).

## The Settings

A project in the Bela IDE contains a file named ``_main.scd``.
This is the code that runs on the device when we press the run button.

First, we must set some specific settings for the server:

```isc
s = Server.default;

// Set up options for the Bela
s.options.numAnalogInChannels = 2; // can be 2, 4 or 8
s.options.numAnalogOutChannels = 2; // can be 2, 4 or 8
s.options.numDigitalChannels = 0;
s.options.maxLogins = 4;

// allow anyone on the network connect to this server
s.options.bindAddress = "0.0.0.0";

s.options.blockSize = 16;
s.options.numInputBusChannels = 2;
s.options.numOutputBusChannels = 2;
```

After these lines we use

```isc
s.waitForBoot {
    // Your code goes here.
};

// quit if the button is pressed
ServerQuit.add({ 0.exit });
```

Now we can do what a laptop alone can not: read the world.

## Sensors and Lights

There are four important unit generators, which only work on Bela:

| Unit generator | Connected to | Value |
|:---------------|:-------------|:------|
| ``AnalogIn.kr(pin)`` | a knob (potentiometer), a light or pressure sensor | between 0 and 1 |
| ``DigitalIn.kr(pin)`` | a button | 0 or 1 |
| ``AnalogOut.kr(pin, value)`` | a light that can be dimmed, a voltage for other devices | between 0 and 1 |
| ``DigitalOut.kr(pin, value)`` | a light that is on or off | on if the value is larger than 0 |

All of them also exist with ``ar``.
Pins are counted from 0.
In the settings above, ``numDigitalChannels`` is 0.
If you want to use buttons and lights, you have to change it to 16.

````{admonition} Do not break it
:class: attention
The pins of a computer are far more sensitive than those of an audio device.

| Connection | Range | Never more than |
|:-----------|:------|:----------------|
| digital input and output | 0 to 3.3 V | **3.3 V** |
| analog input | 0 to 4.096 V | 5 V |
| analog output | 0 to 5 V | |

A button that sends 5 V to a digital pin damages the processor.
Always connect it to 3.3 V, and disconnect the power before you change the wiring.
The details are explained in the [documentation of the hardware](https://learn.bela.io/using-bela/about-bela/bela-hardware/).
````

## A Small Instrument

We build an instrument with two knobs, a button, and a light.
The first knob selects a note from a pentatonic scale, so there are no wrong notes.
The second one opens a filter, and the button plays.

You do not need a Bela to begin.
We write the sound as a function that does not care where its three control signals come from:

```isc
(
~instrument = { |pitchKnob, colourKnob, button|
    var scale = [0, 3, 5, 7, 10, 12, 15, 17, 19, 22, 24];
    var freq, env, sig;
    freq = (45 + Select.kr(pitchKnob * 10.99, scale)).midicps.lag(0.04);
    env = EnvGen.kr(Env.adsr(0.01, 0.4, 0.5, 0.6), button);
    sig = Saw.ar(freq * [0.997, 1.003]);
    sig = RLPF.ar(sig, colourKnob.lag(0.1).linexp(0, 1, 250, 6000), 0.3);
    sig * env * 0.2;
};
)
```

On your **laptop**, the mouse plays the role of the sensors:

```isc
{ ~instrument.(MouseX.kr(0, 1), MouseY.kr(1, 0), MouseButton.kr(0, 1, 0)) }.play;
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
ipd.Audio('../../../sounds/bela-instrument.mp3')
```

On the **Bela**, connect the two knobs to the analog inputs 0 and 1, the button to digital pin 1, and a light with a resistor to digital pin 0.
Copy ``~instrument`` and the following code into ``_main.scd``:

```isc
s = Server.default;

s.options.numAnalogInChannels = 2;
s.options.numAnalogOutChannels = 2;
s.options.numDigitalChannels = 16;   // now we need them
s.options.blockSize = 16;
s.options.numInputBusChannels = 2;
s.options.numOutputBusChannels = 2;

s.waitForBoot {
    SynthDef(\box, {
        var button = DigitalIn.kr(1);
        DigitalOut.kr(0, button);    // the light shows that the button is pressed
        Out.ar(0, ~instrument.(AnalogIn.kr(0), AnalogIn.kr(1), button));
    }).add;
    s.sync;
    Synth(\box);
};

ServerQuit.add({ 0.exit });
```

Only the three sources have changed.
This is a good way to work: you invent the sound at your desk and connect the hardware at the end.

Real sensors differ from a mouse in two ways:

+ They **tremble**, even if nobody touches them. ``lag`` smooths the signal, see [Signal Lagging](sec-lag). The slower it is, the calmer the sound, but the instrument also reacts later.
+ They rarely use the **whole range**. A light sensor may give values between 0.2 and 0.6. Post them with ``AnalogIn.kr(0).poll(5)``, and stretch the range with ``.linlin(0.2, 0.6, 0, 1)``.

(sec-bela-remote)=
## Remote Control

It is tedious to restart the program after each change.
In the *remote control* mode, only the audio server runs on the Bela, and we write our code in the usual IDE on the laptop.
For this, ``_main.scd`` contains the settings from above but starts nothing except the server.
Two of them are important here: ``bindAddress`` allows other computers to connect, and ``maxLogins`` says how many.

```isc
// ... the settings from above, and then only:
s.boot;
```

On the laptop, we connect to it:

```isc
(
Server.default = s = Server("belaServer", NetAddr("bela.local", 57110));
s.options.maxLogins = 4;             // the same number as on the Bela
s.initTree;
s.startAliveThread;
)

s.plotTree;    // shows the synths that are running on the Bela
```

If the name ``bela.local`` is not found, use the address of the USB connection instead: ``"192.168.7.2"`` on macOS and Linux, ``"192.168.6.2"`` on Windows.

From now on, each ``Synth`` and each ``Pbind`` sounds on the Bela.
You can change the instrument while someone else is already playing it.
If you want to go back to your laptop, evaluate ``Server.default = s = Server.local;``.

If you want to *see* the signals, set ``s.options.belaMaxScopeChannels = 4;`` in the settings on the Bela, and append ``.belaScope(0)`` to any signal.
It then appears in the oscilloscope of the Bela IDE.

## Without a Computer

At the end, the instrument should work on its own.
Choose your project in the settings of the Bela IDE under *Run project on boot*.
From then on, it starts as soon as the device gets power, for example from a battery.
Put it into a box, and you have built an instrument that nobody else in the world has.

## Exercises

1. Play ``~instrument`` with the mouse, and change the scale and the sound until you like it.
2. Which three things of your daily life could become a sensor? What would a door, a plant, or a chair control?
3. Extend the instrument by a third knob for the length of the release.
4. If you have a Bela, replace one of the knobs by a light sensor, and play the instrument with your shadow.
