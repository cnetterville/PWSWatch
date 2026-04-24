//
//  PWSWatch__ComplicationsBundle.swift
//  PWSWatch ​Complications
//

import WidgetKit
import SwiftUI

@main
struct PWSWatch__ComplicationsBundle: WidgetBundle {
    var body: some Widget {
        PWSWatch__Complications()
        PWSRainComplication()
        PWSWindComplication()
        PWSUVComplication()
        PWSHumidityComplication()
    }
}
