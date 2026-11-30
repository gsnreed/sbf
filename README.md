# Boat Licence – iOS Learning App

A native SwiftUI app for preparing for a boat driving licence exam. Multiple-choice questions
are sorted automatically into five learning bins; a question counts as mastered once it has
been answered correctly three times in a row.

The original project brief is in [`boat-licence-learning-app-prompt.md`](boat-licence-learning-app-prompt.md).

## Requirements

- Xcode 16 or newer (the project uses folder-synced groups)
- iOS 17.0+ (iPhone, portrait), light and dark mode
- No backend, no account, fully offline

## Getting started

1. Open `BoatLicence.xcodeproj` in Xcode.
2. Select the **BoatLicence** target → *Signing & Capabilities* and choose your team
   (and change the bundle identifier `com.example.BoatLicence` if you like).
3. Choose an iPhone simulator and press **⌘R** to run, **⌘U** to run the unit tests.

From the command line:

```bash
xcodebuild test -project BoatLicence.xcodeproj -scheme BoatLicence -destination 'platform=iOS Simulator,name=iPhone 16'
```

Every file inside `BoatLicence/` and `BoatLicenceTests/` is part of its target automatically —
just drop new files into the folders, no need to add them in Xcode.

## Replacing the question database

The questions live in **`BoatLicence/Resources/questions.json`**. Replace that file with your own
catalogue; nothing else needs to change.

```json
{
  "questions": [
    {
      "id": "q001",
      "number": 1,
      "topic": "Navigation",
      "question": "What does a red lateral buoy indicate?",
      "answers": ["Option A", "Option B", "Option C", "Option D"],
      "correctAnswer": 0,
      "explanation": "Optional explanation shown after answering.",
      "image": "lateral_marks.png"
    }
  ]
}
```

| Field | Required | Notes |
|---|---|---|
| `id` | yes | Unique and **stable**: learning progress is stored per `id`, so keep IDs unchanged when you edit questions. |
| `question` | yes | Question text. |
| `answers` | yes | Normally 4 answers. |
| `correctAnswer` | yes | Zero-based index (0–3). |
| `number` | no | Shown in the app and searchable. Defaults to the position in the file. |
| `topic` | no | Defaults to "General". Topics appear in the order they first occur. |
| `explanation` | no | `null`, `""` or a missing key all mean "no explanation". |
| `image` | no | File name of an image, see below. `null`, `""` or missing means no image. |

Broken entries (missing required fields, `correctAnswer` out of range, duplicate IDs) are
skipped rather than breaking the app; the Statistics screen shows how many were skipped.

### Images

Put PNG or JPEG files into **`BoatLicence/Resources/QuestionImages/`** and reference them by
file name in the `image` field (e.g. `"image": "north_cardinal.png"`). If a referenced image
is missing, the question still works and shows a small "Image not available" placeholder.
Tapping an image opens it full screen with pinch-to-zoom.

The three sample images and the app icon are simple placeholders generated for the demo.

## Learning system

| Current bin | Answer | New bin |
|---|---|---|
| Not Answered | Correct | 1x Correct |
| Wrong Answered | Correct | 1x Correct |
| 1x Correct | Correct | 2x Correct |
| 2x Correct | Correct | 3x Correct (mastered) |
| 3x Correct | Correct | 3x Correct |
| any | Wrong | Wrong Answered |

For every question the app stores the current streak, total attempts, total correct/incorrect
answers, the date of the last attempt and the current bin. Progress is saved as JSON in the
app's Application Support folder after every answer.

## Features

- **Home**: overall progress, answered count, success rate, mastered count, bin distribution
  and one tappable card per bin.
- **Learning modes**: by topic (with search by number or text), 1 to End, Random (no
  repeats within a session) and practice by bin (shuffled). Empty bins show a friendly message.
- **Question screen**: number, topic, current bin, optional image, four answers, instant
  green/red feedback, explanation, bin change, progress bar, back, skip and exit.
- **Extras**: bookmarks, session summary with "review mistakes", mastery animation,
  per-topic statistics, reset with confirmation, resume an interrupted session.

## Project structure

```
BoatLicence/
  App/            App entry point and root view (session presentation, empty-bin notice)
  Models/         Question, LearningBin, QuestionProgress, session models
  Services/       QuestionRepository (JSON loading), ProgressStore (persistence),
                  ProgressManager, LearningStatistics, LearningSession, AppModel
  Theme/          Colours, waves and reusable UI components
  Views/          Home, Topics (incl. search & bookmarks), Session, Statistics
  Resources/      questions.json, QuestionImages/, Assets.xcassets
BoatLicenceTests/ Unit tests for bins, persistence, loading, modes, sessions, statistics
```

The models and services have no UI dependencies, so the learning logic is fully unit tested.
