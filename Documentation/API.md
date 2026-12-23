# libOUS public API

This reference covers libOUS 0.0.1, registered as `libOUS-1.0` with LibStub revision 1. See [Integration](Integration.md) for loading and [Theme development](ThemeDevelopment.md) for supported style fields and the Midnight Gold defaults.

## Conventions

- Calls use Lua method syntax. Constructors take an optional options table, except that `CreateContext` requires a name and `RegisterTheme` requires a key and definition. For constructors accepting a native parent or owner frame, omit it or pass `nil` to use `UIParent`. Navigation forwards its parent to its member buttons.
- Dimensions are in UI units. Explicit dimensions take precedence over supported per-widget style overrides, the selected theme and the Midnight Gold fallback. Fixed implementation defaults are noted below. Use native anchoring and sizing methods on returned frames. Most widgets are unanchored. Windows, dialogs and tooltips start hidden. The consumer controls layout and persistence.
- Unless specified otherwise, a value setter that accepts `notify` returns `true` for a changed value and `false` for no effective change. Callbacks run on effective user changes or when the caller requests notification with a truthy `notify`. Constructors and ordinary programmatic synchronization are silent.
- The tables, methods and fields documented here are the public surface. Native frame methods remain usable where applicable. Internal painting helpers, child scripts, popup and row pools, and library storage are implementation details. Use hooks when observing a script owned by a widget.
- The accepted baseline targets Retail and Forever. libOUS configuration widgets do not grant permission to perform protected gameplay actions. See the dropdown and dialog entries for their combat restrictions.

## Library and context

| API | Contract |
| --- | --- |
| `LibStub("libOUS-1.0")` | Returns the registered library. Pass `true` as LibStub's second argument for an optional lookup that can return `nil`. |
| `lib.version` | Version string, currently `"0.0.1"`. Distinct from LibStub revision 1. |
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
| `emblem`, `media` | Media override or `false`. `emblem` takes precedence over `media.emblem`. The map also accepts `windowCorner` and `resizeGrip`. |
| `animateEmblem`, `emblemDuration` | Animation enabled unless explicitly false or duration is zero. Duration is in seconds and defaults to the emblem theme. |
| `resizable`, `minWidth`, `minHeight`, `maxWidth`, `maxHeight` | Resizing is off by default. Bounds are optional numbers. A resizable window needs a grip asset. The initial size is clamped, chrome sets effective minima, and maxima below those minima are rejected. |
| `onHide` | Optional `onHide(window)` callback on the native hide notification. |

The window uses dialog strata and, by default, participates in the client's Escape handling. Header and emblem dragging and the bottom-right resize grip stop on hide. The close button has normal, hover, pressed and disabled styles. The grip has normal, hover and active sizing styles.

### `UI:CreateEmblem([parent], [options]) → frame or nil`

Returns an anchorable frame with a `texture` field, or `nil` if media resolution is empty or suppressed. Options are `texture` (media override or `false`), positive finite `size` (theme `window.emblemSize`, normally 48), finite nonnegative `duration` (theme `emblem.duration`, normally 1.5 s), and `animate` (enabled unless false or duration is 0). The emblem stays square within the shorter frame dimension. Hover plays one turn, ignores repeat entries during the turn, and restores the front after playback or hide. The standalone emblem does not consume clicks for animation.

```lua
local window = UI:CreateWindow({ title = "Settings", resizable = true })
window:Show()
local badge = UI:CreateEmblem(window.content, { size = 32, animate = false })
if badge then badge:SetPoint("TOPRIGHT") end
```

## Buttons, navigation and cards

### `UI:CreateButton([parent], [options]) → button`

Creates a native button. Options are `width`, `height` (theme, 168 × 32), `text` (string, empty), `icon` (path, file ID, or `false`), `iconKey` (media key resolved with `icon` as override), `iconSize` (theme, 24), `iconPlacement` (`"LEFT"` or `"RIGHT"`, theme default `"LEFT"`), `selected` (false), `enabled` (true), and `onClick(button, mouseButton)`. `style`, `colors` and `media` can override appearance. Media keys include `buttonCorner` and `buttonSurface`.

