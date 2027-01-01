# libOUS public API

This reference covers libOUS 0.0.1, registered as `libOUS-1.0` with LibStub revision 12. See [Integration](Integration.md) for loading and [Theme development](ThemeDevelopment.md) for supported style fields and the Midnight Gold defaults.

## Conventions

- Compose the public components and optional backends around the consuming addon's architecture. The documented options provide defaults and supported overrides while preserving widget correctness, client compatibility, and combat restrictions. [Author Freedom Principle](../AGENTS.md#author-freedom-principle)
- Calls use Lua method syntax. Constructors take an optional options table, except that `CreateContext` requires a name and `RegisterTheme` requires a key and definition. For constructors accepting a native parent or owner frame, omit it or pass `nil` to use `UIParent`. Navigation forwards its parent to its member buttons.
- Dimensions are in UI units. Explicit dimensions take precedence over supported per-widget style overrides, the selected theme and the Midnight Gold fallback. Fixed implementation defaults are noted below. Use native anchoring and sizing methods on returned frames. Most widgets are unanchored. Windows, dialogs and tooltips start hidden. The consumer controls layout and persistence.
- Unless specified otherwise, a value setter that accepts `notify` returns `true` for a changed value and `false` for no effective change. Callbacks run on effective user changes or when the caller requests notification with a truthy `notify`. Constructors and ordinary programmatic synchronization are silent.
- The tables, methods and fields documented here are the public surface. Native frame methods remain usable where applicable. Internal painting helpers, child scripts, popup and row pools, and library storage are implementation details. Use hooks when observing a script owned by a widget.
- The initial baseline has complete feature acceptance on Forever and Retail milestone smoke and optional integration coverage. libOUS configuration widgets do not grant permission to perform protected gameplay actions. See the dropdown and dialog entries for their combat restrictions. [Runtime acceptance](Integration.md#initial-milestone-acceptance)

## Library and context

| API | Contract |
| --- | --- |
| `LibStub("libOUS-1.0")` | Returns the registered library and its numeric registration revision. Pass `true` as LibStub's second argument for an optional lookup that can return `nil`. |
| `lib.version` | Public version string, currently `"0.0.1"`. The registration revision is reported separately by LibStub. |
| `lib:RegisterTheme(key, definition)` | Registers or replaces a definition table under a non-empty string key. Returns no value. |
| `lib:GetTheme([key])` | Returns the registered definition, or `nil` for an unknown key. Omitting the key selects Midnight Gold. The return is the definition itself. |
| `lib:CreateContext(name, [options])` | Returns an independent UI context. `name` is a non-empty string. `options.theme` is a registered key and defaults to `"MidnightGold"`. `options.media` is an optional map copied at the top level. An unknown theme is an error. |
| `UI:GetTheme()` | Returns the context's registered definition. Existing widgets keep the values they applied at construction. |
| `UI:ResolveMedia(key, [explicit])` | Resolves a string media key in this order: explicit value, context map, selected theme, Midnight Gold. Returns the first resolved non-`nil` value, or `nil`. Paths and file IDs pass through, and `false` explicitly suppresses media where supported. |
| `UI:HasSharedMedia()` | Returns whether LibSharedMedia-3.0 is registered with LibStub at the time of the call. |
| `UI:ListSharedMedia(category)` | Returns a fresh ordered array of registered names, or an empty array when the category or library is unavailable. |
| `UI:ResolveSharedMedia(category, name)` | Looks up the exact registered name string and returns its path or file ID. Returns `nil` when unavailable and `false` for an explicitly empty registration. |

Supported shared media categories are `font`, `background`, `border`, `statusbar`, and `sound`. Use `{ lsm = "statusbar", name = "My Bar" }` in a media override to request an external registration. Missing registrations fall through. Lookups bypass LibSharedMedia defaults and global overrides and can see later registrations. Existing widgets do not automatically reapply their assets.

```lua
local lib = LibStub("libOUS-1.0")
local UI = lib:CreateContext("Example", { theme = "MidnightGold" })
local surface = UI:ResolveMedia("buttonSurface")
local names = UI:ListSharedMedia("font")
```

## Window and emblem

### `UI:CreateWindow([options]) → frame`

Creates a screen-clamped window with themed chrome. The frame exposes `header`, `content`, `footer`, and the FontString `title`. Optional fields are `closeButton`, `emblemWidget`, its texture `emblem`, and `resizeGrip`. Use native `Show()`, `Hide()`, and region methods. Set the title through `window.title:SetText(text)`.

| Option | Type and default |
| --- | --- |
| `parent`, `position` | Frame defaults to `UIParent`. Anchor table supports `point` (CENTER), `relativeTo` (parent), `relativePoint` (point), `x` and `y` (0). |
| `title` | String, empty by default. |
| `width`, `height`, `padding`, `headerHeight`, `footerHeight` | Numbers from the theme, respectively 640, 420, 16, 64 and 0 in Midnight Gold. |
| `movable`, `closeButton`, `closeOnEscape` | Booleans defaulting to true. |
| `closeIcon`, `closeIconSize` | For a window without `management`, override the Close texture and its displayed size. The default is a 16-unit X. A texture path or file ID overrides the media key. Use `false` for the theme's text fallback. The icon fits within the existing button. |
| `emblem`, `media` | Media override or `false`. `emblem` takes precedence over `media.emblem`. The map also accepts `windowCorner` and `resizeGrip`. |
| `animateEmblem`, `emblemDuration` | Animation enabled unless explicitly false or duration is zero. Duration is in seconds and defaults to the emblem theme. |
| `resizable`, `minWidth`, `minHeight`, `maxWidth`, `maxHeight` | Resizing is off by default. Bounds are optional numbers. A resizable window needs a grip asset. The initial size is clamped, chrome sets effective minima, and maxima below those minima are rejected. |
| `management` | Optional enhanced window management table. Omit it for the original window behavior. |
| `onHide` | Optional `onHide(window)` callback on the native hide notification. |

The window uses dialog strata and, by default, participates in the client's Escape handling. Standalone windows and dialogs support left-button dragging from their headers and unused backgrounds. Interactive controls, including the hover emblem, retain their own input. Movement is clamped to the screen, stops on release, hide or combat entry, and cannot start in combat or on protected frames. The frame retains its anchor for the current session. Set `movable = false` to disable dragging. Consumers own persisted positions and can restore them with the existing position options. Embedded widgets, tooltips, dropdown popups and context menus keep their normal anchors. The close button and optional resize grip retain their themed interaction states.

Resizing starts on a left press on the grip. Movement starts with a left-button drag from the title, emblem, unused header space, or unused background. Interactive controls keep their own input. Each window can have one native interaction active at a time. Releasing the left button outside either handle ends the interaction.

For a standalone window parented to `UIParent` with a single anchor, libOUS stops native interaction before starting a new one and normalizes the anchor to a screen-relative `TOPLEFT`. The start guard accepts an unchanged rectangle, movement consistent with the cursor travel since mouse-down, or a resize that brings the corner to the grip press within the resize bounds. It also checks native top-left offsets against the resolved position. If the check fails, libOUS cancels that gesture and restores the verified rectangle when safe. Embedded windows and multi-anchor layouts use native geometry without this normalization.

Forever accepted this interaction behavior in the revision 9 Demo. Retail Demo acceptance is pending. [Revision 9 Demo acceptance](Integration.md#revision-9-native-window-interaction-acceptance) · [Retail and Forever OUS3 integration](ROADMAP.md#revision-9--runtime-acceptance)

#### Enhanced window management

Pass `management = {}` to enable the operations below and request individual buttons through `management.controls`. The control order is Lock, Pin, Minimize, Maximize, Close. Use `true` for `lock`, `pin`, `minimize` or `maximize`, or supply a table with `width`, `height`, `icon`, `activeIcon` and/or `iconSize`. Configure managed Close through `controls.close` and its visibility through the top-level `closeButton` option. Frames are available through `window.windowControls` using those keys.

Use texture paths or file IDs for `icon` and `activeIcon`, or supply the named window-control media keys through the context or the window's `media` table. Set a texture override to `false` for the corresponding text fallback. A state without a separate active texture uses the normal texture. Midnight Gold uses open and closed padlocks for unlocked and locked, the same pushpin in both pin states, and distinct restore icons for minimize and maximize.

| Management option | Midnight Gold default |
| --- | --- |
| `controlWidth`, `controlHeight`, `controlGap` | 26 × 26 UI units with a 4-unit gap. Individual dimensions override these values and the theme. |
| `controlIconSize` | 16 UI units. Individual `iconSize` overrides the shared size. Icons are limited to the shorter button dimension. |
| `minimizedWidth`, `minimizedHeight`, `minimizedEmblemSize` | Midnight Gold uses 360 UI units as the automatic width floor, 40 for height, and 24 for the compact emblem. Use 0 for `minimizedEmblemSize` to omit the emblem. An explicit `management.minimizedWidth` requests a fixed width, subject to the chrome minimum and available screen width. |
| `doubleClickMinimize` | Off. Enable it for two nearby left clicks on open header space. Interactive controls and header dragging keep their input. |
| `temporaryCompaction` | Off. Set it to `true` for the optional temporary compaction operations on an eligible standalone window. |
| `screenMargin` | 24 UI units on each side when maximized. Maximization uses centered UIParent geometry, respects configured maxima, and can reduce margins to leave room for the title bar. Available screen space takes precedence if smaller than the normal resize minimum. |
| `onStateChanged` | Optional `(window, state, value)` callback. State names are `minimized`, `maximized`, `locked` and `pinned`. Controls and header double-click notify on changes. Public setters are silent unless passed `true` for `notify`. |

Without an explicit width, the compact bar measures the rendered title and adds space for the visible controls, compact emblem, padding and gaps. The title stays on one line and uses native truncation when it exceeds the available space. The screen limit uses the window's effective scale. Compact geometry updates on minimize, show, screen or scale changes, direct title text or font changes, and control or emblem visibility and size changes. Restore returns the title's original wrapping and anchor settings.

| Window method | Behavior |
| --- | --- |
| `Minimize([notify])`, `ToggleMinimized([notify])`, `IsMinimized()` | Collapse to the title bar and keep the window shown. Content and footer keep their widgets, values and scroll positions. The grip hides and owned popups and hidden keyboard focus are cleared. |
| `Restore([notify])` | Expand a collapsed window first, returning to its previous normal or maximized state. On an already expanded maximized window, restore normal geometry. A normally minimized bar that was dragged restores at the bar's new screen-relative position. |
| `Maximize([notify])`, `ToggleMaximized([notify])`, `IsMaximized()` | Maximize or toggle between maximized and normal geometry. These actions expand a minimized window. The maximized query remains true when minimized from maximized. |
| `SetLocked(locked[, notify])`, `IsLocked()` | Lock or unlock the drag handles and resize grip. Unlocking restores only the originally enabled capabilities. A maximized window stays non-draggable while expanded. |
| `SetPinned(pinned[, notify])`, `IsPinned()` | Pin at `FULLSCREEN`, above ordinary libOUS windows and below libOUS dialogs and their popups. Unpin restores the previous strata. Pinning refuses windows already at `FULLSCREEN_DIALOG` or `TOOLTIP`. |
| `ResetPosition()`, `ResetSize()` | Restore the construction anchor or initial effective dimensions. During maximization, the reset updates the saved normal geometry. During minimization, position reset moves the bar back to the default anchor and size reset updates the saved normal dimensions. |

Operations return `true` on success or `false, reason` for unchanged, combat, protected-frame, or pin strata restrictions. Queries return booleans. Geometry resets leave state flags alone. Minimizing does not call `onHide`. Close, Escape, and native hide keep their normal behavior. Managed windows retain session geometry and state when reopened. These options apply to `CreateWindow`. Modal dialogs keep their existing behavior.

#### Window diagnostics

| Window method | Behavior |
| --- | --- |
| `SetDiagnosticsEnabled(enabled)` | Pass `true` to start recording this window or `false` to stop. Returns `true` if the setting changed. Disabling preserves existing entries. |
| `GetDiagnosticLog()` | Returns the current log as plain text in chronological order, or `""` if empty. |
| `ClearDiagnosticLog()` | Discards the window's current entries without changing whether recording is enabled. |
| `SubscribeWindowDiagnostics(callback[, filter])` | Returns an unsubscribe function, or nil for invalid arguments. Subscriptions are per window and independent of history. Call the returned function to unsubscribe. It returns true on removal and false on a repeated call. |

Windows start with diagnostics disabled. On first enable, the window allocates a session-only buffer for the latest 192 events. Recording is event-driven and does not change window input, write SavedVariables, or print to chat. A consumer can provide its own command or read-only text viewer. [Resize investigation and demo controls](Integration.md#resize-diagnostics-in-the-demo)

The optional filter receives `(kind, classification)` and must return true to accept the event. libOUS calls it before reading diagnostic geometry or formatting details for the subscriber. The callback receives a fresh table with `kind`, `classification`, `timestamp` (client time in seconds) and optional `detail`, `handle`, `width`, `height`, `left`, `top` and `scale` (effective scale). Geometry is in the window's UI units. Unavailable or restricted values are omitted. Subscriptions do not replay history. A subscriber added during delivery starts with the next event. Unsubscription takes effect immediately. Filters and callbacks run synchronously and errors in either are isolated. Window actions triggered by an observer can still reach enabled history, while nested subscriber delivery is suppressed.

| Classification | Examples |
| --- | --- |
| `routine` | Accepted native starts and stop results, movement and resize state transitions, show/hide, combat events and management calls. A management call event reports invocation rather than success. |
| `detailed` | Input edges, native attempts and preparation, normalization steps, and sampled `window.size` changes. |
| `abnormal` | Geometry rejection or rollback, blocked starts, recovery attempts and their outcome, and native operation errors. |

```lua
local unsubscribe = window:SubscribeWindowDiagnostics(function(event)
    lastAbnormalEvent = event
end, function(_, classification)
    return classification == "abnormal"
end)
-- When the consumer no longer needs the subscription:
unsubscribe()
```

#### Temporary window compaction

| Window method | Behavior |
| --- | --- |
| `CompactTemporarily([placement])` | Snapshot the current window and show its compact title bar. `placement.point` defaults to `"TOP"`, `relativePoint` defaults to `point`, and `x` and `y` default to zero. Both points accept the nine standard WoW anchors. Offsets are in `UIParent` units. Placement is clamped using the window's effective scale. |
| `GetCompactionOffsets(point[, relativePoint])` | Returns `x, y` in `UIParent` units for the specified anchor pair. `relativePoint` defaults to `point`. The calculation keeps the visible title bar's upper-left position when possible and clamps the projected compact bar to the screen. It measures the compact title in expanded windows and uses the existing bar dimensions when minimized. It changes no geometry or saved settings. On failure it returns `nil, reason` (`busy`, `unsupported`, `protected`, `hidden`, `placement`, or `screen`). |
| `RestoreTemporaryCompaction()` | Restore the saved anchors, dimensions, scale, and visibility outside combat. The normal window restore geometry and minimized, maximized, locked, and pinned flags are preserved. |
| `IsTemporarilyCompacted()` | Returns whether a temporary snapshot is active, including when a failed transition still needs recovery. Ordinary window state queries continue to report the original management flags. |

While compacted, the window suspends its close button, Escape dismissal, title-bar management, dragging, and resizing. Custom header child frames, content and footer are hidden. The same widgets, selections, and scroll frames are restored. Owned dropdowns and context menus are dismissed and hidden input releases focus. The temporary methods do not emit `onStateChanged`. Ordinary management operations return `false, "compacted"` during the suspension.

The two transitions return `true` on success or `false, reason`. `unsupported` covers missing opt-in, a parent other than `UIParent`, or combat entry with anchors outside `UIParent`. `protected` covers a protected, forbidden, or otherwise nonmutable window or descendant. `hidden`, `placement`, and `screen` indicate an invisible target, invalid placement, or unusable geometry. `unchanged` covers repeat compaction or restoration without a snapshot. `busy` rejects reentry. `combat` defers restoration. `compact-failed` or `restore-failed` indicate a native or script error. If a snapshot remains active after a failure, retry restoration outside combat once the window is eligible.

Use only a consumer-owned, unprotected window with ordinary configuration widgets. Keep secure frames and protected anchor dependencies outside the window. Consumer OnShow and OnHide hooks must respect combat restrictions. Keep native geometry and control state stable during compaction. The consumer owns event registration, restoration timing and persistence. [Integration example](Integration.md#temporary-window-compaction)

```lua
local point = "TOPRIGHT"
local x, y = window:GetCompactionOffsets(point)
if x ~= nil then
    window:CompactTemporarily({ point = point, x = x, y = y })
end
```

### `UI:CreateEmblem([parent], [options]) → frame or nil`

Returns an anchorable frame with a `texture` field, or `nil` if media resolution is empty or suppressed. Options are `texture` (media override or `false`), positive finite `size` (theme `window.emblemSize`, normally 48), finite nonnegative `duration` (theme `emblem.duration`, normally 1.5 s), and `animate` (enabled unless false or duration is 0). The emblem stays square within the shorter frame dimension. Hover plays one turn, ignores repeat entries during the turn, and restores the front after playback or hide. The standalone emblem does not consume clicks for animation.

```lua
local window = UI:CreateWindow({ title = "Settings", resizable = true })
window:Show()
local badge = UI:CreateEmblem(window.content, { size = 32, animate = false })
if badge then badge:SetPoint("TOPRIGHT") end
```

## Labels and separators

### `UI:CreateLabel([parent], [options]) → frame`

Creates a display-only text frame. `parent` defaults to `UIParent`. Use native anchors and size setters. The text area follows the frame dimensions, with no automatic height growth. Allow enough room for the chosen font and any wrapped lines.

| Option | Type and behavior |
| --- | --- |
| `text`, `style` | Strings. Text starts empty. Style selects a theme preset, normally `normal`, `heading`, or `secondary`. An unknown preset uses normal defaults. |
| `width`, `height` | Numbers in UI units. Explicit dimensions override the theme and Midnight Gold defaults of 200 × 24. |
| `font`, `fontSize`, `fontFlags` | Font path or `{ lsm = "font", name = "…" }`, numeric size, and native flags string. The `labelFont` media key follows normal resolution. The preset font object provides the fallback and its native size and flags when unspecified. Failed font assignments fall back to the preset, or to the native `GameFontHighlight` template if that preset object is unavailable. A successful assignment does not establish glyph coverage. |
| `color`, `colors` | `color` is a palette key or `{ r, g, b, a }` with named normalized channels and optional `a`. `colors` provides consumer palette overrides at creation. The preset chooses the default ink. |
| `justifyH`, `justifyV`, `wrap` | Horizontal `LEFT`, `CENTER`, or `RIGHT`. Vertical `TOP`, `MIDDLE`, or `BOTTOM`. Boolean word wrap. Midnight Gold uses `LEFT`, `MIDDLE`, and `false`. |

`SetText([text])` replaces the text, and `GetText() → string` returns it. `GetTextWidth() → number` returns the unbounded width. `SetAppearance([overrides])` replaces the active font, color, justification and wrap overrides, leaving the chosen preset, size and text in place. Omitted fields use the preset or theme. These methods are silent. Visibility follows the frame and its parent. The label has no interactive states or custom combat restriction.

### `UI:CreateSeparator([parent], [options]) → frame`

Creates a display-only rule. `parent` defaults to `UIParent`. Set `orientation` to `HORIZONTAL` (default) or `VERTICAL`. Use numeric `width`, `height`, and `thickness` in UI units. Midnight Gold starts at 200 × 24 horizontally, 12 × 48 vertically, and thickness 1. The rule spans the frame on its main axis, with thickness clamped to the available cross-axis dimension. Set `color` to a palette key or named RGBA table, and `opacity` to a number from 0 to 1. Midnight Gold uses `antiqueGold` at 0.65 opacity, multiplied by the color's alpha. Options override the selected theme and then the fallback. `style` and `colors` optionally override the theme style and palette.

Horizontal rules support string `title`, `titleAlign` (`LEFT`, `CENTER`, or `RIGHT`), and numeric `titleSpacing` in UI units. Midnight Gold centers the heading with 8 units of spacing. The title occupies one line, and line segments shrink or hide as space runs out. Use native frame anchors and resizing. `SetTitle([text])` updates or clears the horizontal title silently. Vertical rules ignore titles. Separators have no interactive states, callbacks, or custom combat restriction.

```lua
local caption = UI:CreateLabel(window.content, {
    text = "Choose how overlays appear.", style = "secondary", wrap = true, width = 250, height = 40,
})
caption:SetPoint("TOPLEFT")
local rule = UI:CreateSeparator(window.content, { title = "Overlays", titleAlign = "LEFT", width = 250 })
rule:SetPoint("TOPLEFT", caption, "BOTTOMLEFT", 0, -4)
```

## Indicators

### `UI:CreateIndicator([parent], [options]) → frame`

Attach a visual indicator to any frame. The parent defaults to `UIParent`. The indicator is mouse-transparent by default and has no click callbacks or idle updates.

| Option | Behavior |
| --- | --- |
| `preset` | Theme preset name. Midnight Gold provides `NEW`, `UPDATED`, and `BETA`. An omitted preset leaves source and content to the caller. |
| `atlas`, `texture`, `textureKey`, `text` | A Blizzard atlas name, texture path or file ID, media key, or text. An explicit source overrides the preset source. With an explicit atlas, `text` supplies fallback text. If that atlas is unavailable, the indicator uses the supplied or preset text, when present. |
| `width`, `height`, `size`, `aspectRatio` | Each explicit axis takes precedence over `size`, then the theme. Midnight Gold uses a 128 × 36 atlas box and a 64 × 18 texture box for standalone indicators. Text uses the rendered width plus themed horizontal padding and defaults to 18 units high. Atlas artwork fits within its box at its native aspect ratio. Textures fit as square artwork by default. Supply width divided by height in `aspectRatio` for non-square textures, since raw texture dimensions are unavailable to this API. |
| `position` | Optional `point`, `relativePoint`, `x` and `y` relative to the parent. Defaults to centered with zero offsets. |
| `color`, `tint`, `font`, `fontSize`, `fontFlags` | `color` accepts a theme color key or RGBA table for text. `tint` accepts an RGBA table for imagery. Native atlas colors and glow are preserved when untinted. Text appearance falls back to the preset and theme. |
| `visible`, `tooltip` | Visible by default. An optional [Tooltip](#uicreatetooltipowner-options--tooltip) options table enables hover without intercepting clicks. |

`SetAppearance(options)` replaces the visual options using the same defaults and resolves a new preset, source, text or tint without replacing the frame. It remeasures text and recomputes automatic dimensions when the source changes. Explicit dimensions and later native dimension changes are preserved. Use `SetShown`, `SetSize`, `ClearAllPoints` and `SetPoint` to control visibility, dimensions and placement. Tooltip configuration remains separate. Atlas availability is checked at render time. Source-level API support on Retail and Forever does not establish that an atlas is present.

Forever accepted the revision 10 indicators, including all five NEW atlas examples. Retail native visual acceptance is pending. [Revision 10 acceptance](Integration.md#revision-10-indicator-acceptance)

## Buttons, navigation and cards

### `UI:CreateButton([parent], [options]) → button`

Creates a native button. Options are `width`, `height` (theme, 168 × 32), `text` (string, empty), `icon` (path, file ID, or `false`), `iconKey` (media key resolved with `icon` as override), `iconSize` (theme, 24), `iconPlacement` (`"LEFT"` or `"RIGHT"`, theme default `"LEFT"`), `selected` (false), `enabled` (true), and `onClick(button, mouseButton)`. `style`, `colors` and `media` can override appearance. Media keys include `buttonCorner` and `buttonSurface`.

Optional `iconWidth` and `iconHeight` override the corresponding icon dimensions independently.

Methods are `SetLabel(text)`, `SetIcon(asset)` (resolved asset or `false`), `SetSelected(selected)`, `IsSelected()` (boolean), and native `SetEnabled(enabled)`. The button supports normal, hover, pressed, selected, selected-hover and disabled styling. Hiding clears transient hover and press state. Clicking does not set selection automatically.

### `UI:CreateIconButton([parent], [options]) → button`

Creates a native button with a centered icon. `parent` defaults to `UIParent`. It reuses Button's themed normal, hover, pressed, selected, selected-hover and disabled states. `onClick(button, mouseButton)` runs on enabled left-button clicks. `selected` defaults to false and `enabled` to true. Selection is consumer-controlled, and native `SetEnabled(enabled)` and `SetSelected(boolean)` updates are silent. Read selection with `IsSelected() → boolean`. The button adds no custom combat restrictions and provides no secure gameplay actions.

- `width` and `height` control the button. `iconWidth` and `iconHeight` override the corresponding icon dimensions independently, followed by square `iconSize`. Midnight Gold defaults to a 36 × 36 button and 24 × 24 icon. Native resizing retains the icon's explicit size, so allow room around it. `style`, `colors` and `media` support Button overrides, including `media.buttonCorner` and `media.buttonSurface`.
- `icon` accepts a texture path or file ID. `iconKey` defaults to `icon`; it selects the media key used for context, theme and fallback lookup. `SetIcon([texture])` resolves a new explicit override with the same key. Pass `nil` to resolve the configured key again, or `false` to hide the icon. `iconTint` accepts named normalized RGBA with optional `a`, or `false` to suppress theme tint. Button state alpha still applies.
- `tooltip` is an optional table of [Tooltip options](#dialog-and-tooltip). The button enables hover handling on that tooltip. Tooltip dismissal and timer cancellation follow the existing Tooltip owner lifecycle.

```lua
local help = UI:CreateIconButton(window.content, {
    iconKey = "icon.Help", tooltip = { body = "Toggle this button's selection." },
    onClick = function(button) button:SetSelected(not button:IsSelected()) end,
})
help:SetPoint("TOPRIGHT")
```

### `UI:CreateNavigationGroup([parent], [options]) → group`

Creates one button per `entries` item. Entries require a unique non-empty string `id`. Optional fields are `text` (defaults to ID), `icon`, `iconKey`, boolean `enabled`, and an `indicator` options table. The list defaults to empty. `button` supplies common button options, while the group supplies each entry's content, state and click handling. `selected` defaults to nil and must identify an enabled entry if present. `onSelect(id, previous, group)` accepts nil IDs when selection is cleared. Access an attached indicator through `group:GetButton(id).indicator`. The default placement reserves space at the right edge while visible. With custom placement, the author controls spacing. Standard text buttons also accept the same `indicator` options.

Use `GetButton(id)` to retrieve and anchor each member, `GetSelected()` for the current ID or nil, `Select(id, notify)` to change selection, and `SetEnabled(id, enabled)` to enable or disable a member. `Select(nil, notify)` clears selection. Unknown or disabled selections are rejected. `SetEnabled` returns whether the ID exists, and disabling the selected button clears selection silently. The group has no frame dimensions. Member buttons provide the visual states.

### `UI:CreateCard([parent], [options]) → card`

Creates a frame with a themed button surface. Options are `width`, `height` (theme, 230 × 102), `title`, `description` (strings, empty), `icon`, `iconKey`, `iconSize` (theme, 36), `enabled` (true), `onClick(card, mouseButton)`, and `style`, `colors`, `media`. Supply `switch = true` for a default switch or a switch options table. Omit it for no switch. `switchPosition` accepts `point`, `relativePoint`, `x` and `y`, relative to the card. The default comes from the theme's bottom-right anchor.

Use `SetTitle(text)`, `SetDescription(text)`, `SetIcon(asset)`, `SetEnabled(enabled)`, and `IsEnabled()`. `card.switch`, if present, is the switch button. `GetValue()` returns the switch boolean or nil, and `SetValue(value, notify)` forwards to it or returns false without one. The card surface and switch have independent interaction and availability. Disabling the card affects the surface. Supply an `indicator` options table to attach an indicator, available as `card.indicator`. Midnight Gold defaults to bottom-left, separate from the bottom-right switch. The default placement limits the description to the space above a visible indicator without changing card dimensions. For a custom placement, the author provides clearance.

```lua
local parent = window.content
local nav = UI:CreateNavigationGroup(parent, {
    entries = { { id = "display", text = "Display", indicator = { preset = "BETA" } } }, selected = "display",
})
local tab = nav:GetButton("display")
tab:SetPoint("TOPLEFT")
local card = UI:CreateCard(parent, { title = "Display", switch = true, indicator = { preset = "NEW" } })
card:SetPoint("TOPLEFT", tab, "BOTTOMLEFT", 0, -8)
local help = UI:CreateButton(parent, { text = "Help" })
help:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -8)
```

## Tabs and collapsible sections

### `UI:CreateTabControl([parent], [options]) → frame`

Creates a strip of themed Buttons and a content region containing one frame per page. `parent` defaults to `UIParent`. Supply `entries` as an ordered array of `{ id, text?, icon?, iconKey?, enabled?, createPage? }`. IDs are unique nonempty strings. `text` defaults to the ID. Icons use the standard Button media options. Set `enabled = false` on a tab to disable it. `selected` selects an enabled entry at creation, defaulting to the first enabled tab. An empty list or a list of all disabled tabs has no active page.

- `width`, `height`, `tabWidth`, `tabHeight`, `spacing`, `gap`, and `iconSize` are in UI units. Midnight Gold uses 360 × 160 overall, 108 × 32 tabs, a 4-unit spacing between tabs, an 8-unit gap before the content, and 20-unit icons. Use `orientation = "HORIZONTAL"` (default) or `"VERTICAL"`. The tabs keep their configured size. Leave enough room for the strip and page. `style`, `colors`, and `media` override the selected theme and Button defaults.
- Pages fill the control's `content` region by default. Populate them with `createPage(page, id)` or use `GetPage(id) → frame or nil` after creation. Set `lazy = true` to create only the first selected page at construction, then build each other page the first time it is selected. `GetPage` returns `nil` for a lazy page that has yet to open. Factories run when building the page and should populate its children. The consumer owns child layout, state, and behavior. Switching hides the old page, releases any remaining keyboard focus inside it, and retains the page and its children for the next visit.
- `GetSelected() → string or nil` reads the active ID. `Select(id[, notify]) → boolean` returns true for an effective selection change and rejects unknown, disabled, and already active IDs. `onSelect(id, previousId, tabControl)` fires after user-driven selection or when explicitly requested with `notify = true`. The initial selection is silent. Tab states are Button states, and the control adds no combat restriction for ordinary consumer UI.

```lua
local tabs = UI:CreateTabControl(window.content, {
    lazy = true,
    entries = {
        { id = "notes", text = "Notes", createPage = function(page)
            UI:CreateEditBox(page, { placeholder = "Write a note" }):SetPoint("TOPLEFT")
        end },
        { id = "about", text = "About" },
    },
})
tabs:SetPoint("TOPLEFT")
```

### `UI:CreateCollapsibleSection([parent], [options]) → frame`

Creates a themed Button header and a consumer-owned `content` frame. `parent` defaults to `UIParent`. Use `title`, optional `icon` or `iconKey`, and `iconSize` for the header label and icon. The selected theme supplies the expand/collapse indicator and Button states. Use `style`, `colors`, and `media` for appearance overrides.

- `width` controls the section width, with optional `headerWidth` and `contentWidth` for independent widths. `headerHeight`, `contentHeight`, and `gap` control vertical sizing. Midnight Gold starts expanded, 320 units wide with a 32-unit header, 72-unit content area, 6-unit gap, and 20-unit icon. Set `expanded = false` to start collapsed. The section height is the header alone when collapsed, or the header plus gap and content when expanded. `SetHeaderHeight(height)` and `SetContentHeight(height)` update layout. Use native positioning and section width setters, leaving room for the header icon, title and indicator.
- `IsExpanded() → boolean` reports state. `SetExpanded(expanded[, notify]) → boolean` returns true on a change. `onExpandedChanged(section, expanded)` runs after a header click changes the state or after a programmatic change with `notify = true`. `enabled = false` or `SetEnabled(false)` disables header input and leaves content under consumer control. `IsEnabled()` reports header availability. A section hidden by collapse cannot take pointer input and releases keyboard focus inside its content. Child widgets and values are retained. The control adds no combat restriction for ordinary consumer UI.
- Pass the same private `accordion = {}` token to sections that should allow at most one open section. Opening a section silently closes the previous one. The last initially expanded member wins. A directly requested change owns the expansion callback, while each section emits native `OnSizeChanged` when its bounds change. Anchor following controls to the section's bottom or use that size event to reflow your layout and call `scroll:SetContentHeight(totalHeight)`. For header-click accordion layouts, `onExpandedChanged` runs after both section changes and can update the scroll range once.

```lua
local details = UI:CreateCollapsibleSection(window.content, {
    title = "Details", expanded = false, contentHeight = 42,
})
details:SetPoint("TOPLEFT", tabs, "BOTTOMLEFT", 0, -8)
UI:CreateLabel(details.content, { text = "Consumer content" }):SetPoint("TOPLEFT")
```

## Radio groups

### `UI:CreateRadioGroup([parent], [options]) → frame`

Creates a single-selection group of themed radio buttons. `parent` defaults to `UIParent`. Supply `entries` as an ordered array of `{ value, label, enabled? }` tables. Values must be unique strings, numbers, or booleans. Labels are display strings and `enabled = false` disables an entry. `value` selects an enabled entry at creation. Otherwise the first enabled entry is selected, or `nil` if none exists. `enabled = false` disables group interaction while keeping the selection.

- `orientation` accepts `VERTICAL` or `HORIZONTAL`. Midnight Gold defaults to vertical and 240 units wide, with 32-unit `rowHeight`, 4-unit `spacing`, and 16-unit `indicatorSize`. Set `width`, `height`, `rowHeight`, `spacing`, and `indicatorSize` to override the selected theme. Without an explicit height, vertical groups use one row per entry plus spacing and horizontal groups use one row. The group divides the available space evenly along its orientation. Anchor and resize the group with native methods. Allow space for indicators and labels. `SetEntries` recomputes height from the constructor settings.
- `GetValue()` returns the selected value or `nil`. `SetValue(value[, notify]) → boolean` selects an enabled entry and returns true for a change. `SetEntries(entries[, notify]) → boolean` replaces the entries and returns whether selection changed. It retains a still-enabled selection and otherwise selects the first enabled entry or clears to `nil`. `SetEnabled(enabled)` and `IsEnabled()` manage group interaction. Programmatic selection remains available when the group is disabled.
- `onValueChanged(group, value)` runs once for an effective user-driven change. Programmatic updates are silent unless `notify` is true on a value or entries update. The group reuses Button interaction states with a circular indicator for selection. `style`, `colors`, and `media` override the `radioGroup` theme and its palette and widget media. Visibility follows the group and its parent. This control has no custom combat restrictions.

```lua
local settings = {}
local mode = UI:CreateRadioGroup(window.content, {
    entries = { { value = "short", label = "Compact" }, { value = "full", label = "Expanded" } },
    onValueChanged = function(_, value) settings.displayMode = value end,
})
mode:SetPoint("TOPLEFT")
```

## Switch and checkbox

| Constructor | Options and defaults |
| --- | --- |
| `UI:CreateSwitch([parent], [options]) → button` | `width`, `height` (theme, 72 × 28), boolean `value` (false), `enabled` (true), and `showLabels` (theme, true). Appearance overrides use `style`, `colors`, and `media` with keys `switchCorner` and `switchSurface`. |
| `UI:CreateCheckbox([parent], [options]) → button` | `width`, `height`, mark `size` (theme, 20), `text` (empty), boolean `value` (false), `enabled` (true), and `style`, `colors`, `media`. Without text, both dimensions default to size. With text, width defaults to the theme's 210 and height to the greater of mark size and theme height (28). |

Both use `GetValue() → boolean`, `SetValue(value, notify)`, native `SetEnabled(enabled)`, and optional `onValueChanged(button, value)`. Checkbox also supports `SetLabel(text)`. Changing the label leaves size under caller control. Both theme checked and unchecked, hover, pressed and disabled states. The switch animates only during transition and settles on hide. The checkbox mark scales down to fit its available box.

```lua
local toggle = UI:CreateSwitch(window.content, { value = true })
toggle:SetPoint("TOPLEFT")
local check = UI:CreateCheckbox(window.content, { text = "Show caption" })
check:SetPoint("TOPLEFT", toggle, "BOTTOMLEFT", 0, -8)
check:SetValue(true)
```

## Responsive grid

`UI:CreateResponsiveGrid([parent], [options]) → grid` creates a frame that lays out existing unprotected direct children, such as cards and ordinary WoW frames. Create the children with the grid as parent, then register them in display order. Anchor the grid or set its width explicitly. When neither `width` nor a theme width is supplied, the constructor starts with the parent's current width. The grid updates on width changes, child show or hide, and natural child height changes. It reconciles visibility again when shown.

| Option | Default and behavior |
| --- | --- |
| `minColumns`, `maxColumns` | 1 and 4. Positive integers. In flexible mode the grid can shrink items below their preferred width to reach the preferred minimum column count. If even one unit per column plus the gaps will not fit, it uses fewer columns. |
| `minItemWidth`, `maxItemWidth` | Preferred width 200 UI units and no upper limit. Supply a maximum at least as large as the preferred width. Pass `false` to clear the maximum. |
| `flexibleWidth` | `true`. Flexible items share the available row width, up to the maximum. Fixed items use `minItemWidth` and reduce the column count as space narrows. A single item can shrink to the available width. |
| `itemHeight` | Natural child height. A positive number assigns a consistent height. Use `false` to resume measuring each child's current height. |
| `spacingX`, `spacingY` | 12 UI units each. Row height follows the tallest item in the row, with no trailing vertical gap. |
| `alignment` | `"LEFT"`. Also accepts `"CENTER"` and `"RIGHT"`. Alignment applies to each row, including a partial final row. |
| `onLayoutChanged` | Optional `(grid, contentHeight, columns)` callback when the calculated height or column count changes. Use it to update scroll content height. |

`grid:AddChild(child) → ok[, reason]` appends an unprotected direct child. Duplicate registration is rejected. `grid:RemoveChild(child) → ok[, reason]` removes a managed frame and clears its layout anchors while it remains an unprotected direct child. Removal keeps the frame, its current size, visibility flag and widget state. Remove a child before reparenting it.

`grid:SetLayout(patch) → ok[, reason]` applies supplied layout options and reflows. Invalid patches leave the old layout intact. `grid:Refresh() → ok[, reason]` requests a new calculation. Use it after an explicit layout change beyond the watched geometry. Calls during layout return `false, "busy"`. A nested refresh request is delayed, and the callback only fires for a change in the reported metrics.

`grid:GetContentHeight() → height` and `grid:GetColumnCount() → columns` return 0 for an empty grid. Hiding an item excludes it from both calculations and preserves its order when shown again. The grid owns managed child anchors and dimensions during layout. The consumer owns the grid's own frame height, scrolling, and widget behavior.

## Scrolling

### `UI:CreateScrollBar([parent], [options]) → bar`

Creates an unanchored vertical bar for a consumer-managed value or scroll offset. `width` and `height` default to the theme (18 × 180), `min` to 0, `max` to 100, `value` to min, and `step` to the theme (1). Bounds must be ordered. A step of 0 enables continuous movement. `enabled` defaults to true. Appearance options are `style`, `colors`, `media.scrollCorner` for the rounded surfaces, and `media.scrollGrip` for the tintable grip texture. Pass `false` for `media.scrollGrip` to omit the grip.

- Set `thumbStyle = "slim"` or `thumbStyle = "grip"` to override the selected theme's `scrollBar.thumbStyle`. Midnight Gold defaults to Slim, a 4-unit thumb. Grip uses a 10-unit thumb with three centered lines. Both use a 4-unit track and an 18-unit interaction area by default. `style.trackWidth` and `style.thumbWidth` override the art widths in either style. `style.gripWidth`, `style.gripHeight`, and `style.gripOpacity` control the Grip detail. The centered detail scales down uniformly to fit narrower or shorter thumbs.
- `thumbMode` accepts `"fixed"` or `"proportional"`. With no explicit or themed mode, a supplied `visibleFraction` selects proportional behavior. Otherwise the standalone bar uses its fixed size. Proportional mode without a fraction starts at 1. `thumbSize`, `minThumbSize` and `maxThumbSize` are lengths (theme defaults 32, 18 and unbounded). A short track can reduce the thumb below its minimum.
- Use `GetValue()`, `SetValue(value, notify)`, `GetRange() → min, max`, `SetRange(min, max)`, `SetStep(step)`, `SetEnabled(enabled)`, `IsEnabled()` and `GetThumbMode()`. `SetThumbSize(length)` and `SetVisibleFraction(fraction)` switch modes. The fraction clamps to 0–1. Range changes clamp the value silently.
- `onValueChanged(bar, value)` receives an effective user change or a notifying setter. Optional `onMouseDown(bar)` receives an enabled left-button press and `onMouseWheel(bar, delta)` enables wheel delivery. Normal, hover, pressed and disabled thumb states are themed. A bar without usable travel becomes noninteractive and clears transient press state on hide.

### `UI:CreateScrollContainer([parent], [options]) → frame`

Returns `viewport`, `content`, and `scrollBar` fields. Put controls in `content` and adjust its height as needed. Options are `width`, `height`, `gap`, `scrollStep`, `smoothScroll`, `scrollDuration` (theme defaults 240 × 300, 4, 48, false and 0.16 s), `contentHeight` (minimum 1), `enabled` (true), `hideWhenFits` (false), and `scrollBar` (bar options table). The container owns the bar value, range, step and input handlers. It uses proportional thumbs by default.

Use `GetScroll() → offset`, `GetScrollRange() → maximumOffset`, `SetScroll(offset)`, `SetScrollStep(step)`, `SetContentHeight(height)`, `SetEnabled(enabled)`, and `IsEnabled()`. The gutter stays reserved when the bar is hidden. Native clipping and range changes drive the viewport. Both thumb styles support smooth wheel motion, which accumulates toward a destination. Reversing starts from the displayed offset. A direct scroll, range change, thumb interaction, disable or hide interrupts wheel animation. Pass `scrollBar = { thumbStyle = "grip" }` to opt in on a container. The demo's shared scroll preset uses Grip, fixed 32-unit thumbs, and 0.20-second wheel easing. Compare both styles under **Components → Layout → Compare scrollbar styles**.

```lua
local pane = UI:CreateScrollContainer(window.content, {
    width = 300, height = 180, contentHeight = 360, hideWhenFits = true,
})
pane:SetPoint("TOPLEFT")
UI:CreateButton(pane.content, { text = "Scroll content" }):SetPoint("TOPLEFT")
pane:SetScroll(24)
local bar = UI:CreateScrollBar(window.content, { min = 0, max = 10 })
bar:SetPoint("TOPRIGHT")
bar:SetValue(4)
```

## Slider and edit box

### `UI:CreateSlider([parent], [options]) → frame`

Options are `width`, `height` (theme, 260 × 42), numeric `min` (0), `max` (100), `step` (theme, 1, with zero for continuous movement), `value` (min), `text` (optional label), `enabled` (true), `showValue` (true), `formatValue(value) → string` for the static display, and `onValueChanged(slider, value)`. Use `style`, `colors`, and `media.settingsCorner` for visuals.

- Set `editableValue = true` for a numeric field when values are shown. Options `valueBoxWidth`, `valueBoxHeight`, and `valueBoxStyle` configure it. Enter commits a finite number. The setter clamps and snaps it. Invalid input, Escape, hiding and disabling restore the current value. `commitOnFocusLost` defaults to false. When true, ordinary blur commits valid text.
- `decimalPrecision` is an optional integer from 0 to 12. Stepped sliders infer decimal places from the step and range bounds. Continuous sliders and steps finer than the automatic fixed-decimal limit use seven significant digits by default. Formatting removes unnecessary fractional zeros, leaves the underlying number intact, and yields to `formatValue` for the static label.
- Methods are `GetValue()`, `SetValue(value, notify)`, `SetEnabled(enabled)`, and `IsEnabled()`. Equal bounds disable interaction. The slider has normal, hover, pressed and disabled styling.

### `UI:CreateEditBox([parent], [options]) → frame`

Options are `width`, `height` (theme, 240 × 30), string `value` and `placeholder` (empty), optional `maxLetters` (native limit), `enabled` (true), `style`, `colors`, and `media.settingsCorner`. Use `GetValue()`, `SetValue(value, notify)`, `SetEnabled(enabled)` and `IsEnabled()`. The native `input` supports focus and keyboard editing.

`onValueChanged(editBox, value)` receives user text changes or a notifying setter. `onEnter(editBox, text)` and `onEscape(editBox, text)` get the text captured before focus clears. `onFocusLost(editBox, reason)` receives nil for ordinary blur or `"enter"`, `"escape"`, `"hide"` or `"disable"` when the wrapper requests the change. The edit box themes normal, focused and disabled states. Hiding and disabling clear focus.

```lua
local slider = UI:CreateSlider(window.content, { min = 0, max = 1, step = 0.05, editableValue = true })
slider:SetPoint("TOPLEFT")
local input = UI:CreateEditBox(window.content, { placeholder = "Caption", maxLetters = 48 })
input:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -8)
slider:SetValue(0.75)
```

### `UI:CreateNumericStepper([parent], [options]) → frame`

Creates decrement and increment buttons around an editable numeric field. `parent` defaults to `UIParent`. `min` and `max` default to 0 and 100 and must be finite and ordered. `step` defaults to Midnight Gold's 1 and must be positive and finite. `value` starts at the minimum unless supplied. Values clamp to the range and snap to increments relative to `min`. Both endpoints remain reachable even when the last interval is shorter than one step. The relevant button disables at each bound, and a single-value range disables all user input.

- `decimalPrecision` accepts an integer from 0 to 12 and affects display only. Automatic precision follows the Slider formatter, including removal of trailing zeros. Enter commits. Escape, invalid input, hiding the field, and disabling the control restore the committed value. Set `commitOnFocusLost = true` to commit when focus otherwise leaves the field. Leaving unchanged display text preserves the exact committed value.
- `width`, `height`, `buttonWidth`, `buttonHeight`, `fieldWidth`, `fieldHeight`, and `gap` are in UI units. Midnight Gold uses 156 × 30 overall, 30 × 30 buttons, a flexible 30-unit-high field, and a 4-unit gap. A specified `fieldWidth` supplies the preferred field width and determines the default overall width when `width` is omitted. The children fit the available frame on resize. `style`, `colors`, `media` and `fieldStyle` can override the corresponding theme styling. Button states and field focus styling come from Icon Button and EditBox.
- `GetValue() → number`, `SetValue(value[, notify]) → boolean`, `SetEnabled(enabled)`, and `IsEnabled() → boolean` are available on the frame. `SetValue` returns true for an effective change. Programmatic updates are silent unless `notify` is true. `onValueChanged(stepper, value)` fires for effective user changes. `enabled = false` disables interaction at creation. Programmatic values remain available while disabled. The control adds no combat restrictions to the existing EditBox input lifecycle.

```lua
local settings = {}
local scale = UI:CreateNumericStepper(window.content, {
    min = 0.5, max = 1.5, step = 0.05, value = 1, decimalPrecision = 2,
    onValueChanged = function(_, value) settings.scale = value end,
})
scale:SetPoint("TOPLEFT")
```

## Charts

### `UI:CreateChart([parent], [options]) → frame`

Displays consumer-provided line series, grouped bars, or a pie. Chart data and its persistence belong to the consumer.

| Option | Contract |
| --- | --- |
| `type`, `width`, `height` | `"LINE"`, `"BAR"`, or `"PIE"`. Defaults to a 400 × 240 line chart in Midnight Gold. Native `SetSize` redraws the plot. |
| `data` | For line and bar charts, supply optional `categories` (strings at one-based indices) and `series` (an array of `{ label, color, values }`). `values` uses numeric category indices and may contain gaps. The number of slots is the greatest category or valid point index. Missing category names fall back to their indices. For pies, supply `segments` (an array of `{ label, color, value }`). Colors may be theme palette keys or normalized `{ r, g, b, a }` tables. Missing colors cycle through `seriesColors`. |
| `title`, `xLabel`, `yLabel`, `emptyText` | Optional chart title and axis captions. The x-axis is categorical. The y-axis caption appears above the plot. The theme supplies the empty message. |
| `yMin`, `yMax`, `ticks`, `grid` | Provide both finite, increasing bounds for an explicit y range. Omitted or invalid bounds use the data range. `ticks` sets the number of grid intervals, clamped to 1–10. Grid lines default to visible. |
| `legend`, `lineThickness`, `markers`, `markerSize`, `percentages` | Optional legend, line stroke and point controls, and pie percentage labels. Midnight Gold uses a visible legend, two-unit strokes, and five-unit markers. Single-point series retain a marker. Pie percentage labels default off. |
| `tooltips`, `formatValue(value, label, detail)` | Enable hover values for points, bars and pie segments. Off by default. The optional formatter returns a string. `detail` is the category label or pie percentage. Missing or failed formatting falls back to compact numeric text. |
| `style`, `colors` | Override the chart style and palette. `background`, `axisColor`, `gridColor`, `titleColor`, and `labelColor` accept palette keys or normalized RGBA. |

- `SetData(data)` replaces the dataset and redraws. `Refresh()` redraws the current dataset, including changes made by the consumer to its table. The chart never mutates the input.
- `SetAppearance(changes)` and `SetOptions(changes)` update the same supported display options, such as type, dimensions, visibility flags or colors. They merge supplied fields and return whether they changed. Use `SetData` to replace data, or set both bounds to `false` to return to automatic ranging.

Missing, nonfinite and restricted values are skipped before any numeric operations. Missing line points break the line. Missing bar points leave an empty slot. Bars use a zero baseline where the range includes zero. Values outside explicit bounds are drawn at the nearest edge and retain their original tooltip values. Automatic ranges expand constant data so the chart can still render it. Pies display only positive finite values and show the empty message when there is no positive total.

Charts reuse native lines, textures and labels on redraw. Pie slices are polygonal approximations using native texture vertices. Small slices may omit their percentage labels. The legend fits one row, displays a count for overflow when there is room, and shows the first entry at narrow widths. Very small frames may have insufficient plot area. Hover tracking runs only while the pointer is over a chart with tooltips enabled and stops on leave or hide.

```lua
local chart = UI:CreateChart(panel, {
    type = "BAR", title = "Simulated activity", tooltips = true,
    data = {
        categories = { "Mon", "Tue", "Wed" },
        series = {
            { label = "Planned", values = { 7, 9, 8 } },
            { label = "Actual", color = { r = 0.3, g = 0.6, b = 0.9 }, values = { 6, 8, 10 } },
        },
    },
})
chart:SetPoint("TOPLEFT", 12, -12)
```

## Data table and list view

### `UI:CreateDataTable([parent], [options]) → frame`

Creates a scrollable text-and-icon table. `parent` defaults to `UIParent`. Use one column for a list. Set `headers = false` to hide the fixed header strip. Scroll position, data and selection belong to the instance.

| Input | Contract |
| --- | --- |
| `columns` | Ordered nonempty array of `{ id, title?, width?, align?, sort?, compare? }`. Column IDs are unique nonempty strings. `title` defaults to the ID. Width is in UI units. Columns without widths share the remaining viewport width. Alignment is `LEFT`, `CENTER`, or `RIGHT`. A single `text` column titled `Name` is the fallback. |
| `rows` | Ordered array of `{ id, cells, icon?, iconKey?, enabled?, selectable? }`. IDs are unique nonempty strings or finite numbers. `cells` maps column IDs to strings or numbers. Missing cells are blank. `icon` or `iconKey` supplies an optional first-column icon. Disabled rows ignore input. Enabled rows with `selectable = false` can still receive right-click and double-click callbacks. |
| Dimensions and appearance | `width`, `height`, `rowHeight`, and `iconSize` are in UI units. Midnight Gold uses 380 × 220 overall, 26-unit rows, 17-unit icons, and a 28-unit header. `striped = true` enables alternating row backgrounds. `emptyText` replaces the theme's empty-list message. `style`, `colors`, and `media` apply theme overrides. |
| Selection and actions | `multiSelect = true` makes each left click toggle an eligible row. Single selection is the default. `onSelectionChanged(frame, ids)` receives a fresh array on effective user changes or on explicit notification. `onDoubleClick(frame, id, row)` and `onRightClick(frame, id, row)` are optional. `row` is the original consumer row. A right-click does not change selection. |

- `SetRows(rows)` replaces the displayed dataset and silently retains the selected IDs that still exist and are selectable. `SetColumns(columns)` replaces the columns. `Refresh()` rereads the current source rows, reapplies any active sort, and updates visible cells. Supply filtered row arrays through `SetRows`. Filtering out a row removes its selection, so consumers who need selection across filters can keep that state separately.
- `GetSelection() → array` returns selected IDs in display order. `SetSelection(ids[, notify]) → boolean` replaces the selection, ignoring invalid or ineligible IDs. Single selection takes the first eligible ID. `ClearSelection([notify]) → boolean` clears it. These setters return true on an effective change and are silent by default.
- `SetSort(id[, descending]) → boolean` enables sorting by a sortable column and returns true for a changed sort. Use `nil` to restore supplied row order. `GetSort() → id, descending` reports the active sort. A header click selects ascending order or toggles the active column. `sort = "text"` compares case-folded text. `sort = "number"` compares numbers and numeric strings, leaving missing and nonnumeric values last in both directions. `compare(leftValue, rightValue, leftRow, rightRow) → number` may replace either ordering. Return a negative number, zero, or a positive number. Ties keep the supplied row order. Sorting keeps source arrays and row records intact.
- `ScrollToRow(id) → boolean` brings an existing row into view and returns false for an unknown ID. The table reuses a pool sized to the visible area and retains frames up to the largest view used. Column widths exceeding the viewport are clipped from the right. The component has vertical scrolling, fixed row heights, and single-line cells. Editable cells, embedded widgets, horizontal scrolling, selection ranges, and column dragging are outside this API.

```lua
local supplies = UI:CreateDataTable(window.content, {
    columns = {{ id = "name", title = "Supply run", sort = "text" },
        { id = "units", title = "Units", width = 72, align = "RIGHT", sort = "number" }},
    rows = {{ id = "north", cells = { name = "North route", units = 12 } },
        { id = "south", cells = { name = "South route", units = 8 } }},
})
supplies:SetPoint("TOPLEFT")
supplies:SetSort("units")
```

## Dual-list selector

### `UI:CreateDualListSelector([parent], [options]) → frame`

An embedded selector with independently scrollable Available and Selected lists. `parent` defaults to `UIParent`. The same ID appears on only one side. Row highlights indicate which entries to transfer or reorder. Selected membership is the ordered value returned to the consumer.

| Options | Contract |
| --- | --- |
| `entries`, `selectedIDs` | `entries` is the complete catalogue in available-list order. Each record has a unique nonempty string or finite number `id`, a string `label`, and optional `icon` or `iconKey`. `selectedIDs` is an ordered array of entries initially on the Selected side. Duplicate and unknown selection IDs are ignored. Duplicate catalogue IDs are rejected. |
| `enabled`, `locked` on entries | Set `enabled = false` or `locked = true` to make the row ineligible for user transfers and reordering. Locked and disabled rows stay on their current side during user operations and block reordering across them. Programmatic setters remain authoritative so consumers can restore the full state. |
| `multiSelect`, `doubleClickTransfer`, `reorder` | All default to false. `multiSelect` toggles row highlights on click. `doubleClickTransfer` lets an enabled row move by double-click. `reorder` adds Up and Down buttons for highlighted Selected rows. Each press moves eligible rows one position while preserving their relative order. |
| Titles and dimensions | `availableTitle`, `selectedTitle`, `availableEmptyText`, `selectedEmptyText`, and `showCounts` customize display. `width` and `height` default to 480 × 220 UI units in Midnight Gold. The lists divide available width equally around the button column. Use native frame anchors and resizing. Leave room for both labels, scrollbars, and the full button stack, especially when reordering is enabled. |
| `onValueChanged(frame, ids)` | Receives a fresh ordered array once per effective user transfer or reorder. Row highlights alone do not invoke it. `style`, `colors`, and `media` customize the two lists, labels, and buttons. |

The single arrows transfer highlighted entries. The double arrows transfer all eligible entries, regardless of highlighting. Entries moving into Selected append in their source order. Entries moving back appear in catalogue order. Successful transfers highlight moved entries in the destination according to its selection mode and reveal the first moved row. Unavailable actions disable their buttons.

- `GetSelectedIDs() → array` returns a fresh ordered array of Selected IDs.
- `SetSelectedIDs(ids[, notify]) → boolean` replaces membership and order. Invalid selection IDs are ignored. The return value reports an effective membership or order change.
- `SetEntries(entries[, notify]) → boolean` replaces the catalogue and retains selected IDs still present, in their current order. An invalid catalogue leaves the existing state intact. The return value reports an effective change to the selected IDs. Row highlights are retained when the rows remain eligible on the same side.

Programmatic changes are silent unless `notify` is true. Source records remain consumer-owned. The selector has no native drag handle and uses the existing Data Table scrolling behavior.

```lua
local selector = UI:CreateDualListSelector(window.content, {
    entries = {{ id = "distance", label = "Distance" }, { id = "pace", label = "Pace", locked = true }},
    selectedIDs = {"pace"}, multiSelect = true, reorder = true, showCounts = true,
})
selector:SetPoint("TOPLEFT")
```

## Tree view

### `UI:CreateTreeView([parent], [options]) → frame`

A vertically scrollable text-and-icon hierarchy with single selection. `parent` defaults to `UIParent`. Provide `nodes` as an ordered array of root nodes, each with optional nested `children` arrays. A node has a unique nonempty string or finite number `id` and a string `label`. Optional fields are `icon` (path or file ID), `iconKey`, `expanded`, `enabled`, and `selectable`. `expanded = true` opens a new branch initially. `enabled = false` disables input on that node. `selectable = false` prevents selection while leaving an enabled node's branch toggle and optional action callbacks available. Pass `selected = id` for initial selection.

- `width`, `height`, `rowHeight`, `indent`, and `iconSize` are in UI units. Midnight Gold uses 320 × 220 overall, 28-unit rows, 18-unit indentation, and 17-unit icons. Use `connectionLines = true` to draw branch lines. `emptyText` overrides the theme's empty message. `style`, `colors`, and `media` customize appearance.
- `SetNodes(nodes)` validates and replaces the hierarchy. It rejects duplicate IDs, cycles, and shared node records without altering the current tree. Existing branches retain expansion state by ID, including collapsed branches. Valid selected IDs are retained even if an ancestor is collapsed. Replacing data silently clears a missing, disabled, or nonselectable selection.
- `GetSelection() → id or nil` reads the selection. `SetSelection(id[, notify]) → boolean` changes it, with `nil` clearing it. `onSelectionChanged(tree, id, node)` runs for an effective user change or explicit notification. `node` is the consumer's original record, or `nil` when selection clears.
- `IsExpanded(id) → boolean`, `SetExpanded(id, expanded[, notify]) → boolean`, `GetExpandedIDs() → array`, `ExpandAll([notify]) → boolean`, and `CollapseAll([notify]) → boolean` manage branches. The expanded IDs are returned in tree order, including branches beneath collapsed ancestors. `onExpansionChanged(tree, id, expanded)` runs after an effective user toggle or explicit programmatic notification. A notified bulk operation reports each changed branch in tree order after updating the view. Programmatic expansion also applies to disabled branches.
- `ScrollToNode(id) → boolean` scrolls a node into view when its ancestors are expanded. It returns false for a hidden or unknown ID. Optional `onDoubleClick(tree, id, node)` and `onRightClick(tree, id, node)` notify the consumer without supplying any node action. Right-click does not change selection.

Tree View reuses the visible row frames and keeps consumer node tables intact. It uses single-line, fixed-height rows and limits deep indentation to the space available. The initial API omits horizontal scrolling, editing and drag-and-drop reordering.

```lua
local routes = UI:CreateTreeView(window.content, {
    connectionLines = true,
    nodes = {{ id = "routes", label = "Simulated routes", expanded = true,
        children = {{ id = "north", label = "North" }, { id = "south", label = "South" }} }},
})
routes:SetPoint("TOPLEFT")
routes:SetSelection("north")
```

## Status bar

### `UI:CreateStatusBar([parent], [options]) → frame`

A display-only native status bar. `parent` defaults to `UIParent`. Use `min`, `max`, and `value` to set the initial range and progress. The defaults are 0–100 at the minimum. Ranges must be finite and ordered. Values clamp to the range. Equal endpoints report that value and render an empty bar.

| Options | Behavior |
| --- | --- |
| `width`, `height`, `orientation`, `reverseFill` | UI units and `HORIZONTAL` or `VERTICAL`. Midnight Gold defaults to 240 × 22 and horizontal. Reverse fill is off by default. Use native frame anchors and resizing. |
| `fillColor`, `fillOpacity`, `backgroundColor`, `backgroundOpacity`, `border`, `borderWidth` | Palette keys or normalized `{ r, g, b, a? }` colors. Opacity multiplies the color's alpha. Midnight Gold uses antique gold fill, gunmetal background, and a 1-unit antique-gold border. Set `border = false` to omit the border. `style` and `colors` allow theme overrides. |
| `texture` | Native path, file ID, or `{ lsm = "statusbar", name = "…" }` resolved via the `statusBarTexture` media key. An unresolved registration uses normal media fallback. If the native widget rejects a texture, the bar tries the resolved default and the Midnight Gold stock texture. |
| `text`, `font`, `fontSize`, `textColor`, `justifyH`, `justifyV`, `formatValue` | Text is hidden by default. Use a string for static text, `true` for a value display, or provide `formatValue(displayed, min, max) → string or nil`. A formatter enables text unless `text` is explicitly false. Font options follow Label, including optional LibSharedMedia font references. Midnight Gold centers the overlay. |
| `smooth`, `duration` | Immediate updates are the default. Enable `smooth = true` for value transitions, with a default duration of 0.25 seconds. The animation tracks the currently displayed value when retargeted. |

- `GetRange() → min, max`, `GetValue() → number` and `GetDisplayedValue() → number` read the current range, logical target and live display. `SetRange(min, max) → boolean` rejects invalid ranges and applies valid changes immediately, clamping the target. `SetValue(value[, smooth]) → boolean` rejects non-finite values and returns true for a changed target. The optional argument overrides the constructor's animation mode for that call.
- `SetFillColor(color[, opacity])` and `SetBackground(color[, opacity])` update appearance. Omitted opacity uses the theme default. `SetFillTexture([texture]) → boolean` applies a new media override or restores normal media resolution when omitted. It returns false when a native-rejected asset required a fallback. `SetText(text)` accepts a string, `true` to restore formatted values, and `false` or `nil` to hide the overlay.
- Completion, an immediate value or range change, and hiding the bar stop the animation. Hiding settles at the target, and writes while hidden render immediately. The bar has no idle `OnUpdate`, input capture, or gameplay tracking.

```lua
local progress = UI:CreateStatusBar(window.content, {
    value = 35, smooth = true,
    formatValue = function(value, min, max) return ("%.0f%%"):format((value - min) / (max - min) * 100) end,
})
progress:SetPoint("TOPLEFT")
progress:SetValue(70)
```

## Minimap button

### `UI:CreateMinimapButton([options]) → handle[, reason]`

Creates a minimap launcher with an explicitly selected backend. `UI:IsMinimapButtonBackendAvailable([backend]) → available[, reason]` reports current library registration through LibStub. Availability can change before construction. Existing handles keep their chosen backend.

| Backend | Intended responsibility |
| --- | --- |
| `"native"` | Default. Independent, themed minimap button under consumer control, with no broker dependencies. |
| `"ldb"` | Independent native button with optional LibDataBroker integration for publishing or attaching a broker object. |
| `"dbicon"` | Delegates rendering and interaction to LibDBIcon, which requires LibDataBroker. Recommended when minimap collector discovery is a requirement. |

LDB registration alone does not guarantee collector discovery of the minimap frame. Collector discovery is optional for native buttons. Stable frame naming and collector-aware placement are deferred enhancements. HidingBar discovered the LibDBIcon backend in the Forever test. See the [collector research](MinimapCollectorResearch.md) for the scope of that result.

| Option | Contract |
| --- | --- |
| `backend`, `fallback` | `"native"`, `"ldb"`, or `"dbicon"`. Missing libraries return `nil, "missing-ldb"` or `nil, "missing-dbicon"` unless the caller explicitly requests `fallback = "native"`. A bad backend returns `nil, "invalid-backend"`. The constructor also returns a reason for invalid options, a missing minimap, or a duplicate registration. |
| `icon`, `iconKey` | Texture path, file ID, or supported media reference. Uses the context/theme `minimapIcon` key by default. An attached broker supplies its icon when the caller provides no explicit override. |
| `size`, `width`, `height`, `iconSize`, `iconWidth`, `iconHeight` | Native and LDB outer and artwork dimensions in UI units. Explicit per-axis dimensions win over the square size. Midnight Gold uses 34 × 34 with 20 × 20 artwork. LibDBIcon accepts square size and icon size only when its respective public methods are available. |
| `position`, `shown`, `locked`, `enabled` | Degrees counterclockwise from the right edge, normalized to `[0, 360)`. Native defaults to 225°, shown, unlocked and enabled. A LibDBIcon handle reads visibility, locking and angle from the supplied settings when no explicit values are passed. Its API has no enabled-state operation. |
| `minimap`, `edgeOffset`, `style`, `colors`, `media` | Native/LDB target defaults to `Minimap`. The theme supplies the five-unit offset beyond its half-width and half-height, with a round Icon Button and context media resolution. |
| `onClick(handle, mouseButton, sourceFrame)`, `tooltip` | Native/LDB accepts left and right clicks and optional themed Tooltip content. The native LDB button delegates to the attached broker's `OnClick` when no callback was supplied. A launcher created by libOUS can publish this callback and title/body/lines for external broker displays. LibDBIcon uses the broker's own callbacks and native tooltip. |
| `onPositionChanged(handle, angle)` | Native/LDB emits once after an effective user drag or an explicitly notifying setter. LibDBIcon owns its drag handling and updates its settings table. |
| `broker`, `name`, `registerLauncher`, `label`, `settings` | Optional integration options. Pass a registered broker object or find it by name. LDB can also use an unregistered object locally. To publish a new launcher, specify a unique `name` and `registerLauncher = true`. A supplied unregistered table is copied for registration. Callbacks and attributes of existing objects are preserved. For LibDBIcon provide a registered broker with an icon, or opt into launcher registration. Pass a consumer-owned `settings` table for `minimapPos`, `hide`, and `lock`, or omit it for session-only defaults. |

- `GetBackend()`, `GetBroker()`, and `GetFrame()` return the active backend name, broker object if attached, and the backend's button frame.
- `Show()`, `Hide()`, and `IsShown()` control the minimap button. Published launchers remain available to broker displays.
- `GetPosition()`, `SetPosition(angle[, notify]) → changed[, reason]`, and `RefreshPosition()` retrieve, restore or recompute placement. Setters are silent by default. `notify` applies only to the native implementation. Call `RefreshPosition` after programmatic map shape or size changes while the button stays visible.
- `SetLocked(locked)` and `IsLocked()` control dragging independently of clicking. `SetEnabled(enabled)` and `IsEnabled()` apply to native and LDB. On LibDBIcon they return an unsupported reason.
- `SetIcon(asset) → applied[, reason]` changes the button artwork. Native and LibDBIcon use public widget or library APIs. For a launcher created by libOUS, an explicit update also changes the published icon. The local artwork of an attached consumer broker can change while its external icon stays under consumer control.

Native drag runs only while the left button is dragging. Locking, disabling, or hiding stops native drag. The native backend supports round, square, and standard mixed-corner `GetMinimapShape` values, with round as the default. LibDBIcon controls its own shape, drag, tooltip, settings updates, and appearance. Duplicate LibDBIcon names return `nil, "duplicate-dbicon"`. Hide and reuse the desired handle after creation. Neither backend creates SavedVariables.

```lua
local launcher = assert(UI:CreateMinimapButton({
    position = preferences.launcherAngle,
    tooltip = { title = "Configuration", body = "Left-click to open settings." },
    onClick = function(_, button) if button == "LeftButton" then window:Show() end end,
    onPositionChanged = function(_, angle) preferences.launcherAngle = angle end,
}))
```

## Data Broker Bar

### `UI:CreateBrokerBar([parent], [options]) → frame | nil, reason`

Creates a display for author-supplied entries and optional existing LibDataBroker objects. The parent defaults to `UIParent`. Anchor the returned frame using `SetPoint`. Optional `id` values are nonempty strings or finite numbers, scoped to the consumer context. Duplicate IDs fail explicitly. `UI:GetBrokerBar(id)` returns a named bar or `nil`. Entry IDs follow the same rules within each bar. Use separate IDs to display the same broker more than once.

| Options | Behavior and Midnight Gold defaults |
| --- | --- |
| `entries`, `shown` | Ordered array of initial entry definitions. The bar is shown by default. |
| `width`, `height`, `orientation` | 480 × 34 UI units, `"HORIZONTAL"`. Use `"VERTICAL"` to map Left, Center and Right to top, center and bottom. |
| `padding`, `spacing`, `entryPadding`, `iconGap` | 4 units around the bar, 4 between entries without a separator, 5 inside entry ends, 4 between an icon and text. |
| `iconSize`, `iconWidth`, `iconHeight`, `showIcon`, `showLabel`, `showText` | Icons default to 18 units square. Separate dimensions override the square size. All three content channels are enabled by default. |
| `showEntryBackground`, `showEntryHover` | Both default to `true`. Disable the idle entry background for a seamless bar. Hover and pressed surfaces can still appear over seamless entries. Set `showEntryHover = false` to suppress the surface change on hover and press. Both options can be changed through `SetAppearance`. |
| `font`, `fontSize`, `fontFlags`, `color` | The button's native theme font, 12 units, empty flags, and theme button state ink. An explicit color overrides enabled text ink. |
| `background`, `backgroundColor`, `border`, `borderColor`, `borderThickness`, `opacity` | Solid panel background and a one-unit antique gold border at full opacity. A zero border thickness removes the edge. For artwork use a background texture and a compatible backdrop edge strip. |
| `separator`, `separatorFont`, `separatorFontSize`, `separatorColor`, `separatorOpacity`, `separatorSpacing` | Defaults to no separator, the secondary label font, 12 units, secondary text color, full opacity and 3 units on each side. The separator accepts plain text and native inline atlas markup. It replaces the ordinary within-group gap when it has measurable content. |
| `movable`, `locked` | Left-drag free background space by default. Set `movable = false` to opt out or `locked = true` to start locked. Dragging is screen-clamped, session-only and stops on dismissal or combat entry. |
| `style`, `colors` | Optional appearance defaults and palette overrides. Explicit top-level appearance options precede `style`, the selected theme and Midnight Gold. |

Each entry requires an `id` and accepts `alignment` (`"LEFT"` by default, `"CENTER"` or `"RIGHT"`), `icon`, `label`, `text`, `value`, `tooltip = { title, body, lines, position }`, `onLeftClick`, `onRightClick`, `shown` and `enabled` (both true by default). Display values can be strings, finite numbers or booleans. A label precedes text or value when both are shown. Icons accept texture paths, file IDs, or `false` to suppress the asset. `appearance` can override `width`, `height`, the icon dimensions, the three content visibility flags, `font`, `fontSize`, `fontFlags` and `color`. Colors can be theme palette keys or normalized `{ r, g, b, a? }` tables. Use an optional LibSharedMedia reference for a font, backdrop or border.

Native click callbacks receive `(bar, id, entryButton)`. Disabled, hidden and overflowed entries do not invoke clicks. Layout reserves the center group first and centers it across the full usable length. The sides share the remaining lengths on either side. When there is no center and only one side has entries, that side can use the full length. Each group displays the longest ordered prefix that fits. Overflowed entries remain in the data, and separators appear only between displayed entries within one group. There is no overflow menu.

An entry's `appearance.showBackground` and `appearance.showHover` override the corresponding bar flags. These settings affect the entry fill, edge and surface texture. Icons, labels, hit areas, clicks and tooltips keep their existing behavior. Use `GetVisibleEntries()` after insertion to tell whether a successfully added entry fits.

`UI:FormatBrokerBarAtlas(name[, width[, height]]) → markup | nil, reason` takes an atlas name and returns the native inline markup string. Width and height are positive integer UI units. Width defaults to 12 and height defaults to the resolved width. An unavailable atlas or invalid input returns `nil, reason`. Assign the returned string to `separator` at creation or through `SetAppearance`.

The `separator` option takes plain text, raw inline markup such as `|A:Professions-ChatIcon-Quality-Tier5:12:12|a`, or a mix of the two. A Lua expression such as `CreateAtlasMarkup(...)` is treated as text. The bar measures the rendered content for layout and overflow, skips unavailable atlas runs, and uses ordinary entry spacing when the result has no measurable content. Text follows the configured separator color. Atlas artwork follows native inline coloring, and separator opacity applies to the whole run. [Demo atlas workflow](Integration.md#atlas-separators-in-the-demo)

| Bar method | Behavior |
| --- | --- |
| `AddEntry(entry)`, `InsertEntry(position, entry)` | Append or insert at a one-based position in the entry's alignment group. |
| `UpdateEntry(id, patch)`, `RemoveEntry(id)`, `ClearEntries()` | Update supplied fields, remove one entry or clear the bar. Updates preserve identity and position. Use `MoveEntry` for alignment changes. Supply `false` to suppress `icon`, `label` or `tooltip`, or to detach an optional `broker`. |
| `MoveEntry(id, alignment[, position])` | Move or reorder to a final one-based position in the target group. Omit the position to append there. |
| `GetEntry(id)`, `GetEntries([alignment])`, `GetOrder([alignment])` | Return an entry snapshot, a list of snapshots, or a list of IDs. Without an alignment, lists are in Left, Center, Right order. |
| `SetEntryShown(id, shown)`, `GetVisibleEntries()` | Change entry visibility or get the displayed IDs. A hidden bar returns an empty visible list. |
| `GetBarID()`, `SetAppearance(patch)`, `SetLocked(locked)`, `IsLocked()` | Read the optional ID, update appearance and dimensions, or manage dragging. Locking stops current movement. The entry button style and its interaction palette are creation settings. |
| `Refresh()` | Refresh content and layout, including optional media resolved since creation. Native `SetSize`, `Show` and `Hide` are supported. |
| `AddBroker(name[, entry[, position]])` | Add a consumer view of an existing LDB object or wait for it to register. Uses `name` as the entry ID by default. `UI:ListBrokers()` returns sorted supported names or an empty array. |

Entry insertion, updates, movement, removal, visibility and broker addition return `true` or `false, reason`. A broker entry reads its icon, label, text or value when the respective entry field is absent. Clicks fall through to the broker's `OnClick(entryButton, mouseButton)` when no consumer callback handles that button. Without custom tooltip data, a broker's `OnEnter(entryButton)` takes precedence over `OnTooltipShow(GameTooltip)` and the matching hover ends with `OnLeave(entryButton)` if supplied. libOUS releases subscriptions when the bar hides or no longer has shown broker entries. LDB callback code remains broker-owned. The frame, placement and any SavedVariables remain consumer-owned.

```lua
local bar = assert(UI:CreateBrokerBar(UIParent, {
    id = "Travel", width = 300, separator = "|",
    entries = {
        { id = "route", label = "Route", text = "North" },
        { id = "stops", label = "Stops", value = 2 },
        { id = "status", text = "Ready", alignment = "RIGHT" },
    },
}))
bar:SetPoint("TOP", UIParent, "TOP", 0, -20)
bar:UpdateEntry("stops", { value = 3 })
local markup = UI:FormatBrokerBarAtlas("Professions-ChatIcon-Quality-Tier5", 12, 12)
if markup then
    bar:SetAppearance({ separator = markup })
end
```

## Anchor selector

### `UI:CreateAnchorSelector([parent], [options]) → frame`

Creates a themed 3 × 3 grid for choosing one of the nine WoW anchor tokens. Directional glyphs identify the edges and corners, and a diamond marks the center in Midnight Gold. Apply the returned token to a consumer-owned frame or appearance setting as needed.

| Option | Contract |
| --- | --- |
| `value`, `enabled` | Initial anchor and interaction state. The default anchor is `"CENTER"`, also used for an invalid initial value. The grid is enabled by default. |
| `buttonSize`, `spacing`, `width`, `height` | Preferred square button size, gap, and overall dimensions in UI units. Midnight Gold uses 28-unit buttons with a four-unit gap. Without explicit or themed overall dimensions, the grid derives them from the button size, spacing and optional label. It shrinks square buttons and gaps as needed when resized. |
| `showLabel`, `tooltips` | Enable the selected-position caption or hover tooltip on each button. Both are off by default. |
| `onValueChanged(frame, anchor)` | Fires once for each effective user selection, or when expressly requested by the caller. |
| `style`, `colors`, `media` | Optional `anchorSelector` style, palette and button-media overrides. |

`GetValue()` returns the current token. `SetValue(anchor[, notify]) → changed` accepts `TOPLEFT`, `TOP`, `TOPRIGHT`, `LEFT`, `CENTER`, `RIGHT`, `BOTTOMLEFT`, `BOTTOM`, and `BOTTOMRIGHT`. Invalid or unchanged values return false. Programmatic changes are silent by default and remain available while disabled. Use `SetEnabled(enabled)` and `IsEnabled()` to control user interaction.

```lua
local placement = UI:CreateAnchorSelector(panel, {
    value = "CENTER", showLabel = true, tooltips = true,
    onValueChanged = function(_, anchor) icon:SetCooldownText({ anchor = anchor }) end,
})
placement:SetPoint("TOPLEFT")
```

## Item and spell icon

### `UI:CreateItemSpellIcon([parent], [options]) → button`

Creates a themed Icon Button that displays an item, spell, or consumer-supplied texture. It uses native icon artwork, optional native quality colors and an opt-in native tooltip. Consumers own actions, quantities and cooldown data.

| Option | Contract |
| --- | --- |
| `item`, `spell` | Select one source. `item` takes precedence when both are supplied. Item identifiers are positive integer IDs, raw `item:` payloads, or standard bracketed item hyperlinks with optional WoW color markup. Spell identifiers are positive integer IDs. The widget accepts static identifiers supplied by the consumer. |
| `texture`, `media` | `texture` overrides native artwork through the `itemSpellTexture` media key and accepts a texture path, file ID, or a supported explicit media reference. `media.itemSpellPlaceholder` overrides the unresolved placeholder. Texture resolution checks whether the client recognizes an asset. |
| `size`, `width`, `height` | Outer dimensions in UI units. The per-axis option overrides `size`, followed by the theme's per-axis value and square default. Midnight Gold uses 44 × 44. |
| `iconSize`, `iconWidth`, `iconHeight` | Optional artwork dimensions. The per-axis option overrides `iconSize`. The artwork defaults to filling the inset area and shrinks to fit when the button is resized. |
| `qualityBorder`, `count`, `tooltip` | Optional item-quality border, consumer-supplied stack count and native item or spell tooltip. The border and tooltip are off by default. A positive count is rounded down for display. Other counts hide the overlay. |
| `enabled`, `selected`, `highlighted`, `desaturated` | Initially enabled, with selection, highlight and desaturation off by default. Selection uses Icon Button styling. Highlight adds a separate theme-colored overlay while enabled. |
| `cooldownSwipe`, `cooldownText` | The native swipe is on by default. Set `cooldownSwipe = false` for text-only presentation. `cooldownText` accepts a boolean or the configuration table described below. Cooldown text is off by default in Midnight Gold. |
| `style`, `colors` | Optional overrides for the `itemSpellIcon` style and palette. |
| `onClick(button, mouseButton, kind, identifier)` | Invoked for an enabled left click. `kind` is `"item"`, `"spell"`, or `nil`. `identifier` is the submitted ID or normalized item payload, or `nil` for malformed or cleared sources. Available data is independent of clickability. |

- `SetItem(item)` and `SetSpell(spell)` replace the source. Passing `nil` clears the identifier. `GetSource() → kind, identifier` returns the current source.
- `SetTexture(texture)` changes the artwork override. Pass `nil` to remove the explicit override and return to normal resolution. Source changes retain the override, stack count and cooldown.
- `SetCount(count)`, `SetQualityBorder(enabled)`, `SetHighlighted(enabled)`, `SetDesaturated(enabled)`, and `SetTooltipEnabled(enabled)` update the overlays and interaction. The button also provides `SetEnabled`, `IsEnabled`, `SetSelected`, and `IsSelected`.
- `SetCooldown(startTime, duration[, modRate]) → applied` accepts ordinary finite numbers on the `GetTime()` time base. Start and duration must be nonnegative and rate must be positive, defaulting to 1. Zero duration or `ClearCooldown()` clears the native swipe. Invalid or secret input returns false and leaves the current swipe intact.
- `SetCooldownSwipe(enabled)` toggles the native swipe without resetting the timer. `SetCooldownText(enabledOrOptions)` toggles the counter or merges the options below into its current configuration. Changes apply immediately during a visible cooldown.

| Cooldown text option | Contract |
| --- | --- |
| `enabled` | Show the custom counter. Setting appearance options alone retains the current enabled state. |
| `anchor`, `offsetX`, `offsetY` | Anchor to the matching point on the icon artwork. Supports `TOPLEFT`, `TOP`, `TOPRIGHT`, `LEFT`, `CENTER`, `RIGHT`, `BOTTOMLEFT`, `BOTTOM`, and `BOTTOMRIGHT`. Offsets use UI units. Midnight Gold uses `CENTER` and zero offsets. |
| `font`, `fontSize`, `fontFlags` | Font asset path, file ID, or explicit LibSharedMedia font reference. Resolution uses the `itemSpellCooldownFont` media key and falls back to the theme font. Set `font = false` to use the theme font object directly. Midnight Gold uses 14 UI units and `"OUTLINE"`. Use an empty flag string to remove the outline. |
| `color`, `opacity` | RGBA table or theme palette key, plus opacity from 0 to 1. Opacity multiplies the color's alpha. Midnight Gold defaults to opaque white. |
| `format(remainingSeconds, button) → string` | Optional display formatter. Omitting it uses rounded-up hours at 3,600 seconds, minutes at 60 seconds, and whole seconds below that. Pass `format = false` to restore the default. Errors or non-string results use default formatting. |

The counter reads timing from the native cooldown frame for the consumer's supplied values. It refreshes at most once per second with the default format or ten times per second with a custom formatter, and stops when the icon is hidden, the timer expires, or the cooldown is cleared. Showing the icon again refreshes the time without restarting the cooldown. The native countdown is suppressed. Counter and stack text are separate overlays. Choose offsets that keep them readable if both use the same corner.

When item metadata is uncached, available native artwork can render immediately. Otherwise the placeholder appears until artwork is available. The widget requests item data and reads the current source on a matching successful load event. Replacing the source prevents a stale response from changing the icon. An unsuccessful load leaves the current artwork or placeholder in place until the consumer sets the source again. Native tooltips require usable data. They close on pointer exit, source replacement, disable, or owner hide, and leave tooltips owned by other frames alone.

Retail and Forever expose the same presentation APIs used here. Both source trees restrict passing secret arguments to the native cooldown setter from addon code. Supply public values, such as a simulated timer. Source and appearance setters are silent, and the widget installs no secure actions or gameplay tracking.

```lua
local icon = UI:CreateItemSpellIcon(panel, {
    item = 6948, size = 48, qualityBorder = true, count = 3, tooltip = true,
    cooldownText = { enabled = true, anchor = "TOP", offsetY = -2 },
})
icon:SetPoint("TOPLEFT", 12, -12)
icon:SetCooldown(GetTime(), 5)
```

For an appearance editor, keep the live icon, Anchor Selector, text and swipe switches, and test action visible. Use themed separators to divide the preview from settings. Put font size and color first, then group font previews, outline, offsets, and opacity in a Collapsible Section. Apply appearance changes to the existing icon, and let the test action alone start a new cooldown. The demo uses a movable dialog with a scrollable settings region and a Reset appearance action. The layout and persistence belong to the consumer.

## Keybind input

### `UI:CreateKeybindInput([parent], [options]) → frame`

Creates a themed binding display, capture button and clear action. The component returns a binding value for the consumer. Binding application, conflict checking and persistence belong to the consumer.

| Option | Contract |
| --- | --- |
| `value` | Initial binding string or `nil` for unbound. An empty string also means unbound. |
| `width`, `height`, `labelWidth` | UI units. Midnight Gold defaults are 300 × 32 with up to 120 units for the optional label. Explicit options override theme defaults. The label is capped at half the available width. |
| `label`, `unboundText` | Optional label and override for the theme’s unbound caption. |
| `enabled`, `allowMouse` | Enabled by default. Mouse capture is opt-in and accepts `BUTTON3` through `BUTTON31` when clicked on the active capture button. Left click starts or cancels capture, and right click is reserved. |
| `formatValue(value, frame)` | Optional display formatter for a bound value. A `nil` result uses native `GetBindingText`, with the binding string as the final fallback. |
| `validate(frame, value)` | Optional validator for effective changes, including initialization, programmatic changes and clearing to `nil`. Return true to accept or false with an optional reason string. Capture stays open after rejection and displays the reason or the theme’s invalid-binding caption. |
| `onValueChanged(frame, value)` | Receives one notification per effective key capture or clear, and for programmatic changes that explicitly request notification. |
| `style`, `colors`, `media` | Optional overrides for the `keybindInput` style, palette and media. The capture and clear buttons inherit the corresponding selected-theme Button styles. |

Values use uppercase WoW key tokens in `ALT-CTRL-SHIFT-KEY` order, omitting unused modifiers. For example, `"shift-ctrl-f"` normalizes to `"CTRL-SHIFT-F"`. Modifier-only input is ignored during capture. Escape is reserved for cancellation. Meta chords, mouse wheel, and gamepad input are outside this component’s capture support. Some client or operating-system shortcuts may never reach the widget.

- `GetValue()` returns the normalized binding or `nil`.
- `SetValue(value[, notify]) → changed[, reason]` and `Clear([notify]) → changed[, reason]` are silent by default. They return true for an effective change, false for an unchanged or rejected value, and an optional reason for rejection. Successful submission ends capture even when the value is unchanged.
- `SetEnabled(enabled)` and `IsEnabled()` control interaction. Disabling cancels capture and programmatic updates remain available.
- `BeginCapture() → started`, `CancelCapture() → cancelled` and `IsCapturing()` expose the capture lifecycle. Use `BeginCapture` from explicit consumer interaction, such as a separate button.

Capture releases any current edit-box focus and consumes keyboard input while active. Starting another capture dismisses the current listener, including across consumer contexts. Escape, an outside mouse-down, a second click on the capture button, hiding the input or its owner, disabling the input, and combat entry dismiss capture without changing the stored value. A successful clear commits the unbound value. Capture cannot start during combat. The listener is visible to the keyboard system only during capture and releases it on dismissal. The control installs no bindings and performs no protected actions.

```lua
local shortcut = UI:CreateKeybindInput(panel, {
    label = "Open report",
    value = "CTRL-SHIFT-R",
    onValueChanged = function(_, binding) preferences.reportShortcut = binding end,
})
shortcut:SetPoint("TOPLEFT", 12, -12)
```

## Search and multiline text

### `UI:CreateSearchBox([parent], [options]) → frame`

Creates a themed single-line EditBox with a search icon and a clear button. `parent` defaults to `UIParent`. Use `text` for the initial query, `placeholder` for the empty-field hint, and optional `maxLetters` for the native character limit. `width` and `height` override the selected theme. Midnight Gold starts at 260 × 32 with the placeholder `Search`. `enabled = false` disables text input and the clear button.

- `iconWidth` and `iconHeight` individually override `iconSize` or the theme's 15 × 15 defaults. `icon` accepts a texture path or file ID. The `searchIcon` media key follows normal resolution, with a themed magnifier when no texture resolves. Use `icon = false` to omit the search icon. `clearSize` overrides the theme's 22-unit clear button. The button appears while text is present, including in the disabled state. Clicking it clears the text and returns focus to the field while the control remains visible and enabled. `style`, `fieldStyle`, `colors`, and `media` customize the theme and constituent EditBox and Icon Button appearance.
- `GetText() → string`, `SetText(text[, notify]) → boolean`, `Clear([notify]) → boolean`, `SetEnabled(enabled)`, and `IsEnabled() → boolean` are available. Text setters return true for an effective change. `onTextChanged(searchBox, text)` runs for user edits and user clear actions. Programmatic updates are silent unless `notify` is true. Optional `onEnter(searchBox, text)` and `onEscape(searchBox, text)` run after releasing focus and leave the text in place.
- Use native anchors and size setters, leaving room for the icons and text insets. Disabling or hiding the field releases focus. The consumer owns filtering, results and any debounce policy. The widget adds no custom combat restrictions to native input.

```lua
local resultsLabel = UI:CreateLabel(window.content, { text = "Enter a query" })
local search = UI:CreateSearchBox(window.content, {
    placeholder = "Find a setting",
    onTextChanged = function(_, query) resultsLabel:SetText(query) end,
})
search:SetPoint("TOPLEFT")
resultsLabel:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -8)
```

### `UI:CreateMultilineEditBox([parent], [options]) → frame`

Creates a native multiline EditBox with a themed vertical scrollbar. `parent` defaults to `UIParent`. Size it with `width` and `height`. Midnight Gold defaults to 300 × 112. Use `text`, `placeholder`, and optional `maxLetters` for the initial content, empty-field hint, and native character limit. `font` accepts a path or `{ lsm = "font", name = "…" }`, and `fontSize` specifies UI units. The `multilineFont` media key follows normal resolution. Missing or rejected fonts fall back to the theme font object, or `GameFontHighlight` when the theme font object is unavailable.

- `wrap` defaults to true in Midnight Gold. When false, explicit line breaks remain and horizontal scroll follows the cursor on long lines. The vertical bar reflects content height and hides when the text fits. `scrollStep` and `scrollBar` configure the existing ScrollContainer. Use `style`, `colors`, and `media` to override the surface, palette and media. Native anchors and resizing are supported.
- Enter inserts a newline in editable mode. Escape releases focus. Selection, copying, and editable paste use the client's native shortcuts. With `readOnly = true`, the field remains focusable and selectable, and attempted mutations are reverted without notification. An attempted edit may clear the selection. With `enabled = false`, the field releases focus and disables input and its own scrolling. Hiding also releases focus.
- `GetText() → string`, `SetText(text[, notify]) → boolean`, `Clear([notify]) → boolean`, `SetEnabled(enabled)`, and `IsEnabled() → boolean` are available. Text setters return true for an effective change, including in read-only or disabled mode. `onTextChanged(multilineEditBox, text)` runs for an effective user edit or explicit programmatic notification. Programmatic writes are silent by default. This widget adds no custom combat restrictions and leaves clipboard interaction to the client.

```lua
local notes = UI:CreateMultilineEditBox(window.content, {
    width = 340, height = 100, maxLetters = 280, placeholder = "Add a note",
})
notes:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -8)
```

## Color picker

### `UI:CreateColorPicker([parent], [options]) → button`

Creates a themed color swatch button and lazily builds its modal dialog on first open. `parent` defaults to `UIParent`. Use `color = { r, g, b, a }` with named, finite channels in `[0, 1]`. `r`, `g`, and `b` are required for an explicit color. Omitted `a` defaults to `1`. Set `alpha = true` to enable opacity editing and RGBA hex. RGB-only pickers always return an alpha of `1`. Without `color`, Midnight Gold starts at opaque white.

| Option | Behavior |
| --- | --- |
| `label`, `width`, `height`, `enabled` | Optional swatch label, button dimensions in UI units, and initial enabled state. Midnight Gold uses 44 × 30 without a label and 188 × 30 with one. Use native positioning and size setters. For labeled swatches, leave room for the label and color chip. |
| `title`, `dialogWidth`, `dialogHeight`, `position`, `movable` | Dialog title, base dimensions, and optional initial Dialog position. Midnight Gold starts centered on `UIParent` at 384 × 366 UI units. Preset rows use available space and can increase the height to keep the saturation area usable. Left-drag the header or unused dialog background. The dialog stays screen-clamped and retains its position for that picker during the current session. Set `movable = false` to disable both drag areas. |
| `style`, `colors`, `media` | Color picker style, palette, and widget media overrides. Hue and saturation/brightness use untinted native gradients. |
| `onColorChanged(button, color)` | Fires once after Accept commits an effective change, or after an effective `SetColor(color, true)`. |
| `onPreview(button, color)` | Optional. Receives effective draft changes. Cancel restores the original preview when needed. Callback arguments are independent color tables. |
| `presets`, `classColors` | Optional replacement array of `{ label, color, editable? }` entries. Labels are nonempty strings. Use `{}` to hide the base palette. An editable entry can omit `color` to start empty. `classColors = true` appends read-only `RAID_CLASS_COLORS` presets, limited to client-enumerated classes when that API is available. Midnight Gold supplies 18 default presets. |
| `presetSize`, `presetSpacing`, `preservePresetAlpha` | Swatch size and spacing in UI units, defaulting to 16 and 3. In an RGBA picker, presets without an explicit alpha keep current opacity by default. Set `preservePresetAlpha = false` to use full opacity. Explicit alpha always applies in an RGBA picker. |
| `onPresetsChanged(button, presets, index)` | Optional. Fires after the user saves into an editable slot. `presets` is an independent copy of the base palette and `index` identifies the saved slot. The consumer owns persistence. |

Click the swatch or call `Open() → boolean`. Opening captures the committed color. The dialog shows the captured and current colors. RGB fields accept decimal integers `0`–`255`. Hex accepts case-insensitive `RRGGBB` and `#RRGGBB`. Alpha pickers also accept `RRGGBBAA` and `#RRGGBBAA`, with alpha last. Six-digit input preserves current opacity. Enter or ordinary focus loss applies a valid field to the draft. Accept also applies pending input. Invalid entries restore the field display and leave the draft intact. Byte and hex displays round for presentation, while internal color channels remain normalized numbers.

`GetColor() → table` returns a copy of the committed color. `SetColor(color[, notify]) → boolean` rejects invalid values, cancels any current edit, and returns true for an effective committed change. Its commit callback is silent by default, while an active preview is rolled back on cancellation. `IsOpen() → boolean` reads the editing state. `Cancel() → boolean` cancels an open edit. Native `SetEnabled(enabled)` and `IsEnabled()` manage swatch interaction. Programmatic color updates work while disabled.

Cancel, Escape, the close control, owner hide, disabling the picker, and combat dismissal restore any live preview without a committed-change callback. The modal follows Dialog's keyboard and combat restrictions. Opening returns false in combat, when disabled or hidden, or while already open. Keep live previews in consumer-owned display state and persist only the committed color.

A preset click updates the draft and live preview. The selected style marks swatches matching the draft, and hover tooltips show the name, color, and available actions. A **+** marks editable slots. Shift-click one to store the current draft. Saving a slot is independent of Accept or Cancel and leaves the committed color unchanged. `GetPresets() → table` returns a copy of the current base palette. `SetPresets([entries]) → boolean` silently replaces it, or restores the theme defaults when omitted. Invalid replacements return false and leave the palette intact. Automatically appended class swatches are excluded from `GetPresets()`. Keep custom palettes compact enough for the available screen height.

```lua
local settings = {}
local previewTexture = window.content:CreateTexture(nil, "ARTWORK")
previewTexture:SetSize(64, 24)
local accent = UI:CreateColorPicker(window.content, {
    label = "Accent color", alpha = true, color = { r = 0.25, g = 0.5, b = 0.75, a = 0.8 },
    onPreview = function(_, color) previewTexture:SetColorTexture(color.r, color.g, color.b, color.a) end,
    onColorChanged = function(_, color) settings.accent = color end,
})
accent:SetPoint("TOPLEFT")
previewTexture:SetPoint("LEFT", accent, "RIGHT", 8, 0)
local color = accent:GetColor()
previewTexture:SetColorTexture(color.r, color.g, color.b, color.a)
```

## Dropdown

### `UI:CreateDropdown([parent], [options]) → button`

Creates a themed button with a lazily created, scrollable popup. The collapsed button keeps its standard type and styling when preview options are enabled.

The popup sits above the visible contents of its owning frame group and escapes nested scroll viewport clipping. Opening a modal dismisses existing dropdown popups so the modal owns keyboard input. Font specimen tooltips remain above the dropdown.

| Option | Type and default |
| --- | --- |
| `entries` | Array, empty by default. Each entry requires a unique `value` (string, boolean or number other than NaN). `label` defaults to `tostring(value)` and `disabled` to false. |
| `value`, `placeholder`, `enabled` | Single-selection value (nil), placeholder string (theme), boolean enabled (true). |
| `width`, `height`, `rowHeight` | Numbers from theme (220 × 30, 28). |
| `popupWidth`, `popupHeight` | Width defaults to the button width, adjusted to popup scale. Height defaults to the theme limit (204). Available screen space and entry count affect placement and size. |
| `multiSelect`, `selectedValues`, `formatSummary` | Boolean (false), initial array (empty), and optional `formatSummary(values, labels) → string or nil`. Nil uses the themed summary. |
| `onValueChanged`, `onOpen` | `onValueChanged(dropdown, valueOrValues)` and `onOpen(dropdown)`. The latter runs before the empty-list check on an eligible open attempt. Use it to refresh external catalogs with `SetEntries`. |
| `scroll`, `style`, `colors`, `media` | Optional scroll container and visual overrides. Popup scroll defaults to one row per wheel step and hides the bar when entries fit. |

Single-select methods are `GetValue() → value or nil` and `SetValue(value, notify)`. Nil clears selection. Multi-select adds `GetSelectedValues()`, `SetSelectedValues(values, notify)` and `SetSelected(value, checked, notify)`. `GetValue` and `SetValue` use lists in that mode. Getters and notifications return fresh arrays in entry order. Invalid or disabled values are not selected. The default multi-select summary shows “None selected”, the only label, or “N selected”.

`SetEntries(entries)` closes the popup and silently retains selections that remain enabled, using the new list order. Use native `SetEnabled(enabled)`. The popup closes after single selection, outside click, Escape, owner hide or disable, owner size changes, or combat entry. Multi-selection stays open after a toggle and Escape preserves the changes. Dropdowns open outside combat because their scoped Escape handler uses restricted keyboard APIs.

### Media previews

| Entry property | Value and resolution |
| --- | --- |
| `font`, `fontSize` | Font asset path, file ID or explicit LibSharedMedia reference, and optional numeric size. Uses the `dropdownFont` fallback key. |
| `texture`, `background` | Statusbar and background assets using `dropdownStatusbar` and `dropdownBackground`. A usable statusbar preview takes precedence when both are supplied. |
| `border`, `edgeSize` | Asset via `dropdownBorder` and optional numeric edge size. Uses WoW `BackdropTemplate`. A backdrop-compatible edge layout is required. LibSharedMedia supplies no edge geometry. |
| `sound` | Asset via `dropdownSound`. Pass a path, sound FileDataID or an explicit reference such as `{ lsm = "sound", name = "Bell" }`. |
| `soundKit` | Native `SOUNDKIT` ID, separate from a sound file ID. When provided, it takes precedence over `sound` and uses the client's native sound-kit playback settings. |

- Default font rows keep the label in the theme font and show an adjacent `Aa` specimen when the font applies and yields usable metrics. `fontPreviewInLabel = true` opts into rendering the name itself in the registered font, using the accepted OUS2 population sequence. `previewFontSize`, `previewFontFlags`, and entry `fontSize` control the requested preview. The entry size takes precedence. The collapsed label keeps its normal font.
- `previewWidth` and `previewEdgeSize` control border swatches (theme defaults 66 and 8). Entry `edgeSize` wins and the result is capped by available space. Invalid or unusable assets fall back or omit the preview.
- `fontPreviewTooltip = true` opts into a mouse-transparent hover specimen. The default is “The quick brown fox” and “0123456789 !?%” at 18 units after 0.25 s. Configure `fontPreviewTooltipText` (one or two lines), `fontPreviewTooltipSize`, `fontPreviewTooltipDelay`, `fontPreviewTooltipWidth` (maximum width), and `fontPreviewTooltipPosition` (anchor table). The tooltip prefers the right of the popup, switches sides as needed and may overlap if neither side has room. Leaving the row, scrolling or closing the popup dismisses it. Font return values and metrics do not guarantee visible glyphs.
- `soundPreview = true` adds Play buttons. For sound files, `soundChannel` defaults to `"Master"` and also accepts `"SFX"`, `"Music"`, `"Ambience"` or `"Dialog"`. Configure `previewButtonSide` (`"LEFT"` or `"RIGHT"`, theme default right), `previewButtonWidth` and `previewButtonHeight` (theme defaults 24 × 20). Disabled or unavailable sounds cannot play. Playing keeps selection and popup state unchanged. A dropdown stops only its own preview before replay or popup close, including on entry replacement. Audio settings apply. Playback without a handle cannot be stopped through this API.

Use the row's font, texture, background or border field to show the actual asset in every media selector. Use Play for sound rows. Native and LibSharedMedia entries can share a selector. Keep ordinary dropdowns text-only unless they need a preview.

```lua
local fonts = UI:CreateDropdown(window.content, {
    fontPreviewTooltip = true,
    entries = {
        { value = "default", label = "Default", font = "Fonts\\FRIZQT__.TTF" },
    },
    value = "default",
})
fonts:SetPoint("TOPLEFT")
```

## Context menu

### `UI:CreateContextMenu([parent], [options]) → menu`

Creates a controller for a flat action menu. `parent` is its owner and defaults to `UIParent`. The popup is created on demand outside the owner's scroll viewport. The consumer chooses the trigger and owns action behavior and checked state.

| Entry type | Properties |
| --- | --- |
| `action` (default) | Unique nonempty string `id`, string `label`, optional `icon` (texture path or file ID) or `iconKey`, `checked`, `enabled`, and `onClick(menu, id)`. An enabled action dismisses the menu before invoking `onClick` or the menu-level `onSelect(menu, id)`. A checked action shows a mark and selected styling. A disabled action does neither dispatch nor dismiss. |
| `heading` | `type = "heading"` and string `label`. Renders a noninteractive themed heading. |
| `separator` | `type = "separator"`. Renders a noninteractive themed rule. |

Optional IDs on headings and separators must also be unique. Pass entries in display order through `options.entries` or `SetEntries(entries)`. `SetEntries` validates the whole list and dismisses any open menu after a successful replacement. An empty list cannot open.

- `width`, `rowHeight`, `iconSize`, `iconWidth`, `iconHeight`, `spacing`, and `maxHeight` are in UI units. Midnight Gold starts at width 228, row height 28, icon size 17, spacing 3, and a 250-unit height cap. The menu fits its entries up to that cap and scrolls when the available screen space is smaller. `style`, `colors`, and `media` override the popup and row style.
- `Open([relativeTo]) → boolean` opens at the cursor with no argument or beside a visible, enabled frame. It prefers below and left alignment, flips above or toward the opposite horizontal edge when needed, and clamps to the screen. `IsOpen() → boolean` reports state. `Dismiss() → boolean` closes an open menu without calling an action.
- Outside clicks, Escape, combat entry, and hiding the owner or the anchor dismiss the menu. Native owner and anchor `OnDisable` also dismiss it when supported. A custom controller that disables a plain frame should call `Dismiss()` directly. Opening requires a visible, enabled owner outside combat. It releases existing keyboard focus and replaces any open Context Menu in the same context. Escape is handled only while the popup is open outside combat. Submenus and keyboard navigation between rows are outside the flat menu API.

```lua
local target = UI:CreateButton(window.content, { text = "Right-click for options" })
target:SetPoint("TOPLEFT")
local menu = UI:CreateContextMenu(target, {
    entries = { { id = "compact", label = "Compact", checked = true }, { id = "expanded", label = "Expanded" } },
    onSelect = function(_, id) target:SetLabel("Display: " .. id) end,
})
target:HookScript("OnMouseUp", function(_, mouseButton)
    if mouseButton == "RightButton" then menu:Open() end
end)
```

## Dialog and tooltip

### `UI:CreateDialog([parent], [options]) → frame`

Hidden window with `content` and ordered `actions` buttons in addition to the applicable window regions. Options are `title` and `message` (empty strings), `width` and `height` (theme, 420 × 194), `position` (anchor table, defaults to the owner), `closeButton` (true), `modal` (false), `movable` (true, enables header and unused-background dragging), `closeOnEscape` (true), `actions` (empty array), `onDismiss(dialog, reason, actionID)`, and `style` and `colors` for dialog overrides. Action tables accept `id` (defaults to index), `text`, `width`, `height` (theme, 96 × 28), `enabled` (true), `onClick(dialog)`, and `close` (true). Dialogs follow the same session-only movement policy as Windows.

Dialogs share the Window Close icon. The `closeIcon` and `closeIconSize` options follow the ordinary Window rules and preserve dialog dismissal semantics.

Use `SetMessage(text)`, `Show()`, `Hide()`, and `Dismiss([reason], [actionID]) → boolean`. Dismiss defaults to reason `"dismiss"` and returns false if already hidden. Other reasons include `"action"`, `"close"`, `"escape"`, `"hide"`, `"owner"`, and `"combat"`. The callback runs after an open dialog closes. Allow enough footer room for the action buttons. The dialog owns its overlay and close lifecycle. Modals block background pointer and wheel input while open and can restore previous focus on closing where safe. Inactive modal hosts are hidden and input-disabled. For diagnostics, `GetModalHost()` returns the modal input frame for inspection, or nil for non-modal dialogs. Modal and Escape-enabled dialogs open outside combat and dismiss at combat entry. A pointer-only dialog can set both flags false.

### `UI:CreateTooltip([owner], [options]) → tooltip`

Options are `title` and `body` (strings), `lines` (array of strings), `width` (theme, 224, capped to the screen), `wrap` (true), `position` (anchor table), `contentHeight` (0), `hover` (false), `delay` (theme, 0.3 s when hover is enabled), and `style`, `colors`, `media`. The Midnight Gold anchor defaults to BOTTOMLEFT relative to TOPRIGHT at (5, 4).

Use `ShowTooltip([position]) → boolean`, `HideTooltip()`, `SetContent(title, body, lines)`, and `SetContentHeight(height)`. Put optional mouse-transparent informational content into `tooltip.content`. The tooltip is screen-clamped, uses tooltip strata, and does not take pointer input. Its content determines its height. An invisible owner prevents showing it. Owner hide, tooltip hide, or hover exit cancels pending hover. No idle update runs.

```lua
local dialog = UI:CreateDialog(window, {
    title = "Reset settings", message = "Restore the default display settings?",
    modal = true, actions = {{ text = "Cancel" }, { id = "reset", text = "Reset" }},
})
local open = UI:CreateButton(window.content, { text = "Reset", onClick = function() dialog:Show() end })
open:SetPoint("TOPLEFT")
UI:CreateTooltip(open, { body = "Review the reset before making changes.", hover = true })
```
