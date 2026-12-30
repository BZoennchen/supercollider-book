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
import scipy.integrate as integrate
import scipy.special as special
from scipy.integrate import quad
import matplotlib.pyplot as plt
import scipy.special
import seaborn as sns
from scipy.integrate import cumtrapz

dpi = 300
transparent = True
PI = np.pi
TWO_PI = 2*PI
NUM = 44000
show = False

sns.set_theme('talk')
sns.set_style("whitegrid")
sns.set(font_scale=1.0)
```

(sec-z-transform)=
# z-Transform

One important mathematical concept for understanding and designing filters is the $z$*-transform*.
It is a mathematical tool used in [digital signal processing](sec-dsp) (DSP) to convert a discrete-time signal, which is a sequence of real or complex numbers, into a complex frequency-domain ($z$-domain or $z$-plane) representation.

It generalizes the [Fourier transform](sec-fourier-transform) and the *Laplace transform* for discrete-time signals. In fact, it can be considered as a discrete-time equivalent of the *Laplace transform* and is a generalization of the *discrete-time Fourier transform (DTFT)* (not to be confused with the discrete Fourier transform), see [Difference between DFT and DTFT](sec-dft-vs-dtft).

````{admonition} (Unilateral) $z$-Transform
:name: def-unilateral-z-transform
:class: definition

For a discrete-time signal $x[n]$ the (unilateral) $z$*-transform* of $x[n]$ is the power series

$$\mathcal{Z}\{x\} = X(z) = \sum\limits_{n=0}^\infty x[n] z^{-n},$$

where $n \in \mathbb{N}_0$ and $z \in \mathbb{C}$ is a [complex number](sec-complex-numbers).
$z$ is often written as $z = re^{i\omega}$ (magnitude $r$ and angle $\omega$).
This version is used in cases where $x[n]$ is defined only for $n \geq 0$.

````

In signal processing, the unilateral version is sufficient for *causal* signals and systems, i.e., if nothing happens before $n = 0$.
In all other cases we need the bilateral version.

````{admonition} (Bilateral) $z$-Transform
:name: def-bilateral-z-transform
:class: definition

For a discrete-time signal $x[n]$ the (bilateral) $z$*-transform* of $x[n]$ is the power series

$$\mathcal{Z}\{x\} = X(z) = \sum\limits_{n=-\infty}^\infty x[n] z^{-n},$$

where $n \in \mathbb{Z}$ and $z \in \mathbb{C}$ is a [complex number](sec-complex-numbers).
$z$ is often written as $z = re^{i\omega}$ (magnitude $r$ and angle $\omega$).

````

The $z$-transform is central to understanding how *filters* and *systems* behave with these signals:
 
+ **System analysis**: [Linear time-invariant (LTI) filters](def-linear-time-invariant) (EQ, echo, many reverbs, etc.) can be described by a difference equation. The $z$-transform lets us analyze these systems easily. (A compressor or a distortion is *not* linear and cannot be analyzed in this way.)
+ **Frequency response**: By evaluating the $z$-transform on the *unit circle* ($z = e^{i\omega}$), we recover the discrete-time Fourier transform (DTFT), which directly relates to how a filter affects different audio frequencies.
+ **Stability**: In audio, unstable filters can cause distortion or infinite feedback. The $z$-transform helps determine if a (causal) system is stable by checking whether all *poles* lie inside the unit circle.
+ **Filter design**: Many audio filters (FIR, IIR, biquads) are designed using $z$-transforms to shape frequency response.

$X(z)$ is a complex-valued function of complex-valued $z$.
Furthermore, $X(z)$ is defined on the $z$-plane while the DTFT is defined only on the unit circle, i.e., for $|z| = 1$, that is, $z = e^{i \omega}$.
Remember, for 

$$-\pi < \omega \leq \pi$$

$z = e^{i \omega}$ goes once around the **unit circle**.

## Example in Audio

Let us look at the simplest possible *feedback*:

$$y[n] = x[n] + 0.7y[n-1].$$

This recursive equation says: each output is the input $x[n]$ plus a decayed version of the previous output $y[n-1]$.
This is a recurrence relation---typical for recursive (IIR) filters.
It is an echo with a delay of only one sample.
We do not hear such a short delay as an echo; instead, it changes the tone color, as we will see.
(For a real echo, we would use $y[n-D]$ with a large $D$, e.g., $D = 22050$ for half a second at 44100 Hz.)

Taking the $z$-transform gives us:


```{math}
:label: eq:ztransform:ex1

\mathcal{Z}\{y[n]\} &= \mathcal{Z}\{x[n]\} + 0.7 \cdot \mathcal{Z}\{y[n-1]\} \\
Y(z) &= X(z) + 0.7 \cdot z^{-1} Y(z).

