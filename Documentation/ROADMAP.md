# libOUS expansion roadmap

This roadmap starts from the libOUS 0.0.1 baseline accepted on Retail and Forever. Label, Separator, Icon Button, Radio Button Group, Numeric Stepper, Search Box, Multiline Text Box, Tab Control, and Collapsible Sections passed operator runtime testing on Forever. The original Color Picker passed visual review on Forever, and its header dragging and presets passed all 11 operator runtime checks. Background dragging passed all nine Forever runtime checks. Status Bar and the categorized Component Showcase passed all 19 Forever runtime checks. Context Menu and the fixed Showcase separator passed all 16 Forever runtime checks. Data Table / List View passed all 18 Forever runtime checks. Tree View and shared Window and Dialog movement passed all 22 Forever runtime checks. Dual-List Selector passed all 17 Forever operator runtime checks. Keybind Input and the tabbed General demo passed all 23 Forever operator runtime checks. Item / Spell Icon passed Forever operator runtime testing. Its optional cooldown text counter passed all 17 Forever operator runtime checks. Anchor Selector, media previews and the advanced cooldown appearance demo passed all 27 Forever operator runtime checks. Charts and the dropdown popup layering correction passed Forever operator runtime testing. The modular Minimap Button passed Forever operator runtime testing. The Task 12N baseline has 34 accepted components and 66 synchronized runtime files. Retail milestone testing was pending at that stage. [Minimap acceptance and collector research](MinimapCollectorResearch.md) records the stage results. The remaining capabilities are **planned**. The groups organize the approved scope and leave delivery order, release dates, and signatures for planned APIs open. The [public API](API.md) describes the current implementation.

## Scope and ownership

libOUS remains a UI framework. The framework owns component behavior and lifecycle, the selected theme owns every visible interaction state, and consumers own layout, addon behavior, frames, and SavedVariables. Optional services require consumer opt-in. Gameplay, database management, communication, and general-purpose addon framework services stay outside libOUS. Ace3, LibSharedMedia, LibStub, and other established libraries retain their roles. See the [integration guide](Integration.md) and [theme development guide](ThemeDevelopment.md) for the existing contracts.

Reuse and extend existing components where practical. Add a public constructor or abstraction only when a distinct reusable need warrants one. Preserve consumer-controlled dimensions, anchors, and callbacks.

