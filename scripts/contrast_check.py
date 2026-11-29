"""WCAG 2.1 AA contrast check for the four VYTOR AI themes.

Run:  python scripts/contrast_check.py
Exits with code 1 if any required pair fails. Keep THEMES in sync with
lib/core/theme/app_palettes.dart (source of truth in docs/DESIGN_SYSTEM.md).
"""
import sys

THEMES = {
    'Men-Dark': dict(bg='#0E0F12', surface='#1A1C21', primary='#C6FF3D', secondary='#3DD6FF',
                     text='#F5F7FA', muted='#8A8F98', on_primary='#0E0F12', on_secondary='#0E0F12',
                     success='#4ADE80', warning='#FBBF24', error='#FF7A7A'),
    'Men-Light': dict(bg='#F4F5F7', surface='#FFFFFF', primary='#4F7A00', secondary='#007A97',
                      text='#111317', muted='#5E636B', on_primary='#FFFFFF', on_secondary='#FFFFFF',
                      success='#15803D', warning='#A15C07', error='#C62828'),
    'Women-Dark': dict(bg='#120E14', surface='#1E1822', primary='#FF6B8B', secondary='#A78BFA',
                       text='#FAF5F8', muted='#9A8F9E', on_primary='#120E14', on_secondary='#120E14',
                       success='#4ADE80', warning='#FBBF24', error='#FF8A8A'),
    'Women-Light': dict(bg='#FFF7F9', surface='#FFFFFF', primary='#DB2751', secondary='#7A5AE0',
                        text='#1A1218', muted='#6B5F6E', on_primary='#FFFFFF', on_secondary='#FFFFFF',
                        success='#15803D', warning='#A15C07', error='#C62828'),
}

# (foreground, background, required ratio, usage). 4.5 = normal text, 3.0 = large text / UI parts.
CHECKS = [
    ('text', 'bg', 4.5, 'body text'),
    ('text', 'surface', 4.5, 'body text on card'),
    ('muted', 'bg', 4.5, 'secondary text'),
    ('muted', 'surface', 4.5, 'secondary text on card'),
    ('primary', 'bg', 4.5, 'accent used as text/link'),
    ('primary', 'surface', 4.5, 'accent text on card'),
    ('secondary', 'bg', 4.5, 'secondary accent as text'),
    ('secondary', 'surface', 4.5, 'secondary accent text on card'),
    ('on_primary', 'primary', 4.5, 'label on primary button'),
    ('on_secondary', 'secondary', 4.5, 'label on secondary fill'),
    ('muted', 'surface', 3.0, 'input border / UI boundary'),
    ('success', 'bg', 4.5, 'success text'),
    ('success', 'surface', 4.5, 'success text on card'),
    ('warning', 'bg', 4.5, 'warning text'),
    ('warning', 'surface', 4.5, 'warning text on card'),
    ('error', 'bg', 4.5, 'error text'),
    ('error', 'surface', 4.5, 'error text on card'),
]


def luminance(hex_):
    h = hex_.lstrip('#')
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

    def ch(c):
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def ratio(a, b):
    hi, lo = sorted((luminance(a), luminance(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def main():
    failures = 0
    print('| Theme | Pair | Ratio | Needs | Result |')
    print('|---|---|---|---|---|')
    for name, t in THEMES.items():
        for fg, bg, need, use in CHECKS:
            r = ratio(t[fg], t[bg])
            ok = r >= need
            failures += not ok
            print(f'| {name} | {fg} on {bg} ({use}) | {r:.2f} | {need} | {"PASS" if ok else "FAIL"} |')
    print(f'\n{failures} failure(s)')
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