```

Here, we make use of the following property (for causal signals, i.e., $y[n] = 0$ for $n < 0$)

$$\mathcal{Z}\{y[n-k]\} = z^{-k}Y(z).$$ 

We can show this the following way:

$$
\mathcal{Z}\{y[n-k]\} &= \sum_{n=k}^\infty y[n-k] z^{-n}\\
&= \sum_{m=0}^\infty y[m] z^{-(m+k)} \quad \text{ we define $m:= n-k \Rightarrow n = m+k$}\\
&= \sum_{m=0}^\infty y[m] z^{-m}z^{-k} = z^{-k} \sum_{m=0}^\infty y[m]z^{-m} = z^{-k}\mathcal{Z}\{y[n]\}
$$

````{admonition} $z$-transform of Delayed Signal
:name: theorem-ztransfer-decay
:class: theorem

Let $y$ be a discrete-time signal with $y[n] = 0$ for $n < 0$, then 

```{math}
:label: eq::ztransfer:decay

\begin{equation}
\mathcal{Z}\{y[n-k]\} = z^{-k}\mathcal{Z}\{y[n]\}
\end{equation}
```

holds.

````


Now we can rearrange Eq. {eq}`eq:ztransform:ex1` to get

$$H(z) = \frac{Y(z)}{X(z)} = \frac{1}{1-0.7z^{-1}}.$$

+ $H(z)$ is the *transfer function* of the filter.
+ There is a pole at $z = 0.7$, i.e., the denominator is zero for $z = 0.7$. It is inside the unit circle $\Rightarrow$ stable.
+ On the unit circle, $H(e^{i\omega})$ tells us how different frequencies are amplified or attenuated: for $\omega = 0$ we get $1/(1-0.7) \approx 3.33$ and for $\omega = \pi$ (the Nyquist frequency) $1/(1+0.7) \approx 0.59$. So this is a low-pass filter!

Why does a delay become a multiplication?
Remember that a complex number represents the amplitude and the phase of a sinusoid (see [Phasors](sec-phasors)), and that the angles add up if we multiply two complex numbers (see section [Complex Numbers](sec-complex-numbers)).
Therefore, multiplying a rotating phasor $e^{i\omega n}$ by $e^{-i\omega}$ turns it back by the angle $\omega$:

$$e^{-i\omega} \cdot e^{i\omega n} = e^{i\omega (n-1)}.$$

This is exactly the phasor one sample earlier, i.e., the sinusoid delayed by one sample.

This analysis is exactly how digital reverbs, delays, and EQs are studied in practice.
If we delay the signal $y[n]$ by 1 sample, $y[n-1]$ is literally the shifted waveform (shifted to the right).
In DSP, "delay by 1 sample" is like passing the signal through a one-sample delay box/system.
This delay shows up as $z^{-1}$ in the $z$-transform.

Each time we delay by 1 sample, the transform gets multiplied by $z^{-1}$.
On the unit circle, $z$ is equal to $e^{i\omega}$ thus one delay is equivalent to multiplying by $e^{-i\omega}$ ($\omega = 2\pi f / f_s$, where $f$ is the real-world frequency of a sinusoid in Hz, $f_s$ the sampling frequency in Hz and $\omega$ the corresponding digital frequency in radians/sample).
The delay shifts the **phase** of every frequency component by $-\omega$ radians per delay step.

+ Low frequencies (small $\omega$) lead to small phase shifts.
+ High frequencies (large $\omega$) lead to big phase shifts.

That's why in filters made of delays (echo, comb filter, reverb), frequencies interfere differently: some cancel, some reinforce!
This behaviour gives us the EQ-like "tone color" of those effects.

## Intuition for Audio

In *time-domain*, audio is just a stream of samples $\{x[0], x[1], x[2], \ldots \}$.
In *frequency-domain*, audio is a mix of sinusoids (cf. section [Discrete Fourier Transform](sec-dft)).
The $z$-transform is like a superset: it captures both the *frequency* content and the *dynamics of filters*.

In fact, in audio, **everything is built from delays**:

+ Reverb? A whole forest of delays.
+ Echo? A few long delays.
+ EQ filter? A mix of very short delays (one or two samples), often with feedback.

In the $z$-domain:

+ Each unit delay becomes a factor of $z^{-1}$
+ A system made of multiple delays becomes a polynomial in $z^{-1}$

This is why filter transfer functions look like:

$$H(z) = \frac{b_0 + b_1 z^{-1} + b_2 z^{-2} + \ldots }{1 + a_1 z^{-1} + a_2 z^{-2} + \ldots }$$

(top = feedforward delays, bottom = feedback delays).

By analyzing $H(z)$ we get the most important information:

+ [Zeros](sec-z-transform-poles) (**roots of the numerator**) attenuate the frequencies near their angle. If a zero lies *on* the unit circle, it cancels the respective frequency completely.
+ [Poles](sec-z-transform-poles) (**roots of the denominator**) boost the frequencies near their angle (resonances).

The closer a pole or zero is to the unit circle, the stronger and narrower its effect.
A pole or zero at $z = 0$ has the same distance to all points on the unit circle and thus does not change the gain at all.

The unit circle acts as the frequency axis.
Therefore, $H(z)$ evaluated on the unit circle, i.e. $z = e^{i\omega}$ and sweeping $\omega$ from $0$ to $\pi$, literally sweeps from 0 Hz to the Nyquist frequency, and the magnitude $|H(e^{i\omega})|$ tells us the gain at that frequency.
This is how the $z$-transform connects directly to what our ears hear.

Furthermore, in audio feedback is everywhere (delays, reverb, resonant filters).

+ If all poles are inside the unit circle $\Rightarrow$ energy decays $\Rightarrow$ stable reverb/echo.
+ If a pole is outside $\Rightarrow$ energy grows $\Rightarrow$ runaway feedback (squeal!).

So the $z$-transform is the natural tool to reason about when feedback produces musical resonance vs. disaster.

Overall we can think of the $z$-transform as a map of how sound flows through delays and feedback:

+ Time-domain: "What is the output sample right now?"
+ Frequency-domain: "Which tones are emphasized or reduced?"
+ $z$-domain: "How do delays + feedback combine to shape all tones over time?"

It's the unifying lens that lets audio engineers go from "this is the equation of my filter" to "this is how it colors the sound".

## Region of Convergence

The *region of convergence (ROC)* is one of the most important (and sometimes confusing) aspects of the $z$-transform.
Let's break it down carefully in the context of audio/DSP.

When you define the z-transform

$$X(z) = \sum\limits_{n=0}^\infty x[n] z^{-n},$$

that series may or may not converge depending on the value of $z$.
The ROC is the set of $z$ values (in the complex plane) for which that infinite sum converges.
If it does not converge, the $z$-transform of the signal does not exist (for that $z$).

### Example 1

For example, let us look at a delayed impulse $x[n] = \delta[n-n_0]$ with $n_0 > 0$.
Here $\delta$ is the [Kronecker $\delta$-function](def-kronecker-delta).
We get

$$\mathcal{Z}\{\delta[n-n_0]\} = \sum\limits_{n=0}^\infty \delta[n-n_0] z^{-n} = z^{-n_0} = \frac{1}{z^{n_0}}$$

which converges everywhere except for $z = 0$ because there it blows up ($1/z^{n_0} \rightarrow \infty$ for $z \rightarrow 0$).

(sec-z-transform-roc-example-2)=
### Example 2

Let us look at another example: an exponential decay 

$$x[n] = \alpha^n \cdot u[n].$$

Here $u[n]$ is the *unit step*, i.e., $u[n] = 1$ for $n \geq 0$ and $u[n] = 0$ for $n < 0$.
It just says that the signal starts at $n = 0$.

In this case, we get 

\begin{equation}
\begin{split}
X(z) &= \sum\limits_{n = 0}^\infty x[n] z^{-n}
= \sum\limits_{n = 0}^\infty \alpha^n z^{-n}\\
&= \sum\limits_{n = 0}^\infty (\alpha z^{-1})^n.
\end{split}
\end{equation}

Since this is a *[geometric series](https://en.wikipedia.org/wiki/Geometric_series)*, this gives us a nice closed-form expression

$$X(z) = \frac{1}{1-\alpha z^{-1}},$$

if $|\alpha z^{-1}| < 1$, i.e., $|z| > |\alpha|$. Otherwise the series does not converge.
So the ROC is everything outside of a circle with radius $|\alpha|$.

Why do we have to mention the ROC at all?
Because the same expression can belong to two different signals.
For $|r| < 1$ we have

$$\frac{1}{1-r} = \sum_{n=0}^\infty r^{n} = 1 + r + r^2 + \ldots,$$

but for $|r| > 1$ we have 

$$\frac{1}{1-r} = -\sum_{n=1}^\infty r^{-n} = -\frac{1}{r} - \frac{1}{r^2} - \ldots$$

With $r = \alpha z^{-1}$, the first series contains $z^0, z^{-1}, z^{-2}, \ldots$, i.e., it belongs to a signal that starts at $n = 0$ and goes to the right.
The second one contains $z^1, z^2, \ldots$, i.e., it belongs to a signal that lives at negative times.
Only the closed-form expression **together** with the ROC tells us which signal is meant.
For causal signals, which is all we need for real-time audio, it is always the first one.

### General Properties

First, if $x[n]$ is a finite duration signal, then the ROC is the entire $z$-plane except possibly $z=0$ and $z = \infty$.
In this case the $z$-transform is just a **finite sum**:

$$X(z) = \sum_{n=n_1}^{n_2} x[n] z^{-n}$$

and this finite sum converges for all $z \in \mathbb{C}$, except at $z=0$ if the signal has nonzero positive-time samples or $z = \infty$ if the signal has nonzero negative-time samples. Note that the system's/filter's impulse response can be infinite in duration in audio processing (e.g., reverb tail, recursive filter).

Second, for signals of infinite duration, the region of convergence (ROC) is either the region 

1. outside a circle ($|z| > r_R$) if the signal extends to the right (this includes all causal signals),
2. inside a circle ($|z| < r_L$) if the signal extends to the left, or
3. a ring ($r_R < |z| < r_L$) if the signal extends in both directions.

Third, the ROC cannot contain any *poles* since the $z$-transform is infinite there.

An [LTI filter/system](sec-lti-filters) is *BIBO stable* (*bounded input, bounded output*) if and only if the ROC of its impulse response contains the unit circle ($|z| = 1$).
In audio: stability means 

>as long as the input stays within some limits, so does the output.

If the ROC does not include $|z| = 1$, the system is unstable (runaway feedback).
Since the frequency response lives on the unit circle, an unstable system has no well-defined frequency response.

If the ROC extends outward from the outermost pole, i.e., $|z| > |p_{\text{max}}|$, including $z = \infty$, the system is *causal*.
In audio: causal systems mean 

>no response before the input occurs $\Rightarrow$ physically realizable filter.

Putting both together: a causal system is stable if and only if **all its poles lie inside the unit circle**.

In summary, the shape of the ROC encodes *causality* and *stability*, while the position of [poles/zeros](sec-z-transform-poles) encodes tone color (resonance, notches).

(sec-z-transform-poles)=
## Poles and Zeros

The most useful $z$-transforms are those that give us rational functions

$$X(z) = \frac{P(z)}{Q(z)},$$

where $P(z)$ and $Q(z)$ are polynomials in $z$ without common roots.
The *zeros* are values of $z$ for which $X(z) = 0$ and the *poles* are values of $z$ for which $X(z) = \infty$.
The roots of $P(z)$ are the *zeros* and the roots of $Q(z)$ are the *poles*.
($X(z)$ may also have poles/zeros at $z = \infty$, if the order of the two polynomials differ.)

### Example 1

Let us look at the exponential decay from [above](sec-z-transform-roc-example-2) again:

$$x[n] = \alpha^n u[n].$$

Its $z$-transform is:

$$\mathcal{Z}\{\alpha^n u[n]\} = X(z) = \sum_{n=0}^\infty \alpha^n z^{-n} = \sum_{n=0}^\infty \left(\frac{\alpha}{z}\right)^n = \frac{z}{z-\alpha}, \quad \text{ if } |z| > |\alpha|.$$

In this case there is a *pole* at $z = \alpha$ and a *zero* at $z = 0$.
The following plot shows *zeros* in blue and *poles* in orange.
The *region of convergence (ROC)* (in blue) is outside of the (red) circle of radius $|\alpha|$.
It extends outwards from the outermost pole thus the signal is *causal*.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 500px
  figure:
    name: fig-z-transform-1
---
r = np.arange(0, 1.2, 0.01)
theta = 2 * np.pi * r

fig, ax = plt.subplots(figsize=(5,5), subplot_kw={'projection': 'polar'})
ax.fill_between(2*np.pi*r, 1, np.ones(len(r))*1.5, color='b', alpha = 0.3)
ax.plot(2*np.pi*r, np.ones(len(r)), color='r')

ax.scatter([0], [0], marker='o')
ax.scatter([2*np.pi-0.4], [1], marker='x')


ax.set_rmax(1.5)
ax.set_xticks([0, np.pi/4, 2*np.pi/4, 3*np.pi/4, 4*np.pi/4, 5*np.pi/4, 6*np.pi/4, 7*np.pi/4 ])
ax.set_xticklabels([r'0', r'', r'$\pi/2$', r'', r'$\pi$', r'', r'$3\pi/2$', ''])
ax.set_rticks([0, 0.25, 0.5, 0.75, 1, 1.25, 1.5])  # Less radial ticks
ax.set_yticklabels([r'', '', '', '', r'', '', ''])  # Less radial ticks
ax.text(-0.35,1,r'$\alpha$')
ax.text(0.35,1.1,r'ROC')
ax.set_rlabel_position(-22.5)  # Move radial labels away from plotted line
ax.grid(True);
```

