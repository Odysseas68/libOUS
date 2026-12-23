# Integrating libOUS

libOUS 0.0.1 supports Retail interface **120107** and Forever interface **16001** in the accepted baseline. Use the consumer's own TOC and check both the client and the library version when maintaining support. See [the API](API.md) and [theme development](ThemeDevelopment.md).

## Install and load

### Standalone

Install the library as `Interface/AddOns/libOUS/` with [libOUS.toc](../libOUS.toc), [libOUS.xml](../libOUS.xml), and the runtime files listed below. The library TOC loads the manifest. A separate addon that requires this standalone installation declares `## Dependencies: libOUS` in its own TOC and loads its consumer Lua normally.

### Embedded

Copy the runtime under `Interface/AddOns/<host>/Libs/libOUS/`. In the consuming addon's TOC, list `Libs\libOUS\libOUS.xml` before any Lua or XML that calls the library. The embedded copy loads through the host's TOC and needs no standalone TOC entry. Do not copy the demo as a prerequisite.

The shared manifest loads LibStub, initialization, the theme and media registries, helpers, Midnight Gold, widgets, the window, and the dialog in dependency order. Initialization calls `LibStub:NewLibrary("libOUS-1.0", 1)`. The registration minor is separate from the addon version string `0.0.1`. An equal or newer registered minor skips that copy's initialization. A compatible future upgrade must preserve the library object and existing consumer references. Acquire the library through LibStub after the manifest finishes rather than relying on a host's private addon table.

## Consumer context and storage

Call `lib:CreateContext(addonName, options)` after load. Each consumer owns its context, layout, settings, and SavedVariables. Give each addon its own named SavedVariables in its TOC, initialize them in the consuming addon, and update them through user callbacks. The library neither registers SavedVariables nor supplies migrations. Build reusable windows on demand, use silent value setters when restoring settings, and keep gameplay and secure actions outside library controls.

## Media and optional dependencies

The registering copy derives the runtime theme root from its own addon name: `Interface\AddOns\libOUS\Themes\` standalone or `Interface\AddOns\<host>\Libs\libOUS\Themes\` embedded. Use `UI:ResolveMedia` or widget media keys for library assets. Use your own addon's asset paths for consumer-owned art. Explicit widget media wins over context overrides, selected theme media and Midnight Gold.

LibSharedMedia-3.0 is optional. A provider can be installed separately or embedded by a consumer. Keep consumer dependency order `LibStub → CallbackHandler-1.0 → LibSharedMedia-3.0` if bundling it. The framework manifest does not load it. `UI:HasSharedMedia()`, `ListSharedMedia(category)` and `ResolveSharedMedia(category, name)` query the currently registered instance. In a media override use `{ lsm = "statusbar", name = "My Bar" }`. If unavailable, libOUS continues its normal fallback chain. The provider controls which assets are registered.

The demo embeds source release **3.0-189** (r189) with LibStub minor **12000005**. r184 has the same minor, so the first copy loaded at that minor wins. The demo's existing manifest enables its consumer-owned embed and leaves the reusable framework optional. The copied files retain their headers. [LGPL 2.1 text](../Demo/libOUS_Demo/Licenses/LGPL-2.1.txt)

## Minimal addon

Create a separate `ExampleSettings` addon folder. For the embedded arrangement, use the following `ExampleSettings.toc`.

```toc
## Interface: 120107, 16001
## Title: Example Settings
## SavedVariables: ExampleSettingsDB

Libs\libOUS\libOUS.xml
ExampleSettings.lua
```

For standalone integration, remove the XML line and declare `## Dependencies: libOUS` in the metadata instead.

```lua
local addonName = ...
local UI = LibStub("libOUS-1.0"):CreateContext(addonName)
local window, toggle

SLASH_EXAMPLESETTINGS1 = "/examplesettings"
SlashCmdList.EXAMPLESETTINGS = function()
    ExampleSettingsDB = ExampleSettingsDB or {}
    if not window then
        window = UI:CreateWindow({ title = "Example settings", width = 400, height = 220 })
        toggle = UI:CreateCheckbox(window.content, {
            text = "Show caption",
            onValueChanged = function(_, value) ExampleSettingsDB.showCaption = value end,
        })
        toggle:SetPoint("TOPLEFT")
    end
    if window:IsShown() then
        window:Hide()
    else
        toggle:SetValue(ExampleSettingsDB.showCaption == true)
        window:Show()
    end
end
```

Run `/examplesettings` after login. The command creates the window on first use and restores the consumer setting silently each time it opens.

## Package and verify

- Include the shared manifest, its complete relative Lua load graph including `Libs/LibStub/LibStub.lua`, and the runtime `Themes/<theme>/Media/` files. Include `libOUS.toc` at the root for standalone. Preserve relative paths, file names and applicable license notices. Include the host's media, TOC and code in its own addon folder.
- The generated demo uses the manifest, its Lua graph, and theme TGAs. `python Tools/SyncDemo.py` rebuilds `Demo/libOUS_Demo/Libs/libOUS/` only. It leaves demo-owned LibSharedMedia and CallbackHandler siblings intact. The generated copy is ignored by Git. Include it when staging the demo itself for operator testing. Development artwork, tooling and tests are outside the runtime package.
- The independent demo command is `/libousdemo`. Its sample window is 1050 × 700 with limits of 800 × 500 and 1600 × 1000 UI units. Dashboard starts with responsive cards and 61 × 24 switches. General shows session-only controls, editable sliders, dialogs and hover tooltips. The emblem rotates on hover or can drag the window. Use the wheel or vertical scrollbar to reach all examples. These choices do not constrain consumer layouts.
- Run focused checks before testing in-game. Forever is the primary development client and Retail is tested at major milestones. Check both clients where APIs differ and before production integration. Treat modelled or offline checks separately from native runtime observations.
