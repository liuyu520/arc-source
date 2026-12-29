"""One synthetic HTTP/cookie fixture shared by native host and formal-UI checks."""
import http.server
import json


def install_navigation_fixture(app, origin):
    """Install a synthetic MV3 extension in the disposable test bundle, scoped to one page."""
    extension = app / 'Contents/Resources/NavigationFixture'
    extension.mkdir()
    url = origin + '/extension-navigation'
    manifest = {
        'manifest_version': 3,
        'name': 'Arc Replica navigation fixture',
        'version': '1.0',
        'permissions': ['webNavigation'],
        'background': {'service_worker': 'background.js'},
        'content_scripts': [{
            'matches': ['http://127.0.0.1/extension-navigation'],
            'include_globs': [url],
            'run_at': 'document_start',
            'js': ['content.js'],
        }],
    }
    (extension / 'manifest.json').write_text(json.dumps(manifest))
    (extension / 'background.js').write_text("""
const fixtureURL = chrome.runtime.getManifest().content_scripts[0].include_globs[0];
const replacement = chrome.webNavigation.onTabReplaced;
function onReplacement() {}
replacement?.addListener(onReplacement);
chrome.webNavigation.onCompleted.addListener(({tabId, frameId}) => {
    if (frameId === 0 && replacement?.hasListener(onReplacement)) {
        chrome.tabs.sendMessage(tabId, 'navigation-ready', {frameId});
    }
}, {url: [{urlEquals: fixtureURL}]});
""")
    (extension / 'content.js').write_text("""
chrome.runtime.onMessage.addListener((message, sender) => {
    if (sender.id === chrome.runtime.id && message === 'navigation-ready'
            && document.querySelector('input[autocomplete="username"]')
            && document.querySelector('input[autocomplete="current-password"]')) {
        document.title = 'ArcCore extension observed login form navigation';
    }
});
""")


class NativeFixture(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        title = 'ArcCore Native Fixture Two' if self.path.startswith('/two') else 'ArcCore Native Fixture'
        form = ''
        if self.path == '/extension-navigation':
            form = ('<form><input autocomplete="username">'
                    '<input type="password" autocomplete="current-password"></form>')
        data = f'<!doctype html><title>{title}</title><h1>ArcCore isolated compatibility check</h1>{form}'.encode()
        self.send_response(200)
        self.send_header('Content-Type', 'text/html')
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Set-Cookie', 'arc_replica_native_fixture=native-persist-fixture; Path=/; Max-Age=3600')
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        pass