### Example 2

Let us look at another example:

$$\mathcal{Z}\left\{ \left( \frac{1}{4} \right)^n u[n] + \left( \frac{-1}{2}\right)^n u[n]\right\} = X(z) = \frac{z}{z-1/4} + \frac{z}{z + 1/2}, \quad |z| > 1/2$$

Using some algebra, we get

$$X(z) = \frac{z^2 + 1/2 z + z^2 - 1/4 z}{(z-1/4)(z+1/2)} = \frac{2z(z+1/8)}{(z-1/4)(z+1/2)}, \quad |z| > 1/2$$

All *zeros* ($z = 0$, $z = -1/8$) and *poles* ($z = 1/4$, $z = -1/2$) are on the real-axis.
Again the ROC extends outwards from the outermost pole thus the signal is *causal*.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 500px
  figure:
    name: fig-z-transform-2
---
r = np.arange(0, 1.2, 0.01)
theta = 2 * np.pi * r

fig, ax = plt.subplots(figsize=(5,5), subplot_kw={'projection': 'polar'})
ax.fill_between(2*np.pi*r, 1/2, np.ones(len(r)), color='b', alpha = 0.3)
ax.plot(2*np.pi*r, np.ones(len(r))*0.5, color='r')

ax.scatter([0,np.pi], [0,1/8], marker='o')
ax.scatter([0,np.pi], [1/4,1/2], marker='x')

