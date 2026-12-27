# Theme development

*Discipline. Clarity. Adventure.*

The framework owns behavior, the theme owns appearance, and the consumer owns layout. Use the [Midnight Gold definition](../Themes/MidnightGold/Theme.lua) as the exact palette and field reference. The [API reference](API.md) lists the supported per-component options and native lifecycle.

## Register and select

`lib:RegisterTheme(key, definition)` registers a table under a non-empty key. `lib:CreateContext(name, { theme = key })` selects it for a consumer. The default key is `MidnightGold`. Register additional themes after libOUS loads and before constructing widgets. `UI:GetTheme()` returns the registered definition itself, so avoid mutating it to style one consumer. Supply context media or supported widget overrides instead. Re-registering a definition does not restyle existing widgets.

```lua
local lib = LibStub("libOUS-1.0")
lib:RegisterTheme("ExampleDusk", {
    name = "Example Dusk",
    colors = {
        mainBackground = { r = 0.08, g = 0.10, b = 0.13 },
        duskHover = { r = 0.16, g = 0.20, b = 0.25 },
    },
    button = { states = { hover = { background = "duskHover" } } },
    window = { width = 600, height = 400 },
})
local UI = lib:CreateContext("Example", { theme = "ExampleDusk" })
local window = UI:CreateWindow({ title = "Example Dusk", width = 560 })
window:Show()
```

The explicit width wins, the height comes from Example Dusk, and unspecified fields inherit Midnight Gold.

## Supported sections and defaults

Definitions may include `name`, `colors`, `media`, and the following component sections. Colors are tables with normalized numeric `r`, `g`, `b`, and optional `a` (defaults to 1 where read). State and surface color fields identify palette keys. Font template fields generally take names of native font objects. Preview flags and direct font files are separate asset inputs.

