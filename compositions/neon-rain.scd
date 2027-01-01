/*
NEON RAIN
An original piece in the style of the dark synthesizer film scores of the early 1980s.
D minor, 60 beats per minute, about five minutes long.

How to play it:
    1. Run block 1 (boots the server and defines the sounds).
       If the server is already running, quit it first (s.quit), because the
       options for memory and wire buffers only count when it boots.
    2. Run block 2 (the score).
    3. Run block 3 to listen, or block 4 to write the piece into a file.
Stop it with Cmd + . (or Ctrl + .)

The form (1 bar = 4 beats = 4 seconds):
    bar  0   Rain         rain, a drone, far thunder, glass
    bar  8   Theme        the big brass melody over slow chords
    bar 24   Night        electric piano and choir
    bar 32   City         sequencer, drums, second melody
    bar 56   Return       the theme again, with everything
    bar 68   Rain         bells remember the theme, D major
*/

// ---------------------------------------------------------------- 1. Sounds
(
s.options.memSize = 2 ** 18;
s.options.numWireBufs = 512;

// Three buses: every sound goes to the mix, and some of it to the hall and to the echo.
~mix = 20;
~hall = 22;
~echo = 24;

~defs = [

// The brass: two detuned layers, and a filter that opens after the tone has begun.
// slide: start that many semitones away from the note and glide to it.
SynthDef(\brass, {
    arg freq = 440, vel = 0.7, attack = 0.25, release = 2.2, slide = 0, glide = 0.18,
        pan = 0, gate = 1, amp = 0.1, hall = 0.6, echo = 0.15;
    var bend, vib, f, one, two, sig, swell, env, cutoff;
    bend = EnvGen.kr(Env([slide, 0], [glide], \sine));
    vib = SinOsc.kr(Rand(4.9, 5.4)) * EnvGen.kr(Env([0, 0, 1], [0.7, 1.4], \sine)) * 0.16;
    f = freq * (bend + vib).midiratio;
    one = Saw.ar(f * ({ LFNoise1.kr(0.4, 0.05) + Rand(-0.07, 0.07) } ! 4).midiratio);
    two = Pulse.ar(f * [-0.06, 0.06].midiratio, SinOsc.kr([0.31, 0.43], 0, 0.14, 0.36));
    sig = Splay.ar(one, 0.6) + (two * 0.5) + (SinOsc.ar(f) * 0.5);
    // the swell of the filter is slower than the swell of the volume
    swell = EnvGen.kr(Env([0.15, 1, 0.62, 0], [attack * 2.2, 1.8, release], [1, -2, -3], 2), gate);
    cutoff = freq * (2 ** (swell * vel * 4.2)) * LFNoise1.kr(0.7, 0.08, 1);
    sig = RLPF.ar(sig, cutoff.clip(80, 11000), 0.75);
    sig = LPF.ar(sig, (cutoff * 1.8).clip(80, 14000));
    sig = HPF.ar(sig, freq * 0.5);
    env = EnvGen.kr(Env.adsr(attack, 1.5, 0.8, release, 1, -2), gate, doneAction: Done.freeSelf);
    sig = (sig * 0.8).tanh * env * amp;
    sig = Balance2.ar(sig[0], sig[1], pan);
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
    Out.ar(~echo, sig * echo);
}),

// A dark pad for the chords.
SynthDef(\pad, {
    arg freq = 220, cutoff = 1100, attack = 2.5, release = 4, gate = 1, amp = 0.1, hall = 0.5;
    var sig, bloom, env;
    sig = Saw.ar(freq * ({ LFNoise1.kr(Rand(0.1, 0.4), 0.1) } ! 5).midiratio);
    sig = Splay.ar(sig, 0.9) + (SinOsc.ar(freq * [0.999, 1.001]) * 0.4);
    bloom = EnvGen.kr(Env.adsr(attack * 1.6, 3, 0.6, release), gate);
    sig = RLPF.ar(sig, (cutoff * bloom * SinOsc.kr(Rand(0.05, 0.1), Rand(0, 2pi), 0.25, 1) + 180), 0.8);
    env = EnvGen.kr(Env.asr(attack, 1, release, \sine), gate, doneAction: Done.freeSelf);
    sig = sig * env * amp;
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
}),

// High strings: one oscillator pair and three moving delay lines.
SynthDef(\strings, {
    arg freq = 440, attack = 2, release = 3, gate = 1, amp = 0.1, hall = 0.7;
    var dry, sig, env;
    dry = Saw.ar(freq) + Saw.ar(freq * 2.003, 0.3);
    dry = LPF.ar(HPF.ar(dry, 300), 5000) * 0.5;
    sig = Splay.ar({ |i|
        var phase = i * 2pi / 3;
        DelayC.ar(dry, 0.05, 0.01 + SinOsc.kr(0.6, phase, 0.0024) + SinOsc.kr(6, phase, 0.0003))
    } ! 3);
    env = EnvGen.kr(Env.asr(attack, 1, release, \sine), gate, doneAction: Done.freeSelf);
    sig = sig * env * amp;
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
}),

// A choir that sings "ah": saw waves through five vowel filters.
SynthDef(\choir, {
    arg freq = 220, attack = 1.8, release = 3, gate = 1, amp = 0.1, hall = 0.9;
    var src, sig, env;
    sig = {
        src = Saw.ar(freq * (LFNoise1.kr(3, 0.08) + SinOsc.kr(Rand(4.6, 5.6), 0, 0.12) + Rand(-0.1, 0.1)).midiratio);
        src = src + PinkNoise.ar(0.08);
        Mix(BPF.ar(src, [650, 1080, 2650, 2900, 3250] * Rand(0.97, 1.03),
            [0.12, 0.08, 0.05, 0.05, 0.05], [1, 0.5, 0.35, 0.3, 0.1]))
    } ! 4;
    sig = Splay.ar(sig) * 4;
    env = EnvGen.kr(Env.asr(attack, 1, release, \sine), gate, doneAction: Done.freeSelf);
    sig = sig * env * amp;
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
}),

// Electric piano: frequency modulation, plus the short "ting" of the metal.
SynthDef(\piano, {
    arg freq = 440, vel = 0.6, gate = 1, amp = 0.1, hall = 0.4, echo = 0.35;
    var env, body, ting, sig;
    env = EnvGen.kr(Env.perc(0.003, (900 / freq).clip(1.5, 6), 1, -4))
        * EnvGen.kr(Env.asr(0, 1, 0.5), gate, doneAction: Done.freeSelf);
    body = SinOsc.ar(freq, SinOsc.ar(freq) * env * vel * 1.9);
    ting = SinOsc.ar((freq * 14).min(9000)) * EnvGen.kr(Env.perc(0.001, 0.25)) * vel * 0.12;
    sig = Pan2.ar(body + ting, SinOsc.kr(3.2, 0, 0.45)) * env * amp;
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
    Out.ar(~echo, sig * echo);
}),

// The short notes of the sequencer.
SynthDef(\pulse, {
    arg freq = 110, cutoff = 900, decay = 0.22, pan = 0, amp = 0.1, hall = 0.12, echo = 0.25;
    var sig, env;
    sig = Saw.ar(freq * [0.997, 1.003]) + Pulse.ar(freq * 0.5, 0.4, 0.6);
    sig = RLPF.ar(sig, (EnvGen.kr(Env.perc(0.002, decay, 1, -5)) * cutoff * 3 + (cutoff * 0.4)).clip(60, 12000), 0.35);
    env = EnvGen.kr(Env.perc(0.003, decay * 1.6, 1, -4), doneAction: Done.freeSelf);
    sig = Balance2.ar(sig[0], sig[1], pan) * env * amp;
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
    Out.ar(~echo, sig * echo);
}),

// The foundation: a sine wave and a dark saw wave.
SynthDef(\bass, {
    arg freq = 55, cutoff = 220, attack = 0.8, release = 2, gate = 1, amp = 0.2;
    var sig, env;
    sig = SinOsc.ar(freq) + LPF.ar(Mix(Saw.ar(freq * [0.997, 1, 1.004])), LFNoise1.kr(0.3).range(0.6, 1.5) * cutoff, 0.6);
    env = EnvGen.kr(Env.asr(attack, 1, release, \sine), gate, doneAction: Done.freeSelf);
    sig = (sig * 0.7).tanh * env * amp;
    Out.ar(~mix, sig ! 2);
    Out.ar(~hall, sig ! 2 * 0.1);
}),

// Glass bells.
SynthDef(\glass, {
    arg freq = 880, decay = 3, pan = 0, amp = 0.05, hall = 0.9, echo = 0.5;
    var sig;
    sig = Mix(SinOsc.ar(freq * [1, 2.01, 2.76, 5.4], 0, [1, 0.4, 0.3, 0.12])
        * EnvGen.kr(Env.perc(0.002, 1, 1, -5), timeScale: decay * [1, 0.7, 0.45, 0.2]));
    sig = Pan2.ar(sig, pan, amp);
    Line.kr(0, 1, decay + 0.1, doneAction: Done.freeSelf);
    Out.ar(~mix, sig * 0.5);
    Out.ar(~hall, sig * hall);
    Out.ar(~echo, sig * echo);
}),

// Kettle drum.
SynthDef(\timpani, {
    arg freq = 73, decay = 2.2, pan = 0, amp = 0.4, hall = 0.5;
    var bend, sig, hit;
    bend = EnvGen.kr(Env([1.25, 1], [0.09], -4));
    sig = Mix(SinOsc.ar(freq * bend * [1, 1.5, 1.98, 2.44], 0, [1, 0.5, 0.3, 0.15])
        * EnvGen.kr(Env.perc(0.002, 1, 1, -5), timeScale: decay * [1, 0.7, 0.5, 0.35]));
    hit = LPF.ar(PinkNoise.ar, 900) * EnvGen.kr(Env.perc(0.001, 0.09)) * 1.5;
    sig = Pan2.ar((sig + hit).tanh, pan, amp);
    Line.kr(0, 1, decay + 0.1, doneAction: Done.freeSelf);
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
}),

// A very deep hit, and the thunder that follows it.
SynthDef(\boom, {
    arg amp = 0.5, hall = 0.5;
    var sig, roll;
    sig = SinOsc.ar(EnvGen.kr(Env([95, 42, 33], [0.12, 3], \exp))) * EnvGen.kr(Env.perc(0.004, 4.5, 1, -4));
    roll = LPF.ar(BrownNoise.ar(1 ! 2), EnvGen.kr(Env([700, 90], [5], \exp)))
        * EnvGen.kr(Env.perc(0.02, 6, 1, -3)) * LFNoise2.kr(7).range(0.3, 1);
    sig = ((sig * 1.4).tanh + roll) * amp;
    Line.kr(0, 1, 6.1, doneAction: Done.freeSelf);
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
}),

// The big snare: its noise is cut off suddenly (a "gated reverb").
SynthDef(\snare, {
    arg amp = 0.3, length = 0.32, hall = 0.25;
    var sig, room;
    sig = SinOsc.ar(EnvGen.kr(Env([330, 175], [0.04], \exp))) * EnvGen.kr(Env.perc(0.001, 0.16));
    room = BPF.ar(WhiteNoise.ar(1 ! 2), 1700, 1.6) * EnvGen.kr(Env([0, 1, 0.45, 0], [0.002, length, 0.03], [0, -2, -2]));
    sig = (sig + (room * 1.3)).tanh * amp;
    Line.kr(0, 1, length + 0.1, doneAction: Done.freeSelf);
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * hall);
}),

// A small metallic tick.
SynthDef(\tick, {
    arg amp = 0.05, decay = 0.05, pan = 0;
    var sig = HPF.ar(WhiteNoise.ar, 7000) * EnvGen.kr(Env.perc(0.001, decay), doneAction: Done.freeSelf);
    sig = Pan2.ar(sig, pan, amp);
    Out.ar(~mix, sig);
    Out.ar(~echo, sig * 0.3);
}),

// Rain: a soft hiss, and single drops.
SynthDef(\rain, {
    arg gate = 1, amp = 0.1, attack = 6, release = 10;
    var hiss, drops, sig, env;
    hiss = LPF.ar(HPF.ar(PinkNoise.ar(1 ! 2), 900), 7000) * LFNoise2.kr([0.2, 0.23]).range(0.6, 1);
    drops = Mix.fill(8, { Pan2.ar(
        Ringz.ar(Dust.ar(5) * 0.06, LFNoise0.kr(4).exprange(1400, 6000), 0.012), Rand(-1, 1)) });
    sig = hiss + drops;
    env = EnvGen.kr(Env.asr(attack, 1, release, \sine), gate, doneAction: Done.freeSelf);
    sig = sig * env * amp;
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * 0.15);
}),