ax.set_rmax(0.75)
ax.set_xticks([0, np.pi/4, 2*np.pi/4, 3*np.pi/4, 4*np.pi/4, 5*np.pi/4, 6*np.pi/4, 7*np.pi/4 ])
ax.set_xticklabels([r'0', r'', r'$\pi/2$', r'', r'$\pi$', r'', r'$3\pi/2$', ''])
ax.set_rticks(np.array([0, 0.25, 0.5, 0.75]))  # Less radial ticks
ax.set_yticklabels([r'', '', '', ''])  # Less radial ticks
ax.set_rlabel_position(-22.5)  # Move radial labels away from plotted line
ax.text(np.pi+0.6,1/8*2,r'-1/8')
ax.text(np.pi+0.15,1/2,r'-1/2')
ax.text(-0.15*2.2,1/4,r'1/4')
ax.text(0.35,0.55,r'ROC')
ax.grid(True);
```

### Example 3

Let us look at another example where 

$$
x[n] = \begin{cases}
    \alpha^n, & \text{ if } 0 \leq n \leq N-1\\
    0, & \text{ otherwise}. 
\end{cases} 
$$

Then,

$$X(z) = \sum\limits_{n=0}^{N-1} (\alpha z^{-1})^n.$$

This is a *geometric series* thus

$$X(z) = \frac{1 - (\alpha z^{-1})^N}{1 - \alpha z ^{-1}} = \frac{z^N- \alpha^N}{z^{N-1}(z-\alpha)}.$$

The series is finite, so it converges for all $z \neq 0$.
Therefore, the *ROC* is the entire $z$-plane, except $z = 0$.
At $z = 0$ we have a *pole*, and since we divide by $z^{N-1}$ we count it $N-1$ times.

Where are the *zeros*?
The numerator is zero if $z^N = \alpha^N$.
For $N > 1$ this equation has more solutions than just $z = \alpha$; it has exactly $N$ complex ones.
To find them we use [De Moivre's theorem](theorem-de-moivre).
For $z = r \cdot e^{i \phi}$ it states that

$$z^N = r^N \cdot \underbrace{e^{i \cdot N \cdot \phi}}_{\text{rotation}}.$$

The magnitudes have to match, so $r = \alpha$ (for $\alpha > 0$), and the rotation must have no effect, i.e.,

$$e^{i \cdot N \cdot \phi} = 1.$$

So we search for angles $\phi_k$ such that rotating $N$ times by $\phi_k$ brings us back to where we started.
This is the case if $N \cdot \phi_k$ is a multiple of a full rotation, i.e., a multiple of $2\pi$:

$$\phi_k = \frac{2\pi}{N} \cdot k, \quad k = 0, 1, 2, \ldots, N-1.$$

For $k = 0$ we get $z = \alpha$.
But the denominator contains the factor $(z - \alpha)$ as well, so this zero and this pole cancel each other out.
Thus our remaining $N-1$ *zeros* are

$$z_k = \alpha \cdot e^{i \frac{2\pi}{N} k}, \quad k = 1, 2, 3, \ldots, N-1.$$

The following plot shows *poles* and *zeros* for $N = 14$ and some $\alpha \in \mathbb{R}^+$.
The plus sign marks the place where the pole and the zero cancel each other out.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 500px
  figure:
    name: fig-z-transform-3
---
r = np.arange(0, 1.2, 0.01)
theta = 2 * np.pi * r

fig, ax = plt.subplots(figsize=(5,5), subplot_kw={'projection': 'polar'})
ax.fill_between(2*np.pi*r, 0, np.ones(len(r))*1.25, color='b', alpha = 0.3)

ax.scatter(np.linspace(0, 2*np.pi, 15)[1:-1:], np.ones(15)[1:-1:], marker='o')

ax.scatter([0], [0], marker='x')

ax.scatter([0], [1.0], marker='+')

ax.set_rmax(1.25)
ax.set_xticks([0, np.pi/4, 2*np.pi/4, 3*np.pi/4, 4*np.pi/4, 5*np.pi/4, 6*np.pi/4, 7*np.pi/4 ])
ax.set_xticklabels([r'0', r'', r'$\pi/2$', r'', r'$\pi$', r'', r'$3\pi/2$', ''])
ax.set_rticks(np.array([0, 0.25, 0.5, 0.75, 1.0, 1.25]))  # Less radial ticks
ax.set_yticklabels([r'', '', '', '', '', ''])  # Less radial ticks
ax.set_rlabel_position(-22.5)  # Move radial labels away from plotted line
ax.text(0,1.05,r'$\alpha$')
ax.grid(True);
```

