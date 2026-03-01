//
//  FileAttributes.swift
//  QuickLookStephen
//
//  Swift reimplementation of QLSFileAttributes
//

import Foundation
import CoreServices

class FileAttributes {
    let url: URL
    let isTextFile: Bool
    let mimeType: String
    let fileEncoding: CFStringEncoding
    let isBinaryFile: Bool

    private init(url: URL, isTextFile: Bool, mimeType: String, fileEncoding: CFStringEncoding) {
        self.url = url
        self.isTextFile = isTextFile
        self.mimeType = mimeType
        self.fileEncoding = fileEncoding
        self.isBinaryFile = !isTextFile
    }

    static func attributes(for url: URL) -> FileAttributes? {
        let lastPathComponent = url.lastPathComponent
        guard lastPathComponent != ".DS_Store" else {
            NSLog("Ignore the .DS_Store file.")
            return nil
        }

        guard let magicString = magicString(for: url, locale: "en_US.UTF-8") ?? magicString(for: url, locale: "C") else {
            return nil
        }

        let pattern = "(\\S+/\\S+); charset=(\\S+)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: magicString, options: [], range: NSRange(magicString.startIndex..., in: magicString)) else {
            return nil
        }

        let mimeTypeRange = Range(match.range(at: 1), in: magicString)!
        let charsetRange = Range(match.range(at: 2), in: magicString)!

        let mimeType = String(magicString[mimeTypeRange])
        let charset = String(magicString[charsetRange])

        let mimeTypeIsTextual = Self.isMimeTypeTextual(mimeType)
        let encoding = CFStringConvertIANACharSetNameToEncoding(charset as CFString)

        return FileAttributes(
            url: url,
            isTextFile: mimeTypeIsTextual,
            mimeType: mimeType,
            fileEncoding: encoding
        )
    }

    // MARK: - Private

    private static func magicString(for url: URL, locale: String) -> String? {
        let path = url.path
        var environment = ProcessInfo.processInfo.environment
        environment["LC_ALL"] = locale

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/file")
        task.arguments = ["--mime", "--brief", path]
        task.environment = environment

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
        } catch {
            return nil
        }

        task.waitUntilExit()

        guard task.terminationReason == .exit && task.terminationStatus == 0 else {
            return nil
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8)

        return output?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isMimeTypeTextual(_ mimeType: String) -> Bool {
        let components = mimeType.components(separatedBy: "/")
        guard components.count == 2 else {
            return false
        }

        if components[0].contains("text") {
            return true
        }

        guard let utType = UTTypeCreatePreferredIdentifierForTag(
            kUTTagClassMIMEType,
            mimeType as CFString,
            kUTTypeData
        )?.takeRetainedValue() else {
            return false
        }

        return UTTypeConformsTo(utType, kUTTypeText)
    }
}
