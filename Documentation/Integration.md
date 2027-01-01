# Integrating libOUS

libOUS 0.0.1 supports Retail interface **120107** and Forever interface **16001** in the accepted baseline. Use the consumer's own TOC and check both the client and the library version when maintaining support. See [the API](API.md) and [theme development](ThemeDevelopment.md).

## Install and load

### Standalone

Install the library as `Interface/AddOns/libOUS/` with [libOUS.toc](../libOUS.toc), [libOUS.xml](../libOUS.xml), and the runtime files listed below. The library TOC loads the manifest. A separate addon that requires this standalone installation declares `## Dependencies: libOUS` in its own TOC and loads its consumer Lua normally.

### Embedded

Copy the runtime under `Interface/AddOns/<host>/Libs/libOUS/`. In the consuming addon's TOC, list `Libs\libOUS\libOUS.xml` before any Lua or XML that calls the library. The embedded copy loads through the host's TOC and needs no standalone TOC entry. Do not copy the demo as a prerequisite.

The shared manifest loads LibStub, initialization, the theme and media registries, helpers, Midnight Gold, widgets, the window, and the dialog in dependency order. Acquire the library through LibStub after the manifest finishes. LibStub returns the active library and its registration revision with `local lib, revision = LibStub("libOUS-1.0")`.

### Modal host lifecycle

Forever diagnostics in the OUS Telemetry Console confirmed that revision 10 left unopened modal hosts visible and wheel-enabled. The inactive Copy Text host received wheel events after the console closed, while wheel bindings stayed unchanged. Revision 11 keeps each full-screen input host hidden and disabled until its dialog opens, and releases it on dismissal. The dialog remains independently showable. Forever runtime acceptance confirmed that inactive hosts are hidden and input-disabled, wheel scrolling reaches the OUS event viewer, smooth scrolling stays synchronized with the scrollbar, and camera zoom and normal wheel input work again. Modal dismissal and combat suspension release input. Raw diagnostics remain local.

### Window diagnostic subscriptions

Subscribe on a window created under registration revision 12 using `SubscribeWindowDiagnostics`. Use the classification filter to skip expensive diagnostic snapshots and release the subscription when the consumer no longer needs it. The Demo's Temporary compaction panel offers a separate Live events switch and an Abnormal only or All classes filter beside the existing copyable history controls. Exercise normal moves, resizing and compaction with All classes, then select Abnormal only to verify normal interactions stay quiet. Closing the panel releases the subscription. Task 14I passed Forever runtime acceptance. Retail native acceptance remains pending. Existing windows built under older revisions retain their original methods and scripts after a LibStub upgrade.

## Registration revision policy

The current runtime registers `libOUS-1.0` at revision **12**. The registration revision is LibStub's numeric minor and is independent of the public version `0.0.1`.

| Revision | Runtime milestone |
| --- | --- |
| 1 | Initial feature milestone. |
| 2 | Task 12Q.2 dynamic minimized window sizing. |
| 3 | Task 12S Responsive Grid. |
| 4 | Task 12S.1 footerless window content fix. |
| 5 | Tasks 14A and 14A.1 Slim and Grip scrollbar styles, accepted on Forever (19/19 checks). |
| 6 | Tasks 14B through 14B.2 temporary window compaction, position capture and demo combat lifecycle, accepted on Forever. |
| 7 | Tasks 14D.1–14D.3 opt-in window movement and resize diagnostics. |
| 8 | Tasks 14F.1–14F.3 resize-start anchor normalization and diagnostic anchor identity. Forever accepted (23/23 checks). |
| 9 | Tasks 14G–14G.1 native interaction initialization, geometry recovery and cursor-aware validation. Forever accepted (26/26 checks). |
| 10 | Tasks 14H–14H.1 reusable indicators and sizing. Forever accepted (17/17 checks). |
| 11 | Modal input lifecycle correction, accepted on Forever. |
| 12 | Per-window diagnostic subscriptions and pre-format filtering. Task 14I accepted on Forever. Retail native acceptance pending. |