Apply the [Author Freedom Principle](../AGENTS.md#author-freedom-principle) to current components, including Data Broker Bars, and planned Edit Mode and theme customization. Each should offer capabilities authors can choose and compose within their addon architecture. Optional dependencies extend those capabilities while the core works independently. Preserve correctness, API safety, combat restrictions, and client compatibility.

## Group A — Configuration components

**Purpose.** Give consumers a consistent set of controls for building configuration pages.

| Capability | Expected behavior | Example consumer use |
| --- | --- | --- |
| Color picker (Forever accepted through 12E.2) | Choose and preview RGB or RGBA colors using a movable dialog, defaults, and optional custom or class presets. | Customize a panel accent and reuse a favorite color. |
| Tab control (Forever runtime accepted) | Select among consumer-owned pages and retain their state. | Group general and appearance settings. |
| Search box (Forever runtime accepted) | Capture and clear a query for consumer-driven filtering. | Find a setting by name. |
| Collapsible sections (Forever runtime accepted) | Expand and collapse controls independently or in an accordion. | Show advanced settings on demand. |
| Radio button group (Forever runtime accepted) | Choose one option from a visible set. | Select a display mode. |
| Label (Forever runtime accepted) | Display themed text with consumer-controlled placement. | Add a heading or field description. |
| Separator (Forever runtime accepted) | Visually divide adjacent regions. | Separate groups of related controls. |
| Multiline text box (Forever runtime accepted) | Edit and scroll multiline text, or select and copy read-only text. | Edit a user-defined note or copy a reference. |
| Numeric stepper (Forever runtime accepted) | Adjust a bounded number in increments. | Fine-tune a spacing value. |
| Icon button (Forever runtime accepted) | Present an action through an icon with themed interaction states. | Open help or reset a setting. |
| Anchor selector (Forever runtime accepted) | Choose among the nine standard anchor tokens using a themed grid. | Place cooldown text on an icon. |

**Reuse and compatibility.** Build on the existing button, navigation, edit box, slider, scroll container, and tooltip patterns where they fit. Verify native text focus, keyboard handling, and any color picker APIs on both clients. Keep the consumer in control of filtering, page contents, value handling, and the behavior associated with each action.

## Group B — Extended UI components

**Purpose.** Support richer views and input for consumer-provided data and actions.

| Capability | Expected behavior | Example consumer use |
| --- | --- | --- |
| Data table and list view (Forever runtime accepted) | Display virtualized rows with optional headers, selection, and stable sorting. | Show a module inventory or report. |
| Status bar (Forever runtime accepted) | Visualize a range with native fills, optional animation and an overlay. | Show progress through a data import. |
| Context menu (Forever runtime accepted) | Present a flat, scrollable list of actions at the cursor or beside a frame. | Offer actions for a selected row. |
| Tree view (Forever runtime accepted) | Expand and collapse a hierarchy with reusable visible rows and single selection. | Browse grouped configuration categories. |
| Keybind input (Forever runtime accepted) | Capture keyboard and optional mouse chords for the consumer to interpret. | Configure an addon shortcut. |
| Item and spell icon (Forever runtime accepted; cooldown text also accepted on Forever) | Display consumer-supplied item or spell identifiers with optional native tooltips, quality borders, counts, and explicit cooldown overlays. | Identify entries in a reference list. |
| Dual-list selector (Forever runtime accepted) | Transfer entries between independently scrolling lists and optionally order the selection. | Choose which columns a report displays. |
| Charts and graphs (Forever runtime accepted) | Visualize consumer data with line series, grouped bars or pie segments. Advanced chart types and exploration controls remain planned. | Compare simulated activity or show the distribution of a budget. |
| Minimap button (Forever runtime accepted) | Present an independent themed launcher or use optional LDB and LibDBIcon adapters. Stable frame naming and collector-aware native placement are deferred enhancements. | Open an addon's configuration window. |

**Reuse and compatibility.** Start with scroll containers and scrollbars for collections, buttons and navigation for selection, dropdown and dialog patterns for popup lifecycle, and existing media resolution and tooltips for icons. Verify client-specific item, spell, minimap, and input behavior before relying on native APIs. Key capture remains UI input. Consumers own binding changes and actions, subject to client restrictions. Maintain focus and dismissal behavior for menus and verify large-list performance against actual consumer data.

## Group C — Framework services (planned)

**Purpose.** Offer reusable support for common UI tasks that consumers can adopt independently.

| Planned capability | Expected behavior | Example consumer use |
| --- | --- | --- |
| Optional settings binding | Connect widget values to consumer-provided settings access. | Keep a checkbox synchronized with an addon preference. |
| Optional layout helpers | Assist with alignment and spacing while preserving caller control. The first helper, Responsive Grid, passed Forever runtime testing. | Lay out dashboard cards or a column of settings rows. |
| Rich text markup | Evaluate a limited, documented formatting model for text content. | Style sections of an addon's help text. |
| Declarative UI markup | Evaluate optional data-driven descriptions for building UI from the public components. | Describe a consumer-owned settings page without changing how its values are stored. |
| Frame positioning and restoration | Apply and restore consumer-supplied placements, with optional persistent anchoring to `UIParent` or another registered frame. | Reopen a utility window where the user left it or keep a status panel attached to it. |
| Themed notifications | Present transient messages using the active theme. | Acknowledge a completed import. |
| Confirmation dialogs | Present a reusable confirm or cancel flow. | Confirm a settings reset. |
| Localization helpers | Support consumer-supplied localized strings and fallbacks. | Display translated settings labels. |
| Frame pooling where beneficial | Reuse frames when repeated allocation is a demonstrated cost. | Recycle rows in a frequently refreshed list. |
| Live theme switching | Apply a newly selected theme to supported existing UI. Support optional inheritance, partial theme definitions, palette and media overrides, missing-property fallback, and cycle prevention. | Preview a theme without reopening a settings window. |

**Reuse and compatibility.** Use existing context, theme and media resolution, window positioning, dialog lifecycle, and widget callback conventions as starting points. Preserve silent programmatic updates where documented to avoid feedback loops. Respect focus, combat, and frame restrictions when restoring positions or showing dialogs. Recycled frames need state and ownership cleanup. Verify theme refresh across active states and component geometry before promising coverage.

**Persistent anchoring (planned).** Prefer native WoW frame anchoring. Each relationship specifies a point on the moving frame, a relative point on `UIParent` or the registered target, and X/Y offsets. Both points support the nine standard WoW anchors: `TOPLEFT`, `TOP`, `TOPRIGHT`, `LEFT`, `CENTER`, `RIGHT`, `BOTTOMLEFT`, `BOTTOM`, and `BOTTOMRIGHT`. Consumers own persistence and can store the target's stable registration identity, both anchor points, the offsets, and a fallback placement. If the target is missing or unavailable, use a consumer-supplied `UIParent` fallback or the consumer-defined default placement.

Support chains of anchored frames so that moving a target also moves frames attached to it. Reject self-anchors and indirect cycles before applying or restoring a relationship. Detaching from a registered target should re-anchor to `UIParent` while preserving the frame's current screen position. Cross-addon anchoring is optional and requires both consumers to opt in. Apply, detach, and restore operations must respect combat lockdown and protected-frame restrictions. Defer or decline changes that cannot safely run, and verify supported behavior on Retail and Forever.

## Group D — Independent libOUS Edit Mode (planned)

**Purpose.** Let users arrange explicitly registered addon UI frames in an editing session. Consumers retain ownership of their frames and SavedVariables. The design has no mandatory persistent library database and starts independently of Blizzard Edit Mode.

| Planned area | Expected capabilities |
| --- | --- |
| Registration and discovery | Consumer-owned frame registration, optional capabilities per frame, selection overlays, and frame identification. |
| Placement and size | Dragging, optional resizing, scaling, and precise numeric positioning. |
| Alignment | Optional alignment grid, snap to grid, snap to other registered frames, and alignment guides. These tools adjust placement during editing. Persistent anchoring requires an explicit action and continues to follow the target after editing ends. |
| Persistent anchoring | Optional per registered frame. Set or detach an anchor using Group C positioning services and show visual indicators linking each anchored frame to its target while editing. |
| Frame controls | Frame locking, temporary preview of normally hidden elements, and restoration of consumer-defined default placement. |
| Editing session | Save includes the current placement and anchor relationship for the consumer to persist. Cancel restores the original placement, anchor relationship, and temporary visibility changes. Reset applies the consumer-defined default placement and anchor relationship within the session. Undo and Redo remain available within the session. |
| Cross-addon editing | Optional editing across addons that explicitly participate, subject to ownership and frame capabilities. |

**Consumer uses.** Reposition a status display, align multiple registered panels, or reveal a normally hidden overlay temporarily to place it accurately.

**Reuse and compatibility.** Evaluate existing window dragging and resizing, dialogs, numeric controls, and theme styling for editing chrome. Group C positioning helpers could support placement capture and restoration once available. Keep overlays and operations scoped to registered frames. Define and verify what happens at combat entry, including when an edit or restoration cannot safely proceed until combat ends. Modify protected gameplay frames only where support has been verified. Investigate native Blizzard Edit Mode integration separately if it would benefit consumers.

## Future theme expansion (planned)

For future OUS configuration integration, **Midnight Gold** is the planned new default. **Midnight Arcane** pairs modern Midnight Gold styling with the original Arcane palette. **Midnight Arcane Legacy** preserves the original OUS2 styling.

The following are approved starting palettes for future themes. These themes await implementation.

| Theme | Background | Panel | Accent | Highlight |
| --- | --- | --- | --- | --- |
| Midnight Emerald | `#141C19` | `#23342C` | `#467B5B` | `#82C99B` |
| Midnight Crimson | `#201619` | `#382329` | `#964858` | `#DB8B99` |
| Midnight Frost | `#151D25` | `#233442` | `#528AAE` | `#A0D4F0` |
| Midnight Silver | `#191B1E` | `#303338` | `#858D99` | `#CFD5DE` |
| Midnight Amber | `#201B15` | `#382D20` | `#AC773D` | `#EBC080` |
| Midnight Ocean | `#121E22` | `#20373D` | `#388B98` | `#82D1DA` |

Plan for tintable monochrome icons alongside existing theme-specific artwork so each theme can choose an appropriate icon treatment. Preserve the approved original artwork.

### Theme gallery (planned)

Provide an optional reusable gallery that generates visual preview cards for registered themes and indicates the active theme. Once live switching is supported, clicking a card applies that theme immediately without an Apply button or reload during normal selection. The consumer stores the theme preference.

### Custom theme editor (planned)

Provide an optional reusable palette editor that uses the Color Picker for supported colors, allows editing the theme name, and shows a live preview. Reset restores the original theme defaults. Consumers store their custom themes and built-in themes stay intact.

### Theme import and export (planned)

Support portable, versioned text definitions so compatible custom themes can be shared between libOUS-powered addons. Validate imported properties and colors, show a preview before acceptance, prevent accidental theme overwrites, and handle invalid or incompatible definitions gracefully. Treat imports as data only and never execute imported Lua. Use native text selection and clipboard shortcuts where needed. The serialization format and public API signatures remain open.

## Future OUS production integration (planned)

### Global configuration search

OUS owns a searchable index of module names and settings, including descriptions and optional keywords. Use libOUS components to show one scrollable results feed that updates as the user types. Identify the module and section in each result. Selecting a result opens the relevant setting and highlights it where practical. Clearing the search restores the previous page. Build the index from consumer-provided setting metadata so unopened configuration pages can stay lazy.

### Profile import and export

Support safe sharing of configuration profiles while preserving the existing OUS profile architecture and SavedVariables. Validate settings and compatibility, preview imports before applying them, and protect existing profiles from accidental overwrites. Consider selective module export. Exclude unrelated caches and diagnostic data. OUS owns profile data, validation, migration, and persistence.

### Theme and profile sharing format

Prefer compact, printable export strings with native text selection and clipboard shortcuts. Use versioned, data-only representations, validate imports, and never execute imported Lua. Defer serialization, compression, encoding, and dependency decisions until implementation. Investigate native Blizzard APIs and existing dependencies before considering any additional libraries.

## Component Showcase

The demo's Components page uses lazy horizontal tabs for Basic, Inputs, Text, Layout, Frames, and Data. Each category owns an independent scroll position and retains the state of its examples. The multiline and scroll-container examples open in separate dialogs so their wheel handlers have a single scroll owner under the pointer. Data uses simulated values and provides native Status Bars with immediate, animated, vertical, reverse-fill, and optional LibSharedMedia examples. Dashboard and General remain examples of complete configuration pages.

A fixed themed separator sits between the category tabs and the scrollable examples. Basic includes a right-click action menu and a long menu anchored near the lower-right screen edge.

Data also opens a list and sortable table demo in a separate dialog. Its 180 simulated rows demonstrate search filtering, multi-selection, fixed headers, and Context Menu actions without adding a nested wheel-scrolling region to the showcase page.

The separate Tree View dialog demonstrates simulated route nodes, expansion, selection, connection lines, and Context Menu actions. Standalone example dialogs use the shared session-only movement policy. Persistent positioning and Edit Mode remain planned.

The Dual-List Selector dialog shows simulated statistics and modules, single and multi-selection, locked entries, transfer-all actions, selected ordering, and a programmatic reset.

The Inputs category demonstrates keybind capture using simulated keyboard and mouse shortcuts.

Basic includes item and spell icons with native tooltips, quantity and quality overlays, different sizes and interaction states, an invalid-source placeholder, and an action that replaces the displayed source and starts a simulated cooldown.

The icon examples include a movable cooldown appearance dialog with a fixed preview, separate text and swipe switches, an Anchor Selector and repeatable cooldowns. Font size and color are immediately available, and a collapsible section holds the font preview, outline, offsets and opacity. Consumers can reuse this layout pattern with their own settings and persistence. Inputs shows the Anchor Selector as a standalone control.

Data includes a movable chart dialog with three plot types, simulated sample replacement, empty feedback, hover values, display toggles, and a compact size control.

## General demo

General uses the same fixed tab strip and separator as the Component Showcase. Settings, Appearance and Media retain independent scroll positions and session values. Settings contains display toggles, visible statistics, notes and dialogs. Appearance contains layout and preset examples. Media contains the optional LibSharedMedia selectors and previews. Themes and Profiles describe planned capabilities.

## Broker Bar and Titan milestones

### Task 12O — Data Broker Bar

Tasks 12O through 12O.4 are accepted on Forever. The operator verified native bars and custom entry management, independent alignment, movement and locking, overflow and restoration, entry backgrounds and hover surfaces, separator presets and custom separators, native atlas rendering, and the final configuration dialog layout. Optional LibDataBroker integration worked alongside Titan Panel in the tested setup. No Lua errors were reported. [Data Broker Bar API](API.md#data-broker-bar) · [Integration](Integration.md#data-broker-bar)

The libOUS 0.0.1 closeout baseline has **35 accepted components** and **69 synchronized runtime files**. Retail milestone testing was pending at that stage.

Edit Mode integration remains planned. Consumer addons own saved bar preferences and positioning.

### Task 12P — Titan plugin compatibility research

Research complete for installed Titan Panel 9.3.7 and Titan Currencies Multi v12.2.0. Use the existing LibDataBroker adapter for standard brokers and the LDB half of hybrid plugins. Currencies Multi uses native Titan registration and exposes no broker. A read-only mirror for a selected plugin could be evaluated if there is a consumer need and a usable update contract. General native compatibility and Titan API emulation are out of scope. [Titan plugin compatibility findings](TitanPluginResearch.md)

Task 12P.1 confirms the existing OUS Junk broker is suitable for a dual-display runtime check. The installed Forever currency trackers retain an event-driven update path when hidden, while the button's periodic retry may stop. Prefer upstream LDB support for Currencies Multi. Defer any display-only bridge until there is a specific consumer need and hidden updates have been verified in game. [Supplemental findings and OUS Junk checklist](TitanPluginResearch.md#task-12p1--supplemental-findings)

### Optional dynamic text research

Deferred. Evaluate author-controlled dynamic text as a separate task, using the local mirrors at `D:\WowDEV\Reference\ThirdParty\Libraries\LibDogTag-3.0` and `D:\WowDEV\Reference\ThirdParty\Libraries\LibDogTag-Unit-3.0`. These libraries were not inspected during Titan research.

## Task 12Q — Enhanced Window Management

Feature 36 passed all 19 Forever runtime acceptance checks with no reported Lua errors. It extends `CreateWindow` with optional minimize, maximize, lock and pin controls, preserves window content through state changes, and supports resetting to consumer-defined geometry. Task 12Q.1's themed title-bar icons passed all nine visual and functional checks on Forever. The accepted libOUS 0.0.1 baseline has 36 of 36 accepted features, 78 synchronized runtime files, and 22 passing regression groups. Persistent positioning and Edit Mode remain separate planned work. [Enhanced window API](API.md#enhanced-window-management)

Task 12Q.2's dynamic minimized window sizing passed Forever runtime testing. The compact title bar continues to size around the title, emblem and enabled controls. [Enhanced window API](API.md#enhanced-window-management)

## Task 12R — Initial feature milestone

The libOUS 0.0.1 baseline has **36 accepted features** on Forever, **78 synchronized runtime files**, and **22 passing regression groups**. Forever accepted enhanced windows (19/19), title-bar icons (9/9), and OUS Junk coexistence (9/9). Retail passed standalone milestone smoke testing and optional library integration (15/15). The operator reported no Lua errors. [Acceptance scope](Integration.md#initial-milestone-acceptance)

OUS Junk coexistence is accepted on both clients through the existing pure-LDB architecture. Native Titan compatibility remains deferred and runtime-unverified. Future optional DogTag research, rich text markup, declarative UI markup, layout and configuration services, Edit Mode, additional themes, and production OUS integration remain planned. [Titan closeout](TitanPluginResearch.md#task-12r--runtime-closeout)

## Task 12S — Responsive layout

Forever accepted Responsive Grid and the Task 12S.1 footerless window content fix. The grid reflows existing child frames on width or visibility changes and reports content height for scroll integration. It is an optional layout helper with a demo under Components → Layout. Broader layout and configuration services remain planned. [Responsive grid API](API.md#responsive-grid)

## Task 12U — Revision 4 closeout

The libOUS 0.0.1 revision 4 baseline has 38 accepted features on Forever. It includes the Task 12T registration policy and the accepted OUS3 integration from Tasks 13A.4 and 13A.5. Retail runtime testing of this revision is pending. [Revision 4 acceptance](Integration.md#revision-4-acceptance)

## Task 14C — Revision 6 closeout

Forever passed all 19 checks for Slim and Grip scrollbars and accepted manual temporary compaction, automatic placement capture, and manual state restoration. The demo's final combat lifecycle passed all 13 Forever checks. No Lua errors or blocked actions were reported. Retail runtime validation of revision 6 remains pending. Combat suspension remains an opt-in consumer policy. [Revision 6 acceptance](Integration.md#revision-6-acceptance)

## Development and validation

- Implement incrementally and prioritize demonstrated consumer requirements. Use the existing API and theme contracts as the baseline for each change.
- Use Forever for early runtime testing. Validate on both Forever and Retail at major framework milestones, when client-specific API differences matter, and before production integration or release.
- Update the relevant public API documentation and global `odysseus-ui` skill when public contracts actually change. Client-specific capabilities, Edit Mode combat behavior, and live theme switching coverage require implementation and runtime verification before they become supported contracts.
