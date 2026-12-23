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
| `card` | Dimensions, padding, icon size/gap, title and description fonts and colors, description gap and line limit, disabled appearance, `button` surface override and `switchPosition`. | 230 × 102, icon 36, two description lines. |
| `switch` | Dimensions, border/inset, surface alpha, duration, labels/font/spacing, and `states.on` and `states.off`. | 72 × 28, labels ON/OFF, 0.16 s. |
| `checkbox` | Dimensions, square size, radius/border/gap, font, off/on state inks and check mark. | 210 × 28 when labeled, square size 20. |
| `scrollBar` | Dimensions, visible track/thumb widths, thumb mode and limits, step and track/thumb state colors. | 18 × 180 interaction area, 4-unit art, 32-unit fixed thumb with 18-unit minimum. |
| `scrollContainer` | Dimensions, gutter `gap`, `scrollStep`, `smoothScroll` and `scrollDuration`. | 240 × 300, gap 4, step 48, smoothing off and duration 0.16 s. |
| `slider` | Dimensions, header and label spacing, numeric box dimensions/gap, thumb size/radius, track height, step, font and state colors. | 260 × 42, step 1, numeric box 64 × 23. |
| `dropdown` | Dimensions, popup geometry, arrow glyph/colors, summaries, row font/checkbox size, media preview geometry/inks, font specimen and tooltip defaults, and Play button style. `previewFontSize`, `previewFontFlags`, `previewFontTemplate`, and `previewFontFallback` can tune font previews. | 220 × 30, row 28, popup height cap 204, border swatch 66 with edge size 8, Play 24 × 20 on right. |
| `editBox` | Dimensions, padding, radius/border, font, background, placeholder/text inks and focus/disabled styles. | 240 × 30. |
| `dialog` | Dimensions and chrome spacing, message font/color/gap, modal shade and footer action geometry. | 420 × 194, actions 96 × 28. |
| `tooltip` | Width, padding/gap, radius/border, delay, title/body/extra fonts and inks, background and anchor defaults. | Width 224, padding 10, delay 0.3 s. |

Navigation uses button theme options. The card surface, dropdown trigger and dialog actions reuse button styles. The dialog chrome uses window styling. See the theme file for the individual property names within each group. Glyph dictionaries define a numeric `thickness` and an array of line `segments`, each `{ x1, y1, x2, y2 }` in UI units from the glyph center. These are theme data rather than a separate public drawing API.

## Overrides and states

- Explicit author dimensions take precedence over supported widget style overrides, selected theme and library fallback. Rectangular widgets accept `width` and `height` where applicable. Naturally square parts use `size`. Native resizing is supported where documented. Leave room for chrome and content, such as twice the corner radius for a rounded surface and positive width beside a scroll gutter.
- Use `style`, `colors` and `media` on constructors where the API lists those options. The window and emblem have dedicated options instead of a generic style table. Scroll containers take selected dimension and motion options and pass nested `scrollBar` overrides to the bar. Dialog options pass its shape to the themed window. Dialog-specific colors apply inside that chrome.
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
