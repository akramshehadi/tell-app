# DECISIONS

Choices made without the owner present, newest last.

## D1. "Subsession for each phase" means subagents with fresh context

The brief asks for a subsession per phase and also says never to end the turn. Separate app sessions report back only after this session stops and waits, and they would need their own permission grants with nobody there to give them. Each phase therefore runs its heavy work in subagents that start with fresh context and report back into this session. The main session keeps the judgment calls (idea, design direction, acceptance) and verifies every result itself.

## D2. No dependency on Apple Intelligence

The on-device language model reports "Apple Intelligence is not enabled" on this Mac, and enabling it is a system setting the brief forbids touching. Any idea whose core needs FoundationModels could not be tested here, so the core must rest on frameworks that work today (Vision, NaturalLanguage, SoundAnalysis, Core ML, Accelerate, Metal).

## D3. Core experience must not need a permission prompt

Nobody can click Allow. Ideas whose core needs camera, microphone, screen recording, Accessibility or Full Disk Access cannot be tested end to end, so they lose to ideas that work on user-chosen files, the app's own windows, or unprivileged system signals.
