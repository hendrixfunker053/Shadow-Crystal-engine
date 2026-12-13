Friday Night Funkin': Shadow Crystal Engine

Shadow Crystal Engine is my personal experimental fork of Psych Engine 1.0.4. I develop it as a way to learn more about Lua and Haxe, experiment with new mechanics, and add features that I find interesting.

This project is mainly for personal use, experimentation, and fun.

AI-Assisted Development

AI tools are part of my development workflow. I use them to help refine scripts, translate prototypes into Haxe, understand source code, and integrate new features.

My Development Workflow

1. I create a Lua script or prototype for a mechanic or feature.
2. I provide the script and explain what I want to achieve.
3. AI helps refine the implementation and translate the idea into Haxe when necessary.
4. I work on integrating the resulting code into the engine's source, such as States, classes, and other systems.
5. I compile, test, and fix problems during development.

This is not an automatic Lua-to-Haxe compiler. Each feature requires its own adjustments, testing, and integration.

A Personal Message

I know some people may dislike the use of AI in this project, and that's fine.

I'm simply making something I enjoy, learning along the way, and experimenting with ideas.

Main Features

Custom Mod Menus

A system focused on allowing mods to have their own menus and visual experiences.

Possible customization includes:

- Custom menu backgrounds.
- Different layouts and visual styles.
- Custom navigation.
- Buttons and interactions.
- Mod-specific menu experiences.

Camera Editor

A camera editing system focused on giving more control over how the camera behaves during gameplay.

The editor is intended to support:

- Camera zoom adjustments.
- Camera position changes.
- Zoom transitions.
- Position transitions.
- Different camera movements and effects.
- Player and opponent camera configuration.
- Live previews.
- Separate player and opponent preview windows.

The goal is to make camera adjustments easier to visualize and configure while working on charts and gameplay.

Chart Editor

The engine includes Psych Engine's chart editor as its foundation, with additional experimentation and improvements to its workflow.

Areas of focus include:

- Chart editing and navigation.
- Integration with camera editing.
- Separate player and opponent previews.
- Improved interaction and usability.
- Mobile-friendly controls.

Mobile Support

Mobile compatibility is an important development goal.

I'm working toward:

- Android support, particularly ARM64.
- Touch-friendly controls.
- Adjustable hitboxes.
- Menus adapted to smaller screens.
- More accessible editor interactions.
- Android builds through GitHub Actions.

iOS support may be considered where the development environment allows it.

Programming and Development

Lua

I use Lua mainly for:

- Prototyping gameplay mechanics.
- Creating gameplay events.
- Character behavior.
- Camera experiments.
- HUD modifications.
- Testing ideas before integrating them into the source.

Haxe

I use Haxe for native engine development, including:

- States and classes.
- Custom menus.
- Editor systems.
- Gameplay modifications.
- Source-level features.
- Custom interfaces and functionality.

Development Environment

Component| Version / Target
Base Engine| Psych Engine 1.0.4
Haxe| 4.3.7
Java| 17
Android SDK| 35
Android NDK| 29
Android Architecture| ARM64
Build System| GitHub Actions

These versions may change as development progresses.

Building

For compilation requirements and build instructions, see:

"Build Instructions" (docs/BUILDING.md)

Project Structure

The project structure may vary depending on the branch and development stage.

Shadow-Crystal-engine/
├── Assets/
├── Mods/
├── source/
│   └── Engine source code
├── docs/
│   ├── img/
│   └── BUILDING.md
├── Project.xml
└── README.md

Project Philosophy

I want Shadow Crystal Engine to be a space where I can:

- Experiment with new ideas.
- Learn and improve my Lua and Haxe programming skills.
- Customize existing engine systems.
- Explore new editor workflows.
- Improve mobile accessibility.
- Have fun developing something of my own.

Credits and Acknowledgements

Friday Night Funkin'

- ninjamuffin99
- PhantomArcade
- evilsk8r
- Kawai Sprite

Psych Engine 1.0.4

- Shadow Mario
- Riveren
- Crowplexus
- EliteMasterEric
- SqirraRNG
- Keoiki
- MAJigsaw77
- KadeDev
- All other Psych Engine contributors.

Shadow Crystal Engine

Hendrixfunker053 — Creator and developer.

I handle the project's direction, Lua prototyping, source modifications, and integration of new functionality, with assistance from AI development tools.

Disclaimer

Friday Night Funkin' and Psych Engine belong to their respective creators and contributors.

Shadow Crystal Engine is an unofficial fan-made project. It is not affiliated with or endorsed by the original Friday Night Funkin' developers.

This project is developed for educational, experimental, and entertainment purposes.

---

Made with Lua, Haxe and AI assistance.

Shadow Crystal Engine — My personal FNF engine project.
