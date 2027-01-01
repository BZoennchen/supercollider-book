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

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
import matplotlib.pyplot as plt
```

(sec-machine-learning-music)=
# Machine Learning

In the section [Learning the Chain](2-markov-chains.md), we counted how often one note follows another in a melody by Bach.
Then we used these counts to generate new melodies.
Without calling it by its name, we already did *machine learning*: we did not write down the rules but estimated them from an example.

This is the main difference to our other methods.
In [dice music](1-dice-music.md), we composed the phrases, and in [fractal music](3-fractals.md), we chose the motif.
In [evolutionary music](4-evolution.md), the computer searched, but our rules or our ears judged.
In machine learning, the rules come from **data**, and it is no longer obvious who has written them.

In this section, we build a small neural network that learns from Bach's chorales.
It is tiny compared to the systems that make the headlines.
But we can look at each part of it, and it shares its basic idea with them: predict what comes next.

## Where the Markov Chain Fails

Let us collect more material.
The Python library [music21](https://www.music21.org/) comes with a large collection of chorales by Johann Sebastian Bach.
We extract the soprano, i.e., the melody, of all chorales in 4/4 time and in a major key and transpose them to C major.
Reading all the files takes a minute or two:

```python
from music21 import corpus

def get_melody(path):
    soprano = corpus.parse(path).parts.getElementById('Soprano')
    if soprano is None:
        return None
    keys = soprano.flatten().getElementsByClass('KeySignature')
    times = soprano.flatten().getElementsByClass('TimeSignature')
    if len(keys) == 0 or [t.ratioString for t in times] != ['4/4']:
        return None

    # transpose such that there are no accidentals in the key signature
    shift = (-7 * keys[0].sharps + 6) % 12 - 6
    notes = soprano.stripTies().flatten().notes
    start = notes[0].beat - 1 # many chorales start with an upbeat
    melody = [(n.pitch.midi + shift, float(n.quarterLength)) for n in notes]
    return float(start), melody

melodies = {}
for path in corpus.getComposer('bach'):
    result = get_melody(path) if 'bwv' in str(path) else None
    # keep melodies that end on C, i.e., those in a major key
    if result is not None and result[1][-1][0] % 12 == 0:
        # Bach used some tunes many times, so we keep one version of each
        opening = tuple(pitch for pitch, _ in result[1][:6])
        melodies.setdefault(opening, result)

melodies = list(melodies.values())
```

This leaves us with 95 melodies and about 4700 notes.
As before, an event is a pair of midi note and duration.
We use 80 percent of the melodies for training.
The remaining 20 percent are the *test data*: melodies the model has never seen.
This is why it is important to remove multiple versions of the same tune.
Otherwise, the model could find the answers of the test in its training data.

Now we ask Markov chains of different orders to guess each next event of the test melodies.
How often do they encounter a state they have never seen?
And how often is their best guess correct?
These are the average results for six random splits of the data:

| Model                | Unknown state | Correct guess |
| -------------------- | ------------- | ------------- |
| Markov chain, order 1 | 1 %          | 30 %          |
| Markov chain, order 2 | 9 %          | 33 %          |
| Markov chain, order 3 | 27 %         | 27 %          |
| Markov chain, order 4 | 50 %         | 20 %          |

More memory helps at first, but then the results get worse.
A chain of order 4 is lost half of the time.
It treats each state as something unique: if a single note differs from what it knows, it knows nothing.
For a human, on the other hand, two contexts that are almost the same lead to similar expectations.

## From Counting to Learning

There is another way to get the transition probabilities.
Instead of counting, we start with random numbers and improve them step by step:

1. Show the model a note and let it assign a probability to each possible next note.
2. Compare this with the note that really follows. The *loss* is the negative logarithm of the probability $p$ the model gave to the correct note:

   $$L = -\ln(p).$$

   If the model was certain and right ($p = 1$), the loss is 0. The more surprised it is, the greater the loss.
3. Change all numbers a tiny bit in the direction that reduces the loss. This is called *gradient descent*.
4. Repeat.

If the model consists of a single matrix with one row for each current note, this process ends up with the same probabilities we get by counting.
I show this in my notebook [Learning the Markov matrix](https://aica-dissemination.onrender.com/lab/lab/index.html?path=course/18-learning-the-markov-matrix.ipynb).
So the simplest network of this kind **is** a first-order Markov chain.

Why should we take this detour if we can simply count?
Because we can now replace the matrix with something more powerful.

## A Small Neural Network

Our network follows an idea that Yoshua Bengio and his colleagues introduced for language {cite}`bengio:2003`.
It sees the last eight notes and predicts the next one in three steps:

1. **Embedding:** each event is represented by a vector of 12 numbers. At first, these numbers are random. During the training, events that behave similarly can move closer together.
2. **Hidden layer:** the eight vectors are combined into 96 new numbers.
3. **Output:** from these, the network computes a probability for each event.

There is one more thing.
The Markov chain knew nothing about bars.
Therefore, we also tell our network the position within the bar.

First, we translate the melodies into numbers.
Two special events mark the start and the end of a melody:

```python
import numpy as np

