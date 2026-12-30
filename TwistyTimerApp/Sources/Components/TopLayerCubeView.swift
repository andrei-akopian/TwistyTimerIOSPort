import SwiftUI
import TwistyTimerCore

/// Exact SwiftUI Canvas port of Android's `Cube.java` rendering the 5x5 top-layer diagram.
struct TopLayerCubeView: View {
    let state: String
    let colorScheme: ColorSchemeConfig
    var arrowImageName: String? = nil
    var cornerRadius: CGFloat = 6
    var stickerCornerRadius: CGFloat = 3

    var body: some View {
        ZStack {
            Canvas { context, size in
                let width = min(size.width, size.height)
                let padding = width * 0.04
                let stickerSize = (width - (padding * 6)) / (3.0 + 0.75)
                let sizeSubtract = stickerSize / 1.6
                let totalSize = (padding * 6) + (stickerSize * 5) - (sizeSubtract * 2)
                let offsetX = (size.width - totalSize) / 2
                let offsetY = (size.height - totalSize) / 2

                let cubeRect = CGRect(x: offsetX, y: offsetY, width: totalSize, height: totalSize)
                let cubePath = Path(roundedRect: cubeRect, cornerRadius: cornerRadius)
                context.fill(cubePath, with: .color(Color(hex: "2E2E2E")))

                let chars = Array(state)
                var y = offsetY + padding
                for i in 0..<5 {
                    let h = (i == 0 || i == 4) ? (stickerSize - sizeSubtract) : stickerSize
                    var x = offsetX + padding
                    for j in 0..<5 {
                        let w = (j == 0 || j == 4) ? (stickerSize - sizeSubtract) : stickerSize
                        let isCorner = (i == 0 || i == 4) && (j == 0 || j == 4)
                        if !isCorner {
                            let idx = (5 * i) + j
                            let ch: Character = idx < chars.count ? chars[idx] : "N"
                            let colorHex = colorScheme.hex(forFaceLetter: ch)
                            let rect = CGRect(x: x, y: y, width: w, height: h)
                            let path = Path(roundedRect: rect, cornerRadius: stickerCornerRadius)
                            context.fill(path, with: .color(Color(hex: colorHex)))
                        }
                        x += w + padding
                    }
                    y += h + padding
                }
            }
            if let arrowImageName {
                Image(arrowImageName)
                    .resizable()
                    .scaledToFit()
                    .padding(6)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