For all three examples, the number of poles is equal to the number of zeros if we count multiple ones.
In general, if $X(z) = \frac{P(z)}{Q(z)}$ and the order of $P(z)$ is $M$ while the order of $Q(z)$ is $N$ then:

1. $N > M \Rightarrow N-M$ zeros at $z = \infty$
2. $M > N \Rightarrow M-N$ poles at $z = \infty$.

## Power Series Expansion

The power series expansion is how the abstract algebraic fraction $H(z)$ is translated back into a sequence of samples (impulse response).

$$X(z) = \sum\limits_{n=0}^\infty x[n] z^{-n}$$

is itself a power series.
Therefore, all we have to do is to read off $x[n]$ as the coefficient of $z^{-n}$.
For example, given

$$X(z) = 1 + 3z^{-1} - 4z^{-4}$$

we can write this like

$$X(z) = x[0] z^0 + x[1] z^{-1} + x[4] z^{-4}, \quad x[0] = 1, \ x[1] = 3, \ x[4] = -4,$$

thus

$$x[n] = \delta[n] + 3 \delta[n-1] - 4 \delta[n-4]$$

where $\delta$ is the [Kronecker $\delta$-function](def-kronecker-delta).

We can also invert rational $X(z)$ with *long division*.
Let us assume

$$X(z) = \frac{1-z^{-1}}{1-1/2 z^{-1}}$$

