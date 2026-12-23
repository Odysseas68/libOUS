# Changelog

## 0.0.1

- Finalized the OUS2 font population sequence after Retail and Forever cold-start acceptance, and removed the temporary font probe.
- Updated the demo's bundled LibSharedMedia to source revision r189. LibStub minor remains 12000005.
- Added opt-in compact font preview tooltips to dropdowns and enabled them in the General media demo.
- Kept dropdown font names readable in the theme font and initialized each separate font specimen before setting its text.
- Added opt-in dropdown sound previews with themed Play buttons and per-dropdown playback cleanup.
- Added optional font, statusbar, background, and border previews to dropdown rows. The General media selectors refresh on open.
- Corrected editable slider number formatting and added a display-only decimal precision option.
- Added optional LibSharedMedia resolution and live font and texture previews to the General demo.
- Added optional focus-loss commits for editable sliders and checkbox multi-selection for dropdowns.
- Added fixed-length scrollbar thumbs and optional smooth wheel scrolling. The embedded demo uses 28-unit thumbs and 0.16-second wheel easing.

- Added the initial independent libOUS project skeleton and a shared XML loader for Retail and Forever.
- Defined the approved Midnight Gold palette and documented the visual requirements and planned capabilities.
- Completed both emblem exports and the 18-icon Midnight Gold runtime collection.
- Added a reusable Python and Pillow utility for artwork preparation, previews and TGA export. Documented that `Artwork/` and `Tools/` are excluded from future runtime packages.
- Proposed 40 UI units for main navigation icons. Retail and Forever runtime validation remains pending.
- Added LibStub registration, independent consumer contexts, theme and media lookup, and the first on-demand Midnight Gold window.
- Added the independent embedded demo and its runtime sync script. The demo opens from `/libousdemo`.
- Themed the close button and added opt-in window resizing with configurable bounds and a tintable grip. The demo exercises both controls.
- Added the reusable hover-animated emblem with theme and consumer controls. The demo plays one 360-degree turn per hover.
- Added themeable buttons and layout-independent navigation groups. The demo explores all 18 module icons through a scrollable navigation area.
- Registered the emblem as a window drag handle while preserving its hover animation.
- Added reusable module cards and animated ON/OFF switches with silent programmatic updates.
- Added the Dashboard icon and a responsive, session-only Dashboard demo. General remains a separate navigation entry.
- Refined the ON/OFF switch with a capsule track, circular metallic thumb and labels that fade clear of the moving thumb.
- Added reusable vertical scrollbars and native scroll containers. Both demo panes now use slim themed scrollbars.
- Separated scroll position updates from range and thumb sizing. Scrollbars now follow the position reported by the native scroll event.
- Reduced the Dashboard switch dimensions to 61 × 24 UI units. The library defaults remain 72 × 28.
- Added reusable checkboxes, sliders, dropdowns and text inputs, plus session-only examples on the General demo page.
- Documented component dimension defaults and resizing. Emblem artwork now follows post-creation frame resizing while keeping its square proportions.
- Narrowed the visible Midnight Gold scrollbar to 4 UI units while preserving its 18-unit hit area.
- Added optional numeric slider fields, reusable dialogs and informational tooltips. The General demo now exercises them with session-only state.
