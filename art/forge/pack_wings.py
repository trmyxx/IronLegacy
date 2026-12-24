"""Emit the Forge wings installer for the Studio Edit command bar."""
from pathlib import Path

here = Path(__file__).resolve().parent

def pack():
    template = (here / 'install_wings.luau').read_text(encoding='utf-8-sig')
    base = (here / 'install.luau').read_text(encoding='utf-8-sig')
    factory = base[base.index('local V,C='):base.index('local marker=')]
    geometry = (here / 'wings.json').read_text(encoding='utf-8')
    return (template.replace('[==[__GEOMETRY__]==]', '[==[' + geometry + ']==]')
            .replace('\n__PART_FACTORY__\n', '\n' + factory + '\n'))

if __name__ == '__main__':
    print(pack())