is given.
We assume a causal signal, i.e., the ROC is $|z| > 1/2$.

Now we can just divide $(1-z^{-1})$ by $(1-1/2 z^{-1})$ which gives us

$$1 - 1/2 z^{-1} - 1/4 z^{-2} - 1/8 z^{-3} - 1/16 z ^{-4} - \ldots$$

thus

$$x[n] = 2\delta[n] -\left( \frac{1}{2} \right)^n u[n].$$

For $n = 0$ we get $2 - 1 = 1$, and for $n = 1, 2, 3, \ldots$ we get $-1/2, -1/4, -1/8, \ldots$, as expected.

(sec-pfe)=
## Partial Fraction Expansion

Given a rational function in the $z$-domain, which typically represents a system's transfer function or a signal's $z$-transform, the goal is to express it as a sum of simpler fractions, that is as a *partial fraction expansion (PFE)*, because:

+ Easier inverse $z$-transform: Instead of trying to invert a complicated rational function, you invert each simple term individually.
+ Clear connection to poles/resonances: Each term in the PFE corresponds to one pole, i.e. one resonant component in the sound.
+ Intuitive analysis of system behavior: If you know the poles and residues ($A_i$), you can see which components dominate (e.g. the pole closest to the unit circle sets the longest-lasting resonance).
+ Practical for implementation: A high-order filter can be decomposed into first- or second-order pieces that run in parallel and whose outputs are added. Each piece is easy to implement, and such an implementation is numerically more robust than one big high-order filter.

The process to compute the partial fraction expansion (PFE) involves the following steps:

1. Factor the denominator: Write the denominator of the $z$-domain function as a product of its factors. If the coefficients are real, complex factors appear as conjugate pairs.
2. Decompose the function: Express the original function as a sum of simpler fractions, where each fraction has one of the factors from the denominator as its own denominator. The numerators of these simpler fractions are constants or polynomials (typically constants in $z$-transform applications) to be determined.
3. Find the constants: Use algebraic techniques, such as equating coefficients or substituting specific values of $z$, to solve for the constants (or coefficients in the numerators) in the simpler fractions.
4. Inverse $z$-transform: Apply the inverse $z$-transform to each simpler fraction separately. Since the inverse $z$-transform of many basic fractions is well-known, this step is greatly simplified by the partial fraction expansion.

The case of first-order terms is the simplest and most fundamental, that is, we have

$$H(z) = \frac{B(z)}{A(z)} = \frac{b_0 + b_1 z^{-1} + b_2z^{-2} + \ldots + b_M z^{-M}}{1 + a_1 z^{-1} + a_2 z^{-2} + \ldots + a_N z^{-N}},$$

where $M < N$ and all poles are distinct, and we want to compute

$$H(z) = \sum\limits_{k=1}^N \frac{r_k}{1- p_k z^{-1}}.$$

$p_k$ are the poles of the [transfer function](sec-trensfer-function), and each numerator $r_k$ is called *residue* of pole $p_k$.
Both the poles and their residues may be complex. The poles may be found by factoring the polynomial $A(z)$ into first-order terms.
The residue $r_k$ corresponding to pole $p_k$ may be found analytically as

$$r_k = (1- p_k z^{-1}) H(z)|_{z = p_k}$$

when the poles $p_k$ are distinct.
Thus, it is the "residue" left over after multiplying $H(z)$ by the pole term $(1- p_k z^{-1})$ and letting $z$ approach $p_k$.
In a partial fraction expansion, the $k^{\text{th}}$ residue $r_k$ can be thought of as simply the *coefficient* of the $k^{\text{th}}$ one-pole term $r_k/(1-p_k z^{-1})$ in the PFE.

### Example

Consider the two-pole filter

