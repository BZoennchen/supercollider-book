(sec-glossary)=
# Glossary

Learning something new almost always includes learning a new language.
Here you find the words of this language, each with a short explanation and, in most cases, a link (→) to the page that tells you more.

Some words are easy to confuse because they belong to two different worlds.
If this page feels new to you, begin with [What Is Sound?](sec-sound), and come back whenever you stumble over a word.

## A

```{glossary}
Additive synthesis
  Building a sound by adding many simple waves, usually sine waves.
  The opposite approach is {term}`subtractive synthesis <Subtractive synthesis>`.
  → [Additive Synthesis](sec-additive-synthesis)

ADSR
  The four stages of the most common {term}`envelope <Envelope>`: attack, decay, sustain, and release.
  Attack, decay, and release are times, but sustain is a level.
  → [Envelopes](sec-envelopes)

Algorithmic composition
  Composing by writing rules, e.g. a program, that produce the music.
  → [Algorithmic Composition](sec-algorithmic-composition)

Aliasing
  Wrong frequencies that appear if a signal contains frequencies above the {term}`Nyquist frequency`.
  They are mirrored into the audible range and usually sound harsh and out of tune.
  → [Aliasing](sec-aliasing)

All-pass filter
  A {term}`filter <Filter>` that lets all frequencies through with the same strength but shifts their {term}`phases <Phase>`.
  It is a building block of {term}`reverb <Reverb>`.
  → [All-Pass Filters](sec-all-pass)

Amplitude
  How far a signal moves away from zero.
  In SuperCollider, the largest value the sound card can play is 1.
  Not the same as {term}`loudness <Loudness>`, which is what we hear.
  → [Amplitude](sec-amplitude)

Amplitude modulation (AM)
  Changing the {term}`amplitude <Amplitude>` of one signal by another one.
  If the change is slow, we hear a {term}`tremolo <Tremolo>`.
  If it is fast, new frequencies appear.
  → [Amplitude Modulation](sec-am)

Argument
  A value that we pass to a {term}`function <Function>` or a {term}`synth <Synth>`, e.g. the frequency of a note.
  → [Functions](sec-functions)

Array
  An ordered list of elements, written in square brackets: ``[60, 64, 67]``.
  The first element has the index 0.
  → [Arrays](sec-array)

Attack
  The time a sound takes to rise from silence to its peak.
  It tells our ears whether something was hit, plucked, or bowed.
  → [Envelopes](sec-envelopes)

Audio rate (ar)
  A {term}`unit generator <Unit generator (UGen)>` with ``.ar`` computes one value for each {term}`sample <Sample>`, i.e., 44100 or 48000 values per second.
  We need it for everything that we listen to.
  Compare {term}`control rate (kr) <Control rate (kr)>`.
  → [Sample Rates](sec-rates)
```

## B

```{glossary}
Bandwidth
  The width of the frequency range that a {term}`filter <Filter>` lets through or that a sound occupies.
  SuperCollider's filters often ask for ``rq``, the bandwidth divided by the {term}`cutoff frequency <Cutoff frequency>`.
  → [Bandpass Filter](sec-bandpass-filter)

Bar
  A group of {term}`beats <Beat>`, four of them in most popular music.
  Also called a *measure*.
  → [Meter](sec-meter)

Beat
  The regular pulse to which we tap our feet.
  In SuperCollider, the unit of ``\dur``.
  Not the same as a {term}`rhythm <Rhythm>`, which is the pattern of notes on top of it.
  → [Rhythm](sec-rhythm)

Beating
  A slow pulsation in loudness that we hear if two tones with nearly the same frequency sound together.
  Its speed is the difference of the two frequencies.
  See also {term}`detuning <Detuning>`.

Bin
  One of the evenly spaced frequencies for which the {term}`Fourier transform <Discrete Fourier transform (DFT)>` of a piece of sound gives us a value.
  → [FFT Processing](sec-fft)

Boot
  Starting the {term}`audio server <Server>` with ``s.boot``.
  Without it, there is no sound.
  → [First Sounds](sec-first-sounds)

Buffer
  A piece of memory on the {term}`server <Server>` that holds a recording or a table of numbers.
  Not the same as a {term}`bus <Bus>`, through which signals flow without being stored.
  → [Sampling](sec-file-sampling)

Bus
  A numbered channel on the {term}`server <Server>` to which one {term}`synth <Synth>` can write and from which others can read.
  The busses 0 and 1 usually lead to the two loudspeakers.
  → [Busses](sec-busses)
```