Methods are `SetLabel(text)`, `SetIcon(asset)` (resolved asset or `false`), `SetSelected(selected)`, `IsSelected()` (boolean), and native `SetEnabled(enabled)`. The button supports normal, hover, pressed, selected, selected-hover and disabled styling. Hiding clears transient hover and press state. Clicking does not set selection automatically.

### `UI:CreateNavigationGroup([parent], [options]) → group`

Creates one button per `entries` item. Entries require a unique non-empty string `id`. Optional fields are `text` (defaults to ID), `icon`, `iconKey`, and boolean `enabled`. The list defaults to empty. `button` supplies common button options, while the group supplies each entry's content, state and click handling. `selected` defaults to nil and must identify an enabled entry if present. `onSelect(id, previous, group)` accepts nil IDs when selection is cleared.

Use `GetButton(id)` to retrieve and anchor each member, `GetSelected()` for the current ID or nil, `Select(id, notify)` to change selection, and `SetEnabled(id, enabled)` to enable or disable a member. `Select(nil, notify)` clears selection. Unknown or disabled selections are rejected. `SetEnabled` returns whether the ID exists, and disabling the selected button clears selection silently. The group has no frame dimensions. Member buttons provide the visual states.

### `UI:CreateCard([parent], [options]) → card`

Creates a frame with a themed button surface. Options are `width`, `height` (theme, 230 × 102), `title`, `description` (strings, empty), `icon`, `iconKey`, `iconSize` (theme, 36), `enabled` (true), `onClick(card, mouseButton)`, and `style`, `colors`, `media`. Supply `switch = true` for a default switch or a switch options table. Omit it for no switch. `switchPosition` accepts `point`, `relativePoint`, `x` and `y`, relative to the card. The default comes from the theme's bottom-right anchor.

Use `SetTitle(text)`, `SetDescription(text)`, `SetIcon(asset)`, `SetEnabled(enabled)`, and `IsEnabled()`. `card.switch`, if present, is the switch button. `GetValue()` returns the switch boolean or nil, and `SetValue(value, notify)` forwards to it or returns false without one. The card surface and switch have independent interaction and availability. Disabling the card affects the surface. Allow enough space for its text, art and switch.

