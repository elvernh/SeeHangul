//
//  SeeHangulApp.swift
//  SeeHangul
//
//  Created by Christianto Elvern Haryanto on 20/08/26.
//

import SwiftUI

@main
struct SeeHangulApp: App {
    init() {
        FontRegistry.registerBundledFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