## C

```{glossary}
Carrier
  In {term}`amplitude <Amplitude modulation (AM)>` and {term}`frequency modulation <Frequency modulation (FM)>` the signal that is changed.
  The signal that changes it is the {term}`modulator <Modulator>`.
  → [Frequency Modulation](sec-fm)

Cent
  One hundredth of a {term}`semitone <Semitone>`.
  We can just about hear a difference of 5 to 10 cents between two notes.
  → [Cents and Semitones](sec-cent-semitones)

Chord
  Several notes, usually three or more, that are heard as a unit.
  → [Chords](sec-chords)

Client
  The part of SuperCollider that understands our code, i.e., {term}`sclang`.
  It makes no sound but sends messages to the {term}`server <Server>`.
  → [The Ecosystem](sec-ecosystem)

Clipping
  What happens if a signal exceeds the largest value that can be played: its peaks are cut off, and it sounds distorted.
  → [Mixing and Exporting](sec-mixing)

Clock
  Decides when something happens.
  A ``TempoClock`` counts in {term}`beats <Beat>`, a ``SystemClock`` in seconds.
  → [Clocks](sec-clocks)

Closure
  A {term}`function <Function>` that remembers the variables of the place where it was created.
  → [Closures](sec-closures)

Comb filter
  Adds a delayed copy of a signal to itself.
  The result has peaks and gaps at regular distances in the {term}`spectrum <Spectrum>`, like the teeth of a comb.
  → [Feedforward Comb Filter](sec-ff-comb-filter)

Compressor
  Reduces the level of a signal whenever it gets too loud, so that the difference between loud and quiet becomes smaller.
  → [Compression](sec-compression)

Control rate (kr)
  A {term}`unit generator <Unit generator (UGen)>` with ``.kr`` computes only one value for every 64 {term}`samples <Sample>`.
  This saves work and is good enough for slow changes, such as an {term}`LFO <Low frequency oscillator (LFO)>` or most {term}`envelopes <Envelope>`.
  Compare {term}`audio rate (ar) <Audio rate (ar)>`.
  → [Sample Rates](sec-rates)

Convolution
  A way to combine two signals that gives one of them the character of the other, e.g. a dry voice with the echo of a church.
  → [Convolution](sec-convolution)

Cutoff frequency
  The frequency at which a {term}`filter <Filter>` begins to work noticeably.
  At this point, the signal is already about 3 dB quieter.
  → [Frequency Filters](sec-frequency-filters)
```

## D

```{glossary}
DC offset
  A constant value that is added to a signal, so that it no longer swings around zero.
  We cannot hear it, but it wastes {term}`headroom <Headroom>` and causes clicks.
  ``LeakDC`` removes it.
  → [Amplitude Modulation](sec-am)

Decay
  In an {term}`envelope <Envelope>`, the time a sound takes to fall from its peak to the {term}`sustain <Sustain>` level.
  In general, the fading of a sound.
  Compare {term}`release <Release>`.
  → [Envelopes](sec-envelopes)

Decibel (dB)
  A logarithmic unit that compares two levels.
  Ten decibels more sound roughly twice as loud.
  In SuperCollider, 0 dB is the maximum, so levels are negative.
  → [Power, Intensity, and Decibels](sec-intensity)

Degree
  The position of a note within a {term}`scale <Scale>`.
  In SuperCollider, ``\degree`` starts counting at 0.
  → [Scales & Keys](sec-scales)

Delay
  Plays a signal again after a short time.
  Long delays are heard as an echo, and very short ones change the {term}`timbre <Timbre>`.
  → [Filtering by Delays](sec-filter-by-delay)

Detuning
  Playing the same note on several {term}`oscillators <Oscillator>` with slightly different frequencies.
  It makes a sound wider and livelier.
  → [Pads and Strings](sec-pads-strings)

Discrete Fourier transform (DFT)
  Calculates which frequencies a piece of a digital signal contains, and how strong they are.
  → [Discrete Fourier Transform](sec-dft)

Done action
  Tells the {term}`server <Server>` what to do when an {term}`envelope <Envelope>` has ended.
  ``Done.freeSelf`` removes the synth.
  If it is missing, silent synths pile up.
  → [Cleaning Up](sec-done-action)

Drone
  A long, sustained sound that hardly seems to change, but is full of slow movement inside.
  → [Drones](sec-drones)

Duty cycle
  The fraction of its {term}`period <Period>` in which a {term}`pulse wave <Pulse wave>` is up.
  At one half, it is a square wave.
```

