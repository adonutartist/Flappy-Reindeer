# Flappy Reindeer

A small Flappy Bird style game where you play as a reindeer flying through a city. Avoid the buildings and try to beat your high score.

<img width="1684" height="955" alt="image" src="https://github.com/user-attachments/assets/5ded980a-bda1-4075-a051-f27545de00f0" />

## Live Demo

[Play Flappy Reindeer](https://nemo-someone.itch.io/flappy-reindeer)

## Controls

Spacebar or left click to flap.

Use the same controls to start or restart the game.

## Tech Stack

**Engine:** Godot 4  
**Language:** GDScript  
**Art:** Aseprite 
**Platform:** HTML

## How It Works

The reindeer uses a `CharacterBody2D` with gravity and flap movement. Buildings spawn from the right side of the screen and move towards the player.
There are six different building scenes, each with its own size and collision shape. The game randomly selects which building to spawn.
The score increases as you survive. Every few points, the game gets harder by increasing building speed and spawn frequency.
A high score is saved locally using Godot's `ConfigFile`. Snow particles and parallax backgrounds add movement to the scene.
When the player hits a building, the game ends with a randomly selected visual effect and its corresponding sound.
