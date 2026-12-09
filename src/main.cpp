//Include QtWidgets, QOpenGL and QCoreApplication standard needed files
#include <QtWidgets/QApplication>
#include <QtWidgets/QMessageBox>
#include <QOpenGLWidget>
#include <QOpenGLFunctions>
#include <QOpenGLFramebufferObject>
#include <QCoreApplication>
#include <QDir>

//Include the user-defined needed files
#include "window/MainWindow.h"

#include "udp/UDPSender.h"

//Main function
int main(int argc, char **argv)
{
    //Initialize the window system and constructs an application object
    QApplication app(argc, argv);

    //Patterns are loaded with relative paths ("patterns/...") so always run
    //from the executable folder, no matter how the app was launched.
    QDir::setCurrent(QCoreApplication::applicationDirPath());

    //Initialize the main window
    MainWindow window;

    //Display the main window
    window.show();
    //Conection MainWindow-UDPSender
   // MainWindow mainWindow;
   // UDPSender udpSender;
   // QObject::connect(&mainWindow, SIGNAL(Reply(QString)),
   //                 &udpSender, SLOT(sendData(QString)));

    //Enters the main event loop and wait until exit is called
    return app.exec();
}