## E

```{glossary}
Envelope
  A curve that describes how something changes during a note, in most cases its loudness.
  → [Envelopes](sec-envelopes)

Environment
  A collection of named values.
  Names with a tilde, such as ``~bass``, are stored in the current environment.
  → [Environments](sec-environments)

Equal temperament
  The tuning in which the {term}`octave <Octave>` is divided into twelve equal {term}`semitones <Semitone>`.
  Each of them has the ratio $2^{1/12}$.
  → [Equal Temperament](sec-tet-tuning)

Equalizer (EQ)
  A set of {term}`filters <Filter>` that makes some frequency ranges louder and others quieter.
  → [Mixing and Exporting](sec-mixing)

Euclidean rhythm
  A {term}`rhythm <Rhythm>` that distributes a number of hits as evenly as possible over a number of steps.
  → [Euclidean Rhythms](sec-euclidean-rhythms)

Event
  A description of something that happens in the music, e.g. a note: ``(degree: 2, dur: 0.5)``.
  A ``Pbind`` produces one event after another.
  → [Musical Event](sec-playing-events)
```

## F

```{glossary}
Fast Fourier transform (FFT)
  A fast method to compute the {term}`discrete Fourier transform (DFT) <Discrete Fourier transform (DFT)>`.
  The result is the same.
  → [FFT Processing](sec-fft)

Feedback
  Leading the output of a system back into its input.
  → [Reverberation](sec-reverb)

Filter
  Anything that weakens, strengthens, or shifts certain frequencies of a signal.
  → [Subtractive Synthesis and Filters](sec-filters)

Formant
  A frequency range that is strengthened by the shape of a resonating body.
  Formants make the difference between an *a* and an *o*.
  They stay where they are, even if the {term}`pitch <Pitch>` changes.
  → [Voices and Machines](sec-voices-machines)

Fourier series
  A way to write a {term}`periodic <Period>` signal as a sum of sine and cosine waves.
  → [Fourier Series](sec-fourier)

Frequency
  The number of repetitions per second, measured in {term}`hertz (Hz) <Hertz (Hz)>`.
  Not the same as {term}`pitch <Pitch>`, which is what we hear.
  → [Signals and Waveforms](sec-waveform)

Frequency modulation (FM)
  Changing the {term}`frequency <Frequency>` of one signal by another one.
  If the change is slow, we hear a {term}`vibrato <Vibrato>`.
  If it is fast, rich and metallic spectra appear.
  → [Frequency Modulation](sec-fm)

Frequency response
  Tells for each frequency by how much a {term}`filter <Filter>` changes its strength and its {term}`phase <Phase>`.
  → [Frequency Response](sec-frequency-response)

Function
  A piece of code in curly brackets that is not executed until we call it.
  ``{ ... }.play`` turns it into a sound.
  → [Functions](sec-functions)

Fundamental
  The lowest {term}`partial <Partial>` of a {term}`harmonic <Harmonics>` sound.
  It usually determines the {term}`pitch <Pitch>`.
  → [Harmonic Series](sec-harmonic-series)
```

## G

```{glossary}
Gate
  A signal that tells an {term}`envelope <Envelope>` how long a key is held.
  As long as it is above 0, the note sounds.
  When it becomes 0, the {term}`release <Release>` begins.
  Compare {term}`trigger <Trigger>`.
  → [How Long Is a Note?](sec-gate)

Grain
  A tiny piece of sound, usually between 1 and 100 milliseconds long, with a soft beginning and end.
  → [Granular Synthesis](sec-granular)

Granular synthesis
  Building sounds from hundreds of {term}`grains <Grain>`.
  With it, we can stretch a recording without changing its pitch.
  → [Granular Synthesis](sec-granular)

Group
  A container for {term}`synths <Synth>` on the {term}`server <Server>`.
  We use it to control several of them together and to keep them in the right order.
  → [Busses](sec-busses)
```

