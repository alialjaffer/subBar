import Foundation
import GtkKit
import SubbarLinuxServices
import SubbarLinuxUI

let folder = AppFolder.current
BundledFonts.register(folder: folder.fonts)
let application = Application(id: "com.subbar.app")
let shell = Shell(application: application, folder: folder, screens: Screens())
application.onActivate { shell.activate() }
exit(application.run())