$$H(z) = \frac{1}{(1-z^{-1}) (1- 0.5 z^{-1})}$$

The poles are $p_1 = 1$ and $p_2 = 0.5$. The corresponding residues are then

$$r_1 = (1-z^{-1}) H(z)|_{z=1} = \frac{1-z^{-1}}{(1-z^{-1}) (1-0.5 z^{-1})}\bigg|_{z=1} = \frac{1}{1-0.5 z^{-1}}\bigg|_{z=1} = 2$$

and 

$$r_2 = (1-0.5z^{-1}) H(z)|_{z=0.5} = \frac{1-0.5z^{-1}}{(1-z^{-1}) (1-0.5 z^{-1})}\bigg|_{z=0.5} = \frac{1}{1-z^{-1}}\bigg|_{z=0.5} = -1.$$

Therefore, we can conclude that

$$H(z) = \frac{2}{1-z^{-1}} - \frac{1}{1-0.5z^{-1}}.$$

Each term is of the form we know from [this example](sec-z-transform-roc-example-2), so we can immediately write down the (causal) signal in the time domain:

$$h[n] = \left(2 - 0.5^n\right) u[n].$$

The pole at $0.5$ belongs to the part that decays.
The pole at $1$ lies *on* the unit circle and belongs to the part that never decays, so this filter is not (BIBO) stable.

(sec-pfe-complex-example)=
### Complex Example

Consider the filter defined by 

$$H(z) = \frac{a}{1+z^{-2}}, \quad a \in \mathbb{C}.$$

The poles are $p_1 = i$ and $p_2 = -i$ since $i^{-2} = (-i)^{-2} = -1$.
Thus we can rewrite $H(z)$ in factored form

$$H(z) = \frac{a}{(1-i z^{-1}) (1+i z^{-1})}.$$

We can use the same equation to get the residues:

$$r_1 = (1-iz^{-1}) H(z)|_{z=i} = \frac{a}{1+i z^{-1}}\bigg|_{z=i} = \frac{a}{2},$$

and

$$r_2 =  (1+iz^{-1}) H(z)|_{z=-i} = \frac{a}{1-i z^{-1}}\bigg|_{z=-i} = \frac{a}{2}$$

Therefore we arrive at

$$H(z) = \frac{a/2}{1-i z^{-1}} + \frac{a/2}{1+iz^{-1}}.$$

In the time domain this is

$$h[n] = \frac{a}{2} \left( i^n + (-i)^n \right) = \frac{a}{2} \left( e^{i \frac{\pi}{2} n} + e^{-i \frac{\pi}{2} n} \right) = a \cos\left(\frac{\pi}{2} n\right), \quad n \geq 0.$$

So two conjugate poles on the unit circle give us an oscillator!
The angle of the poles, here $\pm \pi/2$, determines its frequency, here a quarter of the sample rate.
If we moved the poles a little bit inside the unit circle, the oscillation would decay, like a plucked string or a struck bell.

## LTI Analysis

Until now we worked with examples.
It is now time to generalize to a whole class of [LTI filters](sec-lti-filters).

The general form of the difference equation of such a filter is given by

\begin{equation}
\sum\limits_{k=0}^N a_k y[n-k] = \sum\limits_{k=0}^M b_k x[n-k], \quad a_0 \neq 0
\end{equation}

The left-hand side contains the feedback (old outputs), the right-hand side the feedforward part (current and old inputs).
Usually $a_0 = 1$.

(sec-trensfer-function)=
### Transfer Function of LTI Filters

If we take the $z$-transform of both sides we get:

\begin{equation*}
\sum\limits_{k=0}^N a_k z^{-k}Y(z) = \sum\limits_{k=0}^M b_k z^{-k} X(z) \iff Y(z) \sum\limits_{k=0}^N a_k z^{-k}= X(z) \sum\limits_{k=0}^M b_k z^{-k}.
\end{equation*}

In this step we use Eq. {eq}`eq::ztransfer:decay`. Solving for $Y(z)$ gives us

\begin{equation*}
Y(z) = \underbrace{\frac{\sum\limits_{k=0}^M b_k z^{-k}}{\sum\limits_{k=0}^N a_k z^{-k}}}_{H(z)} X(z) = H(z) X(z)
\end{equation*}

where $H(z)$ is the *transfer function*.

```{admonition} Transfer Function of LTI Filters
:name: theorem-transfer-function
:class: theorem

The *transfer function* $H : \mathbb{C} \rightarrow \mathbb{C}$ of a *linear filter* 

\begin{equation}
\sum\limits_{k=0}^N a_k y[n-k] = \sum\limits_{k=0}^M b_k x[n-k], \quad a_0 \neq 0
\end{equation}

is defined by

\begin{equation}
H(z) = \frac{\sum\limits_{k=0}^M b_k z^{-k}}{\sum\limits_{k=0}^N a_k z^{-k}}.
\end{equation}

```

If $b_0 \neq 0$ then

