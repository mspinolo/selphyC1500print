// The Share extension's process starts in NSExtensionMain (the linker's entry point is set in
// Package.swift, as Xcode does for app extensions): this file is never run. Swift needs it to
// build an executable.
print("SELPHY CP1500 Print Share extension: started by macOS from the Share menu, not on its own.")
