# libOUS development

- Keep libOUS independent of Odysseus Utility Suite. Treat the OUS checkout as a read-only reference during libOUS work.
- libOUS is a reusable UI framework. It provides public APIs, components, themes and media. Consuming authors own layout, navigation, content, functionality and persistence. The independent demo uses an OUS General-inspired layout to demonstrate the public API.
- Use Forever as the primary development and runtime testing client. Maintain API compatibility with Retail and Forever, verify interface values against the OUS TOC when updating client support, and distinguish offline checks from in-client testing.
- Batch Retail runtime testing at major framework milestones. Test both clients when client-specific API differences require it and before production integration or release.
- Keep framework behavior and widget code separate from theme data and artwork. Preserve the approved Midnight Gold requirements in `README.md`.
- Every visible libOUS UI element must follow the selected theme in all supported interaction states. The framework owns functionality. The theme owns appearance. Generic components must avoid hardcoded Midnight Gold colors, textures and decorations.
- Register `libOUS-1.0` with LibStub. Release `0.0.1` starts at revision `1`. Support standalone loading and embeds under `Libs/libOUS/` through the same XML manifest. Preserve shared state and consumer references during compatible upgrades.
- Provide independent consumer contexts and create UI on demand. Default to Midnight Gold through an extensible theme registry. Resolve media from widget options, context overrides, the selected theme, then Midnight Gold. Developer-owned media is supported. LibSharedMedia integration is optional.
- Give consumers programmatic layout control. User-driven value changes invoke callbacks, and programmatic value changes are silent by default. Keep SavedVariables, addon logic and secure gameplay functionality in consuming addons.
- All current and future `UI:Create*` components support consumer-controlled dimensions where applicable. Use `width` and `height` for rectangles and `size` for naturally square components. Resolve dimension defaults from explicit consumer options, then the selected theme, then library fallbacks.
- Support native positioning and post-creation resizing where appropriate. Keep textures, borders, alignment and hit areas in sync, preserve rounded corners and circular elements, and document supported sizes and constraints. Themes supply defaults.
- Reuse proven OUS2 components where practical while keeping a shared Retail and Forever codebase. Keep `libOUS_Demo` an independent embedded consumer and develop the library in the main project.
- Update the relevant [API](Documentation/API.md), [integration](Documentation/Integration.md), and [theme development](Documentation/ThemeDevelopment.md) documentation when public contracts, options or defaults change. Check examples against the implementation and keep the global `odysseus-ui` references aligned when guidance moves.

## Weekly compatibility maintenance

- After Blizzard's weekly maintenance, check the Retail and Forever builds and interface versions, and refresh the local Blizzard UI source references.
- Review relevant API and FrameXML changes, address demonstrated compatibility problems, and run focused in-game demo tests under the client testing policy above.
- Keep maintenance focused. Avoid unnecessary full audits, automatic changes, version bumps and refactoring. Implementation and distribution remain operator-controlled.
