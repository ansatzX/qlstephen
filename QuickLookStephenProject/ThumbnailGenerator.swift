//
//  ThumbnailGenerator.swift
//  QuickLookStephen
//
//  Swift reimplementation with improved logic
//

import Foundation
import CoreServices
import QuickLook

class ThumbnailGenerator {
    private static let mimeTypeToBadgeMap: [String: String] = [
        "application/xml": "xml",
        "text/x-c": "C",
        "text/x-c++": "C++",
        "text/x-shellscript": "shell",
        "text/x-php": "php",
        "text/x-python": "python",
        "text/x-perl": "perl",
        "text/x-ruby": "ruby"
    ]

    private static let filenameToBadgeMap: [String: String] = [
        "Makefile": "make"
    ]

    static func badge(for attributes: FileAttributes) -> String {
        let fileExtension = attributes.url.pathExtension
        let fileName = attributes.url.lastPathComponent
        var badge: String?

        // Use file extension if available and not too long
        if !fileExtension.isEmpty {
            badge = fileExtension
            if let badge = badge, badge.count >= 10 {
                badge = nil
            }
        }

        // Check MIME type for extension-less files
        if badge == nil, fileExtension.isEmpty {
            badge = mimeTypeToBadgeMap[attributes.mimeType]
        }

        // Check filename patterns
        if badge == nil, fileExtension.isEmpty {
            for (pattern, candidateBadge) in filenameToBadgeMap {
                if fileName.range(of: pattern, options: .regularExpression) != nil {
                    badge = candidateBadge
                    break
                }
            }
        }

        // Check if it's an executable file
        if badge == nil {
            let fileManager = FileManager.default
            if fileManager.isExecutableFile(atPath: attributes.url.path) {
                badge = "script"
            }
        }

        // Default badge based on file type
        if badge == nil {
            if attributes.isTextFile {
                badge = "txt"
            } else {
                // For binary files, try to get a badge from MIME type
                let mimeTypeComponents = attributes.mimeType.components(separatedBy: "/")
                if mimeTypeComponents.count == 2 {
                    badge = mimeTypeComponents[1].uppercased()
                    if badge!.count > 10 {
                        badge = String(badge!.prefix(8))
                    }
                } else {
                    badge = "BIN"
                }
            }
        }

        return badge!.uppercased()
    }
}
