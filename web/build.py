"""Compile the generated sources without modifying them."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
LIBRARY = ROOT / 'web' / 'build' / 'libelevador.so'


def build():
    LIBRARY.parent.mkdir(exist_ok=True)
    subprocess.run(['cc', '-std=c11', '-Wall', '-Wextra', '-Werror',
                    '-Wno-unused-parameter', '-shared', '-fPIC', '-O2',
                    *map(str, sorted((ROOT / 'implementacao/c').glob('*_i.c'))),
                    '-o', str(LIBRARY)], check=True)
    return LIBRARY


if __name__ == '__main__':
    print(build())
