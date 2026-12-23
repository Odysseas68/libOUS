"""Rebuild the demo's generated Libs/libOUS copy from the library checkout."""

from pathlib import Path, PureWindowsPath
import shutil
from tempfile import mkdtemp
from xml.etree import ElementTree


def main():
    root = Path(__file__).resolve().parents[1]
    parent = root / "Demo/libOUS_Demo/Libs"
    destination = parent / "libOUS"
    if destination.resolve() != destination or (destination.exists() and not destination.is_dir()):
        raise ValueError(f"Expected a local generated directory at {destination}")

    manifest = root / "libOUS.xml"
    scripts = ElementTree.parse(manifest).findall("{http://www.blizzard.com/wow/ui/}Script")
    runtime = [manifest, *(root / PureWindowsPath(script.attrib["file"]).as_posix() for script in scripts)]
    runtime.extend(sorted((root / "Themes").glob("*/Media/**/*.tga")))

    parent.mkdir(parents=True, exist_ok=True)
    staging = Path(mkdtemp(prefix=".libOUS-sync-", dir=parent))
    if staging.resolve().parent != parent:
        raise ValueError(f"Unexpected sync staging directory at {staging}")
    new_copy = staging / "runtime"
    previous = staging / "previous"
    installed = False
    try:
        for source in runtime:
            output = new_copy / source.relative_to(root)
            output.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, output)

        if destination.exists():
            destination.rename(previous)
        try:
            new_copy.rename(destination)
        except OSError:
            if previous.exists():
                previous.rename(destination)
            raise
        installed = True
    finally:
        if installed or not previous.exists():
            shutil.rmtree(staging)

    print(f"Synchronized {len(runtime)} runtime files to {destination.relative_to(root)}")


if __name__ == "__main__":
    main()
