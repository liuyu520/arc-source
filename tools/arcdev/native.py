"""Prepare local native hosts without adding the original engine to delivery artifacts."""
from pathlib import Path
import os
import plistlib
import shutil

EXPECTED_VERSION = '155.0.8059.40'
ORIGINAL_FRAMEWORK = Path('/Applications/Arc.app/Contents/Frameworks/ArcCore.framework')
# Kept beside the private profile data so a host without its own copy still gets one after
# the original Arc bundle is gone. `ARC_REPLICA_FRAMEWORK` points at a copy outside the app,
# e.g. one shipped with the delivery archive so a machine without Arc can still build.
PRIVATE_FRAMEWORK = Path.home() / 'Library/Application Support/ArcReplica/Native/ArcCore.framework'
OVERRIDE_ENV = 'ARC_REPLICA_FRAMEWORK'


def _override():
    value = os.environ.get(OVERRIDE_ENV)
    return Path(value).expanduser() if value else None


def _framework_sources():
    yield _override()
    yield PRIVATE_FRAMEWORK
    app = Path(__file__).resolve().parents[2] / 'source/.build'
    yield min(app.glob('**/*.app/Contents/Frameworks/ArcCore.framework'), default=None)
    yield ORIGINAL_FRAMEWORK


def source_framework(exclude=None):
    """Override, the private copy, a previously staged bundle copy, then the installed Arc.

    `exclude` skips a candidate that is also the destination, so staging into the bundle the
    framework was found in never deletes its own source."""
    for candidate in _framework_sources():
        if candidate is None or (exclude is not None and candidate.resolve() == exclude.resolve()):
            continue
        if (candidate / 'Resources/Info.plist').is_file():
            return candidate
    return None


def framework_version(framework):
    return plistlib.loads((framework / 'Resources/Info.plist').read_bytes())['CFBundleShortVersionString']


def _verify(framework, expected_version):
    version = framework_version(framework)
    if version != expected_version:
        raise ValueError(f'Unverified native ABI version: {version}')


def _copy(source, destination):
    destination.parent.mkdir(parents=True, exist_ok=True)
    staging = destination.parent / (destination.name + '.partial')
    if staging.exists():
        shutil.rmtree(staging)
    shutil.copytree(source, staging, symlinks=True)
    if destination.exists():
        shutil.rmtree(destination)
    staging.rename(destination)


def keep_private_copy(override=None):
    """Copy the original framework into the private directory once, so later runs survive its
    removal. An existing usable copy is kept rather than overwritten on every check. The
    override may be a framework copy from a delivery archive, not only an installed Arc."""
    source = Path(override).expanduser() if override else (_override() or ORIGINAL_FRAMEWORK)
    if not (source / 'Resources/Info.plist').is_file():
        if (PRIVATE_FRAMEWORK / 'Resources/Info.plist').is_file():
            return PRIVATE_FRAMEWORK
        raise ValueError(
            f'No ArcCore.framework to keep: {source}. Install Arc, or set {OVERRIDE_ENV} to a '
            'framework copy such as the one in the delivery archive.')
    _verify(source, EXPECTED_VERSION)
    if (PRIVATE_FRAMEWORK / 'Resources/Info.plist').is_file():
        if framework_version(PRIVATE_FRAMEWORK) == framework_version(source):
            return PRIVATE_FRAMEWORK
    _copy(source, PRIVATE_FRAMEWORK)
    _verify(PRIVATE_FRAMEWORK, EXPECTED_VERSION)
    return PRIVATE_FRAMEWORK


def prepare_framework(app):
    """Place the framework inside the app under test and return its executable path."""
    app = Path(app).resolve()
    original = Path('/Applications/Arc.app').resolve()
    if app == original or app.is_relative_to(original):
        raise ValueError('The original Arc bundle must remain read-only')
    destination = app / 'Contents/Frameworks/ArcCore.framework'
    source = source_framework(exclude=destination)
    if source is None:
        raise ValueError(
            f'No ArcCore.framework to stage into {app}. Install Arc, or set {OVERRIDE_ENV}.')
    _verify(source, EXPECTED_VERSION)
    # Reuse the staged copy only when it matches the resolved source, so changing the source
    # (or swapping the Azc copy out) is picked up instead of silently keeping the old one.
    if destination.exists():
        if (destination / 'Resources/Info.plist').is_file() and \
                framework_version(destination) == framework_version(source):
            return destination / 'ArcCore'
        shutil.rmtree(destination)
    _copy(source, destination)
    _verify(destination, EXPECTED_VERSION)
    return destination / 'ArcCore'
