Friday Night Funkin': Shadow Crystal Engine

"Shadow Crystal Engine" (docs/img/ShadowCrystalLogo.png)

Shadow Crystal Engine is a personal and experimental Friday Night Funkin' engine based on Psych Engine 1.0.4.

My goal with this project is to experiment with engine development, create custom gameplay systems, improve mobile compatibility and explore new possibilities for mod customization.

Shadow Crystal is a passion project that combines programming, experimentation and AI-assisted development.

---

Important Notice — AI-Assisted Development

Shadow Crystal is developed using a technique commonly known as Vibecoding.

My development workflow involves writing an initial mechanic or system in Lua and then providing it to an AI to analyze, refine, translate and integrate its functionality into the engine's Haxe source code.

My development workflow

1. Lua Prototyping: I write the initial Lua script containing the mechanic or functionality I want to implement.
2. AI Assistance: I provide the script to an AI, which analyzes the code and helps improve its implementation.
3. Haxe Conversion: The AI helps translate the Lua logic into native Haxe code.
4. Source Integration: I incorporate the resulting implementation into the engine's source files, States or classes.
5. Testing and Refinement: I compile and test the implementation, correcting problems when necessary.

This workflow allows me to experiment with engine-level functionality without having to manually write every implementation from scratch.

Important limitations

- AI-generated code may contain errors.
- Some implementations require manual corrections.
- Not every Lua function has a direct Haxe equivalent.
- Generated code is not guaranteed to be optimized.
- Some features may be experimental or incomplete.

Shadow Crystal is an engine I develop for fun, personal experimentation and learning. It is NOT intended to be a general-purpose modding engine or a professional replacement for established engines.

A Personal Message

I know that not everyone will agree with my decision to use AI during the development of Shadow Crystal. Some people may dislike it, criticize the project or even hate it because of that, and honestly, I understand that AI-assisted development is a controversial topic.

However, I want to make something clear: I'm not making Shadow Crystal to revolutionize FNF modding, replace other engines or become the next big thing in the community.

I'm simply making it because I enjoy experimenting, learning new things and creating something of my own.

I use AI because it helps me bring my ideas to life, especially when working with Haxe and modifying the engine's source code. That doesn't mean the project is perfect, nor am I trying to present it as some groundbreaking achievement.

At the end of the day, Shadow Crystal is just a personal project made for fun. It doesn't need to change the modding scene or impress everyone to be worth making.

You don't have to like how I develop it, but I hope you can respect that I'm simply having fun creating something I enjoy.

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

The goal is to make camera editing more accessible without constantly modifying source code manually.

Chart Editor

Shadow Crystal also maintains and experiments with Psych Engine's Chart Editor.

My development focus includes improving its usability and exploring additional editing functionality.

Some areas of interest include:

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

One of the most important parts of my development process is using Lua as a starting point for new functionality.

I first write the intended behavior in Lua, then give the script to an AI to help refine it and translate it into Haxe.

The resulting code is adapted and integrated into the engine's source.

This is a manual, AI-assisted development workflow, not an automatic universal Lua-to-Haxe compiler.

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

1. Experimentation: I want to explore new ways to develop an FNF engine.
2. Learning: I use the project to improve my Lua and Haxe programming skills.
3. Customization: I want to give mods more freedom over their presentation and interfaces.
4. Accessibility: I aim to improve the experience on mobile devices.
5. Fun: Most importantly, I want to enjoy creating something of my own.

Shadow Crystal is not intended to compete with professional engines or become a universal development framework.

It's a personal project that grows through experimentation.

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

Shadow Crystal Development

Hendrixfunker053 — Creator and developer.

I'm responsible for the project's direction, experimentation, Lua prototyping, source modifications and integration of new functionality, with assistance from AI development tools.

---

Disclaimer

Friday Night Funkin' and Psych Engine belong to their respective creators and contributors.

Shadow Crystal is an unofficial fan-made project. It is not affiliated with, endorsed by or officially supported by the original Friday Night Funkin' developers.

This project is provided for educational, experimental and entertainment purposes.

Made with Lua, Haxe, AI-assisted development and enthusiasm.

Shadow Crystal Engine — My personal FNF engine project.