## H

```{glossary}
Harmonics
  {term}`Partials <Partial>` whose frequencies are integer multiples of the {term}`fundamental <Fundamental>`.
  The fundamental itself is the first harmonic.
  Not quite the same as {term}`overtones <Overtone>`.
  → [Harmonic Series](sec-harmonic-series)

Headroom
  The distance between the loudest peak of a signal and the level at which {term}`clipping <Clipping>` begins.
  → [Mixing and Exporting](sec-mixing)

Hertz (Hz)
  The unit of {term}`frequency <Frequency>`: repetitions per second. 1000 Hz are one kilohertz (kHz).
  → [Signals and Waveforms](sec-waveform)

High-pass filter
  A {term}`filter <Filter>` that lets everything above the {term}`cutoff frequency <Cutoff frequency>` through and weakens what lies below.
  → [Highpass Filter](sec-highpass-filter)
```

## I

```{glossary}
Impulse
  The shortest possible click.
  In the digital world, a single {term}`sample <Sample>` that is 1, while all others are 0.
  ``Impulse`` in SuperCollider repeats it and is often used as a {term}`trigger <Trigger>`.
  → [Impulse Response](sec-impulse-response)

Impulse response
  What comes out of a {term}`filter <Filter>` or a room if we send in a single {term}`impulse <Impulse>`.
  For many systems, it tells us everything about their behavior.
  → [Impulse Response](sec-impulse-response)

Inharmonic
  A sound is inharmonic if the frequencies of its {term}`partials <Partial>` are not integer multiples of a {term}`fundamental <Fundamental>`.
  Bells and drums are examples.
  → [Inharmonic Series](sec-inharmonics)

Interval
  The distance between two notes.
  Our ears judge it by the *ratio* of the two frequencies, not by their difference.
  → [Intervals](sec-intervals)
```

## L

```{glossary}
Lag
  Smooths sudden changes of a control signal, so that it glides to its new value.
  → [Lag](sec-lag)

Legato
  Playing notes without a gap between them.
  In SuperCollider, ``\legato`` is the fraction of ``\dur`` for which a note is held.
  → [Legato](sec-legato)

Limiter
  An extreme {term}`compressor <Compressor>` that does not let any peak pass above a certain level.
  → [Mixing and Exporting](sec-mixing)

Live coding
  Writing and changing code while the music plays, often in front of an audience.
  → [Live Coding](sec-live-coding)

Loudness
  How loud a sound *appears* to us.
  It depends on the {term}`amplitude <Amplitude>` but also on the frequency, the duration, and the listener.
  → [Loudness](sec-loudness)

Low frequency oscillator (LFO)
  An {term}`oscillator <Oscillator>` that is too slow to be heard.
  It is used to move something else, e.g. the {term}`cutoff frequency <Cutoff frequency>` of a filter.
  → [Low Frequency Oscillators](sec-lfo)

Low-pass filter
  A {term}`filter <Filter>` that lets everything below the {term}`cutoff frequency <Cutoff frequency>` through and weakens what lies above.
  It makes a sound darker.
  → [Lowpass Filter](sec-lowpass-filter)
```

## M