// Something big flies past: it gets louder and brighter, moves from one side
// to the other, and its pitch falls while it passes (the Doppler effect).
SynthDef(\flyby, {
    arg freq = 70, length = 12, side = 1, amp = 0.1;
    var near, bend, sig;
    near = EnvGen.kr(Env([0, 1, 0], [length * 0.5, length * 0.5], [4, -4]), doneAction: Done.freeSelf);
    bend = EnvGen.kr(Env([1.5, 1.5, -1.5, -1.5], [length * 0.35, length * 0.3, length * 0.35], \sine)).midiratio;
    sig = Mix(Saw.ar(freq * bend * [1, 1.007, 1.5, 2.01], [1, 1, 0.6, 0.4])) + PinkNoise.ar(0.6);
    sig = RLPF.ar(sig, near.linexp(0, 1, 120, 1800), 0.5);
    sig = Pan2.ar(sig, Line.kr(-0.9, 0.9, length) * side) * near * amp;
    Out.ar(~mix, sig);
    Out.ar(~hall, sig * 0.7);
}),

// The echo: left and right answer each other.
SynthDef(\echoUnit, {
    arg time = 0.5, feedback = 0.45;
    var in = In.ar(~echo, 2), loop;
    loop = LocalIn.ar(2);
    loop = LPF.ar(HPF.ar(loop, 200), 3500);
    loop = DelayC.ar([in.sum * 0.7, 0] + (loop.reverse * feedback), 2, time - ControlDur.ir);
    LocalOut.ar(loop);
    Out.ar(~mix, loop * 0.7);
    Out.ar(~hall, loop * 0.4);
}),