- Increment the revision for runtime implementation changes, new features, public API changes, bug fixes, and runtime theme or media changes. Documentation, demo-only changes and development tooling require no increment.
- Consumer synchronization preserves the upstream revision. Each distributed revision identifies one runtime implementation. Never reuse a distributed revision for a different runtime.
- A higher revision upgrades the existing library table in place. The active copy supplies built-in themes and their media paths. Existing contexts retain their selections and overrides and use the updated context methods. Consumer-registered themes remain under their original keys, except keys explicitly replaced by the loading copy. An equal or lower revision skips its own initialization, so the active copy's state and media root stay in effect.
- Frames and widgets constructed before an upgrade keep their existing scripts, callbacks, local state and applied assets. Constructor fixes and new defaults take effect on newly constructed objects. Consumers that need the newer behavior should create those objects after the desired revision is active. Reacquire the built-in theme through `GetTheme()` and resolve media again when needed. Cached theme tables, paths and function references can still refer to the earlier copy.

## Consumer context and storage

Call `lib:CreateContext(addonName, options)` after load. Each consumer owns its context, layout, settings, and SavedVariables. Give each addon its own named SavedVariables in its TOC, initialize them in the consuming addon, and update them through user callbacks. The library neither registers SavedVariables nor supplies migrations. Build reusable windows on demand, use silent value setters when restoring settings, and keep gameplay and secure actions outside library controls.