```{glossary}
Major and minor
  The two most common kinds of {term}`scales <Scale>` and {term}`chords <Chord>` in Western music.
  They differ above all in their third note, which is one {term}`semitone <Semitone>` lower in minor.
  → [Scales & Keys](sec-scales)

Markov chain
  A random process in which the next state depends only on the current one, e.g. the next note on the last note.
  → [Markov Chain Music](sec-markov-chains)

Meter
  The way in which {term}`beats <Beat>` are grouped and stressed, e.g. 3/4 for a waltz.
  → [Meter](sec-meter)

Method
  A {term}`function <Function>` that belongs to an object and is called with a dot: in ``60.midicps``, the method ``midicps`` is called on the number 60.
  → [Classes and Objects](sec-classes)

MFCC
  Mel-frequency cepstral coefficients, a short list of numbers that describes the {term}`timbre <Timbre>` of a moment.
  Computers use it to compare sounds.
  → [Mel-spectrogram and MFCCs](sec-mel-spectrogram)

MIDI
  A standard with which keyboards, computers, and synthesizers exchange notes.
  MIDI sends no sound, only messages such as "key 60 was pressed".
  → [MIDI](sec-midi)

MIDI note
  A number for each key of the piano.
  The middle C is 60, and each {term}`semitone <Semitone>` adds 1.
  → [Midi Notes](sec-midi-notes)

Modulation
  Changing a property of a sound over time by another signal.
  In music theory, the word means something else: changing the key.
  → [Amplitude Modulation](sec-am)

Modulation index
  In {term}`frequency modulation <Frequency modulation (FM)>` the number that determines how strong the {term}`sidebands <Sideband>` are, and thus how bright the sound is.
  → [Sideband Amplitudes](sec-sidebands)

Modulator
  The signal that changes another signal, the {term}`carrier <Carrier>`.
  → [Frequency Modulation](sec-fm)

Mono and stereo
  A mono signal has one channel, a stereo signal has two: left and right.
  In SuperCollider, ``! 2`` turns mono into two equal channels.
  → [Multichannel Expansion](sec-mce)

Multichannel expansion
  If we pass an {term}`array <Array>` to a {term}`unit generator <Unit generator (UGen)>`, SuperCollider creates one unit generator for each element, and each gets its own channel.
  → [Multichannel Expansion](sec-mce)
```

## N

```{glossary}
Node
  A {term}`synth <Synth>` or a {term}`group <Group>` on the {term}`server <Server>`.
  All nodes together form the *node tree*, and their order matters.
  → [Busses](sec-busses)

Node proxy
  A placeholder for a sound that can be replaced while it is playing.
  ``Ndef`` is the most popular way to use one.
  → [Node Proxies](sec-node-proxies)

Noise
  A signal without any repetition.
  {term}`White noise` contains all frequencies equally, pink noise has less energy in the high ones.
  → [Noise](sec-noise)

Notch filter
  A {term}`filter <Filter>` that removes a narrow frequency range and leaves the rest untouched.
  → [Poles and Zeros](sec-poles-zeros)

Nyquist frequency
  Half of the {term}`sample rate <Sample rate>`.
  A digital signal can only represent frequencies below it.
  → [Aliasing](sec-aliasing)
```

## O

```{glossary}
Octave
  The {term}`interval <Interval>` between a frequency and its double.
  Notes that are an octave apart have the same name.
  → [Intervals](sec-intervals)

Open Sound Control (OSC)
  A protocol for messages between music programs.
  {term}`sclang` and {term}`scsynth` also use it to talk to each other.
  → [OSC](sec-osc)

Oscillator
  A source that produces a repeating {term}`waveform <Waveform>`, e.g. ``SinOsc`` or ``Saw``.
  → [Fundamental Waveforms](sec-fundamental-waveforms)

Overtone
  Any {term}`partial <Partial>` above the {term}`fundamental <Fundamental>`.
  The counting is a common trap: the first overtone is the *second* {term}`harmonic <Harmonics>`.
  → [Harmonic Series](sec-harmonic-series)
```

## P

```{glossary}
Panning
  Placing a sound between the left and the right loudspeaker, e.g. with ``Pan2``.
  → [Mixing and Exporting](sec-mixing)

Partial
  One of the sine waves of which a sound consists, no matter whether it is {term}`harmonic <Harmonics>` or {term}`inharmonic <Inharmonic>`.
  → [Additive Synthesis](sec-additive-synthesis)

Pattern
  A recipe for a sequence of values.
  ``Pseq([1, 2, 3])`` describes the sequence but does not play it yet.
  Compare {term}`stream <Stream>`.
  → [Pattern](sec-pattern)

Period
  The time after which a {term}`waveform <Waveform>` repeats itself.
  It is the reciprocal of the {term}`frequency <Frequency>`.
  → [Signals and Waveforms](sec-waveform)

Phase
  The position within the cycle of a {term}`waveform <Waveform>`.
  We hardly hear the phase of a single tone, but if two signals meet, it decides whether they strengthen or cancel each other.
  → [Signals and Waveforms](sec-waveform)

Physical modeling
  Synthesis that imitates how an instrument works, e.g. a vibrating string, instead of how it sounds.
  → [Physical Modeling](sec-pm)

Pitch
  How high or low a tone *appears* to us.
  It depends mostly on the {term}`frequency <Frequency>`.
  → [Pitch](sec-pitch)

Pole and zero
  Two kinds of points that describe a {term}`filter <Filter>` completely, apart from its volume.
  Near a pole, frequencies get stronger, and near a zero, they get weaker.
  → [Poles and Zeros](sec-poles-zeros)

Polyrhythm
  Two or more {term}`rhythms <Rhythm>` at once that divide the same time differently, e.g. three against two.
  → [Two Rhythms at Once](sec-polyrhythm)

Pulse wave
  A wave that jumps between two values.
  If it spends the same time at both, it is a square wave.
  → [The Square Wave](sec-square-wave)
```