rng = np.random.default_rng(1)
START, END = 0, 1
CONTEXT = 8 # the network sees the last 8 notes

events = sorted({note for _, melody in melodies for note in melody})
index = {event: i + 2 for i, event in enumerate(events)}
V = len(events) + 2 # number of possible events, including START and END

def examples(some_melodies):
    contexts, positions, targets = [], [], []
    for start, melody in some_melodies:
        context, time = [START] * CONTEXT, start
        for token in [index[note] for note in melody] + [END]:
            contexts.append(context)
            positions.append(int(time * 4) % 16) # sixteenth note within the bar
            targets.append(token)
            context = context[1:] + [token]
            if token != END:
                time += events[token - 2][1]
    return np.array(contexts), np.array(positions), np.array(targets)

# we hide one out of five melodies from the network
order = rng.permutation(len(melodies))
split = len(melodies) // 5
test = examples([melodies[i] for i in order[:split]])
train = examples([melodies[i] for i in order[split:]])
```

The network consists of a few matrices.
Computing its answer only requires multiplications, additions, and two simple functions:

```python
EMBED, HIDDEN = 12, 96

def create_network():
    inputs = CONTEXT * EMBED + 16
    return {

        # one vector per event
        'E': rng.normal(0, 0.1, (V, EMBED)),

         # one vector per position                    
        'P': np.eye(16),               

        'W': rng.normal(0, 1 / np.sqrt(inputs), (inputs, HIDDEN)),
        'b': np.zeros(HIDDEN),
        'U': np.zeros((HIDDEN, V)),
        'c': np.zeros(V)
    }

def forward(net, contexts, positions):
    # look up the vectors
    x = net['E'][contexts].reshape(len(contexts), -1)           
    x = np.concatenate([x, net['P'][positions]], axis=1)
    # hidden layer
    h = np.tanh(x @ net['W'] + net['b'])                        
    scores = h @ net['U'] + net['c']
    p = np.exp(scores - scores.max(axis=1, keepdims=True))
    # probabilities
    return x, h, p / p.sum(axis=1, keepdims=True)               
```

### Training

To improve the network, we have to know how each number influences the loss.
We get this information by going backward through the network, which is called *backpropagation*.
You do not have to understand each line.
Libraries such as [PyTorch](https://pytorch.org/) do this automatically.
But I want to show you that there is no magic involved:

```python
def gradients(net, contexts, positions, targets):
    n = len(targets)
    x, h, p = forward(net, contexts, positions)

    # the error of the output
    p[np.arange(n), targets] -= 1

    # the error of the hidden layer               
    dh = (p @ net['U'].T) * (1 - h**2)  

    # the error of the input
    dx = dh @ net['W'].T                    
    dE, dP = np.zeros_like(net['E']), np.zeros_like(net['P'])
    np.add.at(dE, contexts, dx[:, :-16].reshape(n, CONTEXT, EMBED))
    np.add.at(dP, positions, dx[:, -16:])
    grads = {'E': dE, 'P': dP, 'W': x.T @ dh, 'b': dh.sum(axis=0),
             'U': h.T @ p, 'c': p.sum(axis=0)}
    return {name: grad / n for name, grad in grads.items()}

def loss(net, data):
    p = forward(net, *data[:2])[2]
    return -np.log(p[np.arange(len(p)), data[2]]).mean()