Integrate only the components and adapters that fit the addon. The framework supplies reusable capabilities and safe defaults. The consuming author chooses the architecture and integrations within the documented API. [Author Freedom Principle](../AGENTS.md#author-freedom-principle)

## Media and optional dependencies

The registering copy derives the runtime theme root from its own addon name: `Interface\AddOns\libOUS\Themes\` standalone or `Interface\AddOns\<host>\Libs\libOUS\Themes\` embedded. Use `UI:ResolveMedia` or widget media keys for library assets. Use your own addon's asset paths for consumer-owned art. Explicit widget media wins over context overrides, selected theme media and Midnight Gold.

LibSharedMedia-3.0 is optional. A provider can be installed separately or embedded by a consumer. Keep consumer dependency order `LibStub → CallbackHandler-1.0 → LibSharedMedia-3.0` if bundling it. The framework manifest does not load it. `UI:HasSharedMedia()`, `ListSharedMedia(category)` and `ResolveSharedMedia(category, name)` query the currently registered instance. In a media override use `{ lsm = "statusbar", name = "My Bar" }`. If unavailable, libOUS continues its normal fallback chain. The provider controls which assets are registered.

The demo embeds source release **3.0-189** (r189) with LibStub minor **12000005**. r184 has the same minor, so the first copy loaded at that minor wins. The demo's existing manifest enables its consumer-owned embed and leaves the reusable framework optional. The copied files retain their headers. [LGPL 2.1 text](../Demo/libOUS_Demo/Licenses/LGPL-2.1.txt)

### Minimap and broker adapters

The native minimap launcher loads with the framework and works on its own. LibDataBroker and LibDBIcon are optional consumer dependencies. For a consumer embed, load LibStub, CallbackHandler-1.0, LibDataBroker-1.1, then LibDBIcon-1.0 before creating a launcher that needs them. Preserve the upstream packages' license notices and load definitions. The libOUS demo uses libraries already registered by the client when testing optional backends. Its native example also works in a clean client without those libraries.

Select `"native"` for a themed button under consumer control, `"ldb"` to add optional broker integration to that native button, or `"dbicon"` to delegate the minimap button. Prefer `"dbicon"` when collector compatibility is needed. A broker display can render its own launcher independently of minimap visibility. LDB registration alone does not guarantee that a collector will discover the native frame. Reuse an existing consumer broker or choose a unique name when publishing a launcher. Keep the handle and reuse it across page and window lifecycles. [Minimap API](API.md#minimap-button)

HidingBar discovered only the LibDBIcon button in the Forever test. Native collector discovery is optional. Stable frame naming and collector-aware placement are deferred, and the EnhanceQoL findings are based on installed source. [Minimap acceptance and collector research](MinimapCollectorResearch.md)

For native persistence, store `GetPosition()` or handle `onPositionChanged` in the consumer and restore the angle with `position` or `SetPosition`. For LibDBIcon persistence, pass the consumer's settings table. LibDBIcon updates its own angle and lock fields during interaction, and the adapter updates the saved hide flag when asked to show or hide. Settings can be session-only or part of consumer-owned SavedVariables.

### Data Broker Bar

Create a bar per layout or purpose within your UI context and use its optional ID to find it again. Keep the handle across page or dialog reopenings. Add native entries directly and update them from your own data or events. You can hide the bar without discarding the entry definitions. Store any position, lock state, appearance and entry order in your addon's settings if you need to restore them next session.

The bar can display registered LibDataBroker data sources and launchers when a provider is present. If bundling LDB separately, keep the order `LibStub → CallbackHandler-1.0 → LibDataBroker-1.1`. The bar subscribes to data-object creation and relevant attribute changes while visible with configured broker entries. Broker objects and callbacks remain owned by their providers. Missing or late providers leave the requested entry pending while native entries keep working. No minimap integration is required. The demo's three bars in Components → Data use simulated native data and can also insert brokers from the current client. [Data Broker Bar API](API.md#data-broker-bar)

#### Atlas separators in the demo

1. Enter an atlas name in **Atlas name**. If you use the optional AtlasViewer addon, its **Name** output goes in this field.
2. Set **Width** and **Height** to the displayed dimensions in UI units. With both fields blank, the generated atlas is 12 × 12. If you enter only a width, height uses that width.
3. Click **Use atlas** to generate the markup and apply it to the selected bar. **Custom separator** also accepts raw inline markup such as `|A:Professions-ChatIcon-Quality-Tier5:12:12|a`.

In the operator's installed AtlasViewer version, **Inline** copies a `CreateAtlasMarkup(...)` Lua call. Use **Name** with **Use atlas** in the demo. When writing addon code, pass the string returned by `UI:FormatBrokerBarAtlas` to the bar. The separator field displays Lua calls as text. AtlasViewer is entirely optional. [Separator API](API.md#data-broker-bar)

### Enhanced window management

Opt in on a standalone `CreateWindow` and retain the frame across reopenings. For example, `management = { controls = { lock = true, pin = true, minimize = true, maximize = true } }` adds all four controls alongside the existing Close button. Put navigation and other collapsible UI under `window.content` or `window.footer`. Keep the header for title-bar controls. [Window API](API.md#enhanced-window-management)

Set the default `position`, `width` and `height` in the constructor for the reset actions. If you persist position or dimensions, save normal geometry in your own addon settings. Pinned windows and their dropdowns and context menus use `FULLSCREEN` below libOUS dialogs at `FULLSCREEN_DIALOG`. Opening a modal dismisses open dropdowns, context menus and window-control tooltips so modal content can take focus.

In the demo, open **Components → Frames → Enhanced Window Management** and minimize the example window. Use **Cycle managed window title** in the Frames page to switch between the short title, **Odysseus Utility Suite**, and a deliberately overlong title while the bar stays minimized. Check the single-line title, screen-width cap, and movement and restoration with the bar resized.

### Temporary window compaction

Set `management.temporaryCompaction = true` on a standalone `UI:CreateWindow`. To suspend an eligible visible window during combat, call `window:CompactTemporarily({ point = "TOPRIGHT", x = -24, y = -24 })` from the consumer's `PLAYER_REGEN_DISABLED` handler. On `PLAYER_REGEN_ENABLED`, call `window:RestoreTemporaryCompaction()` if the consumer initiated the transition and `window:IsTemporarilyCompacted()` is true. Check both return values and retain responsibility for retrying recovery after a failure. The **Components → Frames → Temporary compaction** demo provides manual controls and an opt-in combat example. [API and failure reasons](API.md#temporary-window-compaction)

Use `window:GetCompactionOffsets(point)` to calculate placement from a visible target's current position. The demo's **Use current window position** button puts the target's offsets in the X and Y steppers, rounded to hundredths of a UI unit. Consumers choose whether to save the returned offsets.

During combat the demo hides its main window and keeps the separate compaction target available. After combat it restores the target if the demo compacted it automatically, reopens the main window on its previous page, and reopens the control dialog only if it was open before combat. The dialog keeps its session settings. Other consumers choose their own lifecycle.

### Resize diagnostics in the demo

In **Components → Frames → Temporary compaction**, enable **Enable resize diagnostics** in the left-hand dialog before resizing the right-hand **Compaction test window**. **View / copy log** shows a read-only snapshot of the last 192 events. Select and copy the text with the native keyboard shortcuts. Disable tracing to retain the current buffer, or select **Clear log** to discard it. Reloading clears the session. A native call marked `returned` completed without a Lua error. It does not confirm the client's internal sizing state.

The trace identifies the resize grip, title bar, or window background and records the library's separate sizing and moving flags. It samples position and anchors before and after native movement calls and on other recorded events, such as a mouse release. Pure movement between events has no samples. Each native resize attempt resets the width and height baseline for size deltas.

The reported intermittent jump occurred in the demo target. The separate OUS3 `FitWindow` path can write resize bounds and geometry during a drag on display or UI-scale changes. This remains a deferred integration issue, independent of the demo report.

Task 14D.2 passed all eight Forever checks without abnormal behavior, Lua errors, or blocked actions. The intermittent jump remains unresolved. In a mock, movement and resizing could hold separate active flags at the same time. Movement cleanup called the shared `StopMovingOrSizing()` and left the resize flag set until its own cleanup. That finding does not establish that the same event sequence occurred in the client. A consumer can call `window:SetDiagnosticsEnabled(true)` during development and expose `window:GetDiagnosticLog()` through its own command or viewer.

#### Revision 8 resize acceptance

The Forever investigation captured intermittent size changes during native sizing start. The controlled comparison supported normalizing the anchor immediately before native sizing. Revision 8 applies that correction to eligible standalone windows and checks that their resolved position and dimensions are preserved. The demo retains passive resize diagnostics.

Task 14F.3 passed **23/23** operator checks on Forever. Resizing passed **8/8**, movement **5/5**, window management **6/6**, and regressions **4/4**. The operator reported no unexpected jumps, Lua errors or blocked actions. In the retained revision 8 trace, all nine resize attempts preserved their recorded geometry through normalization and native sizing start. Each had a drag-stop, a successful native stop and a global left-button release.

The previously observed movement-start issue remains open. The final trace recorded one position change inside native movement start without a size change. The operator observed no unexpected movement jump in the acceptance run, and the resize correction leaves the movement path unchanged. Retail runtime acceptance of revision 8 is pending.

#### Revision 9 native window interaction acceptance

After the revision 8 acceptance run, further Forever testing reproduced native movement and resize-start jumps. Revision 9 coordinates movement and sizing per window, validates native starts against the input and screen geometry, and restores the verified rectangle when a start fails. Movement accepts legitimate cursor catch-up, and mouse-down resizing accepts bounded grip snaps. The title, emblem, unused header and background remain available for movement.

Task 14G.1 passed **26/26** operator checks on Forever. No jumps, freezes, Lua errors, blocked actions or manual recovery were reported. The retained stress trace shows five completed moves and five completed resizes, including background cursor catch-up, screen-edge clamping, minimum-width enforcement and normal release cleanup. It contains no rejected gestures or abnormal starts.

The underlying native fault remains unidentified. Earlier testing showed movement resume while minimized, before Restore. That sequence did not isolate the recovery mechanism. The library leaves the minimize lifecycle unchanged. Retail runtime acceptance of revision 9 is pending.

#### Revision 10 indicator acceptance

Forever passed **17/17** combined operator checks for Tasks 14H and 14H.1. All five supplied Blizzard NEW atlases rendered successfully. The operator approved Midnight Gold's `NewCharacter-Alliance` default, the larger atlas dimensions, natural text sizing, and missing-atlas text fallback.

The operator also accepted compact card and navigation indicator placement, independent card and switch interactions, runtime content and visibility updates, and OUS3 coexistence with active libOUS revision 10. No Lua errors or blocked actions were reported.

Retail source-level and mocked compatibility checks passed. Retail native visual acceptance remains pending.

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

## Responsive layouts in scroll containers

Anchor the grid to the left and right sides of the scroll content so layout uses its width, including any space reserved for the scrollbar. Create each widget under the grid and add it in display order. Keep widget callbacks and persistence in the consumer. [Responsive grid API](API.md#responsive-grid)

```lua
local scroll = UI:CreateScrollContainer(window.content, { hideWhenFits = true })
scroll:SetAllPoints(window.content)

local grid = UI:CreateResponsiveGrid(scroll.content, {
    minColumns = 1, maxColumns = 4, minItemWidth = 200, maxItemWidth = 320,
    onLayoutChanged = function(_, contentHeight) scroll:SetContentHeight(contentHeight) end,
})
grid:SetPoint("TOPLEFT", scroll.content, "TOPLEFT")
grid:SetPoint("TOPRIGHT", scroll.content, "TOPRIGHT")
grid:AddChild(UI:CreateCard(grid, { title = "Overview" }))
scroll:SetContentHeight(grid:GetContentHeight())
```

## Revision 6 acceptance

- **Tasks 14A and 14A.1:** Forever passed all 19 scrollbar checks for the Slim and Grip styles.
- **Tasks 14B and 14B.1:** Forever accepted manual positioning, automatic position capture, and manual state restoration.
- **Task 14B.2:** Forever passed all 13 final combat checks. The demo hides the main window, keeps the target independent, and restores the target and previously open windows after combat. The operator reported no Lua errors or blocked actions across the accepted checks.

Retail runtime validation of revision 6 is pending.

## Revision 4 acceptance

libOUS 0.0.1 at LibStub revision 4 has 38 accepted features on Forever. This milestone includes dynamic minimized window width (12Q.2), Responsive Layout (12S), the footerless window anchoring fix (12S.1), and the registration revision policy (12T).

The operator passed all 17 Forever checks for the OUS3 consumer integration (13A.4 and 13A.5), with no reported Lua errors or blocked actions. Retail runtime testing of revision 4 is pending. The Retail results below describe the initial milestone.

## Initial milestone acceptance

The accepted libOUS 0.0.1 baseline has **36 features**, **78 synchronized runtime files**, and **22 passing regression groups**. The operator reported no Lua errors.

| Client | Operator runtime result |
| --- | --- |
| Forever | All 36 features accepted. Enhanced Window Management (12Q) passed 19/19 checks, title-bar icons (12Q.1) passed 9/9, and OUS Junk coexistence (12P.1) passed 9/9. |
| Retail | Standalone milestone smoke testing passed. The operator reported that all tested settings worked and that the optional library integration suite passed 15/15 checks. This was milestone coverage. The detailed feature acceptance suite ran on Forever. |

Retail coverage included cold-start registered font rendering and font specimen tooltips, statusbar, background and border previews, and sound preview playback and cleanup. Minimap testing covered the standalone native button, the LDB launcher in Titan Panel, the LibDBIcon backend, and position, visibility and locking. Broker Bars displayed existing LDB data sources and launchers, including simultaneous OUS Junk in a libOUS bar and in Titan Panel, with live updates, tooltips, click actions and independent visibility without duplicate entries. The operator also checked enhanced window controls and modal layering and reported no blocked actions.

OUS Junk continues to publish one pure-LDB object. Titan Panel and libOUS are independent displays of that object. Native Titan plugins remain deferred and runtime-unverified. Prefer producer-owned upstream LDB support where practical. The milestone applies to the tested standalone and demo arrangements. Production OUS integration remains planned. [Titan research](TitanPluginResearch.md#task-12r--runtime-closeout) · [Roadmap](ROADMAP.md)