| Section | Supported style groups | Midnight Gold starting values |
| --- | --- | --- |
| `window` | Dimensions and chrome (`width`, `height`, `padding`, header/footer heights, corner radius and border width), emblem size, title font and gap, close geometry/font/text/states, and resize grip size/inset/states. `bodyFont` is available for consumer text such as the demo. | 640 × 420, padding 16, header 64, footer 0, emblem 48, close 26, grip 16. |
| `emblem` | `duration` in seconds. Square size comes from `window.emblemSize`. | 1.5 s. |
| `button` | Dimensions, corners and border, padding, icon size/gap/placement, font, text alignment and right inset, surface alpha and `states`. | 168 × 32, icon 24 on the left. |
| `iconButton` | Button styling with centered icon, optional `iconTint` (normalized RGBA), and per-state overrides. | 36 × 36, icon 24, no tint. |
| `colorPicker` | Swatch and dialog geometry, nested `button` and `presetButton` styles, checker colors, marker colors and size, disabled swatch opacity, initial `color`, default `presets`, `presetSize`, `presetSpacing`, `presetInset`, `presetTooltipWidth`, `editableGlyph`, and captions/actions. Reuses Dialog, Label, EditBox, Slider, Button, Icon Button, and Tooltip styling. Native gradients convey the actual selectable colors. | Opaque white, 44 × 30 swatch or 188 × 30 with label, 384 × 366 base dialog, 18 presets with size 16 and spacing 3. |
| `tabControl` | Overall dimensions, `orientation`, `tabWidth`/`tabHeight`, `spacing`, `gap` before the content, `iconSize`, and a nested `button` style for the tab strip. | Horizontal, 360 × 160, tabs 108 × 32, spacing 4, content gap 8, icon 20. |
| `collapsibleSection` | Width, `headerHeight`, `contentHeight`, `gap`, initial `expanded` state, `iconSize`, indicator size and insets, expanded/collapsed glyphs and palette keys, disabled indicator ink, and a nested `button` style. | Expanded, width 320, header 32, content 72, gap 6, icon 20, right/down chevrons. |
| `radioGroup` | Orientation, width, row height, spacing, indicator size/inset, `labelGap`, `indicatorBorderWidth`, `dotScale`, indicator palette keys for enabled and disabled states, and a nested `button` style override. | Vertical, width 240, row 32, spacing 4, indicator 16. |
| `numericStepper` | Overall and child dimensions, gap, step, nested `button` and `field` style overrides, and `decrementGlyph`/`incrementGlyph` for the Icon Button controls. | 156 × 30, buttons 30 × 30, flexible field width with height 30, gap 4, step 1. |
| `label` | Dimensions, `justifyH`, `justifyV`, `wrap`, and named `styles` with `font` (native font object name), palette `color`, optional `fontSize`, and `fontFlags`. The media key `labelFont` supplies an optional resolved font asset. | 200 × 24, left/middle alignment, no wrap. Heading uses `GameFontNormalLarge` and highlight gold. Normal and secondary use `GameFontHighlight` and `GameFontHighlightSmall` with primary and secondary text colors. |
| `separator` | `orientation`, horizontal `width`/`height`, `verticalWidth`/`verticalHeight`, `thickness`, palette `color`, `opacity`, `titleStyle` (label preset), `titleAlign`, and `titleSpacing`. | Horizontal 200 × 24, vertical 12 × 48, 1-unit antique-gold rule at 0.65 opacity, centered heading with 8-unit spacing. |
| `card` | Dimensions, padding, icon size/gap, title and description fonts and colors, description gap and line limit, disabled appearance, `button` surface override and `switchPosition`. | 230 × 102, icon 36, two description lines. |
| `indicator` | Texture box dimensions, `atlasWidth` and `atlasHeight`, horizontal `textPadding`, optional `minTextWidth`, text appearance, named `presets`, and separate `card` and `navigation` attachment sizes and positions. | Atlas box 128 × 36 standalone and 110 × 28 on cards. Text uses measured width plus 5 units of padding on each side. Navigation keeps a 54-unit minimum text width and 16-unit height. NEW uses `NewCharacter-Alliance` with gold text fallback. UPDATED and BETA use themed text. |
| `switch` | Dimensions, border/inset, surface alpha, duration, labels/font/spacing, and `states.on` and `states.off`. | 72 × 28, labels ON/OFF, 0.16 s. |
| `checkbox` | Dimensions, square size, radius/border/gap, font, off/on state inks and check mark. | 210 × 28 when labeled, square size 20. |
| `scrollBar` | Dimensions, track and thumb widths, thumb style, length mode and limits, grip dimensions and opacity, step, and track, thumb and grip colors. | 18 × 180 interaction area, 4-unit track, 4-unit Slim thumb by default, 10-unit Grip thumb, and 32-unit fixed length with an 18-unit minimum. |
| `scrollContainer` | Dimensions, gutter `gap`, `scrollStep`, `smoothScroll` and `scrollDuration`. | 240 × 300, gap 4, step 48, smoothing off and duration 0.16 s. |
| `slider` | Dimensions, header and label spacing, numeric box dimensions/gap, thumb size/radius, track height, step, font and state colors. | 260 × 42, step 1, numeric box 64 × 23. |
| `itemSpellIcon` | `size`, per-axis outer and artwork dimensions, `inset`, nested Icon Button `button` style, native quality border width and alpha, count font and enabled/disabled inks, highlight and cooldown palette keys and alpha, and `tooltipAnchor`. Media keys are `itemSpellTexture` for artwork overrides and `itemSpellPlaceholder` for unresolved sources. | 44 × 44 with a five-unit inset, one-unit optional native quality border, lower-right count, gold highlight, charcoal cooldown swipe, and optional native tooltip anchored right. The default placeholder is the native question-mark icon. |
| `anchorSelector` | Overall dimensions, `buttonSize`, `spacing`, `labelStyle`, `labelHeight`, `labelGap`, nested `button` style, and `glyphs` keyed by anchor token. | 28-unit buttons with a four-unit gap, arrows for edges and corners, a center diamond, and an optional secondary label. |
| `minimapButton` | Square and per-axis dimensions, artwork sizes, default `position`, `edgeOffset`, nested Icon Button `button` style, and `minimapIcon` media key. Native and LDB-backed minimap buttons reuse Icon Button states and Tooltip. | 34 × 34, 20-unit emblem, round corners, 225° start, five-unit edge offset. LibDBIcon supplies its own appearance. |
| `statusBar` | Dimensions, orientation, smooth transition duration, fill and background palette keys and opacity, optional border and its ink/width, and Label text preset, color, size, and alignment. The `statusBarTexture` media key provides the fill asset. | 240 × 22 horizontal, antique gold fill, gunmetal background, 1-unit border, centered overlay when enabled, and 0.25-second optional transitions. Uses the native `UI-StatusBar` texture by default. |
| `chart` | Dimensions, `padding`, `axisInset`, `labelHeight`, `background`, `axisColor`, `gridColor`, title and label presets, colors and sizes, `seriesColors`, legend and grid, `ticks`, `lineThickness`, `markers`, `markerSize`, `percentages`, `tooltips`, and `emptyText`. Hover values use the shared Tooltip styling. | 400 × 240 with a charcoal plot, muted axes and grid, four grid intervals, two-unit strokes, five-unit point markers, and a one-row legend. The default palette cycles through gold and neutral inks. |
| `dataTable` | Dimensions, row and header heights, cell font and padding, icon size and gap, `striped` and `alternateBackground`, empty text, ascending and descending indicator text, and nested `rowButton`, `headerButton`, and `scrollBar` styles. Row text follows the Button state ink. | 380 × 220, rows 26, header 28, icon 17, alternating backgrounds opt-in. |
| `dualListSelector` | Dimensions, title and empty text for both sides, title preset and height, count visibility, gaps, button dimensions, nested Data Table `list` and Icon Button `button` styles, `arrows` glyphs and `actionText` tooltips. | 480 × 220, title 24, buttons 24, 24-unit list rows, icon 16, counts opt-in. |
| `treeView` | Dimensions, row height, indentation, icon and toggle geometry, optional connection lines and line ink, toggle captions, disabled icon opacity, empty text, and nested `rowButton`, `toggleButton`, and `scrollBar` styles. | 320 × 220, rows 28, indent 18, icon 17, connection lines opt-in. |
| `dropdown` | Dimensions, popup geometry, arrow glyph/colors, summaries, row font/checkbox size, media preview geometry/inks, font specimen and tooltip defaults, and Play button style. `previewFontSize`, `previewFontFlags`, `previewFontTemplate`, and `previewFontFallback` can tune font previews. | 220 × 30, row 28, popup height cap 204, border swatch 66 with edge size 8, Play 24 × 20 on right. |
| `contextMenu` | Popup width, height cap, row and heading heights, separator height, icon size, row spacing, padding, screen gap and margin, border, heading preset and ink, check glyph and inks, and nested `button`, `separator`, and `scrollBar` styles. | Width 228, height cap 250, row 28, heading 22, separator 8, icon 17, spacing 3. |
| `editBox` | Dimensions, padding, radius/border, font, background, placeholder/text inks and focus/disabled styles. | 240 × 30. |
| `searchBox` | Dimensions, placeholder, `iconWidth`/`iconHeight`, icon palette keys, `inset`, `gap`, `clearSize`, `field` and `clearButton` style overrides. The `searchIcon` media key can supply a texture. `searchGlyph` supplies magnifier segments as fractions of the icon width and height around its center. | 260 × 32, 15 × 15 magnifier, 22-unit clear button. |
| `keybindInput` | Dimensions, `labelWidth`, `labelStyle`, `gap`, `clearSize`, `unboundText`, `captureText`, `mouseCaptureText`, `invalidText`, and `clearText` tooltip. The nested `button` and `clearButton` styles supply the capture and clear appearances. Capture uses the selected Button state. | 300 × 32, label width 120, gap 5, 23-unit clear button with an X glyph. |
| `multilineEditBox` | Dimensions, surface and focus/disabled colors, separate read-only background and ink, padding, `font` (native font object), optional `fontSize`, placeholder text and ink, `wrap`, `scrollStep`, and nested `scrollBar` options. `multilineFont` can supply a font asset. | 300 × 112, padding 8, wrapping enabled, 24-unit wheel step. |
| `dialog` | Dimensions and chrome spacing, message font/color/gap, modal shade and footer action geometry. | 420 × 194, actions 96 × 28. |
| `tooltip` | Width, padding/gap, radius/border, delay, title/body/extra fonts and inks, background and anchor defaults. | Width 224, padding 10, delay 0.3 s. |