```lua
local parent = window.content
local nav = UI:CreateNavigationGroup(parent, {
    entries = { { id = "display", text = "Display" } }, selected = "display",
})
local tab = nav:GetButton("display")
tab:SetPoint("TOPLEFT")
local card = UI:CreateCard(parent, { title = "Display", switch = true })
card:SetPoint("TOPLEFT", tab, "BOTTOMLEFT", 0, -8)
local help = UI:CreateButton(parent, { text = "Help" })
help:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -8)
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

## Scrolling

### `UI:CreateScrollBar([parent], [options]) → bar`

Creates an unanchored vertical bar for a consumer-managed value or scroll offset. `width` and `height` default to the theme (18 × 180), `min` to 0, `max` to 100, `value` to min, and `step` to the theme (1). Bounds must be ordered. A step of 0 enables continuous movement. `enabled` defaults to true. Appearance options are `style`, `colors` and `media.scrollCorner`.

- `thumbMode` accepts `"fixed"` or `"proportional"`. With no explicit or themed mode, a supplied `visibleFraction` selects proportional behavior. Otherwise the standalone bar uses its fixed size. Proportional mode without a fraction starts at 1. `thumbSize`, `minThumbSize` and `maxThumbSize` are lengths (theme defaults 32, 18 and unbounded). A short track can reduce the thumb below its minimum.
- Use `GetValue()`, `SetValue(value, notify)`, `GetRange() → min, max`, `SetRange(min, max)`, `SetStep(step)`, `SetEnabled(enabled)`, `IsEnabled()` and `GetThumbMode()`. `SetThumbSize(length)` and `SetVisibleFraction(fraction)` switch modes. The fraction clamps to 0–1. Range changes clamp the value silently.
- `onValueChanged(bar, value)` receives an effective user change or a notifying setter. Optional `onMouseDown(bar)` receives an enabled left-button press and `onMouseWheel(bar, delta)` enables wheel delivery. Normal, hover, pressed and disabled thumb states are themed. A bar without usable travel becomes noninteractive and clears transient press state on hide.

### `UI:CreateScrollContainer([parent], [options]) → frame`

Returns `viewport`, `content`, and `scrollBar` fields. Put controls in `content` and adjust its height as needed. Options are `width`, `height`, `gap`, `scrollStep`, `smoothScroll`, `scrollDuration` (theme defaults 240 × 300, 4, 48, false and 0.16 s), `contentHeight` (minimum 1), `enabled` (true), `hideWhenFits` (false), and `scrollBar` (bar options table). The container owns the bar value, range, step and input handlers. It uses proportional thumbs by default.

Use `GetScroll() → offset`, `GetScrollRange() → maximumOffset`, `SetScroll(offset)`, `SetScrollStep(step)`, `SetContentHeight(height)`, `SetEnabled(enabled)`, and `IsEnabled()`. The gutter stays reserved when the bar is hidden. Native clipping and range changes drive the viewport. Smooth wheel motion accumulates toward a destination. Reversing starts from the displayed offset. A direct scroll, range change, thumb interaction, disable or hide interrupts wheel animation. The demo sets fixed 28-unit thumbs and 0.16-second wheel easing.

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

## Dropdown

### `UI:CreateDropdown([parent], [options]) → button`

Creates a themed button with a lazily created, scrollable popup. The collapsed button keeps its standard type and styling when preview options are enabled.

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

- Default font rows keep the label in the theme font and show an adjacent `Aa` specimen when the font applies and yields usable metrics. `fontPreviewInLabel = true` opts into rendering the name itself in the registered font, using the accepted OUS2 population sequence. `previewFontSize`, `previewFontFlags`, and entry `fontSize` control the requested preview. The entry size takes precedence. The collapsed label keeps its normal font.
- `previewWidth` and `previewEdgeSize` control border swatches (theme defaults 66 and 8). Entry `edgeSize` wins and the result is capped by available space. Invalid or unusable assets fall back or omit the preview.
- `fontPreviewTooltip = true` opts into a mouse-transparent hover specimen. The default is “The quick brown fox” and “0123456789 !?%” at 18 units after 0.25 s. Configure `fontPreviewTooltipText` (one or two lines), `fontPreviewTooltipSize`, `fontPreviewTooltipDelay`, `fontPreviewTooltipWidth` (maximum width), and `fontPreviewTooltipPosition` (anchor table). The tooltip prefers the right of the popup, switches sides as needed and may overlap if neither side has room. Leaving the row, scrolling or closing the popup dismisses it. Font return values and metrics do not guarantee visible glyphs.
- `soundPreview = true` adds Play buttons. `soundChannel` defaults to `"Master"` and also accepts `"SFX"`, `"Music"`, `"Ambience"` or `"Dialog"`. Configure `previewButtonSide` (`"LEFT"` or `"RIGHT"`, theme default right), `previewButtonWidth` and `previewButtonHeight` (theme defaults 24 × 20). Disabled or unavailable sounds cannot play. Playing keeps selection and popup state unchanged. A dropdown stops only its own preview before replay or popup close, including on entry replacement. Audio settings apply. Playback without a handle cannot be stopped through this API.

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

## Dialog and tooltip

### `UI:CreateDialog([parent], [options]) → frame`

Hidden window with `content` and ordered `actions` buttons in addition to the applicable window regions. Options are `title` and `message` (empty strings), `width` and `height` (theme, 420 × 194), `position` (anchor table, defaults to the owner), `closeButton` (true), `modal` (false), `closeOnEscape` (true), `actions` (empty array), `onDismiss(dialog, reason, actionID)`, and `style` and `colors` for dialog overrides. Action tables accept `id` (defaults to index), `text`, `width`, `height` (theme, 96 × 28), `enabled` (true), `onClick(dialog)`, and `close` (true).

Use `SetMessage(text)`, `Show()`, `Hide()`, and `Dismiss([reason], [actionID]) → boolean`. Dismiss defaults to reason `"dismiss"` and returns false if already hidden. Other reasons include `"action"`, `"close"`, `"escape"`, `"hide"`, `"owner"`, and `"combat"`. The callback runs after an open dialog closes. Allow enough footer room for the action buttons. The dialog owns its overlay and close lifecycle. Modals block background pointer interaction and can restore previous focus on closing where safe. Modal and Escape-enabled dialogs open outside combat and dismiss at combat entry. A pointer-only dialog can set both flags false.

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
