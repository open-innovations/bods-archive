# Bus Open Data Service (BODS) Archive

At Open Innovations we like buses. We like Bus Open Data. We want to be able to archive Bus Open Data. This is our prototype for creating an archive of [BODS data](https://www.bus-data.dft.gov.uk/).


## Running the archive tools

### Automatically

The archive is made up of several subtasks set up using cronjobs. Edit the crontab using:

```bash
crontab -e
```

Then add the following:

```bash
BODSARCHIVE=/path/to/archive
15 01 * * * /path/to/scripts/compress_archive.sh >> /path/to/compress.log 2>&1
30 02 * * * /path/to/scripts/timetable.sh >> /path/to/timetable.log 2>&1
45 02 * * * python3 /path/to/scripts/perl/health.py /path/to/webdir >> /path/to/health.log 2>&1
1 * * * * python3 scripts/python/days_remaining.py >> /path/to/days_remaining.log 2>&1
* * * * * /path/to/scripts/archive.sh >> /path/to/archive.log 2>&1
```

* [compress_archive.sh](scripts/compress_archive.sh) compresses yesterday's `gtfsrt` and `sirivm` files into `.tar.zst` archives. Schedule it safely past midnight UTC year-round (e.g. `15 01 * * *` is 00:15 UTC during BST and 01:15 UTC during GMT) so `archive.sh`'s 23:59 UTC run has finished writing before compression starts. Make sure `zstd` is installed and available on cron's `PATH` (typically `/usr/bin:/bin`).
* [timetable.sh](scripts/timetable.sh) downloads and zips the regional timetables at 2:30am each day. Note that these tend to take up roughly 1.3GB per day.
* [health.py](scripts/perl/health.py) updates `free.txt`, per-feed `total-bytes.txt`, and the archive-size calendar chart SVGs (`*-bytes.svg`).
* [archive.sh](scripts/archive.sh) downloads two files per minute for each feed. Redirect its output (e.g. to a log file or `/dev/null`) to avoid cron mail every minute.
* [days_remaining.py](scripts/python/days_remaining.py) estimates number of days left of storage for our archive.

### Manually

```bash
BODSARCHIVE=/path/to/archive scripts/<script_name>.sh
BODSARCHIVE=/path/to/archive scripts/compress_archive.sh 20261105
BODSARCHIVE=/path/to/archive BODSBACKUP=/path/to/bodsbackup scripts/backfill_archive.sh 20261105 20261215
BODSARCHIVE=/path/to/archive python3 scripts/perl/health.py /path/to/webdir
```

### How we store the data

Under `BODSARCHIVE` path, there are 3 directories: gtfsrt, sirivm, and timetables.

As a given day's files are collected, they are stored under `gtfsrt/YYYYMMDD/gtfsrt-YYYYMMDDTHHMMSS.bin`. After that day is done, the files are zipped and compressed into the full day archive in the format `gtfsrt/gtfsrt-YYYYMMDD.tar.zst`. sirivm is the same.

For the timetables, once we have downloaded all regions' files, we zip them into one file under `timetables/timetables-YYYYMMDD.zip`.
