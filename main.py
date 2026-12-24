import json, os, sys
from pathlib import Path
from PySide6.QtCore import QUrl
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWebEngineQuick import QtWebEngineQuick

BASE = Path(__file__).resolve().parent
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

engine = QQmlApplicationEngine()
data = json.loads((BASE / "bookmarks.json").read_text(encoding="utf-8"))
if isinstance(data, list):
    bookmarks, folders, personal = data, [], []
else:
    bookmarks = data.get("bookmarks", [])
    folders = data.get("folders", [])
    personal = data.get("personal", [])
ctx = engine.rootContext()
ctx.setContextProperty("bookmarks", bookmarks)
ctx.setContextProperty("folders", folders)
ctx.setContextProperty("personal", personal)
engine.load(QUrl.fromLocalFile(str(BASE / "qml" / "Main.qml")))
if not engine.rootObjects():
    sys.exit(1)
code = app.exec()
del engine
sys.exit(code)
