#!/usr/bin/env python3
"""Open an HTTP(S) URL in original Arc, selecting an exact match before creating.

Usage: python3 tools/arc_open_url.py 'https://example.com/'
       python3 tools/arc_open_url.py --all-spaces 'https://example.com/'

Default scope is the front normal window's exposed tabs. --all-spaces searches
all normal windows and their Spaces and can cross Profiles/account contexts.
This is an explicit opening entry point, not a global link interceptor. It does
not modify Arc, register a default browser, reload tabs, or read credentials.
macOS may ask permission for the invoking terminal to automate Arc.
"""
import argparse
import fcntl
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit


SCRIPT = '''on run arguments
    set targetURL to item 1 of arguments
    set searchAllSpaces to (item 2 of arguments is "all")
    set reuseOnly to false
    if (count arguments) > 2 then set reuseOnly to (item 3 of arguments is "reuse-only")
    tell application id "company.thebrowser.Browser"
        set destinationWindow to 0
        if reuseOnly and (count windows) > 0 then
            if incognito of window 1 then return "not-found"
        end if
        repeat with windowIndex from 1 to count windows
            if not (incognito of window windowIndex) then
                if destinationWindow is 0 then set destinationWindow to windowIndex
                if searchAllSpaces or windowIndex is destinationWindow then
                    repeat with tabIndex from 1 to count tabs of window windowIndex
                        considering case
                            set matchesURL to (URL of tab tabIndex of window windowIndex is targetURL)
                        end considering
                        if matchesURL then
                            select tab tabIndex of window windowIndex
                            activate
                            return "reused"
                        end if
                    end repeat
                    if searchAllSpaces then
                        repeat with spaceIndex from 1 to count spaces of window windowIndex
                            repeat with tabIndex from 1 to count tabs of space spaceIndex of window windowIndex
                                considering case
                                    set matchesURL to (URL of tab tabIndex of space spaceIndex of window windowIndex is targetURL)
                                end considering
                                if matchesURL then
                                    focus space spaceIndex of window windowIndex
                                    select tab tabIndex of space spaceIndex of window windowIndex
                                    activate
                                    return "reused"
                                end if
                            end repeat
                        end repeat
                    end if
                end if
            end if
        end repeat
        if reuseOnly then return "not-found"
        if destinationWindow is 0 then
            make new window
            set destinationWindow to 1
        end if
        tell window destinationWindow
            make new tab with properties {URL:targetURL}
        end tell
        repeat with tabIndex from 1 to count tabs of window destinationWindow
            considering case
                set matchesURL to (URL of tab tabIndex of window destinationWindow is targetURL)
            end considering
            if matchesURL then
                select tab tabIndex of window destinationWindow
                activate
                return "opened"
            end if
        end repeat
        error "Arc created a tab but did not expose it for selection; no retry was attempted."
    end tell
end run
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--all-spaces', action='store_true', help='search all normal windows and Spaces, including other Profiles')
    parser.add_argument('url', help='exact HTTP(S) URL; query and fragment are significant')
    args = parser.parse_args()
    try:
        parsed = urlsplit(args.url)
        if parsed.scheme not in ('http', 'https') or not parsed.hostname:
            raise ValueError('expected an absolute HTTP(S) URL')
        if parsed.username is not None or parsed.password is not None:
            raise ValueError('credentials in URLs are not supported')
        if any(character.isspace() or ord(character) < 32 or ord(character) == 127 for character in args.url):
            raise ValueError('encode whitespace and control characters in the URL')
        parsed.port
    except ValueError as error:
        parser.error(str(error))

    # Chromium serializes an empty root path as '/'; keep query/fragment intact.
    target_url = args.url
    if not parsed.path:
        authority_end = len(args.url.split('://', 1)[0]) + 3 + len(parsed.netloc)
        target_url = args.url[:authority_end] + '/' + args.url[authority_end:]

    # Serialize invocations of this entry point; Arc's own UI remains independent.
    # Use the per-user macOS temporary directory and never store the supplied URL.
    lock_path = Path(tempfile.gettempdir()) / f'arc-open-url-{os.getuid()}.lock'
    flags = os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW
    with os.fdopen(os.open(lock_path, flags, 0o600), 'w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        result = subprocess.run(
            ['/usr/bin/osascript', '-e', SCRIPT, '--', target_url, 'all' if args.all_spaces else 'window'],
            capture_output=True, text=True,
        )
    if result.returncode:
        # A failed lookup must never fall back to blindly opening another tab.
        print(result.stderr.strip(), file=sys.stderr)
        return result.returncode
    print(result.stdout.strip())
    return 0


if __name__ == '__main__':
    sys.exit(main())
