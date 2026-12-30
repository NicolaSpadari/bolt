"""explorer-assets.py THEME_DIR DIR32 NESTING.jsonc OUT_DIR: what the explorer reads, as plain lines.

THEME_DIR holds material-icon-theme.json, DIR32 the pictures given to icon-font.py: the icon numbers come from their order.
icons.txt: `f ICON` and `o ICON OPEN` for any other file and folder, `s SUFFIX ICON`, `n NAME ICON`, `d FOLDER ICON OPEN`, split by tabs, names in lowercase.
nesting.txt: `PARENT<tab>glob,glob`, in the order the rules apply: exact names, then longer ones, then alphabetical.
"""
import glob, json, os, re, sys

theme_dir, pictures, nesting, out = sys.argv[1:]
number = {os.path.basename(p)[:-4]: i for i, p in enumerate(sorted(glob.glob(pictures + '/*.png'), key=lambda p: os.path.basename(p)[:-4]))}
theme = json.load(open(theme_dir + '/material-icon-theme.json'))['themes'][0]
icon = lambda path: number[os.path.basename(path)[:-4]]
kind = lambda k: icon(theme['file_icons'][k]['path'])
known = lambda table: sorted({k.lower(): v for k, v in table.items() if v in theme['file_icons']}.items())  # the theme names a few icons it lacks
folders = theme['directory_icons']
lines = [f"f\t{kind('file')}", f"o\t{icon(folders['collapsed'])}\t{icon(folders['expanded'])}"]
for tag, table in (('s', theme['file_suffixes']), ('n', theme['file_stems'])):
    for key, value in known(table):
        lines.append(f'{tag}\t{key}\t{kind(value)}')
for key, value in sorted({k.lower(): v for k, v in theme['named_directory_icons'].items()}.items()):
    lines.append(f"d\t{key}\t{icon(value['collapsed'])}\t{icon(value['expanded'])}")
open(out + '/icons.txt', 'w').write('\n'.join(lines) + '\n')

rules = []
for m in re.finditer(r'^\s{4}"(.+?)": "(.*)",?$', open(nesting).read(), re.M):
    rules.append((m[1], ','.join(g.strip() for g in m[2].split(',') if g.strip())))
rules.sort(key=lambda r: ('*' in r[0], -len(r[0]), r[0]))
open(out + '/nesting.txt', 'w').write(''.join(f'{k}\t{v}\n' for k, v in rules))
print(len(lines), 'icon names,', len(rules), 'nesting rules')
