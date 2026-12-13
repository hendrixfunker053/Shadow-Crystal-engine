Friday Night Funkin': Shadow Crystal Engine

Shadow Crystal Engine is a personal and experimental Friday Night Funkin' engine based on Psych Engine 1.0.4.

My goal is to experiment with engine development, create custom gameplay systems, improve mobile compatibility and explore new possibilities for mod customization.

Shadow Crystal is a passion project made for fun and learning.

---

Important Notice — AI-Assisted Development

Shadow Crystal is developed using a technique commonly known as Vibecoding.

My development process involves writing an initial mechanic or system in Lua and then providing it to an AI to refine, convert and integrate its functionality into the engine's Haxe source code.

My development workflow

1. Lua Prototyping: I write the initial Lua script containing the functionality I want.
2. AI Assistance: I provide the script to an AI to analyze and improve it.
3. Haxe Conversion: The AI helps translate the Lua logic into native Haxe code.
4. Source Integration: I integrate the resulting code into the engine's States, classes or other source files.
5. Testing: I compile and test the implementation, fixing problems when necessary.

This workflow allows me to experiment with engine functionality and bring my ideas to life.

Important limitations

- AI-generated code may contain errors.
- Some implementations require manual corrections.
- Not every Lua function has a direct Haxe equivalent.
- Some features may be experimental or incomplete.

Shadow Crystal is a personal engine made for fun, not a general-purpose modding engine or a professional replacement for other engines.

A Personal Message

I know some people may dislike the use of AI in this project, and that's fine.

I'm not trying to revolutionize FNF modding or create the next big engine. I'm just making something I enjoy, with the help of AI.

---

Main Features

Custom Mod Menus

One of my main development goals is allowing mods to have their own custom menus.

Rather than relying exclusively on the engine's default interfaces, I want mods to have more freedom to customize the player's experience.

The system aims to support:

- Custom main menus.
- Mod-specific navigation.
- Custom backgrounds and animations.
- Individual menu layouts.
- Custom buttons and interactions.
- Different visual styles for each mod.

My objective is to make mods feel more independent and personalized.

Camera Editor

I'm developing a dedicated Camera Editor to make camera positioning and movement easier to configure.

Its intended functionality includes:

- Camera position adjustments.
- Player and opponent camera configuration.
- Live previews.
- Separate player and opponent preview windows.
- Improved editing workflow.
- Integration with chart editing.

The goal is to make camera editing easier without constantly modifying source code manually.

Chart Editor

Shadow Crystal also maintains and experiments with Psych Engine's Chart Editor.

My development focus includes:

- Better editing workflows.
- Camera editing integration.
- Improved navigation.
- Mobile-friendly interaction.
- Separate player and opponent previews.

---

Mobile Support

Android is one of my main development priorities.

I want Shadow Crystal to provide a comfortable experience on mobile devices rather than simply adapting a desktop interface.

Development goals include:

- Touch-friendly menus.
- Customizable on-screen controls.
- Adjustable hitboxes.
- Mobile gameplay support.
- Improved editor navigation.
- Screen-size adaptation.
- Android build automation.

iOS support is also considered where the development environment allows it.

Mobile Development

The project targets Android ARM64 and uses GitHub Actions for automated development builds.

Build availability and supported functionality depend on the current repository configuration.

---

Programming and Development

Shadow Crystal is also an opportunity for me to learn and experiment with programming.

My main programming languages are Lua and Haxe.

Lua

I use Lua for prototyping and scripting functionality such as:

- Gameplay mechanics.
- Custom events.
- Character behavior.
- Camera effects.
- HUD modifications.
- Custom interactions.

Haxe

I use Haxe for native engine development, including:

- States.
- Menus.
- Editor systems.
- Gameplay functionality.
- Engine modifications.
- Custom interfaces.
- Native implementations of Lua prototypes.

AI-Assisted Lua-to-Haxe Workflow

I use Lua as a starting point for new functionality.

I first write the intended behavior in Lua, then provide the script to an AI to help refine and translate it into Haxe.

The resulting code is adapted and integrated into the engine's source.

This is a manual, AI-assisted development workflow, not an automatic Lua-to-Haxe compiler.

---

Development Environment

Component| Version / Target
Base Engine| Psych Engine 1.0.4
Haxe| 4.3.7
Java| 17
Android SDK| 35
Android NDK| 29
Primary mobile target| Android ARM64
Build automation| GitHub Actions

Versions and requirements may change during development.

---

Building

For dependencies, compilation requirements and build instructions, refer to:

"Build Instructions" (docs/BUILDING.md)

The project uses automated GitHub Actions workflows for development builds.

---

Project Structure

Shadow-Crystal-engine/
│
├── Assets/
├── Mods/
│
├── source/
│   └── Engine source code
│
├── docs/
│   ├── img/
│   └── BUILDING.md
│
├── Project.xml
└── README.md

The directory structure may vary depending on the development branch.

---

Project Philosophy

I develop Shadow Crystal around five main ideas:

1. Experimentation: Explore new ways to develop an FNF engine.
2. Learning: Improve my Lua and Haxe programming skills.
3. Customization: Give mods more freedom over their presentation and interfaces.
4. Accessibility: Improve the experience on mobile devices.
5. Fun: Enjoy creating something of my own.

Shadow Crystal is not intended to compete with professional engines or become a universal development framework.

It's simply a personal project that grows through experimentation.

---

Credits and Acknowledgements

Original Friday Night Funkin'

- ninjamuffin99 — Original programmer and creator.
- PhantomArcade — Original artist and animator.
- evilsk8r — Original artist.
- Kawai Sprite — Original composer.

Psych Engine

Shadow Crystal is based on Psych Engine 1.0.4.

Original contributors include:

- Shadow Mario — Main programmer and head of Psych Engine.
- Riveren — Main artist and animator.
- Crowplexus — HScript Iris, Input System and other contributions.
- EliteMasterEric — Runtime shaders and other contributions.
- SqirraRNG — Crash handler and Chart Editor waveform code.
- Keoiki — Note splash animations and Latin alphabet.
- MAJigsaw77 — Video loader library.
- KadeDev — Chart Editor improvements.
- All other Psych Engine contributors.

Shadow Crystal

Hendrixfunker053 — Creator and developer.

I handle the project's direction, Lua prototyping, source modifications and integration of new functionality, with assistance from AI development tools.

---

Disclaimer

Friday Night Funkin' and Psych Engine belong to their respective creators and contributors.

Shadow Crystal is an unofficial fan-made project. It is not affiliated with, endorsed by or officially supported by the original Friday Night Funkin' developers.

This project is provided for educational, experimental and entertainment purposes.

Made with Lua, Haxe and AI assistance.

Shadow Crystal Engine — My personal FNF engine project.
