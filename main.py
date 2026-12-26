import json, os, socket, sys
from pathlib import Path
from PySide6.QtCore import QObject, QUrl, Slot
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtNetwork import QAbstractSocket
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWebEngineQuick import QtWebEngineQuick
from PySide6.QtWebEngineCore import QWebEngineScript
from PySide6.QtWebSockets import QWebSocket

# Propage le thème de Kumo (prefers-color-scheme) aux pages WebEngine via le
# protocole DevTools, Qt WebEngine ne mettant pas à jour les vues existantes.
class WebThemeBridge(QObject):
    def __init__(self, port, parent=None):
        super().__init__(parent)
        self._port = port
        self._dark = False
        self._next_id = 1
        self._sockets = {}

    @Slot(str)
    def attach(self, target_id):
        if not target_id or target_id in self._sockets:
            return
        ws = QWebSocket(parent=self)
        self._sockets[target_id] = ws
        ws.connected.connect(lambda sock=ws: self._apply(sock))
        ws.disconnected.connect(lambda tid=target_id, sock=ws: self._forget(tid, sock))
        ws.errorOccurred.connect(lambda _err, tid=target_id, sock=ws: self._forget(tid, sock))
        ws.open(QUrl(f"ws://127.0.0.1:{self._port}/devtools/page/{target_id}"))

    @Slot(str)
    def detach(self, target_id):
        ws = self._sockets.pop(target_id, None)
        if ws is not None:
            ws.close()

    @Slot(bool)
    def setDark(self, dark):
        self._dark = bool(dark)
        for ws in list(self._sockets.values()):
            self._apply(ws)

    def _forget(self, target_id, ws):
        if self._sockets.get(target_id) is ws:
            self._sockets.pop(target_id, None)
        if ws.state() != QAbstractSocket.UnconnectedState:
            ws.close()

    def _apply(self, ws):
        if ws.state() != QAbstractSocket.ConnectedState:
            return
        self._next_id += 1
        ws.sendTextMessage(json.dumps({
            "id": self._next_id,
            "method": "Emulation.setEmulatedMedia",
            "params": {"features": [{
                "name": "prefers-color-scheme",
                "value": "dark" if self._dark else "light",
            }]},
        }))


def pick_debug_port():
    raw = os.environ.get("QTWEBENGINE_REMOTE_DEBUGGING", "").strip()
    if raw:
        try:
            return int(raw.rsplit(":", 1)[-1])
        except ValueError:
            pass
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


BASE = Path(__file__).resolve().parent
DEBUG_PORT = pick_debug_port()
os.environ["QTWEBENGINE_REMOTE_DEBUGGING"] = str(DEBUG_PORT)
_flags = os.environ.get("QTWEBENGINE_CHROMIUM_FLAGS", "")
if "--remote-debugging-address" not in _flags:
    os.environ["QTWEBENGINE_CHROMIUM_FLAGS"] = (
        _flags + " --remote-debugging-address=127.0.0.1"
    ).strip()
os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
QtWebEngineQuick.initialize()
app = QGuiApplication(sys.argv)
app.setApplicationName("Kumo")
app.setOrganizationName("Mkrepoka")
QIcon.setThemeSearchPaths(QIcon.themeSearchPaths() + [
    "/usr/share/icons",
    os.path.expanduser("~/.local/share/icons"),
    os.path.expanduser("~/.icons"),
])
QIcon.setThemeName("Adwaita")

# Presse-papiers fiable (les TextEdit cachés QML peuvent perdre leur sélection).
class ClipboardBridge(QObject):
    @Slot(str)
    def copyText(self, text):
        QGuiApplication.clipboard().setText(text or "")

# Barre de défilement ultra-fine (2 px) appliquée à toutes les pages WebEngine.
def make_thin_scrollbar_script():
    css = """
    ::-webkit-scrollbar {
      width: 2px !important;
      height: 2px !important;
      background: transparent !important;
    }
    ::-webkit-scrollbar-track {
      background: transparent !important;
    }
    ::-webkit-scrollbar-thumb {
      background: #9a9aa0 !important;
      border-radius: 999px !important;
      min-height: 28px;
      min-width: 28px;
    }
    ::-webkit-scrollbar-thumb:hover {
      background: #7c7c82 !important;
    }
    ::-webkit-scrollbar-thumb:active {
      background: #6e6e73 !important;
    }
    ::-webkit-scrollbar-corner {
      background: transparent !important;
    }
    @media (prefers-color-scheme: dark) {
      ::-webkit-scrollbar-thumb {
        background: #8e8e93 !important;
      }
      ::-webkit-scrollbar-thumb:hover {
        background: #aeaeb2 !important;
      }
      ::-webkit-scrollbar-thumb:active {
        background: #c7c7cc !important;
      }
    }
    """
    js = """(function () {
      var css = %s;
      function inject() {
        var root = document.documentElement;
        if (!root) return false;
        if (document.getElementById("kumo-thin-scrollbar")) return true;
        var style = document.createElement("style");
        style.id = "kumo-thin-scrollbar";
        style.textContent = css;
        (document.head || root).appendChild(style);
        return true;
      }
      if (!inject()) {
        var observer = new MutationObserver(function () {
          if (inject()) observer.disconnect();
        });
        observer.observe(document, { childList: true, subtree: true });
      }
    })();""" % json.dumps(css)
    script = QWebEngineScript()
    script.setName("kumo-thin-scrollbar")
    script.setSourceCode(js)
    script.setInjectionPoint(QWebEngineScript.InjectionPoint.DocumentCreation)
    script.setWorldId(QWebEngineScript.ScriptWorldId.MainWorld)
    script.setRunsOnSubFrames(True)
    return script


engine = QQmlApplicationEngine()
engine.addImportPath(str(BASE / "qml"))
data = json.loads((BASE / "bookmarks.json").read_text(encoding="utf-8"))
if isinstance(data, list):
    bookmarks, folders, personal = data, [], []
else:
    bookmarks = data.get("bookmarks", [])
    folders = data.get("folders", [])
    personal = data.get("personal", [])
web_theme = WebThemeBridge(DEBUG_PORT, app)
ctx = engine.rootContext()
ctx.setContextProperty("webTheme", web_theme)
ctx.setContextProperty("clipboardBridge", ClipboardBridge(app))
thin_scrollbar_script = make_thin_scrollbar_script()
ctx.setContextProperty("thinScrollbarScript", thin_scrollbar_script)
ctx.setContextProperty("bookmarks", bookmarks)
ctx.setContextProperty("folders", folders)
ctx.setContextProperty("personal", personal)
engine.load(QUrl.fromLocalFile(str(BASE / "qml" / "Main.qml")))
if not engine.rootObjects():
    sys.exit(1)
code = app.exec()
del engine
sys.exit(code)