def fit(net, data, steps, rate=0.002, decay=0.0, watch=None):
    m = {k: np.zeros_like(v) for k, v in net.items()}
    s = {k: np.zeros_like(v) for k, v in net.items()}
    history = []
    for step in range(1, steps + 1):
        batch = rng.integers(0, len(data[2]), 64)
        grads = gradients(net, *[d[batch] for d in data])

        # the "Adam" method, a refined version of gradient descent
        for k in net: 
            m[k] = 0.9 * m[k] + 0.1 * grads[k]
            s[k] = 0.999 * s[k] + 0.001 * grads[k]**2
            update = (
                m[k] / (1 - 0.9**step) / 
                (np.sqrt(s[k] / (1 - 0.999**step)) + 1e-8)
            )
            net[k] = net[k] - rate * (update + decay * net[k])
        if step % 100 == 0 and watch:
            history.append((step, *[loss(net, d) for d in watch]))
    return history
```

A training of 3000 steps only takes a few seconds:

```python
net = create_network()
history = fit(net, train, steps=3000, watch=[train, test])
```

```{code-cell} python3
:tags: [remove-input]
history = [
    (100, 3.16, 3.3), (200, 2.62, 2.79), (300, 2.32, 2.57), (400, 2.11, 2.46), (500, 1.96, 2.38),
    (600, 1.84, 2.36), (700, 1.74, 2.37), (800, 1.65, 2.32), (900, 1.55, 2.36), (1000, 1.48, 2.37),
    (1100, 1.39, 2.4), (1200, 1.32, 2.42), (1300, 1.24, 2.45), (1400, 1.18, 2.49), (1500, 1.12, 2.51),
    (1600, 1.06, 2.53), (1700, 1.0, 2.59), (1800, 0.93, 2.6), (1900, 0.88, 2.66), (2000, 0.83, 2.68),
    (2100, 0.77, 2.75), (2200, 0.72, 2.77), (2300, 0.67, 2.84), (2400, 0.63, 2.88), (2500, 0.59, 2.89),
    (2600, 0.55, 2.95), (2700, 0.51, 2.99), (2800, 0.48, 3.03), (2900, 0.44, 3.09), (3000, 0.41, 3.14),
]
steps, train_loss, test_loss = zip(*history)
fig, ax = plt.subplots(figsize=(9, 3.5))
ax.plot(steps, train_loss, color='tab:blue', linewidth=3, label='training melodies')
ax.plot(steps, test_loss, color='tab:orange', linewidth=3, label='unknown melodies')
ax.axvline(800, color='gray', linestyle='--', linewidth=1.5)
ax.set_xlabel('training steps')
ax.set_ylabel('loss')
ax.grid(alpha=0.3)
ax.legend()
fig.tight_layout()
plt.show()
```

The blue curve falls and falls: the network gets better and better at predicting the melodies it is trained on.
But the orange curve tells us the truth.
After about 800 steps, the predictions for unknown melodies get worse.
From now on, the network learns the training data by heart.
This is the same *overfitting* we observed for Markov chains of a high order.
So we stop at step 800:

```python
net = create_network()
fit(net, train, steps=800)
```

### Is It Better?

| Model                                  | Unknown state | Correct guess |
| -------------------------------------- | ------------- | ------------- |
| Markov chain, order 2                  | 9 %           | 33 %          |
| Neural network without the bar position | never        | 32 %          |
| Neural network                         | never         | 35 %          |

The network looks at eight notes and is never lost.
Yet, its guesses are only slightly better than those of the best Markov chain.
And it owes this advantage to the position within the bar, that is, to a piece of musical knowledge **we** gave to it.

This result is typical for small data sets.
A more powerful model does not help much if there is little to learn from.
Note also that 35 percent is not as bad as it sounds.
If we could always guess the next note of a melody, the melody would be rather boring.

## Generating Melodies

To generate a melody, we let the network predict the probabilities, roll the dice, append the result, and start over.
Yes, there are still dice involved!

```python
def generate(net, start, temperature=1.0, max_notes=64):
    context, time, melody = [START] * CONTEXT, start, []
    while len(melody) < max_notes:
        position = int(time * 4) % 16
        p = forward(net, np.array([context]), np.array([position]))[2][0]
        p = p ** (1 / temperature)
        p[START] = 0 # START is never a valid next event
        token = rng.choice(V, p=p / p.sum())
        if token == END:
            break
        melody.append(events[token - 2])
        context = context[1:] + [token]
        time += melody[-1][1]
    return melody