\begin{equation*}
H(z) = \frac{b_0}{a_0} \frac{\prod\limits_{k=1}^M (1 - c_k z^{-1})}{\prod\limits_{k=1}^N (1 - d_k z^{-1})}
\end{equation*}

where $c_k$, for $k = 1, 2, \ldots, M$, are the zeros and $d_k$, for $k = 1, 2, \ldots, N$, are the poles (if $N \neq M$, there are additional zeros or poles at $z = 0$, which do not affect the gain).

```{admonition} Transfer Function and Impulse Response
:name: theorem-transfer-function-impulse-response
:class: theorem

The *transfer function* $H : \mathbb{C} \rightarrow \mathbb{C}$ of a *linear filter* is the $z$-transform of the impulse response of the filter, i.e.,

\begin{equation}
H(z) = \mathcal{Z}\{h[n]\}
\end{equation}
```

Why is that?
The impulse response is the output for the input $x[n] = \delta[n]$.
The $z$-transform of $\delta[n]$ is $1$, thus $Y(z) = H(z) \cdot 1 = H(z)$.

(sec-simple-filter-example)=
### Example 1: Filter Equation to Transfer Function

Let us start with a very *simple filter*.
I will re-use this example in section [Analysis of a Simple Filter](sec-analysis-simple-filter).

\begin{equation*}
y[n] = x[n] + x[n-1], \quad n = 0, 1, 2, \ldots
\end{equation*}

We have $b_0 = b_1 = a_0 = 1$.
Therefore the *transfer function* is determined by

$$H(z) = \frac{b_0 + b_1 z^{-1}}{a_0} = \frac{1 + z^{-1}}{1} = 1 + z^{-1}$$

Therefore, there is a zero at $z = -1$ (and a pole at $z = 0$).
The [frequency response](def-frequency-response) of the filter is given by

$$H(e^{i\omega}) = 1 + e^{-i\omega}.$$

The following plot illustrates the behavior of $H$.
Each point on the unit circle represents a specific frequency between $-f_s/2$ and $f_s/2$.
The gain for such a frequency is the distance between its point and the zero because $|H(z)| = |1 + z^{-1}| = |z + 1| / |z|$ and $|z| = 1$ on the unit circle!
I draw one such distance as a blue line.
Imagine the grey point connected to the orange cross (the zero) moving around the unit circle.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 500px
  figure:
    name: fig-z-transform-4
---
r = np.arange(0, 1.2, 0.01)
theta = 2 * np.pi * r

fig, ax = plt.subplots(figsize=(5,5), subplot_kw={'projection': 'polar'})
ax.fill_between(2*np.pi*r, 0, np.ones(len(r))*1.25, color='b', alpha = 0.3)

ax.scatter(np.linspace(0.2, 2*np.pi+0.2, 15)[:-1], np.ones(15)[:-1], marker='o', c='black', alpha=0.3)

ax.scatter([np.pi], [1], marker='x', c='orange')

x1, y1 = [np.pi, np.linspace(0.2, 2*np.pi+0.2, 15)[4]], [1, 1]
ax.plot(x1, y1)

ax.set_rmax(1.25)
ax.set_xticks([0, np.pi/4, 2*np.pi/4, 3*np.pi/4, 4*np.pi/4, 5*np.pi/4, 6*np.pi/4, 7*np.pi/4 ])
ax.set_xticklabels([r'0', r'', r'$\pi/2$', r'', r'$\pi$', r'', r'$3\pi/2$', ''])
ax.set_rticks(np.array([0, 0.25, 0.5, 0.75, 1.0, 1.25]))
ax.set_yticklabels([r'', '', '', '', '', ''])
ax.set_rlabel_position(-22.5)
ax.grid(True);
```

At 0 Hz, i.e. $z = 1$, the point is as far away from the zero as possible, and the gain is 2.
The closer we get to the Nyquist frequency, i.e. $z = -1$, the shorter the line gets until the gain is 0.
So this filter is a low-pass filter.

### Example 2: Transfer Function to Filter Equation

Let 

$$H(z) = \frac{(z+1)^2}{(z-1/2)(z+1/4)} = \frac{z^2(1 + z^{-1})^2}{z^2(1-1/2 z^{-1}) (1+1/4 z^{-1})} = \frac{1 + 2 z^{-1} + z^{-2}}{ 1 - 1/4 z^{-1} - 1/8 z^{-2}}$$

Then $b_0 = 1$, $b_1 = 2$, $b_2 = 1$ and $a_0 = 1$, $a_1 = -1/4$, $a_2 = -1/8$ and we get the following equation:

$$y[n] - 1/4 \cdot y[n-1] - 1/8 \cdot y[n-2] = x[n] + 2 \cdot x[n-1] + x[n-2]$$

Thus the *filter* is defined by

$$y[n] = x[n] + 2 \cdot x[n-1] + x[n-2] + 1/4 \cdot y[n-1] + 1/8 \cdot y[n-2].$$

How do the positions of the poles and zeros shape the sound?
This question deserves its own section: [Poles and Zeros](sec-poles-zeros).
