#!/usr/bin/env python3
"""Writes tools/premade/tracks.tsv: the lines of the eight Animal Crackers races, from GTA VI's own track files.

    python3 -I tools/premade/from-trackdata.py <folder of the track files as XML> [tools/premade/tracks.tsv]

The folder holds the game's <layout>_trackdata files as vicerpf writes them (vicerpf convert <archive> -o out):
they are in story000.rpf, in the nested archive 1984e3a5f7604acb.rpf, under the 64-bit name hashes below. This
script only reads them. Nothing in tracks.tsv is made up: every point is a point of the game's file, in the
game's order, and the one point that is not (the last of a run-off cut to 40 m) lies on the file's own line.

A track file holds sections. Each is a row of cross-sections 5 m apart: the left edge, the right edge, the middle,
the width. The section 0x27EB33D7 is the main line. The others are ways round (a side track that leaves the main
line and joins it again) or, at Red Canyon Run, the piece the start is on. Markers on a section say where the
race starts (0x59C16252, pole position), where its checkpoints are (0x6D3D40D4) and where it ends (0xDC447B94).

For the arrow boards the stage's way also carries the track's two edges at each point (the file's own left and
right edge, with their heights), and the race's checkpoints are written out in the file's order for the dots on
the minimap.
"""
import math
import sys
import xml.etree.ElementTree as ET

MAIN = '0x27EB33D7'
RUNOFF = 40.0

# id, the game's name for the race, the group, the layout the track file belongs to, the file's name hash
RACES = [
    ('ac-wetlands-circuit', 'Wetlands Circuit', 'Big Pine', 'vehicleracinglummoxcountyoffroad03', '628acaf91a9c54a6'),
    ('ac-landfill', 'Landfill', 'Big Pine', 'vehicleracinglummoxcountytrashmound', '3c4dcb469eb819a2'),
    ('ac-red-canyon-run', 'Red Canyon Run', 'Grayson', 'vehicleracingkellycountyrouteg', '87bbb4b800b13d67'),
    ('ac-farm-tour', 'Farm Tour', 'Grayson', 'vehicleracingkellycountyroutec', '505b53ed88d3de64'),
    ('ac-golf-tour', 'Golf Tour', 'Ranchers', 'vehicleracingkellycountyroutek', 'a93581f389848d35'),
    ('ac-log-jam', 'Log Jam', 'Ranchers', 'vehicleracinglummoxcountywooden', '451000375ef89136'),
    ('ac-strip-mine', 'Strip Mine', "Redshaw's", 'vehicleracinglummoxcountycoalsilo', '57a6d53e643edbef'),
    ('ac-mountainside', 'Mountainside', "Redshaw's", 'vehicleracinglummoxcountyroutec', '84c0b534f6caea7d'),
]


def v3(text):
    return [float(x) for x in text.split(',')][:3]


def load(path):
    root = ET.parse(path).getroot()
    secs = {}
    for s in root.find('_0xF772A4F4'):
        pts = [v3(it.find('_0x8D2BCA72').text) + [float(it.find('_0x27476C14').text)]
               + v3(it.find('_0xB9387855').text) + v3(it.find('_0xDC0E7F69').text) for it in s.find('_0x92EC8EF2')]
        marks = [(it.get('type'), v3(it.find('_0x6D629B08').text)) for it in s.find('_0x9FABF565')]
        secs[s.find('_0x0052A72C').text] = (pts, marks)
    return secs


def nearest(pts, p):
    i = min(range(len(pts)), key=lambda k: math.dist(pts[k][:2], p[:2]))
    return i, math.dist(pts[i][:2], p[:2])


def mark(secs, kind):
    for sid, (pts, marks) in secs.items():
        for t, p in marks:
            if t == kind:
                i, d = nearest(pts, p)
                assert d < 1.0, (kind, sid, d)
                return sid, i
    raise SystemExit('no marker ' + kind)


def cut(points, metres):
    """The first `metres` of a row of points, the last one put on the row's own line."""
    out, left = [points[0]], metres
    for a, b in zip(points, points[1:]):
        d = math.dist(a[:2], b[:2])
        if d >= left:
            f = left / d
            out.append([a[k] + (b[k] - a[k]) * f for k in range(len(a))])
            return out
        out.append(b)
        left -= d
    return out


