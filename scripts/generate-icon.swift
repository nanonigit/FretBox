#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate-icon.swift <output-png-path>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let size: CGFloat = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil,
    width: Int(size),
    height: Int(size),
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("Failed to create CGContext\n", stderr)
    exit(1)
}

// High-quality rendering
ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high

// 1. macOS squircle-like rounded background
let inset: CGFloat = 56
let rect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let cornerRadius: CGFloat = 205
let bgPath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

// Deep guitar-pedal charcoal-to-indigo gradient
let bgColors = [
    CGColor(red: 0.13, green: 0.15, blue: 0.21, alpha: 1.0),
    CGColor(red: 0.07, green: 0.08, blue: 0.12, alpha: 1.0)
] as CFArray
if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(
        gradient,
        start: CGPoint(x: size / 2, y: size - inset),
        end: CGPoint(x: size / 2, y: inset),
        options: []
    )
}

// 2. Stylized warm rosewood guitar fretboard angled slightly or centered vertically
let boardW: CGFloat = 460
let boardH: CGFloat = 760
let boardX = (size - boardW) / 2
let boardY = (size - boardH) / 2
let boardRect = CGRect(x: boardX, y: boardY, width: boardW, height: boardH)
let boardPath = CGPath(roundedRect: boardRect, cornerWidth: 36, cornerHeight: 36, transform: nil)

ctx.saveGState()
ctx.addPath(boardPath)
ctx.clip()

let woodColors = [
    CGColor(red: 0.34, green: 0.20, blue: 0.13, alpha: 1.0),
    CGColor(red: 0.21, green: 0.11, blue: 0.07, alpha: 1.0)
] as CFArray
if let woodGrad = CGGradient(colorsSpace: colorSpace, colors: woodColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(
        woodGrad,
        start: CGPoint(x: boardX, y: boardY + boardH),
        end: CGPoint(x: boardX + boardW, y: boardY),
        options: []
    )
}

// Nut at top
ctx.setFillColor(CGColor(red: 0.94, green: 0.91, blue: 0.84, alpha: 1.0))
ctx.fill(CGRect(x: boardX, y: boardY + boardH - 42, width: boardW, height: 26))

// Metallic fret wires (4 frets)
let fretCount = 4
let usableH = boardH - 72
let fretSpacing = usableH / CGFloat(fretCount)
for i in 1...fretCount {
    let y = boardY + boardH - 42 - CGFloat(i) * fretSpacing
    ctx.setFillColor(CGColor(red: 0.82, green: 0.84, blue: 0.88, alpha: 0.85))
    ctx.fill(CGRect(x: boardX + 8, y: y - 5, width: boardW - 16, height: 10))
}

// Center inlay pearl dot on fret 3
let inlayY = boardY + boardH - 42 - 2.5 * fretSpacing
ctx.setFillColor(CGColor(red: 0.95, green: 0.92, blue: 0.84, alpha: 0.28))
ctx.fillEllipse(in: CGRect(x: size / 2 - 26, y: inlayY - 26, width: 52, height: 52))

// 6 guitar strings (thicker on left/low E, thinner on right/high E)
let stringMargin: CGFloat = 52
let stringSpan = boardW - stringMargin * 2
var stringXs: [CGFloat] = []
for s in 0..<6 {
    let x = boardX + stringMargin + CGFloat(s) * (stringSpan / 5.0)
    stringXs.append(x)
    let thickness = 11.0 - CGFloat(s) * 1.2
    ctx.setFillColor(CGColor(red: 0.88, green: 0.85, blue: 0.78, alpha: 0.90))
    ctx.fill(CGRect(x: x - thickness / 2, y: boardY, width: thickness, height: boardH))
}

ctx.restoreGState()

// Fretboard outer border
ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.16))
ctx.setLineWidth(6)
ctx.addPath(boardPath)
ctx.strokePath()

// 3. Blue Position Box highlight around frets 1..3 (signature FretBox motif)
let boxTop = boardY + boardH - 42 - 14
let boxBottom = boardY + boardH - 42 - 3 * fretSpacing + 10
let boxRect = CGRect(x: boardX - 24, y: boxBottom, width: boardW + 48, height: boxTop - boxBottom)
let boxPath = CGPath(roundedRect: boxRect, cornerWidth: 28, cornerHeight: 28, transform: nil)
ctx.setFillColor(CGColor(red: 0.16, green: 0.48, blue: 0.96, alpha: 0.12))
ctx.addPath(boxPath)
ctx.fillPath()
ctx.setStrokeColor(CGColor(red: 0.25, green: 0.60, blue: 1.0, alpha: 0.95))
ctx.setLineWidth(14)
ctx.addPath(boxPath)
ctx.strokePath()

// 4. Scale & Root Note Markers on the fretboard
func fretCenterY(_ fret: Int) -> CGFloat {
    boardY + boardH - 42 - (CGFloat(fret) - 0.5) * fretSpacing
}

func drawRootSquare(x: CGFloat, y: CGFloat) {
    let r: CGFloat = 46
    let sq = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
    let p = CGPath(roundedRect: sq, cornerWidth: 18, cornerHeight: 18, transform: nil)
    ctx.setFillColor(CGColor(red: 0.98, green: 0.78, blue: 0.18, alpha: 1.0))
    ctx.addPath(p)
    ctx.fillPath()
    ctx.setStrokeColor(CGColor(red: 0.10, green: 0.11, blue: 0.14, alpha: 1.0))
    ctx.setLineWidth(8)
    ctx.addPath(p)
    ctx.strokePath()
}

func drawScaleCircle(x: CGFloat, y: CGFloat, gold: Bool = false) {
    let r: CGFloat = 40
    let circle = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
    ctx.setFillColor(gold
        ? CGColor(red: 0.98, green: 0.78, blue: 0.18, alpha: 1.0)
        : CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.98))
    ctx.fillEllipse(in: circle)
    ctx.setStrokeColor(CGColor(red: 0.10, green: 0.11, blue: 0.14, alpha: 1.0))
    ctx.setLineWidth(8)
    ctx.strokeEllipse(in: circle)
}

// Minor pentatonic box pattern dots
drawRootSquare(x: stringXs[0], y: fretCenterY(1))
drawScaleCircle(x: stringXs[0], y: fretCenterY(3))
drawScaleCircle(x: stringXs[1], y: fretCenterY(1))
drawScaleCircle(x: stringXs[1], y: fretCenterY(3))
drawScaleCircle(x: stringXs[2], y: fretCenterY(1))
drawRootSquare(x: stringXs[2], y: fretCenterY(3))
drawScaleCircle(x: stringXs[3], y: fretCenterY(1))
drawScaleCircle(x: stringXs[4], y: fretCenterY(1))
drawRootSquare(x: stringXs[5], y: fretCenterY(1))
drawScaleCircle(x: stringXs[5], y: fretCenterY(3))

// Subtle outer glossy rim
ctx.restoreGState()
ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.18))
ctx.setLineWidth(6)
ctx.addPath(bgPath)
ctx.strokePath()

guard let cgImage = ctx.makeImage() else {
    fputs("Failed to make image\n", stderr)
    exit(1)
}

let rep = NSBitmapImageRep(cgImage: cgImage)
guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}

do {
    try pngData.write(to: URL(fileURLWithPath: outputPath))
} catch {
    fputs("Failed to write PNG: \(error)\n", stderr)
    exit(1)
}
