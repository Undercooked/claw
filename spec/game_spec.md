# Game specification

This document describes what the game is and what it does, from the player's point of view: the world, the game mechanics, and anything else players see or experience directly. Someone given only this document, and no code, should be able to recreate the game.

How the game is built, hosted and delivered is described separately, in the [technical specification](technical_spec.md).

## About this document

- **Written by the players, for the players.** Every requirement here comes from a player idea or request that has been accepted. Requirements may be reworded for clarity, but nothing may be added and the meaning may not be changed.
- **What it is not.** This is not a technical specification. It does not say how features are built, and it does not cover edge cases. Technical requirements go in the [technical specification](technical_spec.md). Anything the spec leaves open may be implemented in any reasonable way.
- **Adding detail.** If players want something pinned down more precisely, they propose and vote on it like any other request. Once accepted, it is added here.

### Requirement status

Each requirement has an ID (for example `R-001`) and appears in one of two sections:

- **Implemented:** the requirement is in the game.
- **Accepted, not yet implemented:** the requirement has been accepted by the players but is not in the game yet.

When a requirement is implemented, it moves from the second section to the first, keeping its ID and wording. IDs are never reused.

## Implemented

### Presentation

- **R-001:** The game is 3D.
- **R-002:** The game uses an isometric angle.
- **R-003:** The camera is always centred on the player's character.

### Character and controls

- **R-004:** The player controls a single character.
- **R-005:** The player right-clicks to tell their character where to move to.

### Game start

- **R-006:** When the game launches, the player is taken straight into the game world.

### Feedback

- **R-007:** Inside the world there is an area that the player's character can move into. Moving into it opens the feedback overlay.
- **R-008:** The feedback overlay consists of a text box, a Submit button and a Cancel button.
- **R-009:** Clicking the Cancel button or pressing Esc closes the feedback overlay.
- **R-010:** Clicking the Submit button saves the entered text as a `.txt` file in a player feedback folder on the local machine.
- **R-011:** The Submit button cannot be clicked if no text has been entered.

### Multiplayer

- **R-012:** The game has multiplayer.
- **R-013:** Players can play together over the internet, not only on the same local network.
- **R-014:** The shared game world is hosted online, so it keeps existing when any player leaves, including the first player who joined it.
- **R-015:** Until the game has connected to the other players, a loading indicator is shown and the game can't be played. If it can't connect, the player is told so and can try again.

## Accepted, not yet implemented

None at the moment.
