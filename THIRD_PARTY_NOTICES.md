# Third-party and artwork notices

The [MIT license](LICENSE) covers original libOUS material that Odysseas68 has the rights to license. Bundled libraries retain their own terms and notices. This grant excludes client-provided Blizzard assets, externally registered media, and the artwork identified below as pending provenance review.

## LibStub

The bundled runtime includes LibStub source revision 76, registration minor 2. Its source dedicates it to the public domain and retains its contributor credits. [Bundled source](Libs/LibStub/LibStub.lua) · [Upstream project](https://www.wowace.com/projects/libstub)

## CallbackHandler-1.0

The demo embeds source revision 26, registration minor 8, from the 1.0.9 release. The standalone project lists BSD terms. The corresponding Ace3 distribution carries the 2007 Ace3 Development Team copyright, conditions and disclaimer, including a restriction on standalone redistribution. The demo bundles the library as a dependency and retains the full Ace3 notice. [Bundled source](Demo/libOUS_Demo/Libs/CallbackHandler-1.0/CallbackHandler-1.0.lua) · [Ace3 license](Demo/libOUS_Demo/Licenses/Ace3-Style-BSD.txt) · [Upstream release](https://www.wowace.com/projects/callbackhandler/files/4167614) · [Standalone license metadata](https://www.curseforge.com/wow/addons/callbackhandler/license)

## LibSharedMedia-3.0

The demo embeds source revision r189, registration minor 12000005. The complete bundled Lua source credits Elkano and identifies Haste/Otravi's SurfaceLib as inspiration. The r189 source header specifies LGPL v2.1. The current CurseForge project metadata lists All Rights Reserved. The original source notice and full LGPL text accompany this specific copy. [Bundled source](Demo/libOUS_Demo/Libs/LibSharedMedia-3.0/LibSharedMedia-3.0.lua) · [LGPL 2.1 license](Demo/libOUS_Demo/Licenses/LGPL-2.1.txt) · [Upstream r189 release record](https://www.curseforge.com/wow/addons/libsharedmedia-3-0/files/10140978/additional-files) · [Current project metadata](https://www.curseforge.com/wow/addons/libsharedmedia-3-0/license)

Users may modify the combined demo for their own use and reverse engineer it to debug those modifications under the applicable license terms. To use a compatible modified library, exit WoW, replace the demo's copy under `Libs/LibSharedMedia-3.0/`, and restart WoW. Disable other providers when testing that exact copy because LibStub selects by registration minor.

## Artwork provenance

The four Midnight Gold source JPEGs under `Artwork/MidnightGold/Source/` contain AI-generation provenance markers. This includes both emblems, the module icon sheet and the poster. The project records how the supplied images were processed into transparent masters and runtime textures. The generation service, applicable output terms and rights to any generation inputs need confirmation. The MIT grant excludes these source files, their processed and runtime derivatives, and other artwork whose licensing rights have yet to be verified. [Artwork preparation](Tools/PrepareArtwork.py) · [Theme media conventions](Documentation/ThemeDevelopment.md#media-artwork-and-portability)

The window control glyphs have separate, reproducible geometric source in the repository. Pillow is a development tool. LibDataBroker and LibDBIcon are optional external integrations. Their code, and Blizzard fonts and textures referenced by client resource paths, are outside the bundled library payload. [Window icon generator](Tools/GenerateWindowControlIcons.py)
