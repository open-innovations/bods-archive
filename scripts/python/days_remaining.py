import os
import shutil

ARCHIVE = os.environ["BODSARCHIVE"].rstrip("/")


def write(path, text):
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def main():
    """
    To estimate the days of remaining storage, we need to know roughly how much data we collect per day (A)
    and how much disk space we have left (B), then do B/A. (A) is a one-liner. (B) requires a bit more thought.

    As a first guess, we might says "how many days has our archive been running for?". If our archive were perfect,
    then this would be sufficient. However, sometimes our archive misses full or partial days of data.

    Therefore, we count the number of days that we collected at least 1MB of GTFS-RT data. This is not perfect, but
    it is a good approximation. We picked GTFS-RT and not the timetables or Siri-VM because the daily
    GTFS-RT files are the largest and we stopped collecting SIRI-VM for about a month in November 2026.

    The real data varies in size and past file size can only roughly indicate future file size. Therefore, the remaining
    number of days should be taken as a rough guide with an error margin of +/- 15 days.
    """
    # To estimate the number of
    # Count the number of days where we have at least 1MB of GTFS-RT data
    gtfsrt_path = os.path.join(ARCHIVE, "gtfsrt")
    approx_days_stored = len(
        [
            name
            for name in os.listdir(gtfsrt_path)
            if os.path.join(gtfsrt_path, name).endswith(".zst")
            and os.path.getsize(os.path.join(gtfsrt_path, name)) > 1e6
        ]
    )

    assert approx_days_stored > 0, "Approx days stored is 0"

    # Get the total disk usage of the archive
    disk_usage = shutil.disk_usage(ARCHIVE)

    # Approximate disk usage per day of stored data
    approx_usage_per_day = disk_usage.used / approx_days_stored

    # Approximate number of days remaining
    approx_days_remaining = disk_usage.free / approx_usage_per_day

    print("Days remaining:", approx_days_remaining)

    write(
        f"{ARCHIVE}/free.txt",
        f"{int(approx_days_remaining)} days",
    )


if __name__ == "__main__":
    main()
