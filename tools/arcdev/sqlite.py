"""Read-only integrity checks shared by private-profile copy and native verification."""
from pathlib import Path
import sqlite3


def quick_check(file):
    with sqlite3.connect(Path(file).resolve().as_uri() + '?mode=ro', uri=True) as connection:
        return connection.execute('PRAGMA quick_check').fetchone()[0] == 'ok'
