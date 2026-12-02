import sys, os
HERE=os.path.dirname(os.path.abspath(__file__))
WORK="/tmp/qmlcopy"
os.environ["QT_QPA_PLATFORM"]="offscreen"
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow
from PySide6.QtCore import QUrl, QTimer
app = QGuiApplication(sys.argv)
qml, out = sys.argv[1], sys.argv[2]
eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(HERE,"stub"))
eng.addImportPath(WORK)
eng.warnings.connect(lambda ws: print("\n".join(w.toString() for w in ws)))
eng.load(QUrl.fromLocalFile(qml))
roots = eng.rootObjects()
if not roots:
    print("LOAD FAILED"); sys.exit(1)
win = roots[0]
def grab():
    img = win.grabWindow()
    img.save(out)
    print("saved", out, img.width(), img.height())
    app.quit()
clicks = [tuple(map(int,a.split(','))) for a in sys.argv[3:]]
from PySide6.QtTest import QTest
from PySide6.QtCore import Qt, QPoint
def do_clicks():
    for (x,y) in clicks:
        QTest.mouseClick(win, Qt.LeftButton, Qt.NoModifier, QPoint(x,y)); QTest.qWait(400)
QTimer.singleShot(800, do_clicks)
QTimer.singleShot(2500, grab)
app.exec()
