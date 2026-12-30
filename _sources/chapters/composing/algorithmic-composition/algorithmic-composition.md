(sec-algorithmic-composition)=
# Algorithmic Composition

>Art, and above all, music has a fundamental function, which is to catalyze the sublimation that it can bring about through all means of expression. It must aim through fixations which are landmarks to draw towards a total exaltation in which the individual mingles, losing his consciousness in a truth immediate, rare, enormous, and perfect. If a work of art succeeds in this undertaking even for a single moment, it attains its goal. This tremendous truth is not made of objects, emotions, or sensations; it is beyond these, as Beethoven's Seventh Symphony is beyond music. This is why art can lead to realms that religion still occupies for some people. -- Iannis Xenakis

This is a strong demand, and it might seem strange that it comes from a composer who worked with probability distributions, Markov chains, and computers.
But for Xenakis, there was no contradiction.
Mathematics was not the goal of his music but a means to reach sounds and forms he could not have reached otherwise.
I would like you to read this chapter in the same spirit.

*Algorithmic composition* means that we do not write down each note.
Instead, we define a process, i.e., an [algorithm](sec-algorithms), that generates the notes for us.
We step back from the single event and compose the rules from which the events emerge.
As a result, we no longer get one piece but a whole space of possible pieces, and each execution of the algorithm shows us one point in it.
In doing so, we give up some control.
What we get in return is the possibility of being surprised by our own work.

## Five Approaches

There are countless ways to generate music by algorithms.
In this chapter, we look at five of them:

1. [Dice Music](1-dice-music.md): we roll dice to choose from phrases that have been prepared beforehand, a popular game in the 18th century.
2. [Markov Chain Music](2-markov-chains.md): the next event depends on the current one. We define the probabilities by hand or learn them from an existing piece.
3. [Fractal Music](3-fractals.md): a single principle shapes the notes, the phrases, and the whole piece.
4. [Evolutionary Music](4-evolution.md): a population of melodies competes, reproduces, and mutates. The fittest survive.
5. [Machine Learning](5-machine-learning.md): a small neural network learns from Bach's chorales to predict the next note.

I recommend reading them in this order because each section starts from a question the previous ones leave open.
Dice have no memory, so we introduce Markov chains.
Markov chains do not know anything about the large form, so we turn to fractals.
None of these methods can judge its own results, so we let melodies evolve.
And since it is hard to write down what makes a melody good, we finally try to learn it from examples.

## Who Decides?

There is one question that accompanies us through the entire chapter: if an algorithm generates the music, what is left for us to do?
Each method gives a different answer:

| Method             | What the algorithm does            | What we decide                              |
| ------------------ | ---------------------------------- | ------------------------------------------- |
| Dice               | selects at random                  | the phrases and the harmony                 |
| Markov chains      | follows transition probabilities   | the transitions or the piece to learn from  |
| Fractals           | applies a rule on several levels   | the motif, the rule, and the voices         |
| Evolution          | varies and selects                 | what counts as good                         |
| Machine learning   | imitates patterns in the data      | the data and how we represent it            |

The decisions never disappear.
They only move to another place, and with them, our role changes: from the author of the notes to the author of rules, a judge, or a curator.
Therefore, do not ask which method is the best.
Ask which decisions you **want** to make yourself and which ones you are willing to give away.

## Before You Start

You should be familiar with [arrays](sec-array), [functions](sec-functions), and [patterns](sec-playing-pattern).
Some basic knowledge of [music theory](sec-music-theory), especially of scales and [chords](sec-chords), is helpful too.
For the section on machine learning, we leave SuperCollider for a while and use Python.

Do not take the examples as finished pieces.
They are small on purpose, and most of them depend on chance, so your results will sound different from my recordings.
Change the numbers, break the rules, and combine the methods.
For example, let a Markov chain choose the harmony for a fractal melody, or let evolution search for the motif.
An algorithm can generate thousands of melodies in a second.
To recognize the one that leads to the moment Xenakis writes about is still up to us.
