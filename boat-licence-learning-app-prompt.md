# Project: iOS Boat Licence Learning App

Act as an experienced iOS developer and UI/UX designer. I want you to build a functional, modern iOS learning app for preparing for a boat driving licence exam.

The app should have a beautiful nautical/sea-themed design and focus on making learning questions easy, intuitive, and motivating.

Build the app using **Swift and SwiftUI**, following modern iOS development best practices.

---

# 1. General Concept

The app is a multiple-choice learning application.

- Each question has exactly 4 possible answers.
- Only 1 answer is correct.
- Users select one answer.
- The app immediately indicates whether the answer was correct or incorrect.
- Questions can optionally contain images.
- All questions and answers should be stored separately from the app's UI and logic in a simple JSON database.

**Important:** I will provide the actual question database later. For now, implement the app with sample questions and make sure the entire application works correctly with them.

The database structure must be easy to understand and modify so that I can later import my complete question catalogue without changing the app's core logic.

# 2. Learning System – Five Question Bins

The most important feature is a learning system that automatically categorizes questions into five different bins based on the user's answers.

Every question must belong to exactly one bin at any given time.

The five bins are:

1. **Not Answered**
   - Questions the user has never answered.
   - New questions automatically start here.

2. **Wrong Answered**
   - Questions the user has answered incorrectly.
   - If a user answers a question incorrectly, it immediately moves into this bin.
   - Even if the question was previously answered correctly, a wrong answer moves it back into this bin.

3. **1x Correct**
   - Questions answered correctly exactly once consecutively.

4. **2x Correct**
   - Questions answered correctly twice consecutively.

5. **3x Correct (Mastered)**
   - Questions answered correctly three times consecutively.
   - These questions can be considered mastered.

## Progression Logic

Implement the following exact progression:

| Current Bin | Answer | New Bin |
|---|---|---|
| Not Answered | Correct | 1x Correct |
| Wrong Answered | Correct | 1x Correct |
| 1x Correct | Correct | 2x Correct |
| 2x Correct | Correct | 3x Correct |
| 3x Correct | Correct | 3x Correct |
| Any Bin | Wrong | Wrong Answered |

Important rules:

- Every incorrect answer resets the consecutive correct answer counter to zero.
- Every correct answer increases the consecutive correct answer counter by one, up to a maximum of three.
- Questions in 3x Correct remain mastered until answered incorrectly.
- The latest consecutive answer history determines the current bin.
- The five bins represent the current learning status, not the total number of times a question has been answered.

Example:

A question is answered correctly 15 times but incorrectly on its latest attempt. It must belong to Wrong Answered, not 3x Correct.

# 3. Home Screen & Statistics

Create an attractive home screen with a nautical design.

The home screen should display:

- Total number of questions.
- Number of questions answered.
- Overall learning progress.
- Overall success rate.
- Number of mastered questions.
- A visual representation of the five learning bins.

Each of the five bins should be displayed as a separate, clickable card.

Each card should show:

- Bin name.
- Number of questions currently in the bin.
- A visual indicator of progress.

When clicking on a bin, the user should be able to practice all questions currently assigned to that bin.

For example, clicking on "Wrong Answered" starts a learning session containing only incorrectly answered questions.

Statistics should update automatically whenever the user answers a question.

# 4. Learning Modes

Implement the following learning modes:

## Mode 1: Questions by Topic

- Display all available topics.
- Each topic contains its associated questions.
- Allow the user to browse and search questions.
- Every question should have a unique question number.
- Users should be able to search by question number or question text.
- Users can select a specific question and start practicing it.
- Show how many questions each topic contains.

## Mode 2: 1 to End

- Display every question in its original database order.
- Start with question 1.
- Continue sequentially until the last question.
- After answering, the user can proceed to the next question.
- Display the current question number and total number of questions (e.g. 12 / 350).

## Mode 3: Random

- Shuffle all available questions.
- Present them in a random order.
- Avoid repeating questions within the same session until all questions have been shown.
- Allow the user to start a new random session at any time.

## Mode 4: Practice by Bin

Allow users to practice questions from any of the five bins.

For example:

- Practice all unanswered questions.
- Practice all incorrectly answered questions.
- Practice questions answered correctly once.
- Practice questions answered correctly twice.
- Practice mastered questions.

Questions should be presented in a randomized order within the selected bin.

If a bin is empty, display a friendly message instead of starting an empty session.

# 5. Question Screen / Learning Experience

The question screen should be clean, intuitive, and easy to use.

Each question should display:

- Question number.
- Topic/category.
- Question text.
- Optional question image.
- Four selectable answer options.
- A clear indication of the selected answer.
- A button to proceed to the next question.

## Answer Feedback

When the user selects an answer:

- Immediately indicate whether it is correct or incorrect.
- Highlight the correct answer in green.
- If the selected answer is wrong, highlight it in red.
- Display a short explanation if one is available in the database.
- Update the question's learning bin automatically.
- Prevent users from accidentally answering the same question multiple times within one question session.

The user should be able to proceed to the next question after answering.

Also include:

- A progress indicator.
- A back button.
- An option to exit the current learning session.

# 6. Image Support

Some questions will contain images, for example nautical signs, navigation diagrams, boat illustrations, or maritime situations.

The app must support optional images for individual questions.

Requirements:

- Images should be displayed directly within the question screen.
- Support common image formats such as PNG and JPEG.
- Images should scale correctly on different iPhone screen sizes.
- Questions without images should automatically use the available space efficiently.
- Images should be referenced through filenames or relative paths in the JSON database.

I will provide the actual images later.