// The hall: eight delay lines that feed each other. It rings for many seconds.
SynthDef(\hallUnit, {
    arg decay = 7, damp = 4200, level = 0.5;
    var in, times, loop, sig;
    in = HPF.ar(DelayN.ar(In.ar(~hall, 2), 0.05, 0.035), 140);
    [0.0047, 0.0083, 0.0131, 0.0197].do({ |t| in = AllpassN.ar(in, 0.05, t * [1, 1.09], 0.25) });
    times = [0.0437, 0.0533, 0.0617, 0.0719, 0.0811, 0.0907, 0.1013, 0.1129];
    loop = LocalIn.ar(8);
    loop = loop - (loop.sum * 0.25);         // mix all lines without changing the energy
    loop = loop * (0.001 ** (times / decay)); // lose 60 dB in "decay" seconds
    loop = HPF.ar(LPF.ar(loop, damp), 60);
    loop = DelayC.ar(loop + (in ++ in ++ in ++ in), 0.2,
        times - ControlDur.ir + SinOsc.kr({ Rand(0.1, 0.5) } ! 8, { Rand(0, 2pi) } ! 8, 0.0002));
    LocalOut.ar(loop);
    sig = [loop[0] + loop[2] - loop[4] + loop[6], loop[1] - loop[3] + loop[5] + loop[7]];
    Out.ar(~mix, sig * level * 0.5);
}),

