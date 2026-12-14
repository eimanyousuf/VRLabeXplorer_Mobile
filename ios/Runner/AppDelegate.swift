import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerFilesChannel(engineBridge)
  }

  /// "Export Report": hands a generated file (the Teacher progress Excel
  /// workbook) to the system sheet, whose "Save to Files" action stores it
  /// wherever the user chooses.
  private func registerFilesChannel(_ engineBridge: FlutterImplicitEngineBridge) {
    guard let messenger = engineBridge.pluginRegistry
      .registrar(forPlugin: "LabeXplorerFiles")?.messenger() else {
      return
    }

    let channel = FlutterMethodChannel(
      name: "com.vrlabexplorer/files",
      binaryMessenger: messenger
    )

    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "saveFile":
        guard
          let args = call.arguments as? [String: Any],
          let name = args["name"] as? String,
          let data = args["bytes"] as? FlutterStandardTypedData
        else {
          result(FlutterError(code: "BAD_ARGS", message: "Missing file details.", details: nil))
          return
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)

        do {
          try data.data.write(to: url, options: .atomic)
        } catch {
          result(FlutterError(code: "SAVE_FAILED", message: "The file could not be saved.", details: nil))
          return
        }

        DispatchQueue.main.async {
          guard let presenter = AppDelegate.topViewController() else {
            result(FlutterError(code: "SAVE_FAILED", message: "Nothing to present the save sheet on.", details: nil))
            return
          }

          let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)

          // iPad needs an anchor for the popover.
          if let popover = sheet.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(
              x: presenter.view.bounds.midX,
              y: presenter.view.bounds.midY,
              width: 0,
              height: 0
            )
            popover.permittedArrowDirections = []
          }

          sheet.completionWithItemsHandler = { _, completed, _, _ in
            if completed {
              result(["location": "Files / the app you chose", "uri": NSNull()])
            } else {
              result(FlutterError(code: "CANCELLED", message: "Export cancelled.", details: nil))
            }
          }

          presenter.present(sheet, animated: true)
        }

      case "openFile":
        // iOS has no "open with" for a saved file; the share sheet covers it.
        result(false)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func topViewController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
      ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first

    let window = scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first

    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