# 7. Design – Nautical / Sea Theme

The entire app should have a consistent maritime design.

Visual inspiration:

- Deep navy blue.
- Ocean blue.
- Turquoise.
- White.
- Subtle sand/beige accents.

Design elements:

- Subtle wave patterns.
- Nautical icons.
- Maritime-inspired illustrations.
- Clean cards with rounded corners.
- Smooth animations and transitions.
- Modern typography.
- Clear visual hierarchy.

The design should feel like a polished educational app, not a children's game.

Use a professional, minimalist aesthetic inspired by modern sailing and navigation apps.

The app should support both light and dark mode if reasonably possible.

# 8. Data Structure / Database

Use JSON as the preferred initial data format.

The database should be completely independent of the UI.

Create a flexible structure that supports:

- Unique question ID.
- Question number.
- Topic/category.
- Question text.
- Four answer options.
- Correct answer.
- Optional explanation.
- Optional image filename.

Example structure:

{
  "questions": [
    {
      "id": "q001",
      "number": 1,
      "topic": "Navigation",
      "question": "What does a red lateral buoy indicate?",
      "answers": [
        "Option A",
        "Option B",
        "Option C",
        "Option D"
      ],
      "correctAnswer": 0,
      "explanation": "Example explanation.",
      "image": null
    }
  ]
}

The `correctAnswer` field should use zero-based indexing (0–3).

Create a sample database with approximately 10–15 questions across different topics to demonstrate all functionality.

Make it easy to replace the sample database with my actual question database later.

# 9. Technical Requirements

- Native iOS application.
- Swift.
- SwiftUI.
- Clean and modular architecture.
- Persistent local storage for learning progress.
- JSON-based question database.
- No backend or user account required.
- The app should work completely offline.
- Support different iPhone screen sizes.
- Handle missing images and incomplete optional fields gracefully.

Separate the application into logical components, such as:

- Question model.
- Question database manager.
- Learning progress manager.
- Statistics manager.
- Learning session manager.
- Home screen.
- Topic selection screen.
- Question screen.
- Statistics screen.
- Reusable UI components.

Avoid unnecessary complexity. The goal is a reliable, maintainable application that can easily be extended later.

# 10. Additional Features

If feasible, also implement:

- A reset-progress function with a confirmation dialog.
- A question bookmark/favorites feature.
- A session summary after completing a learning session.
- A small animation when a question moves into the mastered bin.
- A detailed statistics screen showing progress by topic.
- The ability to resume an interrupted learning session.

These features should not compromise the core learning functionality.

# 11. Development Process – Important!

I want you to actually build the application, not just describe how it could be built.

Please follow these steps:

## Step 1 – Project Structure

- Set up the complete SwiftUI project.
- Define the data models.
- Create the sample JSON database.
- Implement persistent learning progress.

## Step 2 – Core Functionality

- Implement the five-bin learning system.
- Implement all four learning modes.
- Implement answer validation and feedback.
- Implement question image support.

## Step 3 – UI

- Build the nautical-themed home screen.
- Build the question screens.
- Build topic selection and search.
- Build the statistics and bin screens.

## Step 4 – Testing

- Test all five bin transitions.
- Test persistent storage.
- Test all learning modes.
- Test questions with and without images.
- Test empty bins and missing optional data.

## Step 5 – Final Result

- Make sure the project builds successfully.
- Fix any compiler errors.
- Ensure all screens and features work together.

### Important Instructions for Working with Me

- Do not just give me code snippets or pseudocode.
- Create the actual project files and implement the application.
- Work incrementally and explain what you are implementing.
- If you have access to a development environment, build and test the app.
- If something is unclear, make reasonable design decisions and continue.
- Prioritize a fully working core application over unnecessary additional features.
- Do not overcomplicate the architecture.

# 12. Advanced Learning Progression System

Implement a learning progression system based on consecutive correct answers.

The goal is to ensure that a question is not considered mastered after just one correct answer. Users must answer each question correctly three times in a row to move it into the mastered category.

## Persistent Learning Progress

Save the progression of every individual question.

Progress must survive closing and reopening the app.

Store the following information for each question:

- Number of consecutive correct answers.
- Total number of attempts.
- Total number of correct answers.
- Total number of incorrect answers.
- Date of the last attempt.
- Current learning bin.

## Learning Modes and Bin Integration

All five bins must be directly accessible from the home screen.

When selecting a bin, the app should start a learning session containing exclusively questions from that bin.

The session should work as follows:

1. Questions from the selected bin are presented in random order.
2. After answering, the question's bin is updated immediately.
3. The next question is presented.
4. Questions should not appear twice within the same session.
5. If a question changes bins during a session, it should not automatically appear again in that session.

## Special Behaviour for Mastered Questions

Questions in the 3x Correct bin should remain mastered when starting new learning sessions.

They should not automatically return to the unanswered category or lose their progress.

However, if the user answers a mastered question incorrectly during revision, it must immediately move back to Wrong Answered.

## Statistics

Display the following statistics:

- Total questions.
- Questions never answered.
- Questions currently in Wrong Answered.
- Questions answered correctly once.
- Questions answered correctly twice.
- Mastered questions.
- Total attempts.
- Overall accuracy percentage.

Statistics must update automatically after every answer.

## Final Goal

I want a fully functional, visually polished iOS boat licence learning app where I can:

- Import my own question database later.
- Practice questions in different modes.
- Track my progress through the five learning bins.
- See detailed learning statistics.
- Practice difficult questions more frequently.
- Gradually master every question by answering it correctly three times consecutively.

Start by creating the project and implementing the core functionality.
