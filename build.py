"""Build the installable game ZIP; no dependencies or private data are bundled."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'mod_art_contract_teleport-1.1.0.zip'
FILES = {
    'mod_art_contract_teleport.nut': 'scripts/!mods_preload/mod_art_contract_teleport.nut',
    'portal.nut': 'scripts/mods/art_contract_teleport/portal.nut',
    'README_ARTTP.txt': 'README_ARTTP.txt',
    'LICENSE': 'LICENSE',
}
with ZipFile(OUT, 'w', compression=ZIP_DEFLATED) as z:
    for src, entry in FILES.items():
        z.write(ROOT / src, entry)
with ZipFile(OUT) as z:
    assert z.testzip() is None
    assert set(z.namelist()) == set(FILES.values())
print(OUT.name)