Navigation uses button theme options. The card surface, dropdown trigger and dialog actions reuse button styles. The dialog chrome uses window styling. See the theme file for the individual property names within each group. Glyph dictionaries define a numeric `thickness` and an array of line `segments`, each `{ x1, y1, x2, y2 }` in UI units from the glyph center. These are theme data rather than a separate public drawing API.

Indicator presets use the same visual fields as indicator options. Add a named preset or override individual fields of `NEW`, `UPDATED`, or `BETA`. For example, set `presets.NEW.atlas` to another native atlas and provide `text` for fallback. Set `atlas = false` for a text-only preset. Attachment defaults specify a box and parent-relative `position`. Explicit caller dimensions, placement and visual fields override theme defaults.

Atlas boxes include the native artwork's transparent padding and glow. The widget fits that artwork proportionally within the box and measures text separately. Forever accepted the larger Midnight Gold atlas boxes and natural text sizing in revision 10. Retail native visual acceptance is pending. [Revision 10 acceptance](Integration.md#revision-10-indicator-acceptance)

Icon buttons inherit the selected `button` style, with `iconButton` geometry and optional icon-specific styling layered above it. Explicit component dimensions and consumer overrides take precedence. Label presets inherit missing fields from the matching Midnight Gold preset. Use palette keys in label presets and separator styling to keep text and rules consistent across themes.