// The last step: a little warmth, and a limiter that catches the peaks.
SynthDef(\master, {
    arg gain = 1;
    var sig = In.ar(~mix, 2) * gain;
    sig = LeakDC.ar(sig);
    sig = (sig * 0.9).tanh;
    sig = Limiter.ar(sig, 0.89, 0.01);
    Out.ar(0, sig);
})
];

s.waitForBoot({ ~defs.do({ |def| def.add }) });
)

// ---------------------------------------------------------------- 2. The score
(
var bar = { |n| n * 4 };    // the position of a bar in beats
var chords, theme, answer, second, line, hold, steps, glissando;

// A melody: a list of notes [midinote, length in beats, loudness, slide in semitones].
line = { |notes, instrument = \brass, transpose = 0, amp = 0.1 ... more|
    Pbind(*([
        \instrument, instrument,
        [\midinote, \dur, \vel, \slide], Pseq(notes),
        \ctranspose, transpose,
        \legato, 0.96,
        \amp, Pkey(\vel) * amp
    ] ++ more))
};

// Long notes or chords: a list of [notes, length in beats].
hold = { |list, instrument, amp ... more|
    Pbind(*([\instrument, instrument, [\midinote, \dur], Pseq(list), \legato, 1, \amp, amp] ++ more))
};

theme = [
    [69, 3, 0.60, -5], [76, 1, 0.70, 0], [74, 4, 0.66, 0],
    [77, 3, 0.74, -3], [76, 0.5, 0.6, 0], [74, 0.5, 0.6, 0], [69, 4, 0.58, 0],
    [70, 2, 0.60, 0], [74, 1, 0.66, 0], [77, 1, 0.72, 0], [81, 3, 0.86, -4], [79, 1, 0.74, 0],
    [76, 4, 0.72, 0], [73, 4, 0.60, 0]
];

answer = [
    [81, 3, 0.84, -5], [79, 0.5, 0.7, 0], [77, 0.5, 0.7, 0], [76, 1, 0.68, 0], [77, 1, 0.7, 0], [74, 2, 0.62, 0],
    [72, 2, 0.60, 0], [69, 1, 0.56, 0], [72, 1, 0.62, 0], [79, 3, 0.80, -2], [77, 1, 0.7, 0],
    [74, 2, 0.62, 0], [76, 2, 0.68, 0], [77, 1, 0.72, 0], [81, 3, 0.84, -4],
    [79, 1, 0.74, 0], [76, 1, 0.66, 0], [74, 1, 0.60, 0], [76, 1, 0.62, 0], [73, 4, 0.56, 0]
];

second = [
    [69, 2, 0.7, 0], [74, 2, 0.75, 0], [77, 4/3, 0.8, 0], [76, 2/3, 0.7, 0], [74, 2, 0.7, 0],   // Dm
    [76, 3, 0.8, -2], [79, 1, 0.8, 0], [76, 2, 0.72, 0], [72, 2, 0.66, 0],                      // C
    [74, 2, 0.7, 0], [77, 2, 0.8, 0], [82, 3, 0.92, -5], [81, 1, 0.8, 0],                       // Bb
    [81, 4, 0.85, 0], [79, 4/3, 0.75, 0], [77, 2/3, 0.7, 0], [72, 2, 0.66, 0],                  // F
    [70, 2, 0.66, 0], [74, 2, 0.74, 0], [79, 3, 0.86, -5], [81, 1, 0.8, 0],                     // Gm
    [82, 3, 0.9, 0], [81, 1, 0.8, 0], [77, 2, 0.75, 0], [74, 2, 0.7, 0],                        // Bb
    [76, 2, 0.74, 0], [79, 2, 0.84, 0], [84, 3, 0.98, -5], [82, 1, 0.85, 0],                    // C
    [81, 8, 0.9, 0],                                                                            // Dm
    [76, 4, 0.7, 0], [79, 4, 0.8, 0], [82, 4, 0.9, 0], [85, 4, 1, 0]                            // A7
];

// The chords of the theme, two bars each.
chords = [
    [[50, 57, 60, 64, 65], 8], [[46, 53, 57, 62, 65], 8],     // Dm9, Bbmaj7
    [[43, 53, 58, 62, 69], 8], [[45, 52, 57, 62, 64], 4], [[45, 52, 57, 61, 64], 4],  // Gm9, Asus4, A
    [[50, 57, 60, 64, 65], 8], [[41, 53, 57, 60, 67], 8],     // Dm9, F9
    [[46, 53, 57, 62, 64], 8], [[45, 52, 57, 62, 64], 4], [[45, 52, 57, 61, 64], 4]   // Bbmaj7#11, Asus4, A
];

// The sequencer: twelve fast notes on two beats, built from the chord:
// [root, third, number of repeats, ninth].
steps = { |roots|
    Pseq(roots.collect({ |r|
        var root = r[0], third = r[1], n = r[2], ninth = r[3] ? 14;
        Pseq([0, 12, 7, 12, 12 + third, 7, 0, 12, 7, ninth, 12 + third, 19] + root, n)
    }))
};

// Glass notes that run up or down and get softer.
glissando = { |notes, amp = 0.03|
    Pbind(
        \instrument, \glass,
        \midinote, Pseq(notes),
        \dur, 0.085,
        \decay, 2.5,
        \pan, Pseries(-0.8, 1.6 / notes.size),
        \amp, Pgeom(amp, 0.96)
    )
};

~parts = (

    rain: Ptpar([
        0, Pbind(\instrument, \rain, \dur, Pseq([bar.(10)]), \legato, 1, \amp, 0.42),
        bar.(23), Pbind(\instrument, \rain, \dur, Pseq([bar.(9)]), \legato, 1, \amp, 0.2),
        bar.(66), Pbind(\instrument, \rain, \dur, Pseq([bar.(10)]), \legato, 1, \amp, 0.42)
    ]),

    flyby: Ptpar([
        bar.(3), Pbind(\instrument, \flyby, \freq, Pseq([73.4]), \length, 14, \side, 1, \dur, 14, \amp, 0.16),
        bar.(28), Pbind(\instrument, \flyby, \freq, Pseq([58.3]), \length, 15, \side, -1, \dur, 15, \amp, 0.14),
        bar.(70), Pbind(\instrument, \flyby, \freq, Pseq([73.4]), \length, 14, \side, -1, \dur, 14, \amp, 0.12)
    ]),

    bass: Ptpar([
        bar.(1), hold.([[[26, 38], 28]], \bass, 0.08, \attack, 8),
        bar.(8), hold.([[38, 8], [34, 8], [31, 8], [33, 8], [38, 8], [29, 8], [34, 8], [33, 8]], \bass, 0.13),
        bar.(24), hold.([[34, 4], [33, 4], [31, 4], [29, 4], [39, 4], [38, 4], [31, 4], [33, 4]], \bass, 0.1),
        bar.(36), hold.([[38, 8], [36, 8], [34, 8], [29, 8], [31, 8], [34, 8], [36, 8], [38, 8], [33, 16]], \bass, 0.11, \attack, 0.05, \release, 0.5),
        bar.(56), hold.([[38, 8], [34, 8], [31, 8], [33, 8], [34, 4], [36, 4], [[26, 38], 24]], \bass, 0.13, \release, 9)
    ]),

    pad: Ptpar([
        bar.(4), hold.([[[50, 57, 64], 16]], \pad, 0.05, \attack, 7),
        bar.(8), hold.(chords, \pad, 0.055),
        bar.(36), hold.([
            [[50, 57, 62, 65], 8], [[48, 55, 60, 64], 8], [[46, 53, 58, 62], 8], [[45, 53, 57, 60], 8],
            [[43, 55, 58, 62], 8], [[46, 53, 58, 62], 8], [[48, 55, 60, 64], 8], [[50, 57, 62, 65], 8],
            [[45, 52, 57, 62], 8], [[45, 55, 58, 61, 64], 8]
        ], \pad, 0.05, \attack, 1, \release, 2, \cutoff, 1700),
        bar.(56), hold.(chords[0..4] ++ [
            [[46, 53, 58, 62, 65], 4], [[48, 55, 60, 64, 67], 4], [[50, 57, 62, 64, 66], 28]
        ], \pad, 0.07, \release, 9, \cutoff, 1700)
    ]),

    strings: Ptpar([
        bar.(16), hold.([[[72, 76], 8], [[69, 72], 8], [[69, 74], 8], [[69, 74], 4], [[69, 73], 4]], \strings, 0.13),
        bar.(44), hold.([[[74, 79], 8], [[77, 82], 8], [[76, 84], 8], [[77, 81], 8], [[76, 81], 8], [[79, 85], 8]], \strings, 0.14, \attack, 1),
        bar.(56), hold.([[[77, 81], 8], [[77, 82], 8], [[74, 82], 8], [[76, 81], 4], [[73, 81], 4], [[74, 82], 4], [[76, 84], 4], [[78, 81, 86], 16]], \strings, 0.14, \release, 8)
    ]),

    choir: Ptpar([
        bar.(24), hold.([
            [[58, 62, 65], 4], [[57, 60, 64], 4], [[58, 62, 65], 4], [[57, 60, 64], 4],
            [[55, 58, 62], 4], [[57, 60, 65], 4], [[58, 62, 65], 4], [[57, 61, 64], 4]
        ], \choir, 0.06),
        bar.(56), hold.([
            [[62, 65, 69], 8], [[62, 65, 70], 8], [[62, 67, 70], 8], [[62, 64, 69], 4], [[61, 64, 69], 4],
            [[62, 65, 70], 4], [[64, 67, 72], 4], [[62, 66, 69], 20]
        ], \choir, 0.07, \release, 8)
    ]),

    brass: Ptpar([
        // a far call before the theme begins
        bar.(5), line.([[50, 6, 0.5, 7]], \brass, 0, 0.12, \attack, 1.5, \release, 4, \hall, 1, \pan, -0.3),
        bar.(8), line.(theme ++ answer, \brass, 0, 0.3),
        bar.(36), line.(second, \brass, 0, 0.3, \attack, 0.12, \release, 1.2),
        bar.(44), line.(second[17..], \brass, -12, 0.15, \attack, 0.15, \release, 1, \pan, -0.35),
        // the theme returns in two octaves
        bar.(56), line.(theme, \brass, 0, 0.32, \attack, 0.18),
        bar.(56), line.(theme, \brass, -12, 0.2, \attack, 0.22, \pan, 0.3),
        bar.(64), line.([[74, 2, 0.8, 0], [77, 2, 0.85, 0], [79, 2, 0.9, 0], [84, 2, 0.95, 0], [81, 14, 1, -3]], \brass, 0, 0.32, \release, 7),
        bar.(64), line.([[62, 2, 0.8, 0], [65, 2, 0.85, 0], [67, 2, 0.9, 0], [72, 2, 0.95, 0], [66, 14, 1, 0]], \brass, 0, 0.18, \release, 7, \pan, 0.3)
    ]),

    piano: Ptpar([
        bar.(24), hold.([
            [[53, 57, 60, 62], 4], [[52, 55, 60, 64], 4], [[53, 58, 62, 69], 4], [[52, 57, 60, 67], 4],
            [[50, 55, 58, 67], 4], [[53, 57, 60, 64], 4], [[53, 58, 62, 65], 4], [[55, 58, 61, 64], 4]
        ], \piano, 0.06, \strum, 0.05, \vel, 0.45),
        bar.(24), line.([
            [\rest, 1.5, 0.5, 0], [77, 0.5, 0.5, 0], [81, 1.5, 0.7, 0], [79, 0.5, 0.5, 0],
            [76, 2.5, 0.6, 0], [72, 0.5, 0.45, 0], [74, 1, 0.5, 0],
            [70, 1.5, 0.5, 0], [74, 0.5, 0.5, 0], [81, 2, 0.7, 0],
            [79, 1, 0.6, 0], [76, 3, 0.55, 0],
            [\rest, 1, 0.5, 0], [74, 0.5, 0.5, 0], [79, 0.5, 0.6, 0], [82, 1.5, 0.75, 0], [79, 0.5, 0.55, 0],
            [81, 2, 0.65, 0], [77, 1, 0.55, 0], [76, 1, 0.5, 0],
            [74, 1.5, 0.55, 0], [77, 0.5, 0.55, 0], [82, 1, 0.65, 0], [81, 1, 0.6, 0],
            [79, 1, 0.55, 0], [76, 1, 0.5, 0], [73, 2, 0.5, 0]
        ], \piano, 0, 0.26, \timingOffset, Pwhite(0, 0.03))
    ]),

    sequencer: Ptpar([
        bar.(32), Pbind(
            \instrument, \pulse,
            \midinote, steps.([
                [38, 3, 8], [38, 3, 4], [36, 4, 4], [34, 4, 4], [29, 4, 4],
                [31, 3, 4], [34, 4, 4], [36, 4, 4], [38, 3, 4], [33, 5, 4, 13], [33, 4, 4, 13]
            ]),
            \dur, 1/6,
            \cutoff, Pseg([150, 700, 1100, 800, 2600], [16, 32, 32, 16], \exp),
            \decay, Pseg([0.14, 0.24], [96]),
            \pan, Pseq([-0.4, 0.4], inf),
            \amp, Pseq([1, 0.6, 0.75, 0.6, 0.8, 0.6], inf) * Pseg([0.07, 0.38, 0.38], [16, 80])
        ),
        bar.(56), Pbind(
            \instrument, \pulse,
            \midinote, steps.([[38, 3, 4], [34, 4, 4], [31, 3, 4], [33, 5, 2, 13], [33, 4, 2, 13], [34, 4, 2], [36, 4, 2], [38, 4, 8]]),
            \dur, 1/6,
            \cutoff, Pseg([1600, 1200, 1600, 150], [20, 12, 8, 16], \exp),
            \pan, Pseq([-0.4, 0.4], inf),
            \amp, Pseq([1, 0.6, 0.75, 0.6, 0.8, 0.6], inf) * Pseg([0.3, 0.3, 0.01], [40, 16])
        )
    ]),

    drums: Ptpar([
        // the City: kettle drums on a slow pattern, the snare on the third beat
        bar.(36), Pbind(
            \instrument, \timpani,
            [\dur, \amp], Pseq([[1.5, 0.34], [0.5, 0.2], [1.5, 0.28], [0.5, 0.2]], 16),
            \freq, Pstutter(8, Pseq([73.4, 65.4, 58.3, 87.3, 49 * 2, 58.3, 65.4, 73.4], 1)),
            \pan, Pseq([0, -0.3, 0.1, 0.3], inf)
        ),
        bar.(40), Pbind(\instrument, \snare, \dur, Pseq([Rest(2)] ++ (4 ! 12)), \amp, 0.15),
        // a roll that leads back to the theme
        bar.(52), Pbind(
            \instrument, \timpani, \freq, 55, \decay, 1,
            \dur, Pseq([Pseq([1], 8), Pseq([1/2], 8), Pseq([1/6], 24)]),
            \amp, Pseg([0.14, 0.2, 0.4], [8, 8], \exp),
            \pan, Pseq([-0.3, 0.3], inf)
        ),
        bar.(56), Pbind(
            \instrument, \timpani,
            [\dur, \amp], Pseq([[3, 0.42], [1, 0.25], [3.5, 0.34], [0.5, 0.25]], 5),
            \freq, Pseq([73.4, 58.3, 98, 55].stutter(4) ++ [58.3, 58.3, 65.4, 65.4])
        ),
        bar.(56), Pbind(\instrument, \snare, \dur, Pseq([Rest(2)] ++ (4 ! 10)), \amp, 0.17, \length, 0.4)
    ]),

    ticks: Ptpar([
        bar.(36), Pbind(
            \instrument, \tick, \dur, 1/3,
            \amp, Pseq([0.05, 0.16, 0.09], 80),
            \decay, Pseq([0.03, 0.03, 0.09], inf),
            \pan, Pseq([-0.5, 0.2, 0.6, 0], inf)
        )
    ]),

    booms: Ptpar([0, 8, 16, 24, 56, 66].collect({ |b, i|
        [bar.(b) + if(b == 0, 2, 0), Pbind(\instrument, \boom, \dur, Pseq([6]), \amp, [0.3, 0.5, 0.35, 0.25, 0.6, 0.5][i])]
    }).flatten(1)),

    glass: Ptpar([
        bar.(2), glissando.([98, 93, 88, 86, 81, 76, 74, 69]),
        bar.(6) + 1, glissando.([69, 74, 76, 81, 86, 88, 93, 98, 100]),
        bar.(11) + 2, glissando.([98, 93, 89, 86, 81, 77, 74]),
        bar.(15) + 1, glissando.([73, 76, 81, 85, 88, 93, 97, 100]),
        bar.(19) + 2, glissando.([101, 96, 93, 91, 89, 84, 81, 79]),
        bar.(23) + 2, glissando.([97, 93, 88, 85, 81, 76, 73]),
        bar.(55) + 2, glissando.([69, 73, 76, 79, 82, 85, 88, 91, 94, 97, 100], 0.05),
        bar.(66), glissando.([102, 100, 98, 93, 90, 88, 86, 81, 78, 76, 74], 0.05),
        // the bells remember the theme, now in major
        bar.(69), Pbind(
            \instrument, \glass,
            [\midinote, \dur], Pseq([[81, 3], [88, 1], [86, 4], [90, 3], [88, 0.5], [86, 0.5], [81, 5], [74, 4]]),
            \decay, 5, \amp, Pseg([0.07, 0.04], [20])
        )
    ])
);

~length = bar.(79);
~song = Ppar(~parts.values.asArray);
)

