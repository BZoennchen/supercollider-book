(sec-fourier-transform)=
# Fourier Transform

The *Fourier transform* is an extension or generalization of the *Fourier series*.
Instead of a finite period, we deal with an infinite period $T$.
Using this trick, we can represent aperiodic functions as well.
Similar to the concept of the *Fourier series* we are looking in two directions:

1. **Fourier transform**: going from the time domain $y: \mathbb{R} \rightarrow \mathbb{C}$ to the frequency domain $Y: \mathbb{R} \rightarrow \mathbb{C}$
1. **Inverse Fourier transform**: going from the frequency domain $Y: \mathbb{R} \rightarrow \mathbb{C}$ to the time domain $y: \mathbb{R} \rightarrow \mathbb{C}$.

*Fourier series* are limited to *periodic functions*.
The sustained part of many musical tones is nearly periodic, but what about a drum hit, a consonant, or a tone that fades away?
Well, the *Fourier series* is used to represent a *periodic function* by a discrete sum of *complex exponentials*, while the *Fourier transform* is then used to represent a **general, non-periodic function** by a *continuous superposition* or *integral of complex exponentials*.

The *Fourier transform* can be thought of as the *Fourier series* of a function with a period that approaches infinity.
We switch from a *discrete superposition* to a *continuous superposition*.
The *Fourier transform* can even deal with periodic functions, but then we need a mathematical trick: the spectrum of a periodic function consists of infinitely thin and infinitely high peaks, so-called [Dirac delta functions](sec-impulse-response), at the frequencies of the Fourier series.

````{admonition} Fourier Transform (FT)
:name: def-fourier-transform-exp
:class: definition

The *Fourier transform (FT)* of a complex-valued *(Lebesgue) integrable* function $y : \mathbb{R} \rightarrow \mathbb{C}$ is defined by

```{math}
:label: eq:fourier:transform:exp
\mathcal{F}\{y\} = Y(f) = \int\limits_{-\infty}^\infty y(t) e^{-i 2\pi f t} dt, \quad \forall f \in \mathbb{R}.
```

The transform of function $y(t)$ at frequency $f$ is given by the complex number $Y(f)$.
````

Let me give you an intuition of how this follows from the coefficients of the *[Fourier series](def-fourier-series-exp)*.
First remember, for a $T-$periodic function $y(t)$, the Fourier series is

$$y(t) = \sum\limits_{n=-\infty}^{\infty} c_n e^{i 2 \pi n t / T}$$

where the coefficients are 

$$c_n = \frac{1}{T} \int_T y(t) e^{-i 2 \pi n t / T} dt$$

So:

+ The spectrum consists of discrete frequencies at integer multiples of $1 / T$.
+ The spacing between frequencies is $1 / T$.

Consider now an infinite period, i.e., $T$ goes to infinity, that is, $T \rightarrow \infty$.
Then the fundamental frequency $1 / T = f_0$ becomes very small---it approaches zero.
Therefore, the harmonic frequencies $f_n = n f_0 = n / T$ get closer and closer together as $T$ approaches infinity.

How large are the coefficients?
Because of the factor $1/T$, they all shrink to zero if $T$ grows.
Therefore, we look at the coefficients without this factor.
For $f = n/T$ we define

$$Y_T(f) := Tc_n = \int_{-T/2}^{T/2} y(t) e^{-i 2 \pi f t} dt.$$

If $T$ goes to infinity, we integrate over the whole time axis and get exactly the definition of the Fourier transform:

$$\lim_{T \rightarrow \infty} Y_T(f) = \int_{-\infty}^{\infty} y(t) e^{-i 2 \pi f t} dt = Y(f).$$

Can we also get our signal back?
We insert $c_n = Y_T(f_n) \cdot \frac{1}{T}$ into the Fourier series.
The distance between two neighboring frequencies is $\Delta f = f_0 = 1/T$, so we can write

```{math}
:label: eq:transform:step1
\begin{split}
y(t) &= \lim_{T \rightarrow \infty} \sum\limits_{n=-\infty}^{\infty} c_n e^{i 2 \pi n t / T}\\
&= \lim_{T \rightarrow \infty} \sum\limits_{n=-\infty}^{\infty} Y_T(f_n) e^{i 2 \pi f_n t} \Delta f\\
&= \int_{-\infty}^\infty Y(f) e^{i 2 \pi f t} df.
\end{split}
```

The second line is a sum of thin rectangles of width $\Delta f$.
If $\Delta f$ approaches zero, the sum becomes an integral.
This is no rigorous proof, but it shows where the two formulas come from.

There is also a direct connection between the two spectra.
If we take a signal that is zero outside of an interval of length $T$ and repeat it with period $T$, the coefficients of the [Fourier series](def-fourier-series-exp) of the repeated signal are samples of the Fourier transform of the original signal:

$$c_n = \frac{1}{T} Y\left(\frac{n}{T}\right).$$

Evaluating $Y(f) \in \mathbb{C}$ for all values of $f$ produces the **frequency-domain** function.
Similar to $Y(n)$ of the *Fourier series*, the complex number $Y(f)$ conveys information about **amplitude** and **phase** of the **frequency** $f$.
However, there is a difference: $Y(f)$ is a *density*.
Since the signal is made of infinitely many frequencies, a single frequency contributes (almost) nothing.
Only a range of frequencies has a measurable amplitude, similar to a wire that has a weight per meter while a single point of it weighs nothing.

What does the integral do?
Multiplying $y(t)$ by $e^{-i2\pi f t}$ subtracts $f$ from every frequency component of $y(t)$.
So the component that was at $f$ ends up at zero hertz, i.e., it stops rotating and adds up.
All the other components keep rotating and average out.
In section [Similarity of Periodic Functions](sec-similarity-of-functions), I tried to give an intuition for this phenomenon.

````{admonition} Inverse Fourier Transform (IFT)
:name: def-inverse-fourier-transform-exp
:class: definition

Under suitable conditions $y: \mathbb{R} \rightarrow \mathbb{C}$ can be represented as a recombination of *complex exponentials* of all possible frequencies, called *inverse Fourier transform (IFT)*:

```{math}
:label: eq:inverse:fourier:transform:exp
\mathcal{F}^{-1}\{Y\} = y(t) = \int\limits_{-\infty}^\infty Y(f) e^{i2\pi f t} df, \quad \forall t \in \mathbb{R}.
```

The inverse transform of function $Y(f)$ at time $t$ is given by the complex number $y(t)$.
````

The pair $(y, Y)$ are called *Fourier integral pair* or *Fourier transform pair* and we define $\mathcal{F}$ to be the Fourier transform operator with

$$\mathcal{F}\{y\} = Y, \quad \mathcal{F}^{-1}\{Y\} = y.$$

We are dealing with real-valued functions, but this is not a problem since $\mathbb{R} \subset \mathbb{C}$.
Real-valued functions are just a special case where $y(t) = \overline{y(t)}$ which implies

$$Y(-f) = \overline{Y(f)},$$

i.e., we do not have to remember or compute anything for negative frequencies.
The magnitudes for $f$ and $-f$ are equal, and the phases only differ in their sign.