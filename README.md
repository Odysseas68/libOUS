# libOUS

*Discipline. Clarity. Adventure.*

libOUS is an independent library for reusable World of Warcraft windows, widgets, themes, and media. Version **0.0.1** targets Retail (Interface **120107**) and Forever (Interface **16001**). Midnight Gold is the default theme.

> The library serves the author. The author does not serve the library.

Use the components, backends, themes, and optional integrations that fit your addon. The library provides defaults and safe APIs while you control the architecture, appearance, layout, and behavior. [Author Freedom Principle](AGENTS.md#author-freedom-principle)

## Quick start

Load the library through its standalone TOC or embed `Libs/libOUS/libOUS.xml` before your addon code. The shared manifest registers `libOUS-1.0` with LibStub at revision 4. [Registration revision policy](Documentation/Integration.md#registration-revision-policy)

```lua
local lib = LibStub("libOUS-1.0")
local UI = lib:CreateContext("MyAddon", { theme = "MidnightGold" })
local window = UI:CreateWindow({ title = "My Addon", width = 640, height = 420 })
-- Anchor your controls inside window.content.
window:Show()
```

- [Public API](Documentation/API.md) covers constructors, options, callbacks, widget lifecycles, and examples.
- [Integration](Documentation/Integration.md) covers installation, loading, packaging, optional media, minimap and broker integrations, and a minimal consuming addon.
- [Theme development](Documentation/ThemeDevelopment.md) covers Midnight Gold visual requirements, theme overrides, media, and the accepted font rendering behavior.
- [Expansion roadmap](Documentation/ROADMAP.md) covers approved plans for new components, optional services, and an independent Edit Mode.

## Demo

Run `python Tools/SyncDemo.py` from the project root to refresh the generated embed for the independent `libOUS_Demo` addon. In the client under test, `/libousdemo` opens the demo, including Dashboard, General, and Components. The [integration guide](Documentation/Integration.md#package-and-verify) describes the demo's layout, media dependency, and testing workflow.

libOUS 0.0.1 at registration revision 4 has **38 accepted features** on Forever. The OUS3 consumer integration passed **17 of 17** Forever checks with no reported Lua errors or blocked actions. Retail runtime testing of revision 4 is pending. [Revision 4 acceptance](Documentation/Integration.md#revision-4-acceptance) · [Initial milestone acceptance](Documentation/Integration.md#initial-milestone-acceptance) · [Roadmap](Documentation/ROADMAP.md)

Try the Broker Bar under **Components → Data** and the managed window under **Components → Frames**. [Demo atlas workflow](Documentation/Integration.md#atlas-separators-in-the-demo) · [Minimap collector research](Documentation/MinimapCollectorResearch.md)

The global `$odysseus-ui` skill uses these guides for Odysseus UI and libOUS work. Planned work includes additional reusable controls and global settings integration. OUS integration follow-ups include smoother transitions and smaller module switches with readable ON/OFF text.

## License

Original libOUS material that Odysseas68 has the rights to license is available under the [MIT License](LICENSE). Bundled dependencies retain their original terms. The artwork identified as pending provenance review is outside the MIT grant. [Third-party and artwork notices](THIRD_PARTY_NOTICES.md)