// ---------------------------------------------------------------- 3. Play
(
// The effects have to come after all the other sounds.
~effects = Group.after(s.defaultGroup);
Synth.tail(~effects, \echoUnit);
Synth.tail(~effects, \hallUnit);
Synth.tail(~effects, \master);
~song.play(TempoClock(1));
)

// ---------------------------------------------------------------- 4. Write a file
(
// Renders the piece much faster than real time, and without a sound from the speakers.
~render = { |path, song|
    var score = song.asScore(~length).score;
    score = [[0.0, [\g_new, 2, 3, 1]]]
        ++ ~defs.collect({ |def| [0.0, [\d_recv, def.asBytes]] })
        ++ [\echoUnit, \hallUnit, \master].collect({ |name, i| [0.0, [\s_new, name, 900 + i, 1, 2]] })
        ++ score.select({ |event| (event[0] < ~length) and: { event[1][0] != \c_set } })
        ++ [[~length, [\c_set, 0, 0]]];
    Score(score).recordNRT(
        path.splitext[0] ++ ".osc", path,
        sampleRate: 48000, headerFormat: "WAV", sampleFormat: "int24",
        options: ServerOptions.new
            .numOutputBusChannels_(2).numInputBusChannels_(0)
            .memSize_(2 ** 18).numWireBufs_(512),
        duration: ~length,
        action: { ("Finished: " ++ path).postln }
    );
};
~render.(Platform.userHomeDir +/+ "neon-rain.wav", ~song);
)
