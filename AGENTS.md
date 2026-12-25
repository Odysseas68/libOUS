# libOUS development

## Author Freedom Principle

> The library serves the author. The author does not serve the library.

libOUS provides reusable capabilities, sensible defaults, and safe implementations. Authors choose how to compose them within their own addon architecture.

- Consumer authors control component selection, optional dependencies, backends, themes and appearance overrides, dimensions and layout, media, settings and persistence, and component behavior and gameplay integration through supported APIs.
- External libraries extend capabilities. The core must work in their absence.
- Preserve essential correctness, API safety, combat restrictions, and compatibility. Apply this principle to existing and future components, including Data Broker Bars, Edit Mode, and theme customization.

## Development standards

- Keep libOUS independent of Odysseus Utility Suite. Treat the OUS checkout as a read-only reference during libOUS work.
- The independent demo uses an OUS General-inspired layout to demonstrate the public API.
- Use Forever as the primary development and runtime testing client. Maintain API compatibility with Retail and Forever, verify interface values against the OUS TOC when updating client support, and distinguish offline checks from in-client testing.
- Batch Retail runtime testing at major framework milestones. Test both clients when client-specific API differences require it and before production integration or release.
- Preserve the [initial milestone acceptance record](Documentation/Integration.md#initial-milestone-acceptance). Report Forever feature acceptance, Retail milestone smoke coverage, and offline regression results according to their verified scope.
- Keep framework behavior and widget code separate from theme data and artwork. Preserve the approved Midnight Gold requirements in `README.md`.
- Every visible libOUS UI element must follow the selected theme in all supported interaction states. The framework owns functionality. The theme owns appearance. Generic components must avoid hardcoded Midnight Gold colors, textures and decorations.
- Use libOUS styling for addon chrome and avoid decorative Blizzard NineSlice.
- Register `libOUS-1.0` with LibStub. The registration revision is independent of the public release version. Increment it for runtime implementation changes, new features, public API changes, bug fixes, and runtime theme or media changes. Documentation, demo-only changes and development tooling require no increment. Consumer synchronization preserves the upstream revision. Never reuse a distributed revision for a different runtime implementation. Support standalone loading and embeds under `Libs/libOUS/` through the same XML manifest. Preserve shared state and consumer references during compatible upgrades. [Registration revision policy](Documentation/Integration.md#registration-revision-policy)
- Provide independent consumer contexts and create UI on demand. Default to Midnight Gold through an extensible theme registry. Resolve media from widget options, context overrides, the selected theme, then Midnight Gold. Developer-owned media is supported. LibSharedMedia integration is optional.
- Keep optional integrations modular. Detect libraries through LibStub, leave dependency-free behavior available, and let consumers select adapters and fallbacks explicitly. Preserve consumer broker callbacks and settings and use external libraries through their public APIs.
- Keep OUS Junk and Titan coexistence on the existing pure-LDB path. Native Titan plugin integration remains deferred. Prefer a producer-owned LDB object where practical. [Titan research](Documentation/TitanPluginResearch.md#task-12r--runtime-closeout)
- Use Dropdown media previews for native and LibSharedMedia selectors. Show actual fonts, statusbar textures, backgrounds, and borders. Sound selectors provide a Play button with configurable left or right placement. Preserve the accepted font population sequence, optional specimen tooltip, and per-dropdown sound ownership and cleanup.
- Give consumers programmatic layout control. User-driven value changes invoke callbacks, and programmatic value changes are silent by default. Keep SavedVariables, addon logic and secure gameplay functionality in consuming addons.
- All current and future `UI:Create*` components support consumer-controlled dimensions where applicable. Use `width` and `height` for rectangles and `size` for naturally square components. Resolve dimension defaults from explicit consumer options, then the selected theme, then library fallbacks.
- Support native positioning and post-creation resizing where appropriate. Keep textures, borders, alignment and hit areas in sync, preserve rounded corners and circular elements, and document supported sizes and constraints. Themes supply defaults.
- Standalone windows and dialogs support left-button dragging from their headers and unused backgrounds by default. Keep them screen-clamped, retain their positions for the session, stop movement on dismissal or combat entry, and honor `movable = false`. Consumers own persistent placement. Interactive controls keep their mouse input, and embedded widgets, tooltips, dropdown popups and context menus retain their normal anchors. Keep secure and protected frames outside this movement behavior.
- Reuse proven OUS2 components where practical while keeping a shared Retail and Forever codebase. Keep `libOUS_Demo` an independent embedded consumer and develop the library in the main project.
- Prefer the Anchor Selector for nine-position choices. For appearance editors where it fits, follow the accepted cooldown dialog pattern with a live preview, fixed separators, common controls first, and a collapsible advanced section. Compose existing widgets and keep layout, reset behavior and persistence consumer-owned.
- Update the relevant [API](Documentation/API.md), [integration](Documentation/Integration.md), and [theme development](Documentation/ThemeDevelopment.md) documentation when public contracts, options or defaults change. Check examples against the implementation and keep the global `odysseus-ui` references aligned when guidance moves.

## Weekly compatibility maintenance

- After Blizzard's weekly maintenance, check the Retail and Forever builds and interface versions, and refresh the local Blizzard UI source references.
- Review relevant API and FrameXML changes, address demonstrated compatibility problems, and run focused in-game demo tests under the client testing policy above.
- Keep maintenance focused. Avoid unnecessary full audits, automatic changes, version bumps and refactoring. Implementation and distribution remain operator-controlled.
