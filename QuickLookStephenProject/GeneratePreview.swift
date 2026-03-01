//
//  GeneratePreview.swift
//  QuickLookStephen
//
//  Swift reimplementation with improved logic:
//  - For text files: always preview
//  - For binary files: preview based on type
//

import Foundation
import CoreServices
import QuickLook

private let defaultMaxFileSize = 1024 * 100

// MARK: - Preview Generation

@_cdecl("GeneratePreviewForURL")
public func GeneratePreviewForURL(
    _ thisInterface: UnsafeMutableRawPointer?,
    _ request: QLPreviewRequestRef,
    _ url: CFURL,
    _ contentTypeUTI: CFString,
    _ options: CFDictionary?
) -> OSStatus {
    autoreleasepool {
        guard !QLPreviewRequestIsCancelled(request) else {
            return noErr
        }

        let fileURL = url as URL

        guard let attributes = FileAttributes.attributes(for: fileURL) else {
            NSLog("QLStephen: Could not determine attributes of file %@", fileURL as NSURL)
            return noErr
        }

        // Check file encoding
        guard attributes.fileEncoding != kCFStringEncodingInvalidId else {
            NSLog("QLStephen: Could not determine encoding of file %@", fileURL as NSURL)
            return noErr
        }

        // For text files: always preview
        // For binary files: still try to preview if we can handle it
        if !attributes.isTextFile {
            NSLog("QLStephen: Binary file detected, trying to preview: %@", fileURL as NSURL)
        }

        // Set up preview properties
        var previewProperties: [AnyHashable: Any] = [
            kQLPreviewPropertyStringEncodingKey: attributes.fileEncoding,
            kQLPreviewPropertyWidthKey: 700,
            kQLPreviewPropertyHeightKey: 800
        ]

        // Get file size
        let fileManager = FileManager.default
        guard let attrs = try? fileManager.attributesOfItem(atPath: fileURL.path),
              let fileSize = attrs[.size] as? UInt64 else {
            return noErr
        }

        // Get max file size from user defaults
        let maxFileSize = getMaxFileSize()

        // Handle large files
        if fileSize > maxFileSize {
            guard let fileHandle = FileHandle(forReadingAtPath: fileURL.path) else {
                return noErr
            }
            let displayData = fileHandle.readData(ofLength: Int(maxFileSize))
            fileHandle.closeFile()

            QLPreviewRequestSetDataRepresentation(
                request,
                displayData as CFData,
                attributes.isTextFile ? kUTTypePlainText : kUTTypeData,
                previewProperties as CFDictionary
            )
        } else {
            // Use URL representation for smaller files
            QLPreviewRequestSetURLRepresentation(
                request,
                url,
                attributes.isTextFile ? kUTTypePlainText : kUTTypeData,
                previewProperties as CFDictionary
            )
        }

        return noErr
    }
}

@_cdecl("CancelPreviewGeneration")
public func CancelPreviewGeneration(
    _ thisInterface: UnsafeMutableRawPointer?,
    _ preview: QLPreviewRequestRef
) {
    // Not implemented
}

// MARK: - Thumbnail Generation

@_cdecl("GenerateThumbnailForURL")
public func GenerateThumbnailForURL(
    _ thisInterface: UnsafeMutableRawPointer?,
    _ request: QLThumbnailRequestRef,
    _ url: CFURL,
    _ contentTypeUTI: CFString,
    _ options: CFDictionary?,
    _ maxSize: CGSize
) -> OSStatus {
    autoreleasepool {
        guard !QLThumbnailRequestIsCancelled(request) else {
            return noErr
        }

        let fileURL = url as URL

        guard let attributes = FileAttributes.attributes(for: fileURL) else {
            NSLog("QLStephen: Could not determine attributes of file %@", fileURL as NSURL)
            return noErr
        }

        // Check file encoding
        guard attributes.fileEncoding != kCFStringEncodingInvalidId else {
            NSLog("QLStephen: Could not determine encoding of file %@", fileURL as NSURL)
            return noErr
        }

        // For text files: always generate thumbnail
        // For binary files: still generate thumbnail with appropriate badge
        if !attributes.isTextFile {
            NSLog("QLStephen: Binary file detected, generating thumbnail: %@", fileURL as NSURL)
        }

        // Set up preview properties
        let previewProperties: [AnyHashable: Any] = [
            kQLPreviewPropertyStringEncodingKey: attributes.fileEncoding
        ]

        // Get badge
        let badge = ThumbnailGenerator.badge(for: attributes)

        let properties: [AnyHashable: Any] = [
            kQLThumbnailPropertyExtensionKey: badge
        ]

        // Set thumbnail
        QLThumbnailRequestSetThumbnailWithURLRepresentation(
            request,
            url,
            attributes.isTextFile ? kUTTypePlainText : kUTTypeData,
            previewProperties as CFDictionary,
            properties as CFDictionary
        )

        return noErr
    }
}

@_cdecl("CancelThumbnailGeneration")
public func CancelThumbnailGeneration(
    _ thisInterface: UnsafeMutableRawPointer?,
    _ thumbnail: QLThumbnailRequestRef
) {
    // Not implemented
}

// MARK: - Helper Functions

private func getMaxFileSize() -> UInt64 {
    let userDefaults = UserDefaults.standard
    guard let defaults = userDefaults.persistentDomain(forName: "com.whomwah.quicklookstephen"),
          let maxFileSizeSetting = defaults["maxFileSize"] as? Int64,
          maxFileSizeSetting > 0 else {
        return UInt64(defaultMaxFileSize)
    }
    return UInt64(maxFileSizeSetting)
}