```

The *temperature* controls how much we trust the network.
A low temperature favors the most likely events, while a high temperature gives the unlikely ones a chance.

We generate a melody that starts with an upbeat on the fourth beat and print it such that we can copy it to ``sclang``:

```python
melody = generate(net, start=3.0, temperature=0.8)
print('~notes = ' + str([list(note) for note in melody]) + ';')
```

For the playback, I use the instrument ``\bell`` and the reverb from the section [Fractal Music](sec-fractal-music).
Evaluate the first two code blocks of that section first.

```isc
(
TempoClock.default.tempo = 96/60;

~playMelody = { |notes|
    Pbind(
        \instrument, \bell,
        \midinote, Pseq(notes.collect(_[0])),
        \dur, Pseq(notes.collect(_[1])),
        \rel, Pkey(\dur).linlin(0.25, 4, 1.8, 5),
        \amp, 0.2
    ).play;
};
)
```

```isc
(
~notes = [
    [67, 1.0], [60, 1.0], [64, 1.0], [64, 1.0], [60, 1.0], [67, 1.0],
    [64, 1.0], [69, 1.0], [71, 1.0], [72, 1.0], [71, 1.0], [69, 1.0],
    [64, 1.0], [65, 1.0], [64, 1.0], [62, 2.0], [60, 1.0], [65, 1.0],
    [64, 1.0], [62, 1.0], [64, 1.0], [65, 1.0], [64, 1.0], [62, 1.0],
    [60, 1.0], [64, 1.0], [62, 1.0], [67, 1.0], [67, 1.0], [67, 1.0],
    [67, 1.0], [67, 1.0], [64, 0.5], [65, 0.5], [67, 1.0], [67, 1.0],
    [64, 1.0], [64, 1.0], [62, 1.0], [60, 1.0]
];
~playMelody.(~notes);
)
```

Before the training, the network only produces random notes:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/ml-untrained.mp3'
ipd.Audio(audio_path)
```

After 800 steps, with a temperature of 0.8, it has picked up quite a lot.
It moves mostly in steps, prefers quarter notes, and finds its way to a final C.
I chose this melody from four attempts:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/ml-melody.mp3'
ipd.Audio(audio_path)
```

With a temperature of 0.5, the melody becomes safe and circles around the same few notes:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/ml-cold.mp3'
ipd.Audio(audio_path)
```

