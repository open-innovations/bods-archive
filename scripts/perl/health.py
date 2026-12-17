#!/usr/bin/env python3
"""Summarise the BODS archive and draw calendar charts."""

import glob
import os
import re
import shutil
import sys
from datetime import datetime

from calendar_chart import calendar_chart
from messages import msg, warning

ARCHIVE = os.environ["BODSARCHIVE"].rstrip("/")
WEBDIR = (
    sys.argv[1]
    if len(sys.argv) > 1
    else "/var/www/data.datalibrary.uk/resources/images/"
)
TYPES = {
    "gtfsrt": {"archive_ext": ".tar.zst"},
    "sirivm": {"archive_ext": ".tar.zst"},
    "timetables": {"archive_ext": ".zip"},
}
DATE_DIR_RE = re.compile(r"^[0-9]{8}$")


def is_valid_iso_date(iso):
    try:
        datetime.strptime(iso, "%Y%m%d")
        return True
    except ValueError:
        return False


def human_bytes(n):
    for size, fmt in (
        (1e12, "%.2f TB"),
        (1e9, "%.2f GB"),
        (1e6, "%.1f MB"),
        (1e3, "%.1f kB"),
    ):
        if n > size:
            return fmt % (n / size)
    return str(n)


def dir_size(path):
    return sum(
        os.lstat(os.path.join(root, f)).st_size
        for root, _, files in os.walk(path)
        for f in files
    )


def write(path, text):
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def discover_dates(base, type_, archive_ext):
    """Return sorted YYYYMMDD strings across both flat and legacy YYYY/MM/DD layouts."""
    dates = set()
    archive_re = re.compile(
        rf"^{re.escape(type_)}-([0-9]{{8}}){re.escape(archive_ext)}$"
    )
    for entry in os.scandir(base):
        if entry.is_file():
            if (m := archive_re.match(entry.name)) and is_valid_iso_date(m[1]):
                dates.add(m[1])
        elif (
            entry.is_dir()
            and DATE_DIR_RE.match(entry.name)
            and is_valid_iso_date(entry.name)
        ):
            dates.add(entry.name)

    for daydir in glob.glob(f"{base}/[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]"):
        if os.path.isdir(daydir):
            iso = "".join(daydir.split("/")[-3:])
            if is_valid_iso_date(iso):
                dates.add(iso)

    return sorted(dates)


def build_day_row(base, type_, cfg, iso):
    y, m, d = iso[:4], iso[4:6], iso[6:8]
    archive_name = f"{type_}-{iso}{cfg['archive_ext']}"
    new_archive = os.path.join(base, archive_name)
    new_dir = os.path.join(base, iso)
    legacy_dir = os.path.join(base, y, m, d)
    legacy_archive = os.path.join(legacy_dir, f"{type_}-{iso}.zip")

    links = []
    if os.path.isfile(new_archive):
        nbytes = os.path.getsize(new_archive)
        if os.path.isdir(new_dir):
            links.append(f'<a href="{iso}/">Directory</a>')
        links.append(
            f'<a href="{archive_name}">Download day</a> (<span class="size">{{{{ byteshuman }}}}</span>)'
        )
    elif os.path.isdir(new_dir):
        nbytes = 0
        links.append(f'<a href="{iso}/">Directory</a>')
    else:
        has_day = os.path.isfile(legacy_archive)
        nbytes = os.path.getsize(legacy_archive) if has_day else 0
        legacy_zip_name = f"{type_}-{iso}.zip"
        has_other_files = any(
            entry.is_file() and entry.name != legacy_zip_name
            for entry in os.scandir(legacy_dir)
        )
        if has_other_files or not has_day:
            links.append(f'<a href="{y}/{m}/{d}/">Directory</a>')
        if has_day:
            links.append(
                f'<a href="{y}/{m}/{d}/{legacy_zip_name}">Download day</a> (<span class="size">{{{{ byteshuman }}}}</span>)'
            )

    return {
        "date": f"{y}-{m}-{d}",
        "bytes": nbytes,
        "byteshuman": human_bytes(nbytes),
        "links": "\n".join(links),
    }


def main():
    # Rough number of days of disk left
    write(
        f"{ARCHIVE}/free.txt",
        f"{int(shutil.disk_usage(ARCHIVE).free / (2 * 90e9 / 7))} days",
    )

    tooltip = (
        "<strong>%d %B %Y</strong>\n"
        "Size: <strong>{{ byteshuman }}</strong>\n"
        "{{ links }}"
    )

    for type_, cfg in sorted(TYPES.items()):
        msg(f"Type: <green>{type_}<none>\n")
        base = f"{ARCHIVE}/{type_}"
        if not os.path.isdir(base):
            warning(f"Missing directory <cyan>{base}<none>, skipping\n")
            continue

        size = human_bytes(dir_size(base))
        msg(
            f"Save <yellow>{type_}<none> size (<green>{size}<none>) to <cyan>{base}/total-bytes.txt<none>\n"
        )
        write(f"{base}/total-bytes.txt", size)

        rows = [
            build_day_row(base, type_, cfg, iso)
            for iso in discover_dates(base, type_, cfg["archive_ext"])
        ]

        if rows and os.path.isdir(WEBDIR):
            path = os.path.join(WEBDIR, f"{type_}-bytes.svg")
            msg(f"Save SVG <cyan>{path}<none>\n")
            write(
                path,
                calendar_chart(rows, "date", "bytes", tooltip=tooltip, order="reverse"),
            )


if __name__ == "__main__":
    main()
