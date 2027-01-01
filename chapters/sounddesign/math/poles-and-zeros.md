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
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns

sns.set_theme('talk')
sns.set_style("whitegrid")
sns.set(font_scale=1.0)
```

(sec-poles-zeros)=
# Poles and Zeros

In section [$z$-Transform](sec-z-transform) we learned that a filter is described by its [transfer function](sec-trensfer-function) $H(z)$, and that $H(z)$ has [zeros and poles](sec-z-transform-poles): points in the complex plane where it becomes zero or infinite.
Up to a constant factor, these few points tell us **everything** about the filter.

In this section we learn to read them.
We look at a filter from four sides:

1. [Frequency response](sec-pz-frequency-response): Which frequencies are boosted or attenuated?
2. [Impulse response](sec-pz-impulse-response): Does the filter ring, for how long, and at which pitch?
3. [Inverse systems](sec-inverse-systems): Can we undo a filter?
4. [Minimum phase and all-pass filters](sec-all-pass): What if a filter only changes the phase?

Along the way, we will build a resonator, a notch filter, a bell, a phaser, and a small reverb.

(sec-pz-frequency-response)=
## Frequency Response

For the [very simple filter](sec-simple-filter-example) $y[n] = x[n] + x[n-1]$ we could read off the gain of the filter from a picture: it was the distance between a point on the unit circle and the zero.
This works for every filter of this kind.
If we know where the poles and zeros are, we can sketch the frequency response without computing anything.
And we can go the other way: we can *place* poles and zeros to get the frequency response we want.

### Reading the Gain

We start with the factored form of the [transfer function](theorem-transfer-function) with the zeros $c_k$ and the poles $d_k$.
Each factor can be written as

$$1 - c_k z^{-1} = \frac{z - c_k}{z}.$$

On the unit circle we have $|z| = 1$, so dividing by $z$ does not change the magnitude.
What remains is $|z - c_k|$, and this is nothing else than the **distance** between the points $z$ and $c_k$ in the complex plane.

```{admonition} Gain from Poles and Zeros
:name: theorem-gain-poles-zeros
:class: theorem

Let $c_1, \ldots, c_M$ be the zeros and $d_1, \ldots, d_N$ the poles of a transfer function with $b_0 \neq 0$.
Then for $z = e^{i\omega}$ the gain is

\begin{equation}
|H(e^{i\omega})| = \left|\frac{b_0}{a_0}\right| \cdot \frac{|z - c_1| \cdot |z - c_2| \cdots |z - c_M|}{|z - d_1| \cdot |z - d_2| \cdots |z - d_N|},
\end{equation}

