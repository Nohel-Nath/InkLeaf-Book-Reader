import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var channel: FlutterMethodChannel?
  private var launchFile: [String: Any]?
  private var launchProblem: String?
  private var dartReady = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "com.cookietech.book/open_with",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        if call.method == "getInitialFile" {
          self?.dartReady = true
          if let problem = self?.launchProblem {
            self?.launchProblem = nil
            result(FlutterError(code: "copy_failed", message: problem, details: nil))
          } else {
            result(self?.launchFile)
            self?.launchFile = nil
          }
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      self.channel = channel
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    guard url.pathExtension.lowercased() == "pdf" else {
      return super.application(app, open: url, options: options)
    }
    // Returning without calling super keeps Flutter from treating the file
    // URL as a deep link.
    switch copyToCache(url) {
    case .success(let file):
      if dartReady {
        channel?.invokeMethod("onFile", arguments: file)
      } else {
        launchFile = file
      }
    case .failure(let problem):
      if dartReady {
        channel?.invokeMethod("onError", arguments: problem.message)
      } else {
        launchProblem = problem.message
      }
    }
    return true
  }

  private struct CopyProblem: Error {
    let message: String
  }

  // Generous: a guest may read any PDF. Signed-in uploads are limited to
  // 50 MB later, in Dart.
  private static let maxBytes = 200 * 1024 * 1024

  private func copyToCache(_ url: URL) -> Result<[String: Any], CopyProblem> {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }

    let fm = FileManager.default
    guard let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask).first else {
      return .failure(CopyProblem(message: "Could not open that file"))
    }
    let root = caches.appendingPathComponent("incoming", isDirectory: true)

    // Copies older than a day are no longer needed.
    let cutoff = Date().addingTimeInterval(-24 * 60 * 60)
    if let old = try? fm.contentsOfDirectory(
      at: root, includingPropertiesForKeys: [.contentModificationDateKey]) {
      for item in old {
        let modified = (try? item.resourceValues(forKeys: [.contentModificationDateKey]))?
          .contentModificationDate
        if let modified = modified, modified < cutoff {
          try? fm.removeItem(at: item)
        }
      }
    }

    if let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize,
      size > AppDelegate.maxBytes {
      return .failure(CopyProblem(
        message: "That file is larger than \(AppDelegate.maxBytes / (1024 * 1024)) MB"))
    }

    // One folder per open, so a running upload never loses its file.
    let dir = root.appendingPathComponent(
      String(Int(Date().timeIntervalSince1970 * 1000)), isDirectory: true)
    do {
      try fm.createDirectory(at: dir, withIntermediateDirectories: true)
      let target = dir.appendingPathComponent(url.lastPathComponent)
      try fm.copyItem(at: url, to: target)
      let size = (try fm.attributesOfItem(atPath: target.path)[.size] as? NSNumber)?.intValue ?? 0
      return .success(["path": target.path, "name": target.lastPathComponent, "size": size])
    } catch {
      // Never leave a half-copied file behind.
      try? fm.removeItem(at: dir)
      return .failure(CopyProblem(message: "Could not open that file"))
    }
  }
}
