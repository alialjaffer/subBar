import GtkKit
import Foundation

@MainActor
func makeGradientTexture() -> Texture {
    let width = 64
    let height = 64
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    for y in 0..<height {
        for x in 0..<width {
            let offset = (y * width + x) * 4
            let fx = Double(x) / Double(width - 1)
            let fy = Double(y) / Double(height - 1)
            bytes[offset] = UInt8((fx * 255).rounded())
            bytes[offset + 1] = UInt8(((1 - fy) * 200).rounded())
            bytes[offset + 2] = UInt8((((fx + fy) / 2) * 255).rounded())
            bytes[offset + 3] = 255
        }
    }
    return Texture(rgba: Data(bytes), width: width, height: height)!
}

@MainActor
func makeCanvas() -> Canvas {
    let hueShift: Double = 0
    let canvas = Canvas { cairo, width, height in
        cairo.roundedRectangle(x: 0, y: 0, width: width, height: height, radius: 16)
        cairo.fillLinearGradient(
            fromX: 0,
            fromY: 0,
            toX: width,
            toY: height,
            stops: [
                GradientStop(position: 0, color: RGBA(hex: 0x2b5876)),
                GradientStop(position: 1, color: RGBA(hex: 0x4e4376))
            ]
        )
        cairo.arc(centerX: width * 0.3, centerY: height * 0.45, radius: 42, startAngle: 0, endAngle: .pi * 2)
        cairo.fillRadialGradient(
            centerX: width * 0.3 - 12,
            centerY: height * 0.45 - 12,
            radius: 52,
            stops: [
                GradientStop(position: 0, color: RGBA(hex: 0xffd86f)),
                GradientStop(position: 1, color: RGBA(hex: 0xe86a4b, alpha: 0.85))
            ]
        )
        cairo.rectangle(x: width * 0.5, y: 0, width: width * 0.4, height: height)
        cairo.clipPath()
        cairo.save()
        cairo.translate(x: width * 0.56, y: height * 0.2)
        cairo.rotate(hueShift)
        for index in 0..<9 {
            let inset = Double(index) * 5
            cairo.rectangle(x: inset, y: inset, width: 80 - inset * 2, height: 80 - inset * 2)
            cairo.stroke(color: RGBA(hex: 0x8be9fd, alpha: 0.8), width: 2)
        }
        cairo.restore()
        cairo.resetClip()
        cairo.arc(centerX: width * 0.25, centerY: height * 0.8, radius: 18, startAngle: 0, endAngle: .pi * 1.5)
        cairo.stroke(color: RGBA(hex: 0x50fa7b), width: 5)
    }
    canvas.sizeRequest(width: 320, height: 200)
    return canvas
}

@MainActor
func drawingGallery() -> Widget {
    let texture = makeGradientTexture()
    let picture = Picture(texture)
        .sizeRequest(width: 64, height: 64)

    let rotated = RotatedScaled(
        Icon("emblem-default", pixelSize: 32).margin(8),
        angleDegrees: 18,
        scale: 1.2
    )
        .sizeRequest(width: 64, height: 64)

    let canvas = makeCanvas()

    let progressLabel = Label("Animation 0%")
    var animation: Animation?
    let runButton = Button("Animate") {
        animation?.cancel()
        animation = progressLabel.animate(duration: 0.6) { progress in
            progressLabel.setText("Animation \(Int((progress * 100).rounded()))%")
        } completion: {
            progressLabel.setText("Animation done")
        }
    }

    let firstPage = Label("Crossfade page A")
        .css("title")
        .margin(16)
    let secondPage = Label("Crossfade page B")
        .css("title")
        .margin(16)
    let transition = Transition([firstPage, secondPage], effect: .crossfade)
        .sizeRequest(width: 260, height: 80)
    let switchButton = Button("Switch page") {
        transition.select(transition.selectedIndex == 0 ? 1 : 0)
    }

    let slideFirst = Label("Slide page 1").margin(16)
    let slideSecond = Label("Slide page 2").margin(16)
    let slide = Transition([slideFirst, slideSecond], effect: .slide(.left))
        .sizeRequest(width: 220, height: 60)
    let slideButton = Button("Slide") {
        slide.select(slide.selectedIndex == 0 ? 1 : 0)
    }

    return Box(
        .vertical,
        spacing: 12,
        children: [
            Label("Canvas and Cairo").css("title"),
            canvas,
            Box(.horizontal, spacing: 12, children: [
                Box(.vertical, spacing: 6, children: [
                    Label("RGBA texture"),
                    picture
                ]),
                Box(.vertical, spacing: 6, children: [
                    Label("Rotated child"),
                    rotated
                ]),
                Box(.vertical, spacing: 6, children: [
                    progressLabel,
                    runButton
                ])
            ]),
            Label("Transitions").css("title"),
            Box(.horizontal, spacing: 12, children: [transition, switchButton]),
            Box(.horizontal, spacing: 12, children: [slide, slideButton])
        ]
    )
        .margin(16)
}
