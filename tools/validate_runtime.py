#!/usr/bin/env python3
"""Check renderer/window lifecycle and profile consistency using a synthetic private session."""
import argparse
import json
from pathlib import Path
from arcdev.validation import run_app_check


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--little-arc', action='store_true', help='check Little Arc routing, windows and archive off screen')
    mode.add_argument('--tools', action='store_true', help='check the toolbar tools in a hidden window')
    mode.add_argument('--web-context-menu', action='store_true', help='check native page menus in a hidden WebKit window')
    mode.add_argument('--page-find', action='store_true', help='check page find in an isolated hidden WebKit window')
    mode.add_argument('--page-find-idle', action='store_true', help='also wait for the real three-minute Find timeout')
    mode.add_argument('--website-automation', action='store_true', help='check website workflows without showing a window')
    mode.add_argument('--space-bar', action='store_true', help='check the bottom Space bar in a hidden workspace')
    mode.add_argument('--space-cookies', action='store_true', help='check Space cookie settings without showing a window')
    mode.add_argument('--static-cache', action='store_true', help='check static resource cache rules without showing a window')
    mode.add_argument('--page-activity', action='store_true', help='check page lifecycle without showing a window')
    mode.add_argument('--sidebar-selection', action='store_true', help='only check native sidebar tab selection')
    mode.add_argument('--resident-websites', action='store_true', help='check the resident website form')
    mode.add_argument('--sidebar-hover', action='store_true', help='only check hover-driven sidebar width')
    mode.add_argument('--icloud-passwords-xpi', type=Path, metavar='FILE',
                        help="also exercise Apple's unmodified iCloud Passwords 3.4.0 Firefox extension")
    args = parser.parse_args()
    arguments = ()
    name = 'runtime-ui-checks'
    if args.little_arc:
        arguments = ('--little-arc-only',)
        name = 'little-arc-checks'
    elif args.tools:
        arguments = ('--tools-only',)
        name = 'tools-checks'
    elif args.web_context_menu:
        arguments = ('--web-context-menu-only',)
        name = 'web-context-menu-checks'
    elif args.page_find_idle:
        arguments = ('--page-find-only', '--page-find-idle')
        name = 'page-find-idle-checks'
    elif args.page_find:
        arguments = ('--page-find-only',)
        name = 'page-find-checks'
    elif args.website_automation:
        arguments = ('--website-automation-only',)
        name = 'website-automation-checks'
    elif args.space_bar:
        arguments = ('--space-bar-only',)
        name = 'space-bar-checks'
    elif args.space_cookies:
        arguments = ('--space-cookies-only',)
        name = 'space-cookie-checks'
    elif args.static_cache:
        arguments = ('--static-cache-only',)
        name = 'static-cache-checks'
    elif args.page_activity:
        arguments = ('--page-activity-only',)
        name = 'page-activity-checks'
    elif args.sidebar_selection:
        arguments = ('--sidebar-selection-only',)
        name = 'sidebar-selection-checks'
    elif args.resident_websites:
        arguments = ('--resident-websites-only',)
        name = 'resident-website-checks'
    elif args.sidebar_hover:
        arguments = ('--sidebar-hover-only',)
        name = 'sidebar-hover-checks'
    elif args.icloud_passwords_xpi:
        arguments = ('--icloud-passwords-xpi', args.icloud_passwords_xpi.resolve())
        name = 'icloud-extension-runtime'
    report = run_app_check('--runtime-test', name, arguments=arguments, disable_network=True,
                           timeout=270 if args.page_find_idle else 180)
    print(json.dumps(report, indent=2, ensure_ascii=False))
    if report['failed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
