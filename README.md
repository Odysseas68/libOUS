# libOUS

*Discipline. Clarity. Adventure.*

libOUS is an independent library for reusable World of Warcraft windows, widgets, themes, and media. Version **0.0.1** targets Retail (Interface **120107**) and Forever (Interface **16001**). Midnight Gold is the default theme, and each consuming addon owns its layout and settings.

## Quick start

Load the library through its standalone TOC or embed `Libs/libOUS/libOUS.xml` before your addon code. The shared manifest registers `libOUS-1.0` with LibStub at revision 1.

```lua
local lib = LibStub("libOUS-1.0")
local UI = lib:CreateContext("MyAddon", { theme = "MidnightGold" })
local window = UI:CreateWindow({ title = "My Addon", width = 640, height = 420 })
-- Anchor your controls inside window.content.
window:Show()
```

- [Public API](Documentation/API.md) covers constructors, options, callbacks, widget lifecycles, and examples.
- [Integration](Documentation/Integration.md) covers installation, loading, packaging, optional LibSharedMedia, and a minimal consuming addon.
- [Theme development](Documentation/ThemeDevelopment.md) covers Midnight Gold visual requirements, theme overrides, media, and the accepted font rendering behavior.

## Demo

Run `python Tools/SyncDemo.py` from the project root to refresh the generated embed for the independent `libOUS_Demo` addon. In the client under test, `/libousdemo` opens the sample Dashboard and General pages. The [integration guide](Documentation/Integration.md#package-and-verify) describes the demo's layout, media dependency, and testing workflow.

The global `$odysseus-ui` skill uses these guides for Odysseus UI and libOUS work. Planned work includes additional reusable controls and global settings integration. OUS integration follow-ups include smoother transitions and smaller module switches with readable ON/OFF text.