With a temperature of 1.6, it becomes adventurous and falls apart:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/ml-hot.mp3'
ipd.Audio(audio_path)
```

None of these melodies has a plan.
The network has learned which note could come next, but not what a phrase or a whole chorale is.

## Learning by Heart

What happens if we train the network only on the single Bach melody of the section [Learning the Chain](2-markov-chains.md)?
I tried it.
After 1000 steps, I generated five melodies.
All five reproduced the first 59 of the 65 notes exactly.
Then one of them ended like the original, and the other four took a turn at the end and started to repeat a part.

The network did not learn how to write **like** Bach.
It stored the piece.
In this case, it is easy to notice because there is only one piece.
For a model trained on millions of recordings, it is much harder to say whether a beautiful passage is new or remembered.

## Larger Models

Our network has a fixed window of eight notes.
Modern architectures mainly improve on this point:

+ *Recurrent neural networks* read a melody note by note and carry a hidden state, a kind of memory, along with them. [LSTMs](https://aica-dissemination.onrender.com/lab/lab/index.html?path=course/19-recurrent-networks.ipynb) learn what to keep and what to forget.
+ *Transformers* look at all previous events at once and learn which of them are important for the next one. This mechanism is called *attention*. The *Music Transformer* {cite}`huang:2018` showed that such a model can take up and develop motifs over a longer period of time.

Large language models are also transformers that predict the next event, where an event is a piece of a word.
Seen in this way, they are distant relatives of our Markov chain.

Furthermore, there are models that do not generate notes but audio.
They also learn the sound, the performance, and the recording, but we can no longer edit single notes.

If you want to go deeper, I created a series of [interactive notebooks](https://aica-dissemination.onrender.com/de/learn/tutorials/) for the AICA project.
Among other things, you can build a [transformer for melodies](https://aica-dissemination.onrender.com/lab/lab/index.html?path=course/20-decoder-only-transformer.ipynb) from scratch and compare different [strategies](https://aica-dissemination.onrender.com/lab/lab/index.html?path=course/22-decoding-strategies.ipynb) to pick the next note.

## Machine Learning in SuperCollider

So far, we have trained our network in Python and only used SuperCollider to play the result.
There is another way: the *Fluid Corpus Manipulation* project ([FluCoMa](https://learn.flucoma.org/)) brings machine learning directly into SuperCollider, Max, and Pure Data.
It is an extension that you have to [install](https://learn.flucoma.org/installation/sc) first.

FluCoMa has a different focus.
Instead of predicting the next note, it helps us to analyze, sort, and control **sounds**:

+ **Control a synth:** we choose a few positions of the mouse or a fader and assign a sound we like to each of them. A [neural network](https://learn.flucoma.org/learn/regression-neural-network/) learns the mapping and fills the space in between. In this way, a single gesture can change many parameters at once.
+ **Recognize sounds:** a network learns from examples to [classify](https://learn.flucoma.org/learn/classification-neural-network) an incoming sound, for example, by its instrument. Our code can then react to it.
+ **Explore a collection:** we cut a recording into small segments, analyze them, and arrange them on a [two-dimensional map](https://learn.flucoma.org/learn/2d-corpus-explorer) we can play with the mouse.

[Wekinator](http://www.wekinator.org/) by Rebecca Fiebrink follows a similar approach.
It is a separate program that communicates with SuperCollider via [OSC](sec-osc).

### Playing Between Sounds

Let us try the first idea.
In the section [Evolutionary Music](sec-evolutionary-music), we described a sound by six numbers between 0 and 1, its genome.
Now we place five such sounds on the screen, one in each corner and one in the center:

```isc
(
// [x, y] positions of the mouse: the four corners and the center
~points = [[0, 0], [1, 0], [0, 1], [1, 1], [0.5, 0.5]];

// one sound for each position: ratio, index, attack, release, bite, breath
~sounds = [
    [0.10, 0.10, 0.80, 0.70, 0.50, 0.60], // soft and breathy
    [0.42, 0.45, 0.00, 0.80, 0.90, 0.00], // bell
    [0.03, 0.75, 0.05, 0.10, 0.30, 0.00], // short and plucked
    [0.90, 0.95, 0.00, 0.30, 0.70, 0.30], // harsh and metallic
    [0.23, 0.55, 0.30, 0.50, 0.60, 0.10]  // warm and brassy
];
)
```

You can also use sounds you bred yourself.
Just replace the entries of ``~sounds`` with members of your ``~family``.

These are our training data: five examples!
FluCoMa stores data on the server in a ``FluidDataSet``.
We need one for the positions and one for the sounds.
Then we define a network with a single hidden layer of eight numbers:

```isc
(
~toDataSet = { |rows|
    var data = Dictionary.new;
    rows.do({ |row, i| data[i.asString] = row });
    FluidDataSet(s).load(Dictionary[\cols -> rows[0].size, \data -> data]);
};

~inputs = ~toDataSet.(~points);
~outputs = ~toDataSet.(~sounds);

~network = FluidMLPRegressor(s,
    hiddenLayers: [8],
    activation: FluidMLPRegressor.tanh,
    outputActivation: FluidMLPRegressor.sigmoid, // results between 0 and 1
    maxIter: 2000,
    learnRate: 0.1,
    batchSize: 1,
    validation: 0
);
)
```

Now we train it:

```isc
~network.fit(~inputs, ~outputs, { |loss| ("loss: " ++ loss).postln });
```

This only takes a fraction of a second.
Each evaluation continues the training where the last one stopped.
Repeat it until the loss is below 0.005.
It is normal that the loss goes up from time to time.

Here, we want the network to memorize our examples as exactly as possible.
So the overfitting we tried to avoid before is no problem this time.
What we are interested in is what happens **between** the examples.

We need two buffers: one for the position of the mouse and one for the genome the network computes from it.

```isc
(
~position = Buffer.alloc(s, 2);
~genome = Buffer.alloc(s, 6);
)
```

Finally, we play a variant of our ``\creature`` that runs continuously.
Move the mouse across the screen!

```isc
(
~morph = {
    var ratio, index, atk, rel, bite, breath;
    var trig, freq, env, modEnv, mod, sig;

    // the network computes a new genome 30 times per second
    FluidKrToBuf.kr([MouseX.kr(0, 1), MouseY.kr(1, 0)], ~position);
    ~network.kr(Impulse.kr(30), ~position, ~genome);
    #ratio, index, atk, rel, bite, breath = FluidBufToKr.kr(~genome).lag(0.05);

    // the same mapping as for the creatures
    ratio = ratio.linlin(0, 1, 0.25, 8);
    index = index.linexp(0, 1, 0.2, 12);
    atk = atk.linexp(0, 1, 0.001, 0.3);
    rel = rel.linexp(0, 1, 0.3, 3);
    bite = bite.linexp(0, 1, 0.05, 1);
    breath = breath * 0.8;

    // four notes in a loop
    trig = Impulse.kr(4);
    freq = Demand.kr(trig, 0, Dseq([50, 57, 62, 65], inf)).midicps;
    env = Env.perc(atk, rel).ar(gate: trig);
    modEnv = Env.perc(0.001, rel * bite).ar(gate: trig);
    mod = SinOsc.ar(freq * ratio * [1, 1.003]) * modEnv * index;
    sig = SinOsc.ar(freq * [1, 1.002], mod);
    sig = sig + (BPF.ar(PinkNoise.ar(1!2), freq * 4, 0.5) * breath);
    FreeVerb.ar(sig * env * 0.25, 0.25, 0.7);
}.play;
)
```

In the following recording, the position moves from the bottom left to the bottom right, then to the top left, the top right, and finally to the center:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/ml-morph.mp3'
ipd.Audio(audio_path)
```