that is, the product of the distances to all zeros divided by the product of the distances to all poles.
```

Imagine walking along the upper half of the unit circle from $z = 1$ (0 Hz) to $z = -1$ (the Nyquist frequency):

+ If you come close to a **zero**, you multiply by a small number: the gain drops. If you step on it, the gain is 0.
+ If you come close to a **pole**, you divide by a small number: the gain rises. We get a resonance.
+ If you are far away from all of them, the distances hardly change and the gain is almost flat.

Let us test this with the feedback filter $y[n] = x[n] + 0.7y[n-1]$ from the beginning of section [$z$-Transform](sec-z-transform).
It has a pole at $0.7$ and a zero at $0$, which always has the distance 1.
At 0 Hz the distance to the pole is $0.3$ and we get $1/0.3 \approx 3.33$.
At the Nyquist frequency the distance is $1.7$ and we get $1/1.7 \approx 0.59$.
These are exactly the values we computed there.

The *phase response* can be read off in a similar way because angles add up if we multiply complex numbers: we add the angles of the arrows that point from the zeros to $z$ and subtract the angles of the arrows that point from the poles to $z$.
(If $N \neq M$, the poles or zeros at $z=0$ have to be included here. They do not change the gain but they do change the phase.)

### Placing a Pole: a Resonator

Suppose we want to emphasize a frequency $f_0$.
Its angle on the unit circle is $\omega_0 = 2\pi f_0 / f_s$, so we place a pole near this point at

$$d_1 = r \cdot e^{i \omega_0}, \quad 0 < r < 1.$$

But if there were only this pole, the coefficients of our filter would be complex numbers.
To get real coefficients, every pole (and every zero) that is not on the real axis needs a partner: its [complex conjugate](def-complex-conjugate).
Therefore, we add $d_2 = r \cdot e^{-i\omega_0}$ and get

\begin{equation*}
H(z) = \frac{1}{(1 - r e^{i\omega_0} z^{-1})(1 - r e^{-i\omega_0} z^{-1})} = \frac{1}{1 - 2r\cos(\omega_0) z^{-1} + r^2 z^{-2}}.
\end{equation*}

In the last step we used $e^{i\omega_0} + e^{-i\omega_0} = 2\cos(\omega_0)$.
The difference equation of the filter is

$$y[n] = x[n] + 2r\cos(\omega_0) \cdot y[n-1] - r^2 \cdot y[n-2].$$

So the angle of the pole determines **which** frequency is emphasized, and the radius $r$ determines **how much**.
The following plot shows this for $\omega_0 = \pi/4$.
On the left, the grey lines are the distances from one point on the unit circle to the two poles for $r = 0.8$.
On the right, you see the gain for three different radii, normalized such that the maximum is 1.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-pz-resonator
    caption: Two conjugate poles create a resonance. The closer they are to the unit circle, the narrower the peak.
---
def pz_plane(ax, circle_label=True):
    phi = np.linspace(0, 2*np.pi, 400)
    ax.plot(np.cos(phi), np.sin(phi), color='grey', linewidth=1.5)
    ax.axhline(0, color='lightgrey', linewidth=1, zorder=0)
    ax.axvline(0, color='lightgrey', linewidth=1, zorder=0)
    ax.set_aspect('equal')
    ax.grid(False)
    ax.set_xlim(-1.35, 1.35)
    ax.set_ylim(-1.35, 1.35)
    ax.set_xticks([-1, 0, 1])
    ax.set_yticks([-1, 0, 1])
    ax.set_xlabel('Re')
    ax.set_ylabel('Im')

def pz_gain(omega, zeros, poles):
    z = np.exp(1j*omega)
    g = np.ones(len(omega))
    for c in zeros:
        g = g * np.abs(z - c)
    for d in poles:
        g = g / np.abs(z - d)
    return g

def pz_freq_axis(ax):
    ax.set_xlim(0, np.pi)
    ax.set_xticks([0, np.pi/4, np.pi/2, 3*np.pi/4, np.pi])
    ax.set_xticklabels([r'$0$', r'$\pi/4$', r'$\pi/2$', r'$3\pi/4$', r'$\pi$ $(f_s/2)$'])
    ax.set_xlabel(r'$\omega$')

omega = np.linspace(0, np.pi, 4000)
omega_0 = np.pi/4

fig, ax = plt.subplots(1, 2, figsize=(13, 5), gridspec_kw={'width_ratios': [1, 1.5]})
pz_plane(ax[0])
z = np.exp(1j*1.5)
for d in [0.8*np.exp(1j*omega_0), 0.8*np.exp(-1j*omega_0)]:
    ax[0].plot([z.real, d.real], [z.imag, d.imag], color='grey', linestyle='--', linewidth=1.5)
ax[0].plot(z.real, z.imag, marker='o', color='black')
ax[0].text(z.real+0.02, z.imag+0.12, r'$e^{i\omega}$')

for i, r in enumerate([0.8, 0.9, 0.98]):
    d = r*np.exp(1j*omega_0)
    ax[0].plot([d.real, d.real], [d.imag, -d.imag], linestyle='None', marker='x', markersize=9, markeredgewidth=2.5, color=f'C{i}')
    g = pz_gain(omega, [], [d, np.conj(d)])
    ax[1].plot(omega, g/np.max(g), color=f'C{i}', label=f'$r = {r}$')
pz_freq_axis(ax[1])
ax[1].set_ylabel('Gain (normalized)')
ax[1].legend()
fig.tight_layout();
```

How narrow is the peak?
If $r$ is close to 1, the width of the peak (between the two points where the gain has dropped by 3 dB) is approximately

$$B \approx \frac{(1-r) \cdot f_s}{\pi} \text{ Hz}.$$

For $f_s = 44100$ Hz we get about 140 Hz for $r = 0.99$, but only 14 Hz for $r = 0.999$.
A tiny movement of the pole makes a huge difference!
If $r$ is not close to 1, the two poles influence each other, especially if $\omega_0$ is small, and the maximum is no longer exactly at $\omega_0$.