def checkpoints(secs, line):
    """The race's checkpoints that lie on the stage's way, as the file orders them: (x, y, z) each."""
    out = []
    for sid, (pts, marks) in secs.items():
        for t, p in marks:
            if t == '_0x6D3D40D4':
                i, d = nearest(line, p)
                if d < 3.0:
                    out.append(p)
    return out


def build(secs):
    main = secs[MAIN][0]
    n = len(main)
    closed = math.dist(main[0][:2], main[-1][:2]) < 25
    ssec, si = mark(secs, '_0x59C16252')
    fsec, fi = mark(secs, '_0xDC447B94')
    assert fsec == MAIN
    others = [pts for sid, (pts, _) in secs.items() if sid not in (MAIN, ssec)]
    if ssec == MAIN and closed:
        # a lap: from pole position round to it again
        line = main[si:] + main[:si]
        assert fi >= si
        before = sum(math.dist(main[k % n][:2], main[(k + 1) % n][:2]) for k in range(fi, n + si))
        info = {'kind': 'lap', 'finish_before': before}
        return line, others, info
    if ssec == MAIN:
        line = main[si:]                      # the track ends a point or two behind the finish
        beyond = sum(math.dist(a[:2], b[:2]) for a, b in zip(main[fi:], main[fi + 1:]))
        return line, others, {'kind': 'run', 'beyond': beyond}
    # the start is on a piece of its own, which joins the main line: its last point is a point of the main line
    start = secs[ssec][0]
    j, d = nearest(main, start[-1])
    assert d < 0.5 and closed and j < fi
    tail = cut(main[fi:] + main[:j], RUNOFF)  # the main line goes on behind the finish: 40 m of it to brake on
    line = start[si:] + main[j + 1:fi] + tail
    others = others + [start[:si + 1], main[fi:] + main[:j + 1]]
    return line, others, {'kind': 'run', 'beyond': RUNOFF}


def main_():
    folder = sys.argv[1].rstrip('/') + '/'
    out = sys.argv[2] if len(sys.argv) > 2 else 'tools/premade/tracks.tsv'
    rows = [
        "# ViceRally: the lines of the eight Animal Crackers races, from GTA VI's own track files (build 1.0.2.1).",
        '# Written by tools/premade/from-trackdata.py from the files <layout>_trackdata in story000.rpf, as vicerpf',
        '# (github.com/0x000NULL/vicerpf) reads them. Every point is a point of the game\'s file: the middle of the',
        '# track there and how wide the track is. See NOTICE.md.',
        '#',
        '# race <id> <kind> <metres> <name> | <group> | <layout> | <name hash of the track file>',
        '#   kind lap: one lap from pole position; metres: how far before the lap\'s end the race\'s finish line is',
        '#   kind run: from pole position to the end of the line; metres: how much of the line lies behind the finish',
        '# <id> line <n> <x> <y> <z> <width> <left edge x y z> <right edge x y z>   the race\'s way, in driving order',
        '# <id> other<k> <n> <x> <y> <z> <width>  another way of the same track: where it leaves the line is a fork',
        '# <id> check <k> <x> <y> <z>             a checkpoint of the race on that way, in the file\'s order',
    ]
    for rid, name, group, layout, h in RACES:
        secs = load(folder + h + '.zmt.xml')
        line, others, info = build(secs)
        metres = info.get('finish_before', info.get('beyond'))
        rows.append('race\t%s\t%s\t%.1f\t%s | %s | %s | %s' % (rid, info['kind'], metres, name, group, layout, h))
        for part, pts in [('line', line)] + [('other%d' % (k + 1), o) for k, o in enumerate(others)]:
            for i, p in enumerate(pts):
                row = '%s\t%s\t%d\t%.2f\t%.2f\t%.2f\t%.1f' % (rid, part, i + 1, p[0], p[1], p[2], p[3])
                if part == 'line':
                    row += ''.join('\t%.2f' % v for v in p[4:10])
                rows.append(row)
        checks = checkpoints(secs, line)
        for k, c in enumerate(checks):
            rows.append('%s\tcheck\t%d\t%.2f\t%.2f\t%.2f' % (rid, k + 1, c[0], c[1], c[2]))
        length = sum(math.dist(a[:2], b[:2]) for a, b in zip(line, line[1:]))
        print('%-20s %-4s %4d points %5.0f m, %2d other ways, %.1f m, %d checkpoints' % (
            rid, info['kind'], len(line), length, len(others), metres, len(checks)))
    with open(out, 'w', newline='\n') as f:
        f.write('\n'.join(rows) + '\n')


if __name__ == '__main__':
    main_()
