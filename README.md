# Calendar Recurrence Puzzle

Practice finding the nth weekday of a month by playing repeatable Gregorian calendar puzzles and checking your answers.

![Sample run from Calendar Recurrence Puzzle](docs/demo.webp)

## Run

Install PowerShell 7 or newer. Run these commands from the repository root.

```sh
pwsh -NoProfile -File app.ps1 sample.json
```

Replace `sample.json` with a JSON file following the same structure. The app prints a JSON report to standard output.

Choose a Gregorian year from 1 to 9999, month from 1 to 12, weekday name in English, and an occurrence from 1 to 5 or the string `"last"`. Omit answer to see the puzzle without a solution. To check a guess, provide a date as yyyy-MM-dd, or use none when that occurrence does not exist.

## Verify

Run `python check.py` with Python 3.11 or newer after the build step when applicable. The check verifies the bundled scenario and confirms that an invalid input returns an error.