In SuperCollider, the unit generator [TwoPole](https://doc.sccode.org/Classes/TwoPole.html) realizes exactly this filter.
Its arguments are the frequency and the radius of the pole.
Since the gain at the peak gets very large if the pole approaches the unit circle, I scale the result by $\sqrt{1-r}$, which keeps the loudness of the filtered noise roughly constant:

```isc
(
{
  var radius = 0.99; // try 0.9, 0.99, 0.999 but never 1 or more!
  TwoPole.ar(
    WhiteNoise.ar(0.3!2), 
    freq: 1000, 
    radius: radius, 
    mul: 0.2 * (1-radius).sqrt
  );
}.play;
)
```

You can hear the filter for $r = 0.9$, $r = 0.99$ and $r = 0.999$.
Step by step, the noise turns into a whistling tone:

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/twopole-radius.mp3'
ipd.Audio(audio_path)
```

What happens if we go on and choose $r = 1$?
Then the poles are on the unit circle, and we get the oscillator from [this example](sec-pfe-complex-example), which never stops ringing.

### Placing a Zero: a Notch Filter

Now let us do the opposite and remove one frequency, e.g., an annoying hum in a recording.
We place a zero directly **on** the unit circle at $e^{i\omega_0}$ and its partner at $e^{-i\omega_0}$.

This removes the frequency completely, but there is a problem: the distance to the zero changes slowly while we walk along the circle.
Therefore, many other frequencies are affected as well.
The trick is to place a pole right behind each zero, i.e., at the same angle but with a radius slightly smaller than 1:

\begin{equation*}
H(z) = \frac{1 - 2\cos(\omega_0) z^{-1} + z^{-2}}{1 - 2r\cos(\omega_0) z^{-1} + r^2 z^{-2}}.
\end{equation*}

From far away, the zero and the pole have almost the same distance, their quotient is almost 1, and the gain does not change.
Only if we get very close, we notice that they are not at the same place.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-pz-notch
    caption: Two conjugate zeros on the unit circle (circles) remove one frequency. Two poles (crosses) right behind them protect all the others. The plot on the left only shows the poles for $r = 0.9$. Each curve is normalized such that the maximum is 1.
---
c = np.exp(1j*omega_0)
fig, ax = plt.subplots(1, 2, figsize=(13, 5), gridspec_kw={'width_ratios': [1, 1.5]})
pz_plane(ax[0])
ax[0].plot([c.real, c.real], [c.imag, -c.imag], linestyle='None', marker='o', markersize=10, markeredgewidth=2, markerfacecolor='white', markeredgecolor='black')
d = 0.9*c
ax[0].plot([d.real, d.real], [d.imag, -d.imag], linestyle='None', marker='x', markersize=9, markeredgewidth=2.5, color='C1')

g = pz_gain(omega, [c, np.conj(c)], [])
ax[1].plot(omega, g/np.max(g), color='C0', label='zeros only')
for i, r in enumerate([0.9, 0.98]):
    g = pz_gain(omega, [c, np.conj(c)], [r*c, r*np.conj(c)])
    ax[1].plot(omega, g/np.max(g), color=f'C{i+1}', label=f'with poles, $r = {r}$')
pz_freq_axis(ax[1])
ax[1].set_ylabel('Gain (normalized)')
ax[1].legend(loc='lower right')
fig.tight_layout();
```

[TwoZero](https://doc.sccode.org/Classes/TwoZero.html) is the counterpart of [TwoPole](https://doc.sccode.org/Classes/TwoPole.html).
If we connect them in series, their transfer functions are multiplied, and we get our notch filter.
Here I use it to remove a sine wave of 1000 Hz from pink noise:

```isc
(
{
  var in = PinkNoise.ar(0.2!2) + SinOsc.ar(1000, 0, 0.1);
  TwoPole.ar(TwoZero.ar(in, freq: 1000, radius: 1), freq: 1000, radius: 0.98);
}.play;
)
```

First you hear the input, then, after 2 seconds, the output of the filter:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/pole-zero-notch.mp3'
ipd.Audio(audio_path)
```

### Rules of Thumb

| What you see in the $z$-plane | What you hear |
|---|---|
| zero **on** the unit circle | this frequency is removed completely |
| pole close to the unit circle | resonance at this frequency, long ringing |
| pole near $z = 1$ | low frequencies are boosted: low-pass character |
| pole near $z = -1$ | high frequencies are boosted: high-pass character |
| zero at $z = 1$ | removes 0 Hz, i.e., the DC offset |
| zero at $z = -1$ | removes the Nyquist frequency |
| pole and zero at the same place | they cancel each other out: no effect |
| pole on or outside the unit circle | a causal filter is unstable: beware of your ears! |

With these rules we can also understand the filters on the next page.
For example, [OnePole](sec-one-pole-analysis) has a single pole on the real axis: for positive coefficients it lies on the side of $z = 1$ and we get a low-pass filter, for negative coefficients it lies on the side of $z = -1$ and we get a high-pass filter.

(sec-pz-impulse-response)=
## Impulse Response

The last section was about *frequency*: which frequencies does a filter boost or attenuate?
Now we ask about *time*: what happens if we hit the filter with a single impulse, like a mallet hits a bell?
Does it ring, for how long, and at which pitch?
Again, the poles give us the answer.

### Every Pole Rings in Its Own Way

The answer to an impulse is the [impulse response](sec-impulse-response) $h[n]$, and its $z$-transform is $H(z)$.
With the [partial fraction expansion](sec-pfe) we can split $H(z)$ into a sum with one simple term for each pole $p_k$ (as before, we assume that all poles are distinct and $M < N$).
And we know from [this example](sec-z-transform-roc-example-2) that each of these terms belongs to a signal of the form $p_k^n$:

$$H(z) = \sum\limits_{k=1}^N \frac{r_k}{1- p_k z^{-1}} \quad \Rightarrow \quad h[n] = \sum\limits_{k=1}^N r_k \cdot p_k^n, \quad n \geq 0.$$

So the impulse response is just a sum of powers of the poles!
Let us write a pole as $p = r \cdot e^{i\omega_0}$.
[De Moivre's theorem](theorem-de-moivre) tells us what its powers look like:

$$p^n = \underbrace{r^n}_{\text{decay}} \cdot \underbrace{e^{i \omega_0 n}}_{\text{rotation}}.$$

With each sample, we rotate by the angle $\omega_0$ and scale by the radius $r$.

+ The **angle** $\omega_0$ of the pole determines the **pitch** of the ringing.
+ The **radius** $r$ of the pole determines its **duration**.

As we know, complex poles come in conjugate pairs if the coefficients of the filter are real.
The imaginary parts of the two rotations cancel each other out, and what remains is a decaying cosine.
For example, for the resonator from the last section, i.e., [TwoPole](https://doc.sccode.org/Classes/TwoPole.html), we get

$$h[n] = r^n \cdot \frac{\sin(\omega_0 (n+1))}{\sin(\omega_0)}, \quad n \geq 0.$$

The following plot shows four typical cases.
On top you see the position of the poles and below the respective impulse response:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-pz-impulse-response
    caption: Position of the poles (top) and the respective impulse response (bottom). Only the poles inside the unit circle lead to a response that dies away.
---
n = np.arange(0, 41)
w0 = np.pi/6
def two_pole(r):
    return r**n * np.sin(w0*(n+1)) / np.sin(w0)

cases = [
    (r'positive: $p = 0.85$', [0.85], 0.85**n),
    (r'negative: $p = -0.85$', [-0.85], (-0.85)**n),
    (r'pair inside: $r = 0.92$', [0.92*np.exp(1j*w0), 0.92*np.exp(-1j*w0)], two_pole(0.92)),
    (r'pair outside: $r = 1.05$', [1.05*np.exp(1j*w0), 1.05*np.exp(-1j*w0)], two_pole(1.05)),
]
fig, ax = plt.subplots(2, 4, figsize=(16, 7))
for i, (title, poles, h) in enumerate(cases):
    pz_plane(ax[0, i])
    ax[0, i].plot(np.real(poles), np.imag(poles), linestyle='None', marker='x', markersize=9, markeredgewidth=2.5, color='C1')
    ax[0, i].set_title(title)
    markers, stems, base = ax[1, i].stem(n, h, linefmt='C0-', markerfmt='C0o', basefmt=' ')
    plt.setp(markers, markersize=4)
    plt.setp(stems, linewidth=1)
    ax[1, i].axhline(0, color='grey', linewidth=1)
    ax[1, i].set_xlabel(r'$n$')
    if i > 0:
        ax[0, i].set_ylabel('')
ax[1, 0].set_ylabel(r'$h[n]$')
fig.tight_layout();
```

1. A **positive real** pole decays without any oscillation. Its angle is 0, so it does not rotate.
2. A **negative real** pole flips its sign with every sample. Its angle is $\pi$, so it oscillates at the Nyquist frequency.
3. A **conjugate pair inside** the unit circle is a damped oscillation. This is the sound of a struck object.
4. A **conjugate pair outside** the unit circle grows without limit. The filter is unstable.

Now it is easy to see why a causal filter is stable if and only if all its poles lie inside the unit circle: $r^n$ converges to zero only for $r < 1$.
A single pole outside of the circle is enough to ruin everything because its term outgrows all the others.

### How Long Does It Ring?

Musicians and acousticians often use the time it takes until a sound has decayed by 60 dB, i.e., to a thousandth of its amplitude.
Let us call it $T_{60}$.
After $T_{60}$ seconds we have computed $T_{60} \cdot f_s$ samples, so we need

$$r^{T_{60} \cdot f_s} = 0.001 \iff r = 0.001^{1/(T_{60} \cdot f_s)} \iff T_{60} = \frac{\ln(0.001)}{f_s \cdot \ln(r)}.$$

For $f_s = 44100$ Hz this gives us:

| Radius $r$ | $T_{60}$ | What you hear |
|---|---|---|
| $0.9$ | $1.5$ ms | a click |
| $0.99$ | $16$ ms | a dull click |
| $0.999$ | $157$ ms | a short, wooden tone |
| $0.9999$ | $1.57$ s | a long, metallic tone |

Everything that is interesting for our ears happens very close to the unit circle.
Therefore, it is much more convenient to choose $T_{60}$ and to compute the radius from it:

```isc
(
{
  var t60 = 0.5; // try 0.05, 0.5, 2
  var radius = 0.001 ** (1 / (t60 * SampleRate.ir));
  TwoPole.ar(Impulse.ar(1, 0.5), freq: 1000, radius: radius, mul: 0.04)!2;
}.play;
)
```

The three impulses you hear are identical.
Only the radius changes, such that $T_{60}$ is equal to 0.05, 0.5 and 2 seconds:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/pole-decay.mp3'
ipd.Audio(audio_path)
```

Compare this to the last section.
There, a pole close to the unit circle gave us a **narrow peak** in the frequency response.
Here, the same pole gives us a **long ringing**.
These are two sides of the same coin.
If we multiply the width $B$ of the peak by the ringing time, the radius cancels out, and for $r$ close to 1 we get

$$B \cdot T_{60} \approx \frac{(1-r) f_s}{\pi} \cdot \frac{6.9}{(1-r) f_s} \approx 2.2.$$

You cannot have both: a filter that reacts quickly cannot be very selective, and a very selective filter rings for a long time.
It is the same trade-off between time and frequency we met in the section about the [short-time Fourier transform](sec-stft).

### And the Zeros?

The zeros do not appear in $p_k^n$.
They only influence the factors $r_k$ (the residues), i.e., **how strongly** each pole is excited and with which phase.
They change neither the pitch nor the duration of the ringing---unless a zero lies exactly on a pole.
Then its factor is zero and this pole is silent.

If there are no poles at all (except for $z = 0$), there is no feedback and nothing can ring.
In this case, the impulse response consists of the coefficients of the filter

$$h[n] = b_n, \quad n = 0, 1, \ldots, M,$$

and after that there is silence.
Such a filter is called [FIR filter](def-fir-filter).

### Building a Bell

A real bell does not have one resonance but many, each with its own pitch, strength and duration.
In our language: a bell is a filter with many conjugate pairs of poles, and the mallet is the impulse.
This technique is called *modal synthesis*.

SuperCollider provides the unit generator [Ringz](https://doc.sccode.org/Classes/Ringz.html) for a single resonance.
It has the same two poles as [TwoPole](https://doc.sccode.org/Classes/TwoPole.html) but we can directly specify $T_{60}$ by its argument ``decaytime``.
In addition, it has zeros at $z = 1$ and $z = -1$.
By now, you know what they are good for: they remove 0 Hz and the Nyquist frequency.

[Klank](https://doc.sccode.org/Classes/Klank.html) is a whole bank of such resonators.
We only have to specify the frequencies, amplitudes, and ringing times, in other words, the poles and how strongly they are excited:

```isc
(
{
  var freqs = 440 * [0.5, 1, 1.2, 1.5, 2, 2.5, 3, 4];
  var amps  = [0.5, 1, 0.8, 0.4, 0.8, 0.3, 0.3, 0.2];
  var times = [6, 4, 3, 2, 1.5, 1, 0.7, 0.4];
  Klank.ar(`[freqs, amps, times], Impulse.ar(0.2, 0.99)) * 0.15 ! 2;
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/pole-bell.mp3'
ipd.Audio(audio_path)
```

The frequency ratios are similar to those of a church bell.
The factor $1.2$, a minor third, is responsible for its melancholic character.
Note that the high partials decay faster than the low ones, as it is the case for most real objects.
Try to change the numbers: equal ringing times sound artificial, very short ones sound like wood, and different ratios give you different materials.

(sec-inverse-systems)=
## Inverse Systems

Can we undo a filter?
Suppose we only have the filtered signal $y$ and want the original signal $x$ back.
In the $z$-domain, the question is surprisingly easy to answer.
The filter multiplies $X(z)$ by $H(z)$, so to undo it we have to divide by $H(z)$, that is, we have to apply a second filter with the transfer function

$$H_{\text{inv}}(z) = \frac{1}{H(z)}.$$

This filter is called the *inverse system* of $H$.
If $H(z) = P(z)/Q(z)$, then $H_{\text{inv}}(z) = Q(z)/P(z)$.
In other words, **poles become zeros and zeros become poles**.

### Example: Removing an Echo

Let us add a single echo to a signal: a copy that is delayed by $D$ samples and scaled by $g$.

$$y[n] = x[n] + g \cdot x[n-D] \quad \Rightarrow \quad H(z) = 1 + g z^{-D}.$$

The inverse system is

$$H_{\text{inv}}(z) = \frac{1}{1 + g z^{-D}} \quad \Rightarrow \quad w[n] = y[n] - g \cdot w[n-D].$$

This makes sense: we subtract the echo, and since we have already computed the clean signal $w[n-D]$, we know exactly what the echo looks like.
Note that the echo is a *feedforward* filter, while its inverse needs *feedback*.

In SuperCollider we can use [CombN](https://doc.sccode.org/Classes/CombN.html) for the feedback.
Its argument ``decaytime`` is the $T_{60}$ from the last section, and a negative value leads to a negative feedback coefficient:

```isc
(
{
  var trig, freq, dry, wet, delay = 0.4, g = 0.6;
  trig = Impulse.ar(4);
  freq = Demand.ar(
    trig, 
    0, 
    Dseq([440, 523.25, 659.25, 783.99, 659.25, 523.25, 587.33, 493.88], inf)
  );
  dry = LFTri.ar(freq) * Decay2.ar(trig, 0.003, 0.15) * 0.2;

  // add an echo
  wet = dry + (g * DelayN.ar(dry, delay, delay));

  // remove the echo; replace this line by wet!2 to hear the echo
  (wet - (g * CombN.ar(wet, delay, delay, (delay * log(0.001) / log(g)).neg)))!2;
}.play;
)
```

First you hear the melody, then the melody with the echo, and finally the result after the inverse filter.
The first and the last one are identical:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/inverse-echo.mp3'
ipd.Audio(audio_path)
```

It works so well because we know $D$ and $g$ exactly.
Removing the reverb of a real room from a recording is much harder because we do not know its transfer function.

### When Does It Fail?

The zeros of $H$ become the poles of the inverse system.
And we know what we require from poles: they have to be inside the unit circle.
So there are three cases:

+ All zeros are **inside** the unit circle: the inverse system is stable. In our example this is the case for $|g| < 1$, i.e., if the echo is quieter than the original.
+ A zero is **on** the unit circle: the filter has removed this frequency completely. What is gone is gone; no filter can bring it back. The notch filter from [above](sec-pz-frequency-response) is an example.
+ A zero is **outside** the unit circle: the causal inverse system has a pole outside of the unit circle and is unstable. In our example this is the case for $|g| > 1$.

The last case is strange because no information is lost.
To understand what is going on, we have to look at the phase.

(sec-all-pass)=
## Minimum Phase and All-Pass Filters

### Mirroring a Zero

Let us compare two very simple filters:

$$H_1(z) = 1 + 0.5 z^{-1} \quad \text{ and } \quad H_2(z) = 0.5 + z^{-1}.$$

The first one has a zero at $-0.5$, the second one at $-2$.
The impulse response of the first one is $[1, 0.5]$, and that of the second one is $[0.5, 1]$, i.e., the same numbers in reversed order.
What about the gain?
On the unit circle, $H_2(z) = z^{-1} \cdot (1 + 0.5 z) = z^{-1} \cdot \overline{H_1(z)}$ since $\overline{z} = z^{-1}$.
Neither the factor $z^{-1}$ nor the [conjugation](def-complex-conjugate) changes the magnitude.
Therefore, **both filters have exactly the same gain** at every frequency!

This is true in general: if we *mirror* a zero $c$ at the unit circle, that is, if we replace it by $1/\overline{c}$ (same angle, inverse radius), the gain only changes by a constant factor.
What does change is the phase.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-minimum-phase
    caption: Two zeros that are mirrored at the unit circle (left) lead to the same gain (middle; the curves lie on top of each other) but to different impulse responses (right).
---
fig, ax = plt.subplots(1, 3, figsize=(16, 5))
pz_plane(ax[0])
ax[0].set_xlim(-2.3, 1.4)
ax[0].set_ylim(-1.85, 1.85)
ax[0].set_xticks([-2, -1, 0, 1])
for c, col, label in [(-0.5, 'C0', r'$H_1$'), (-2, 'C1', r'$H_2$')]:
    ax[0].plot(c, 0, marker='o', markersize=10, markeredgewidth=2.5, markerfacecolor='white', markeredgecolor=col)
    ax[0].text(c, 0.2, label, ha='center')

z = np.exp(1j*omega)
ax[1].plot(omega, np.abs(1 + 0.5/z), color='C0', linewidth=5, alpha=0.5, label=r'$|H_1|$')
ax[1].plot(omega, np.abs(0.5 + 1/z), color='C1', linestyle='--', label=r'$|H_2|$')
pz_freq_axis(ax[1])
ax[1].set_ylim(0, 1.6)
ax[1].set_ylabel('Gain')
ax[1].legend(loc='lower left')

for k, (h, col, label) in enumerate([([1, 0.5, 0, 0], 'C0', r'$h_1[n]$'), ([0.5, 1, 0, 0], 'C1', r'$h_2[n]$')]):
    ax[2].bar(np.arange(4) + (k-0.5)*0.3, h, width=0.28, color=col, label=label)
ax[2].set_xticks([0, 1, 2, 3])
ax[2].set_xlabel(r'$n$')
ax[2].legend()
fig.tight_layout();
```

The impulse response tells us the difference: $H_1$ reacts immediately, while the main reaction of $H_2$ comes later.

```{admonition} Minimum Phase
:name: def-minimum-phase
:class: definition

A causal and stable filter is called *minimum phase* if all its zeros (and all its poles) lie inside the unit circle.
```

Among all causal and stable filters with the same gain, the minimum phase filter is the one that reacts as early as possible.
And it is the one we can undo: **the inverse of a minimum phase filter is causal and stable** (and it is minimum phase as well).

### All-Pass Filters

What do we have to do to get from $H_1$ to $H_2$?
We multiply by their quotient

$$H_2(z) = H_1(z) \cdot \frac{0.5 + z^{-1}}{1 + 0.5z^{-1}}.$$

Since $H_1$ and $H_2$ have the same gain, the gain of this quotient has to be 1 for **all** frequencies.
Such a filter is called *all-pass filter*.

```{admonition} First-order All-Pass Filter
:name: def-all-pass
:class: definition

An *all-pass filter* is a filter with a constant gain, i.e., it only changes the phase.
The first-order all-pass filter with the real coefficient $a$, $|a| < 1$, is defined by

\begin{equation}
A(z) = \frac{a + z^{-1}}{1 + a z^{-1}} \quad \Rightarrow \quad y[n] = a \cdot x[n] + x[n-1] - a \cdot y[n-1].
\end{equation}

It has a pole at $-a$ and a zero at the mirrored position $-1/a$.
```

You can recognize an all-pass filter by its coefficients: the numerator contains the same numbers as the denominator but in reversed order.

Now we can also explain the strange case from above.
Every stable filter without zeros on the unit circle can be split into a minimum phase filter and an all-pass filter:

$$H(z) = H_{\text{min}}(z) \cdot H_{\text{ap}}(z).$$

If a filter has zeros outside of the unit circle, we can still undo its minimum phase part.
This corrects the gain, but the phase shift of the all-pass filter remains.

### What Are They Good For?

A filter that lets everything pass sounds rather useless.
Indeed, if we apply a first-order all-pass filter to a steady tone, we hardly hear a difference.
But the phase becomes important in two situations: if we **mix** the result with the original signal, and if the delays get **long**.

**Phaser:** The phase shift of our all-pass filter is 0 degrees at 0 Hz, falls to $-90$ degrees at some frequency $f_b$ and reaches $-180$ degrees at the Nyquist frequency.
We can choose $f_b$ by

$$a = \frac{\tan(\pi f_b / f_s) - 1}{\tan(\pi f_b / f_s) + 1}.$$

If we connect four of these filters in series, the phase shifts are added, and the total shift goes from 0 to $-720$ degrees.
Now let us mix the result with the original signal.
Wherever the shift is $-180$ or $-540$ degrees, both signals have opposite signs and cancel each other out.
We get two notches, roughly at $0.41 f_b$ and $2.41 f_b$:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-phaser
    caption: "Left: phase response of one and of four all-pass filters for $f_b = 1000$ Hz. Right: the all-pass filters alone have a constant gain, but if we mix their output with the input, we get two notches."
---
f_s = 44100
f_b = 1000
freq = np.logspace(np.log10(20), np.log10(20000), 4000)
z = np.exp(1j*2*np.pi*freq/f_s)
tn = np.tan(np.pi*f_b/f_s)
a = (tn - 1)/(tn + 1)
A = (a + 1/z)/(1 + a/z)
phase = np.degrees(np.unwrap(np.angle(A)))

fig, ax = plt.subplots(1, 2, figsize=(14, 5))
ax[0].plot(freq, phase, label='one filter')
ax[0].plot(freq, 4*phase, label='four filters')
for y in [-180, -540]:
    ax[0].axhline(y, color='grey', linestyle='--', linewidth=1)
ax[0].set_yticks([0, -180, -360, -540, -720])
ax[0].set_ylabel('Phase shift (degrees)')
ax[1].plot(freq, np.abs(A**4), color='C1', linestyle='--', label='four filters')
ax[1].plot(freq, np.abs(1 + A**4)/2, color='C2', label='mixed with the input')
ax[1].set_ylim(-0.05, 1.3)
ax[1].set_ylabel('Gain')
for x in ax:
    x.set_xscale('log')
    x.set_xticks([20, 100, 1000, 5000, 20000])
    x.set_xticklabels(['20', '100', '1000', '5000', '20000'])
    x.set_xlabel('Frequency (Hz)')
ax[0].legend(loc='lower left')
ax[1].legend(loc='upper right')
fig.tight_layout();
```

If we slowly move $f_b$ up and down, the notches move as well, and we get the famous *phaser* effect.
The unit generator [FOS](https://doc.sccode.org/Classes/FOS.html) (*first order section*) realizes a first-order filter with coefficients of our choice.
Like SuperCollider's other filters of this kind, it *adds* the feedback term, so we have to flip the sign of the last coefficient:

```isc
(
{
  var in, wet, freq, t, a;
  in = Saw.ar([110, 164.8, 220.5, 277.2]).sum * 0.08;

  freq = SinOsc.kr(0.3).exprange(300, 4000);
  t = tan(pi * freq / SampleRate.ir);
  a = (t - 1) / (t + 1);

  wet = in;
  4.do { wet = FOS.ar(wet, a, 1, a.neg) };

  (in + wet)!2 * 0.7; // use only wet to hear the all-pass filters alone
}.play;
)
```

First you hear the input and then, after 2.5 seconds, the phaser:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/allpass-phaser.mp3'
ipd.Audio(audio_path)
```

**Reverb:** If we replace the delay of one sample $z^{-1}$ by a long delay $z^{-D}$, the filter is still an all-pass filter but now it answers to an impulse with a series of echoes.
This is what [AllpassN](https://doc.sccode.org/Classes/AllpassN.html) does.
If we connect several of them with different delays in series, each echo triggers new echoes, and we quickly get so many that they melt together.
Manfred Schroeder used this idea in the 1960s to build the first digital reverbs.
The advantage over echoes made by comb filters: the gain is constant, so in the long run no frequency is favored, and the reverb sounds less metallic.

```isc
(
{
  var sig = 
    BPF.ar(WhiteNoise.ar, 1800, 0.4) 
    * Decay2.ar(Impulse.ar(1), 0.0005, 0.03) 
    * 1.5;
  [0.0437, 0.0317, 0.0191, 0.0113, 0.0053].do { |delay|
    sig = AllpassN.ar(sig, 0.05, delay, 1.2);
  };
  sig!2;
}.play;
)
```

You hear two dry clicks followed by two clicks with five all-pass filters:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/allpass-reverb.mp3'
ipd.Audio(audio_path)
```

So the same mathematical object that seems to do nothing turns out to be the heart of two classic effects.
