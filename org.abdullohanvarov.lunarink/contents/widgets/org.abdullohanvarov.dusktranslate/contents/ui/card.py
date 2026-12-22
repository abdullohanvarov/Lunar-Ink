import os,sys,pathlib
base=pathlib.Path(__file__).resolve().parent
sys.path.insert(0,str(base/'usr/lib/python3/dist-packages'))
from PyQt6.QtWidgets import (QApplication,QWidget,QVBoxLayout,QHBoxLayout,QLabel,QPushButton,QTextEdit,QFrame)
from PyQt6.QtGui import QPainter,QImage,QKeySequence,QShortcut,QFont
from PyQt6.QtCore import Qt,QProcess,QProcessEnvironment,QTimer,QByteArray,QBuffer,QIODevice,QSettings

from PyQt6.QtWidgets import QMenu
from PyQt6.QtGui import QColor,QIcon
from PyQt6.QtCore import QSize
import math

class Card(QWidget):
    def __init__(self,path):
        super().__init__()
        self.setWindowFlags(Qt.WindowType.FramelessWindowHint|Qt.WindowType.WindowStaysOnTopHint|Qt.WindowType.Dialog)
        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground)
        self.setWindowTitle('Screen Translate')
        self.setFixedWidth(min(468,self.screen().availableGeometry().width()-12))
        self.setStyleSheet("""
        QFrame#card {background:#252534;border:1px solid #494858;border-radius:23px}
        QLabel {color:#f1f0fa;font-size:15px;font-weight:600}
        QPushButton {background:transparent;color:#c9bcff;border:0;border-radius:9px;font-size:13px;font-weight:600;padding:5px 8px}
        QPushButton:hover,QPushButton:focus {background:#3b394e}
        QPushButton:pressed {background:#494560}
        QPushButton#close {background:#383847;border-radius:12px;padding:0}
        QPushButton#close:hover {background:#525260}
        QPushButton#language {text-align:left;padding-left:0;font-size:14px;color:#cbb7ff}
        QPushButton#original {text-align:left;font-size:12px;padding-left:0;color:#b3b3c6}
        QPushButton#copy {background:#383549;color:#d8caff;padding:5px 11px;border-radius:13px}
        QPushButton#copy:hover {background:#4b4467}
        QMenu {background:#303040;border:1px solid #504e62;color:#efedff;padding:5px;font-size:14px}
        QMenu::item {padding:6px 20px;border-radius:6px}
        QMenu::item:selected {background:#554d77}
        QTextEdit {background:transparent;border:none;padding:0;color:#f5f4fc;selection-background-color:#695690}
        QTextEdit#source {color:#bcbccc;font-size:14px}
        QScrollBar:vertical {background:transparent;width:6px}
        QScrollBar::handle:vertical {background:#67667b;border-radius:3px;min-height:20px}
        QScrollBar::add-line:vertical,QScrollBar::sub-line:vertical {height:0}
        """)
        self.source='';self.answers={};self.proc=None
        self.settings=QSettings('Dusk','Translate')
        self.target=self.settings.value('language','English')
        outer=QVBoxLayout(self);outer.setContentsMargins(12,10,12,16)
        frame=QFrame();frame.setObjectName('card');outer.addWidget(frame)
        col=QVBoxLayout(frame);col.setContentsMargins(21,15,21,20);col.setSpacing(8)
        def row():
            r=QHBoxLayout();r.setSpacing(7);col.addLayout(r);return r
        def button(r,name,label,callback):
            b=QPushButton(label);b.setObjectName(name);b.setCursor(Qt.CursorShape.PointingHandCursor)
            b.clicked.connect(callback);r.addWidget(b);b.setAutoDefault(False);return b
        def editor(name):
            e=QTextEdit();e.setObjectName(name);e.setReadOnly(True);e.document().setDocumentMargin(0)
            e.setHorizontalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
            col.addWidget(e);return e
        top=row()
        logo=QLabel();logo.setPixmap(QIcon(str(base/'translate.svg')).pixmap(25,25));top.addWidget(logo)
        title=QLabel('Translate');top.addWidget(title,1)
        title.mousePressEvent=lambda e:self.windowHandle().startSystemMove()
        close=button(top,'close','',self.close);close.setFixedSize(24,24);close.setIcon(QIcon(str(base/'close.svg')));close.setAccessibleName('Close')
        self.preview=editor('source');self.preview.hide()
        self.rule=QFrame();self.rule.setFixedHeight(1);self.rule.setStyleSheet('background:#414150;border:0');col.addWidget(self.rule)
        controls=row()
        self.language=button(controls,'language','',self.pick)
        self.menu=QMenu(self)
        for n in ('English','Uzbek','Russian'):
            self.menu.addAction(n,lambda checked=False,name=n:self.choose(name))
        controls.addStretch()
        self.original=button(controls,'original','Original',self.display);self.original.setCheckable(True)
        self.retry=button(controls,'retry','Retry',self.request)
        self.copy=button(controls,'copy','Copy',self.copyText)
        self.copy.setIcon(QIcon(str(base/'copy.svg')));self.copy.setIconSize(QSize(15,15))
        self.box=editor('result')
        self.label()
        QShortcut(QKeySequence('Esc'),self,activated=self.close)
        QShortcut(QKeySequence('Ctrl+Shift+C'),self,activated=self.copyText)
        self.dots=QTimer(self);self.dots.timeout.connect(self.tick);self.step=0
        self.loading('Reading selection')
        if path is not None: QTimer.singleShot(0,lambda:self.recognize(path))
    def paintEvent(self,event):
        # Paint the shadow behind the card without compositing the editors.
        painter=QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        painter.setPen(Qt.PenStyle.NoPen)
        for r in range(11,0,-1):
            painter.setBrush(QColor(0,0,0, max(1,13-r)))
            painter.drawRoundedRect(self.rect().adjusted(12-r,14-r,-12+r,-12+r),23+r,23+r)
        painter.end()
    def label(self):
        self.language.setText(self.target+'  ⌄')
    def pick(self):
        self.menu.popup(self.language.mapToGlobal(self.language.rect().bottomLeft()))
    def sizeText(self,box,limit):
        box.document().setTextWidth(self.width()-76)
        h=math.ceil(box.document().size().height())+3
        box.setFixedHeight(min(h,limit))
        return h>limit
    def fit(self):
        self.layout().activate()
        cardLayout=self.findChild(QFrame,"card").layout()
        cardLayout.invalidate()
        self.setFixedHeight(cardLayout.sizeHint().height()+28)
    def result(self,text,small=False):
        self.box.setStyleSheet('font-size:%dpx; font-weight:%d;' % ((15,400) if small else (17,400) if len(text)>90 else (20,500)))
        if self.box.toPlainText()!=text:self.box.setPlainText(text)
        self.sizeText(self.box,min(355,int(self.screen().availableGeometry().height()*.43)))
        self.box.verticalScrollBar().setValue(0)
        self.fit()
    def tick(self):
        if not self.dots.isActive():return
        self.box.setPlainText(self.stage+' '+['·','··','···'][self.step%3]);self.step+=1
    def loading(self,name):
        self.stage=name;self.retry.hide();self.copy.hide();self.original.hide()
        self.preview.setVisible(bool(self.source))
        if self.source:
            self.preview.setPlainText(self.source)
            self.sizeText(self.preview,64)
        self.result(name+' …',True);self.dots.start(360)
    def choose(self,name):
        if self.target==name:return
        self.target=name;self.label();self.settings.setValue('language',name)
        if self.source:self.request()
    def run(self,cmd,args,data,done,env=None):
        self.stop()
        p=QProcess(self);self.proc=p
        if env:p.setProcessEnvironment(env)
        streaming=done==self.got
        output=bytearray()
        def receive():
            if self.proc is not p:return
            output.extend(bytes(p.readAllStandardOutput()))
            if streaming and output:
                self.dots.stop()
                text=output.decode(errors='ignore').strip()
                if text and self.box.toPlainText()!=text:
                    scroll=self.box.verticalScrollBar().value()
                    self.result(text)
                    self.box.verticalScrollBar().setValue(scroll)
        p.readyReadStandardOutput.connect(receive)
        def finish(code,*_):
            if self.proc is not p:return
            receive()
            self.proc=None
            out=output.decode(errors='replace').strip()
            err=bytes(p.readAllStandardError()).decode(errors='replace').strip()
            p.deleteLater()
            if code:self.error(err if self.source and len(err)<140 else 'Could not read text. Try a clearer selection.')
            else:done(out)
        p.finished.connect(finish)
        p.errorOccurred.connect(lambda e:finish(1) if e==QProcess.ProcessError.FailedToStart else None)
        p.start(cmd,args);p.write(data);p.closeWriteChannel()
    def recognize(self,path):
        img=QImage(str(path));path.unlink(missing_ok=True)
        if img.isNull():return self.error('Select a larger area and try again.')
        img=img.convertToFormat(QImage.Format.Format_Grayscale8)
        if img.scaled(1,1,Qt.AspectRatioMode.IgnoreAspectRatio,Qt.TransformationMode.SmoothTransformation).pixelColor(0,0).red()<125:img.invertPixels()
        scale=min(2.,2800/max(img.width(),img.height()))
        img=img.scaledToWidth(max(1,int(img.width()*scale)),Qt.TransformationMode.SmoothTransformation)
        padded=QImage(img.width()+24,img.height()+24,QImage.Format.Format_Grayscale8);padded.fill(255)
        painter=QPainter(padded);painter.drawImage(12,12,img);painter.end();img=padded
        data=QByteArray();buf=QBuffer(data);buf.open(QIODevice.OpenModeFlag.WriteOnly);img.save(buf,'PGM');buf.close()
        env=QProcessEnvironment.systemEnvironment()
        env.insert('OMP_THREAD_LIMIT','2')
        self.run('tesseract',['stdin','stdout','-l','rus+eng+uzb','--psm','6'],data,self.read,env)
    def read(self,text):
        if not any(c.isalnum() for c in text):return self.error('No text found. Try selecting a clearer area.')
        self.source=text;self.request()
    def request(self):
        self.original.setChecked(False)
        if self.target in self.answers:self.stop();self.preview.setPlainText(self.source);self.display();return
        self.loading('Translating')
        self.run('/usr/bin/python3',['-I',str(base/'translate.py'),self.target],self.source.encode(),self.got)
    def got(self,text):
        self.answers[self.target]=text;self.display()
    def display(self):
        self.dots.stop()
        orig=self.original.isChecked()
        self.preview.setVisible(not orig)
        self.original.setVisible(len(self.source)>0)
        self.original.setText('Show translation' if orig else 'Show original')
        self.retry.hide();self.copy.show();self.copy.setText('Copy')
        self.result(self.source if orig else self.answers[self.target])
    def error(self,msg):
        self.dots.stop();self.retry.setVisible(bool(self.source))
        self.copy.hide();self.original.hide();self.result(msg,True)
    def copyText(self):
        if self.copy.isHidden():return
        QApplication.clipboard().setText(self.box.toPlainText());self.copy.setText('Copied')
        QTimer.singleShot(1400,lambda:self.copy.setText('Copy'))
    def stop(self):
        if self.proc:
            p=self.proc;self.proc=None;p.kill();p.waitForFinished(300);p.deleteLater()
    def closeEvent(self,e):
        self.stop();super().closeEvent(e)
if __name__=='__main__':
    app=QApplication(sys.argv);app.setDesktopFileName('org.abdullohanvarov.dusktranslate')
    card=Card(pathlib.Path(sys.argv[1]));card.show();card.activateWindow();app.exec()
