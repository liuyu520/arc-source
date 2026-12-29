#!/usr/bin/env python3
"""Drive automatic configuration following with a synthetic Arc directory."""
import json
from pathlib import Path
import tempfile

from arcdev.validation import run_app_check

with tempfile.TemporaryDirectory(prefix='arc-follow-ui-') as folder:
    folder=Path(folder);source=folder/'Arc';source.mkdir()
    home='thebrowser.company.defaultPersonalSpaceID'
    def node(identifier,data,parent=None,children=None):
        return dict(id=identifier,data=data,parentID=parent,childrenIds=children or [],title=None,createdAt=100.0,isUnread=False)
    pinned='10000000-0000-0000-0000-000000000001'
    today='10000000-0000-0000-0000-000000000002'
    favorite='10000000-0000-0000-0000-000000000003'
    a='20000000-0000-0000-0000-000000000001';b='20000000-0000-0000-0000-000000000002'
    items=[]
    for identifier,item in [(pinned,node(pinned,{'itemContainer':{}},children=[a,b])),(today,node(today,{'itemContainer':{}})),(favorite,node(favorite,{'itemContainer':{}})),(a,node(a,{'tab':{'savedURL':'https://one.example.test','savedTitle':'First','savedMuteStatus':'allowAudio'}},pinned)),(b,node(b,{'tab':{'savedURL':'https://two.example.test','savedTitle':'Second','savedMuteStatus':'allowAudio'}},pinned))]:items.extend([identifier,item])
    work = '30000000-0000-0000-0000-000000000001'
    spaces = [
        home, {'id': home, 'profile': {'default': True}, 'containerIDs': ['pinned', pinned, 'unpinned', today]},
        work, {'id': work, 'profile': {'default': True}, 'containerIDs': []},
    ]
    sidebar={'version':1,'sidebar':{'containers':[{'global':{}},{'spaces':spaces,'items':items,'topAppsContainerIDs':[{'default':True},favorite]}]}}
    (source/'StorableSidebar.json').write_text(json.dumps(sidebar))
    (source/'StorableWindows.json').write_text(json.dumps({'version':1,'lastFocusedSpaceID':home,'windows':[]}))
    (source/'ArcPreferences.json').write_text(json.dumps({'autoArchiveTimeThreshold':'never'}))
    report = run_app_check('--arc-follow-test', 'arc-follow-ui-checks',
        arguments=['--arc-source', str(source)], disable_network=True)
print(json.dumps(report,indent=2))
if report['failed']:raise SystemExit(1)
