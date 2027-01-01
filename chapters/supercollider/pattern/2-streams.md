(sec-stream)=
# Streams

A [Stream](https://doc.sccode.org/Classes/Stream.html) is a series of elements that you can obtain one after another in a *lazy* fashion.
It is very similar to an [Array](https://doc.sccode.org/Classes/Array.html) with the difference that it is *lazy*.
*Laziness* means that instead of holding all values of the stream in memory (like an array does), values are generated on demand by a function.
Therefore, a stream can, in principle, offer infinitely many values, which is impossible for an array!
For example, we can define a function that gives us all integers.

```isc
~val = 0;
f = {~val = ~val + 1; ~val;};
f.();
```

If we evaluate the last line multiple times, we get 1, 2, 3, and so on.
``f`` represents an infinite stream of values.
We can use [FuncStream](https://doc.sccode.org/Classes/FuncStream.html) to create a [Stream](https://doc.sccode.org/Classes/Stream.html) of integers, i.e., an object that understands certain messages.
Then we can call ``next`` on the stream to get the next value.
If a (finite) stream runs out of values, it returns ``nil``.

```isc
(
~val = 0;
f = {~val = ~val + 1; ~val;};
x = FuncStream(f);
)
x.next(); // 1
x.next(); // 2
x.next(); // 3
```

In ``sclang`` everything is an [Object](https://doc.sccode.org/Classes/Object.html) and the class [Object](https://doc.sccode.org/Classes/Object.html) defines ``next`` to return the object itself.
Therefore, every object is a [Stream](https://doc.sccode.org/Classes/Stream.html) that streams itself.
Consequently, almost everything can be viewed as a stream.
A ``5`` is a stream returning ``5``.
Calling ``next`` on an array will return itself.

```isc
5.next();  // 5
"hello".next; // "hello"
[1,2,3,4].next; // [1,2,3,4]
SinOsc().next // SinOsc
```

```{admonition} Everything is a Stream
:name: remark-everything-streams
:class: remark
In Supercollider's ``sclang`` everything is a stream.
```

## Exercises

Try to answer each question before you run the code.

1. What do these two lines return? What do they return when you evaluate them again?

   ```isc
   7.next;
   (1..3).next;
   ```

2. Create a stream that rolls a die: each call of ``next`` returns a random number from 1 to 6.
3. Create a stream that returns the numbers 1, 2, 4, 8, 16, and so on.
4. Create a stream that counts down 3, 2, 1 and is over after that.
5. Evaluate this block, and then ``x.next`` twice and ``y.next`` once. Why does ``y`` not begin with 1? Repair it, so that both streams count on their own.

   ```isc
   (
   ~val = 0;
   f = {~val = ~val + 1; ~val;};
   x = FuncStream(f);
   y = FuncStream(f);
   )
   ```

````{admonition} Solutions
:class: dropdown
**1.** The first line returns ``7`` and the second one ``[ 1, 2, 3 ]``, each time again. Numbers and arrays return themselves. An array is *not* a stream of its elements.

**2.** ``6.rand`` is a number from 0 to 5, so we add 1.

```isc
x = FuncStream({6.rand + 1});
x.next;
```

**3.** We remember the next value, and return the current one.

```isc
(
~power = 1;
x = FuncStream({
    var current = ~power;
    ~power = ~power * 2;
    current;
});
)
x.next;   // 1
x.next;   // 2
x.next;   // 4
```

**4.** A stream is over when it returns ``nil``. An ``if`` without a second function does exactly this if its condition is false.

```isc
(
~count = 4;
x = FuncStream({
    ~count = ~count - 1;
    if(~count > 0, {~count});
});
)
x.next;   // 3
x.next;   // 2
x.next;   // 1
x.next;   // nil
```

**5.** ``y.next`` returns 3, because both streams change the same variable ``~val``. Each stream needs its own variable, and a [closure](sec-closures) gives it one:

```isc
(
~makeStream = {
    var val = 0;
    FuncStream({val = val + 1; val;});
};
x = ~makeStream.();
y = ~makeStream.();
)
x.next;   // 1
x.next;   // 2
y.next;   // 1
```

This problem is one reason why patterns exist, as you will see in the next section.
````
