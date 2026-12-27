# Screenshots

Every image here shows the app as built on 2026-12-26, from the same source that the tests ran against.

There are two kinds of image.

## `window/`: captures of the real window

These nine are screen captures of the real app window, taken with `screencapture -l <window id>` while the app's own self-test drove it through a blind test, a Limit test, the Logbook and a window resize. Nothing is drawn in afterwards. They are in dark mode at 1x because the Mac was in dark mode and the window sat on a 1x display. The title bar buttons are grey in most of them because the screen was locked and the window was not the key window.

| File | What it shows |
|------|---------------|
| `window/01-bench-first-launch.png` | The Bench as a first launch shows it, with its one-line introduction. |
| `window/02-test-x-playing.png` | A round of the blind test while X plays. |
| `window/03-end-test-prompt.png` | The question asked after Esc. |
| `window/04-reveal-in-motion.png` | The reveal partway through, as the exposures arrive. |
| `window/05-result-can-tell.png` | "You can tell." |
| `window/06-result-guessing.png` | "You were guessing." opened later from the Logbook. |
| `window/07-limit-test.png` | A round of the Limit test. |
| `window/08-logbook.png` | The Logbook with two entries. |
| `window/09-smallest-window.png` | The Bench after the window was shrunk to 860 points wide. |

The answers in these runs were given by the self-test, not by a person, so the verdicts shown say nothing about anyone's eyes.

## Top level: the app's snapshot mode

Images 01 to 12 come from the app's snapshot mode. Launching the binary with `-TellSnapshot <folder>` makes the app draw its real screens, with sample specs and sample results, into PNG files at 2x and then quit. The views, the layout code, the fonts and the numbers are the ones the running app uses. The strip with three buttons at the top is a drawing that the snapshot mode adds, so that the picture has the proportions of the real window. It is not a capture of a real title bar. Nothing was retouched afterwards.

The snapshot mode covers light mode, 2x and states that are slow to reach by hand, such as a finished Limit test.

| File | What it shows |
|------|---------------|
| `icon.png` | The app icon at 1024 px. |
| `01-bench.png` | The Bench with two springs 50 ms apart. |
| `02-test.png` | Round 5 of a blind test. |
| `03-result.png` | "You can tell." with the exposures plate. |
| `04-result-guessing-dark.png` | "You were guessing." in dark mode. |
| `05-limit-test.png` | A round of the Limit test. |
| `06-limit-result.png` | A Limit result with its staircase. |
| `07-logbook.png` | The Logbook with one row selected. |
| `08-card.png` | A card as File > Save Card writes it. |
| `09-bench-dark.png` | The Bench in dark mode. |
| `10-smallest-window.png` | A result at the smallest window, 860 by 640 points. |
| `11-help.png` | The whole Help page. |
| `12-settings.png` | Settings. |

To make them again:

```bash
dd/Build/Products/Debug/Tell.app/Contents/MacOS/Tell -TellSnapshot "$PWD/scratch/shots" -TellDataDirectory "$PWD/scratch/shotsdata"
```
