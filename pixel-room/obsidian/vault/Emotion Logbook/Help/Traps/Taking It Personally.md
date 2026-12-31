---
number: 8
sounds_like: "That was aimed at me"
picture: "[[trap all about me.svg]]"
cssclasses:
  - emotion-logbook
  - logbook-guide
---
![[trap all about me.svg|260]]

> [!short] That was aimed at me

Something has nothing to do with you, but it lands on you anyway.

## 👀 How to notice it

- Neutral comments sting
- You look for a target in what people say

## 💬 Examples

- They're laughing over there. It must be about me.
- The shopkeeper looked grumpy. What did I do?

## 🌈 Turn it around

> [!feel-angry] The trap says
> The shopkeeper is grumpy because of me.

> [!feel-scared] A fairer thought
> I only bought milk. Maybe their feet hurt.

> [!ask] Ask yourself
> What if this is not about anyone?

**Try this:** List every other thing that comment or mood could be about.

*Psychology name: Personalization.*

## 📎 My entries with this trap

```base
filters:
  and:
    - file.inFolder("Emotion Logbook/Entries")
    - file.hasLink(this.file)
views:
  - type: list
    name: Entries
    order:
      - file.name
```