In the corners and in the center, we hear approximately the sounds we have chosen.
Everything in between was invented by the network.
Controlling six parameters at once with six sliders would be hopeless, but now we can play them with one hand.
If you do not like a region, add another example there and train again.

In this case, a handful of examples we made ourselves was enough.
We do not need a large corpus because we do not want to imitate a style.
We train an instrument.

## Who Composes?

At the beginning of this [chapter](../introduction.md), I asked if we should call such techniques algorithmic composition at all since the artist does not define the algorithm that generates the music.
Now we can answer this more precisely.
Let us list what **we** decided:

+ We chose the data: soprano voices, only in 4/4 time and in major. The network does not know that minor keys exist.
+ We chose the representation. A melody became a list of pitches and durations. Lyrics, dynamics, and the other three voices are gone.
+ We told the network about bars.
+ We decided when to stop the training, set the temperature, and picked one of four results.

These are compositional decisions, but they are of a different kind.
We do not say how the music should sound; we select what the machine should listen to.

This also raises the question of whose work we use.
Bach did not even write most of these tunes.
He harmonized hymns that were already known in his time.
So when our network imitates "Bach," it actually imitates a whole tradition.
For Bach's chorales, copyright is no issue.
For living musicians whose recordings end up in a training set without being asked, it is, and the legal and ethical questions are far from settled.

With large, ready-made models, most of these decisions have been made by someone else, and we do not get to see them.
With a small model, we can make them ourselves.
Train it on your own melodies, on a style that does not exist in any large data set, or on material that has nothing to do with music.
Overfit it on purpose, or raise the temperature until it breaks.
Then the model is no longer a machine that imitates but a medium we can shape.

## Summary

+ Machine learning estimates the rules from data instead of asking us to write them down.
+ A Markov chain that learns by counting is one of the simplest examples of this.
+ A neural network can deal with contexts it has never seen, but it requires much more data to use this advantage.
+ A model that is trained for too long, or on too little data, memorizes instead of generalizing.
+ The artistic decisions do not vanish. They move to the data, the representation, and the selection of the results.