## Q

```{glossary}
Quantization
  In music, moving the start of something to the next {term}`beat <Beat>` or {term}`bar <Bar>`.
  In recording, rounding each {term}`sample <Sample>` to a value that can be stored.
  → [Clocks](sec-clocks)
```

## R

```{glossary}
Release
  The time a sound takes to fade away after the key is released.
  Compare {term}`decay <Decay>`.
  → [Envelopes](sec-envelopes)

Resonance
  The tendency of an object or a {term}`filter <Filter>` to vibrate strongly at certain frequencies.
  → [Responses and Resonance](sec-resonance)

Rest
  A silence with a certain length.
  In a {term}`pattern <Pattern>`, it is written as ``Rest(1)``.
  → [Rhythm](sec-rhythm)

Reverb
  The dense mixture of thousands of reflections that we hear in a room.
  Not the same as an echo, in which we can hear the repetitions one by one.
  → [Reverberation](sec-reverb)

Rhythm
  The pattern of long and short notes in time.
  → [Rhythm](sec-rhythm)

Ring modulation (RM)
  Multiplying two signals, both of which swing around zero.
  The original frequencies vanish, and only their sums and differences remain.
  → [Ring Modulation](sec-rm)

Routine
  A {term}`function <Function>` that can pause and continue later.
  It is used to do things one after another in time.
  → [Routines & Tasks](sec-routines-tasks)
```

## S

```{glossary}
Sample
  This word has two meanings.
  In digital audio, it is a single number, the value of a signal at one moment.
  In music, it is a short recording that is played like an instrument.
  → [Sampling (theory)](sec-sampling), [Sampling (recordings)](sec-file-sampling)

Sample rate
  The number of {term}`samples <Sample>` per second, usually 44100 or 48000 Hz.
  → [Sampling](sec-sampling)

Sawtooth wave
  A wave that rises slowly and falls suddenly, or the other way round.
  It contains all {term}`harmonics <Harmonics>` and sounds bright.
  → [The Sawtooth Wave](sec-sawtooth-wave)

Scale
  A selection of notes, ordered by {term}`pitch <Pitch>`, from which a melody is made.
  → [Scales & Keys](sec-scales)

sclang
  The programming language of SuperCollider, and the program that executes it.
  See {term}`client <Client>`.
  → [The Ecosystem](sec-ecosystem)

scsynth
  The program that computes the sound.
  See {term}`server <Server>`.
  → [The Audio Server](sec-audio-sever)

Semitone
  The smallest step between two keys of the piano, a twelfth of an {term}`octave <Octave>`.
  → [Cents and Semitones](sec-cent-semitones)

Server
  The part of SuperCollider that makes the sound.
  In our code, it is the variable ``s``.
  It knows nothing about our {term}`sclang` code and only receives messages from the {term}`client <Client>`.
  → [The Audio Server](sec-audio-sever)

Sideband
  A new frequency next to the {term}`carrier <Carrier>` that appears through fast {term}`modulation <Modulation>`.
  → [Sideband Amplitudes](sec-sidebands)

Sidechain
  Controlling an effect on one signal by another signal, e.g. turning down the bass whenever the kick drum plays.
  → [Mixing and Exporting](sec-mixing)

Signal
  A quantity that changes over time and carries information.
  For us, it is a stream of numbers.
  → [Signals and Waveforms](sec-waveform)

Sine wave
  The simplest {term}`waveform <Waveform>`.
  It consists of a single frequency.
  → [The Sine Wave](sec-sine-wave)

Spectrogram
  A picture of a sound: time goes from left to right, frequency from bottom to top, and the color shows the strength.
  → [Spectrogram](sec-spectrogram)

Spectrum
  Tells how strong each frequency is within a sound.
  → [Frequency Spectrum](sec-freq-spectrum)

Stream
  The result of playing a {term}`pattern <Pattern>`: an object that gives us the next value each time we ask for it.
  → [Streams](sec-stream)

Subtractive synthesis
  Starting with a rich sound and removing what we do not need with {term}`filters <Filter>`.
  → [Subtractive Synthesis and Filters](sec-filters)

Sustain
  In an {term}`envelope <Envelope>`, the **level** that is held until the key is released.
  In an {term}`event <Event>`, ``\sustain`` is the **time** for which the note is held.
  → [Envelopes](sec-envelopes)

Swing
  Delaying every second short note a little, so that a {term}`rhythm <Rhythm>` begins to dance.
  → [Swing](sec-swing)

Syncopation
  Stressing a moment at which nobody expects it, i.e., between the strong {term}`beats <Beat>`.
  → [Syncopation](sec-syncopation)

Synth
  A sound that is running on the {term}`server <Server>`.
  It is built according to a {term}`SynthDef`, like a cake according to a recipe.
  → [SC Synthesizers](sec-synths)

SynthDef
  The blueprint of an instrument.
  It makes no sound by itself, but we can create as many {term}`synths <Synth>` from it as we like.
  → [SC Synthesizers](sec-synths)
```