Anchor Selector glyphs use Icon Button state ink. A glyph with `relative = true` specifies its segment coordinates as fractions of the button's smaller dimension, so the glyph scales with the square button. Missing anchor glyphs use Midnight Gold defaults.

Chart backgrounds, axes, grid, titles, labels and tooltips use the selected theme. Use explicit series or segment colors for data identity where needed. A valid consumer data color wins over `seriesColors`.

The `brokerBar` theme section supplies dimensions, orientation, padding, spacing, icon dimensions and visibility, font settings, backdrop and edge styling, opacity, and separator typography and spacing. Midnight Gold uses a 480 × 34 horizontal panel, one-unit antique gold edge, 18-unit icons, 12-unit text and no separator. The optional `entry` table layers Icon Button styling over its theme defaults for all button states. The `showEntryBackground` and `showEntryHover` flags default to true and can be overridden at bar or entry level. Explicit enabled text ink can be set with `color`. Disabled text uses the button's disabled state. Broker artwork may retain its producer-supplied tint.

Broker Bar media keys are `brokerBarIcon`, `brokerBarFont`, `brokerBarBackground` and `brokerBarBorder`. The corresponding options override context and theme media. The backdrop and edge use a tintable solid texture when no artwork resolves. A border texture must be compatible with native backdrop edge coordinates. Refer to the [Data Broker Bar API](API.md#data-broker-bar) for layout and per-entry overrides.

The `itemSpellIcon.cooldownText` section can supply `enabled`, `anchor`, `offsetX`, `offsetY`, `fontObject` (native font object name), `fontSize`, `fontFlags`, `color`, and `opacity`. The `itemSpellCooldownFont` media key can supply an optional font asset or LibSharedMedia reference. Missing section fields use Midnight Gold defaults, and explicit consumer settings take precedence. Midnight Gold uses a centered, 14-unit opaque white font with `OUTLINE` and leaves the counter disabled by default.

## Overrides and states

The `responsiveGrid` theme section supplies layout defaults such as column limits, item dimensions, alignment and spacing. Responsive grids arrange native child frames. Child widgets provide their own themed appearance. [Responsive grid API](API.md#responsive-grid)

Standalone Windows and Dialogs share header and unused-background dragging. The control hit areas retain their selected theme and input behavior. Consumers can use `movable = false` and provide an initial position. Persistent positioning remains consumer-owned.

The optional `window.management` theme section sets `controlWidth`, `controlHeight`, `controlGap`, `controlIconSize`, `minimizedWidth`, `minimizedHeight`, `minimizedPadding`, `minimizedEmblemSize`, `screenMargin`, and `doubleClickInterval`. Its `controls` entries can supply dimensions, `iconSize`, `iconKey`, `activeIconKey`, text fallbacks, and tooltip strings. The `selected` flag opts a control into selected surface styling when active. The theme’s `minimizedWidth` is the minimum for automatic compact sizing. A consumer’s explicit `management.minimizedWidth` selects fixed-width behavior within chrome and screen limits. The title-bar buttons use `window.closeColors` for normal, hover, pressed, selected and disabled surfaces and tints. Selected icons can use the management `activeText` palette key. Ordinary Window and Dialog Close buttons use `window.closeIconKey` and `window.closeIconSize`. Consumer overrides take precedence. [Enhanced window API](API.md#enhanced-window-management)

Midnight Gold supplies white tintable textures through `windowControlLock`, `windowControlUnlock`, `windowControlPin`, `windowControlMinimize`, `windowControlRestoreMinimized`, `windowControlMaximize`, `windowControlRestoreMaximized`, and `windowControlClose`. The textures are 64 × 64 transparent, uncompressed 32-bit TGAs and display at 16 UI units by default. [GenerateWindowControlIcons.py](../Tools/GenerateWindowControlIcons.py) contains the reproducible geometric Pillow source.

- Explicit author dimensions take precedence over supported widget style overrides, selected theme and library fallback. Rectangular widgets accept `width` and `height` where applicable. Naturally square parts use `size`. Native resizing is supported where documented. Leave room for chrome and content, such as twice the corner radius for a rounded surface and positive width beside a scroll gutter.
- Use `style`, `colors` and `media` on constructors where the API lists those options. The window and emblem have dedicated options instead of a generic style table. Scroll containers take selected dimension and motion options and pass nested `scrollBar` overrides to the bar. Dialog options pass its shape to the themed window. Dialog-specific colors apply inside that chrome.

Set `scrollBar.thumbStyle` to `"slim"` or `"grip"` as the theme default. `thumbWidth` supplies the Slim width and `gripThumbWidth` supplies the Grip width. A consumer's `options.style.thumbWidth` takes precedence in both styles. Scrollbars use `scrollCorner` for rounded surfaces. Grip uses `scrollGrip` for its centered tintable detail and the palette keys `grip`, `hoverGrip`, `pressedGrip`, and `disabledGrip`. `gripOpacity` multiplies the palette alpha. The detail preserves its aspect ratio within 75% of the thumb width and half its length. [Midnight Gold grip generator](../Tools/GenerateScrollGrip.py)
- Component fields and palette entries generally overlay by key. Nested tables are not universally deep-merged. Button and switch states merge individual fields per state. Window close and resize state maps merge by state key. For a replaced close state supply `background`, `border`, and `text`. A resize grip state maps to a palette key. Supply complete nested values where replacing glyphs, positions or other structures.
- Keep each visible state themed. Buttons use normal, hover, pressed, selected, selected-hover and disabled. Switches use on and off variants for normal, hover, pressed and disabled. Windows use normal, hover, pressed and disabled close states and normal, hover and sizing grip states. Slider, checkbox and scroll bar use their documented interactive states. Edit boxes have a focused border. The current theme selects palettes for these states through the component data above.

## Media, artwork and portability

The media resolver checks the explicit widget override, context media, selected theme, then Midnight Gold. Ordinary paths and file IDs are returned directly. Use an explicit `{ lsm = category, name = name }` reference only for registered media and `false` to suppress a supported asset. A missing registration falls back. A literal path is not a request to validate its existence. Native assets, registered assets and theme paths have different requirements. Backdrop border previews need a compatible edge texture and may need a custom edge size.

Current theme media keys include `emblem`, `windowCorner`, `resizeGrip`, `buttonCorner`, `buttonSurface`, `settingsCorner`, `scrollCorner`, `switchCorner`, `switchSurface` and `icon.<ID>`. Dropdown entries also use the `dropdownFont`, `dropdownStatusbar`, `dropdownBackground`, `dropdownBorder` and `dropdownSound` fallback keys. Author-provided paths and file IDs are supported. Keep external registrations and file licenses with the appropriate owner. See [Integration](Integration.md#media-and-optional-dependencies) for on-disk paths and optional dependencies.

Keep the Midnight Gold visual requirements: thin gold borders, rounded corners, dark charcoal backgrounds, gunmetal and brushed aluminium buttons, ivory primary text, compact ON/OFF switches, slim gold sliders and scrollbars, and consistent dropdowns, dialogs and tooltips. Keep icon symbols independent of widget backgrounds. Preserve the reusable hover emblem with no idle processing. Use themed close controls and avoid decorative Blizzard NineSlice artwork.

Original artwork stays under `Artwork/`. Processed masters and previews are development assets. [PrepareArtwork.py](../Tools/PrepareArtwork.py) uses Pillow for preparation and uncompressed TGA export. Put runtime assets in `Themes/` or the author addon's own media folder and exclude `Artwork/` and `Tools/` from runtime packaging. See [the Midnight Gold poster](../Artwork/MidnightGold/Source/MidnightGold_Poster.jpg) for the visual design reference. The initial collection contained two emblem exports and 18 module icons. Shared media includes the 512 × 512 libOUS emblem and the 128 × 128 icon TGAs. The OUS emblem belongs to its consumer. The historical proposed starting navigation icon size was 40 UI units. Consumer layouts remain independent.

### Established font preview behavior

In the accepted demo, the name-based dropdown resets to the `GameFontNormalSmall` font object, attempts the registered font at 11 units with `OUTLINE`, and then writes the name if a font is assigned. A thrown assignment uses the configured Friz Quadrata fallback. The font template and fallback come from `style.previewFontTemplate` and `style.previewFontFallback`. The compact hover tooltip independently previews the requested font when usable.

Cold-start testing found that a first-use `SetFont` call can return false even when the requested font subsequently becomes active. The OUS2 population sequence resolved the observed blank-name defect on Retail and Forever. The internal Blizzard mechanism remains unknown. Text metrics and assignment results do not prove visible glyph coverage.
