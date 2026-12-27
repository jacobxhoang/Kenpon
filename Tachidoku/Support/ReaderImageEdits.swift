//
//  ReaderImageEdits.swift
//  Tachidoku
//
//  Small image edits the reader's display options ask for: cropping the blank
//  margins off a page, cutting a wide page into its two halves and rotating a
//  wide page upright.
//

import UIKit

enum ReaderImageEdits {
    /// One half of a wide page: 0 is the left half, 1 the right half.
    static func croppedHalf(_ image: UIImage, half: Int) -> UIImage {
        guard let cg = image.cgImage, cg.width > 1 else { return image }
        let width = cg.width
        let leftWidth = width / 2
        let rect = half == 0
            ? CGRect(x: 0, y: 0, width: leftWidth, height: cg.height)
            : CGRect(x: leftWidth, y: 0, width: width - leftWidth, height: cg.height)
        guard rect.width > 0, let cropped = cg.cropping(to: rect) else { return image }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
    }

    /// Trims the uniform white margins off a page, using a small thumbnail to find the
    /// printed area so the full page is never copied pixel by pixel.
    static func croppedBorders(_ image: UIImage) -> UIImage {
        guard let cg = image.cgImage, cg.width > 8, cg.height > 8 else { return image }
        let maxSide: CGFloat = 64
        let ratio = min(maxSide / CGFloat(max(cg.width, cg.height)), 1)
        let width = max(Int((CGFloat(cg.width) * ratio).rounded()), 1)
        let height = max(Int((CGFloat(cg.height) * ratio).rounded()), 1)

        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }
        context.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))

        // A bitmap context's rows start at the top of the drawn image, matching the top-left
        // origin of CGImage's crop rectangle.
        var minX = width
        var maxX = -1
        var minY = height
        var maxY = -1

        for y in 0..<height {
            for x in 0..<width {
                let offset = (y * width + x) * 4
                let r = pixels[offset]
                let g = pixels[offset + 1]
                let b = pixels[offset + 2]
                let a = pixels[offset + 3]
                let isPaper = a < 16 || (r >= 248 && g >= 248 && b >= 248)
                if !isPaper {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }

        guard maxX >= minX, maxY >= minY else { return image }
        // Nothing to trim when the content already runs edge to edge.
        guard minX > 0 || minY > 0 || maxX < width - 1 || maxY < height - 1 else { return image }

        let scaleX = CGFloat(cg.width) / CGFloat(width)
        let scaleY = CGFloat(cg.height) / CGFloat(height)
        let contentMinX = CGFloat(minX) * scaleX
        let contentMaxX = CGFloat(maxX + 1) * scaleX
        let top = CGFloat(minY) * scaleY
        let bottom = CGFloat(maxY + 1) * scaleY

        // Keep a little breathing room so the crop never cuts into the artwork.
        let marginX = (contentMaxX - contentMinX) * 0.01
        let marginY = (bottom - top) * 0.01
        let rect = CGRect(
            x: max(contentMinX - marginX, 0),
            y: max(top - marginY, 0),
            width: min(contentMaxX - contentMinX + marginX * 2, CGFloat(cg.width)),
            height: min(bottom - top + marginY * 2, CGFloat(cg.height))
        ).intersection(CGRect(x: 0, y: 0, width: cg.width, height: cg.height))

        guard rect.width > 16, rect.height > 16, rect.width < CGFloat(cg.width) || rect.height < CGFloat(cg.height),
              let cropped = cg.cropping(to: rect.integral)
        else { return image }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
    }

    /// Turns a wide page a quarter turn clockwise, for "Rotate wide pages to fit".
    static func rotatedClockwise(_ image: UIImage) -> UIImage {
        let sourceSize = image.size
        guard sourceSize.width > 0, sourceSize.height > 0 else { return image }
        let target = CGSize(width: sourceSize.height, height: sourceSize.width)
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        return UIGraphicsImageRenderer(size: target, format: format).image { context in
            let cg = context.cgContext
            cg.translateBy(x: target.width / 2, y: target.height / 2)
            cg.rotate(by: .pi / 2)
            image.draw(in: CGRect(
                x: -sourceSize.width / 2,
                y: -sourceSize.height / 2,
                width: sourceSize.width,
                height: sourceSize.height
            ))
        }
    }
}
