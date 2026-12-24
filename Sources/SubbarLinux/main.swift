import Foundation
import GtkKit
import SubbarLinuxServices
import SubbarLinuxUI

let background = StartupPolicy.isBackground(CommandLine.arguments)
let folder = AppFolder.current
BundledFonts.register(folder: folder.fonts)
let application = Application(id: "com.subbar.app")
if application.isRunningElsewhere() {
    if !background {
        application.run()
    }
    exit(0)
}
let shell = Shell(application: application, folder: folder, screens: Screens())
application.onActivate { shell.activate(startsInBackground: background) }
exit(application.run())
