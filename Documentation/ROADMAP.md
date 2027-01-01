# libOUS expansion roadmap

## Revision 12 window diagnostic subscriptions

Implemented per-window subscriptions with routine, detailed and abnormal event classification. The Demo covers filters and unsubscription beside the legacy history viewer. Task 14I passed Forever runtime acceptance. Retail native acceptance remains pending. [Integration and test steps](Integration.md#window-diagnostic-subscriptions)

## Revision 11 modal input lifecycle

Forever accepted the modal host lifecycle correction in OUS Telemetry. Inactive hosts release pointer and wheel input, and active dialogs release it on dismissal or combat suspension. [Runtime acceptance](Integration.md#modal-host-lifecycle)

This roadmap starts from the libOUS 0.0.1 baseline accepted on Retail and Forever. Label, Separator, Icon Button, Radio Button Group, Numeric Stepper, Search Box, Multiline Text Box, Tab Control, and Collapsible Sections passed operator runtime testing on Forever. The original Color Picker passed visual review on Forever, and its header dragging and presets passed all 11 operator runtime checks. Background dragging passed all nine Forever runtime checks. Status Bar and the categorized Component Showcase passed all 19 Forever runtime checks. Context Menu and the fixed Showcase separator passed all 16 Forever runtime checks. Data Table / List View passed all 18 Forever runtime checks. Tree View and shared Window and Dialog movement passed all 22 Forever runtime checks. Dual-List Selector passed all 17 Forever operator runtime checks. Keybind Input and the tabbed General demo passed all 23 Forever operator runtime checks. Item / Spell Icon passed Forever operator runtime testing. Its optional cooldown text counter passed all 17 Forever operator runtime checks. Anchor Selector, media previews and the advanced cooldown appearance demo passed all 27 Forever operator runtime checks. Charts and the dropdown popup layering correction passed Forever operator runtime testing. The modular Minimap Button passed Forever operator runtime testing. The Task 12N baseline has 34 accepted components and 66 synchronized runtime files. Retail milestone testing was pending at that stage. [Minimap acceptance and collector research](MinimapCollectorResearch.md) records the stage results. The remaining capabilities are **planned**. The groups organize the approved scope and leave delivery order, release dates, and signatures for planned APIs open. The [public API](API.md) describes the current implementation.

## Scope and ownership

libOUS remains a UI framework. The framework owns component behavior and lifecycle, the selected theme owns every visible interaction state, and consumers own layout, addon behavior, frames, and SavedVariables. Optional services require consumer opt-in. Gameplay, database management, communication, and general-purpose addon framework services stay outside libOUS. Ace3, LibSharedMedia, LibStub, and other established libraries retain their roles. See the [integration guide](Integration.md) and [theme development guide](ThemeDevelopment.md) for the existing contracts.

Reuse and extend existing components where practical. Add a public constructor or abstraction only when a distinct reusable need warrants one. Preserve consumer-controlled dimensions, anchors, and callbacks.

Apply the [Author Freedom Principle](../AGENTS.md#author-freedom-principle) to current components, including Data Broker Bars, and planned Edit Mode and theme customization. Each should offer capabilities authors can choose and compose within their addon architecture. Optional dependencies extend those capabilities while the core works independently. Preserve correctness, API safety, combat restrictions, and client compatibility.

> The library serves the author. The author does not serve the library.

Keep future enhancements opt-in and backward-compatible on Retail and Forever. Use theme defaults with explicit author overrides, keep persistence consumer-owned, preserve independent interactive controls and frame layering, and respect combat restrictions. Favor event-driven behavior and straightforward implementations. These plans describe requirements and design directions. API names, signatures, implementation details and milestone numbering remain open.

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

### Card appearance and compact status cards (planned)

Extend the existing Card with theme-controlled Flat and Raised styles. A Raised card should read as a large button, with subtle shadows, beveled edges, highlights and depth. Define distinct normal, hover, pressed and disabled appearances. Support optional backgrounds from theme artwork, author-provided textures, or LibSharedMedia, including illustrated backgrounds. Preserve rounded corners, borders, readable text and icons, and the independence of embedded controls. Where practical, apply style and texture changes to existing cards without rebuilding the configuration window or reloading the UI. Honor theme defaults and author overrides. The consuming addon owns appearance settings and persistence.

Explore a compact status or information card that reuses the Card widget where practical. Show a primary value and label, with an optional icon, description and navigation callback. Support runtime value updates, responsive sizing and theme-controlled appearance. A configuration page could use these cards to summarize module or profile status.

**Top border rendering investigation (planned).** Alongside enhanced card appearance and shared border rendering work, investigate the operator's report of small intermittent interruptions in widget top borders while scrolling in both the libOUS Demo and OUS3. In the Demo, a slight scroll-position change restored complete borders. The issue is cosmetic, with no reported functional impact. A shared library rendering cause is possible and remains unconfirmed. Compare fractional coordinates, effective UI scale, texture sampling, smooth versus immediate scrolling, and the shared border renderer before proposing a correction.

### Navigation and setting badges (implemented, Forever accepted)

Revision 10 provides reusable, theme-controlled indicators with **NEW**, **UPDATED**, and **BETA** presets. Authors can supply text or artwork for customized settings and other statuses. Cards and navigation entries accept indicator options, and authors can attach indicators directly to individual setting controls. Authors supply the content and control when badges appear and disappear. Addon changelog interpretation and release-feature tracking belong to the consumer. [Indicator API](API.md#indicators)

Forever accepted all **17/17** combined indicator checks, including OUS3 coexistence with revision 10 active. Retail native visual acceptance is pending. [Revision 10 acceptance](Integration.md#revision-10-indicator-acceptance)

## Group C — Framework services (planned)

**Purpose.** Offer reusable support for common UI tasks that consumers can adopt independently.

| Planned capability | Expected behavior | Example consumer use |
| --- | --- | --- |
| Optional settings binding | Connect widget values to consumer-provided settings access. | Keep a checkbox synchronized with an addon preference. |
| Optional layout helpers | Assist with alignment and spacing while preserving caller control. The existing Responsive Grid passed Forever runtime testing. Optional spans and reordering are planned below. | Lay out dashboard cards or a column of settings rows. |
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

### Responsive Grid enhancements (planned)

Extend the existing grid with optional per-item column spans and consistent column boundaries across related sections. Spans should adapt to the available column count with predictable spacing, alignment and reported content height. Preserve existing behavior for consumers that use the grid without these options. In OUS3, Quick Access cards currently use separate anchors because revision 9 does not expose per-item column spans.

### Reorderable Responsive Grids (planned)

Allow optional drag-and-drop reordering of cards and other suitable consumer frames. Support an explicit rearrangement mode, configurable safe drag handles or regions, a visual drag preview, a highlighted insertion position, responsive reflow and edge scrolling inside a scroll container. Use stable item identifiers and notify the consumer when the order changes. Cancel should restore the previous order, and changing the column count should preserve logical item order.

Keep ordinary card navigation and embedded controls independent of drag initiation. The consuming addon owns persisted and default order and decides where to place newly added or temporarily unavailable items.

### Copy-text dialog and diagnostic viewer (planned)

Provide a reusable copy-text dialog for website URLs, diagnostic information, logs, profile import and export strings, and other author-provided text. Reuse read-only, selectable multiline text and scrolling. Give clear instructions for selection and manual copying with native shortcuts. The dialog should work without direct clipboard access or external browser APIs.

Build a generic diagnostic viewer with dynamic category tabs and an all-category view, severity indicators and filtering, and text search. Let users pause display updates while collection continues, manually copy the visible view or all supplied content, and request a consumer-controlled clear. Display bounded log collections efficiently. libOUS owns presentation and interaction. The consumer owns logging, category registration, severity definitions, collection, buffering, instrumentation, retention and persistence. Logging engines and telemetry remain outside libOUS.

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

**Visual Designer integration (planned).** Edit Mode handles external layout and arrangement, including placement, outer dimensions, scale, and anchor relationships. The Component Designer handles internal appearance and placement of elements within a widget. Integrate the planned reorderable Responsive Grids so authors can let users rearrange items within a grid while preserving logical order across reflow. Consumers retain ownership of layout persistence.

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

Provide an optional reusable palette editor that uses the Color Picker for supported colors, allows editing the theme name, and shows a live preview. Expand it into the Visual Designer's Theme Editor over time, covering typography, background textures and artwork, borders, highlights, shadows, theme defaults, and interaction states. Reset restores the original theme defaults. Consumers store their custom themes and built-in themes stay intact.

### Theme import and export (planned)

Support portable, versioned text definitions so compatible custom themes can be shared between libOUS-powered addons. Use the planned shareable appearance profiles for the theme portion of an export. Validate imported properties and colors, show a preview before acceptance, prevent accidental theme overwrites, and handle invalid or incompatible definitions gracefully. Treat imports as data only and never execute imported Lua. Use native text selection and clipboard shortcuts where needed. The serialization format and public API signatures remain open.

## Visual Designer and shareable layouts (long-term, planned)

Provide an optional interactive design environment in which authors can adjust and preview libOUS components without repeatedly editing Lua and reloading the game. The existing Theme Editor plan covers visual defaults shared across widgets. The Component Designer covers individual widget appearance and internal layout. The existing Edit Mode plan covers placement, sizing, anchoring and arrangement of UI elements.

### Component Designer (planned)

Support visual customization of cards, buttons and navigation buttons, status bars, switches and checkboxes, sliders and scrollbars, window headers, dialogs, and other suitable existing or future widgets. Expose relevant properties by component:

- Width, height, internal spacing, and dimensions and placement of embedded controls.
- Background textures and artwork, Flat and Raised styles where supported, borders, and corner appearance.
- Icon dimensions and placement, text alignment, typography and placement, and badge placement.
- Normal, hover, pressed, selected and disabled appearance where supported.

Provide live previews, restoration of defaults and eventual export of reusable component definitions.

### Author and end-user customization (planned)

Authors can design, preview and export reusable components, define defaults and constraints, and retain programmatic control. The consuming addon chooses which capabilities and individual properties to expose to its users.

Where enabled, users can customize permitted properties, rearrange supported elements, and create and manage named layouts. Let users preview changes before accepting them, restore author or theme defaults, export and share their designs, and import compatible designs created by others.

### Shareable appearance profiles (planned)

Plan four logical profile types:

| Profile | Contents |
| --- | --- |
| Theme | Colors, fonts, textures and shared visual defaults. |
| Component Design | An individual widget's appearance and internal layout. |
| Layout | Positions, dimensions, scales, anchors and item ordering. |
| Complete Appearance | A combination of theme, component definitions and layout. |

Support named profile management, duplication, preview, import, export and restoration of defaults. Compressed, encoded text strings are one possible sharing mechanism. Reuse native text selection and clipboard shortcuts where appropriate.

Version the format and validate compatibility before use. Account for missing or unavailable media, unsupported properties or components, and client-specific capabilities. Where appropriate, fall back to theme or author defaults and surface those changes in the preview. Handle malformed or oversized input safely and require explicit acceptance before applying imported changes. Treat imports as data only and never execute imported Lua. Applying an appearance definition must leave unrelated gameplay settings untouched.

### Development sequence

Follow the Author Freedom Principle. libOUS provides reusable behavior and appearance capabilities. Authors control supported properties, defaults, constraints and behavior, and consumers own persistence. Keep end-user customization optional, preserve backward compatibility on Retail and Forever, and keep editor dependencies optional for ordinary library consumers.

Develop component appearance APIs, theme capabilities and layout services incrementally before building the full designer. Keep the designer and layout sharing as long-term milestones. API names, file structures, serialization, compression and implementation architecture remain open.

## Future OUS production integration (planned)

### Global configuration search

OUS owns a searchable index of module names and settings, including descriptions and optional keywords. Use libOUS components to show one scrollable results feed that updates as the user types. Identify the module and section in each result. Selecting a result opens the relevant setting and highlights it where practical. Clearing the search restores the previous page. Build the index from consumer-provided setting metadata so unopened configuration pages can stay lazy.

### Profile import and export

Support safe sharing of configuration profiles while preserving the existing OUS profile architecture and SavedVariables. Validate settings and compatibility, preview imports before applying them, and protect existing profiles from accidental overwrites. Consider selective module export. Exclude unrelated caches and diagnostic data. OUS owns profile data, validation, migration, and persistence.

### Theme and profile sharing format

Prefer compact, printable export strings with native text selection and clipboard shortcuts. Follow the [shareable appearance profile](#shareable-appearance-profiles-planned) import safeguards for both appearance and OUS configuration sharing. Keep appearance definitions separate from gameplay settings. Defer serialization, compression, encoding, and dependency decisions until implementation. Investigate native Blizzard APIs and existing dependencies before considering any additional libraries.

### OUS3 as a Visual Designer reference consumer (planned)

Use OUS3 to demonstrate custom Dashboard cards, card background textures and Raised styling, adjustable placement of the icon, title, description and switch, custom status bars, and drag-and-drop module card ordering. Demonstrate named appearance layouts and sharing appearance profiles with other players.

The preferred OUS3 module card concept keeps the existing horizontal icon, title and description arrangement, with a slightly smaller ON/OFF switch in the top-right corner. The lower card area could accommodate NEW badges, customized-settings information and rearrangement handles. Each libOUS consumer remains free to choose its own card layout.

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

## Revision 9 — Runtime acceptance

The standalone libOUS Demo passed **26/26** Forever checks for native window movement and resizing. [Revision 9 Demo acceptance](Integration.md#revision-9-native-window-interaction-acceptance)

Subsequent OUS3 integration testing accepted libOUS **0.0.1**, registration revision **9**, with **29/29** checks passed on Forever and **29/29** on Retail. The operator accepted window movement and resizing and verified coexistence with multiple libOUS consumers enabled. No Lua errors or blocked actions were reported.

## Development and validation

- Implement incrementally and prioritize demonstrated consumer requirements. Use the existing API and theme contracts as the baseline for each change.
- Use Forever for early runtime testing. Validate on both Forever and Retail at major framework milestones, when client-specific API differences matter, and before production integration or release.
- Update the relevant public API documentation and global `odysseus-ui` skill when public contracts actually change. Client-specific capabilities, Edit Mode combat behavior, and live theme switching coverage require implementation and runtime verification before they become supported contracts.