## T

```{glossary}
Tempo
  The speed of the music, in {term}`beats <Beat>` per minute (bpm).
  SuperCollider's ``TempoClock`` counts in beats per *second*.
  → [Pulse and Tempo](sec-tempo)

Timbre
  The color of a sound: what remains different if two instruments play the same note equally loud and equally long.
  → [Timbre](sec-timbre)

Tonic
  The home note of a {term}`scale <Scale>`.
  A melody feels finished when it arrives there.
  → [Scales & Keys](sec-scales)

Transient
  A short, sudden change in a sound, in most cases at its beginning, such as the stroke of a drumstick.

Transposition
  Moving all notes up or down by the same {term}`interval <Interval>`.
  The melody remains the same, only higher or lower.
  → [Transpositions](sec-transpositions)

Tremolo
  A slow, regular change of the {term}`loudness <Loudness>`.
  Not the same as {term}`vibrato <Vibrato>`.
  → [Low Frequency Oscillators](sec-lfo)

Triangle wave
  A wave that rises and falls in straight lines.
  It contains only odd {term}`harmonics <Harmonics>` and sounds softer than a {term}`square wave <Pulse wave>`.
  → [The Triangle Wave](sec-triangle-wave)

Trigger
  A signal that starts something at the moment it changes from 0 (or less) to a positive number.
  Unlike a {term}`gate <Gate>`, it does not matter how long it stays there.
  → [Demand UGens](sec-demand-ugens)
```

## U

```{glossary}
Unit generator (UGen)
  The building block of all sounds in SuperCollider.
  Each of them produces or changes a {term}`signal <Signal>`, e.g. ``SinOsc`` or ``LPF``.
  → [Unit Generators](sec-ugens)
```

## V

```{glossary}
Vibrato
  A slow, regular change of the {term}`pitch <Pitch>`.
  Not the same as {term}`tremolo <Tremolo>`.
  → [Frequency Modulation](sec-fm)
```

## W

```{glossary}
Waveform
  The shape of a {term}`signal <Signal>` if we draw it over time.
  → [Signals and Waveforms](sec-waveform)

Waveshaping
  Sending a signal through a curve that maps each value to another one.
  It adds new {term}`harmonics <Harmonics>`.
  → [Waveshaping](sec-waveshaping)

Wavetable
  One or more cycles of a {term}`waveform <Waveform>`, stored in a {term}`buffer <Buffer>` and played by an {term}`oscillator <Oscillator>`.
  → [Wavetable Synthesis](sec-wavetable)

White noise
  {term}`Noise` that contains all frequencies with the same strength.
  It sounds like a waterfall.
  → [Noise](sec-noise)

Window
  A curve that fades a short piece of sound in and out before it is analyzed.
  → [Short-Time Fourier Transform](sec-stft)
```
