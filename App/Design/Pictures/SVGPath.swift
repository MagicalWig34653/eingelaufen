import CoreGraphics

/// Reads the path notation of the design template (commands M L H V C S Q Z, absolute and relative).
enum SVGPath {
    static func path(_ d: String) -> CGPath {
        let path = CGMutablePath()
        var numbers: [CGFloat] = []
        var command: Character = " "
        var current = CGPoint.zero, start = CGPoint.zero, lastControl: CGPoint?
        var token = ""

        func flushNumber() {
            if let value = Double(token) { numbers.append(CGFloat(value)) }
            token = ""
        }
        func apply() {
            let relative = command.isLowercase
            func point(_ i: Int) -> CGPoint {
                CGPoint(x: numbers[i] + (relative ? current.x : 0), y: numbers[i + 1] + (relative ? current.y : 0))
            }
            let kind = Character(command.uppercased())
            let arity = ["M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "Z": 0][kind] ?? -1
            if kind == "Z" {
                path.closeSubpath()
                current = start
                lastControl = nil
            }
            while arity > 0 && numbers.count >= arity {
                var control: CGPoint?
                switch kind {
                case "M":
                    current = point(0)
                    start = current
                    path.move(to: current)
                    command = relative ? "l" : "L"
                    numbers.removeFirst(2)
                    lastControl = nil
                    if !numbers.isEmpty { apply() }
                    return
                case "L": current = point(0); path.addLine(to: current)
                case "H": current.x = numbers[0] + (relative ? current.x : 0); path.addLine(to: current)
                case "V": current.y = numbers[0] + (relative ? current.y : 0); path.addLine(to: current)
                case "C":
                    let c1 = point(0), c2 = point(2), end = point(4)
                    path.addCurve(to: end, control1: c1, control2: c2)
                    control = c2; current = end
                case "S":
                    let c1 = lastControl.map { CGPoint(x: 2 * current.x - $0.x, y: 2 * current.y - $0.y) } ?? current
                    let c2 = point(0), end = point(2)
                    path.addCurve(to: end, control1: c1, control2: c2)
                    control = c2; current = end
                default:
                    let c = point(0), end = point(2)
                    path.addQuadCurve(to: end, control: c)
                    current = end
                }
                lastControl = control
                numbers.removeFirst(arity)
            }
        }

        for ch in d {
            if ch.isLetter {
                flushNumber(); apply()
                numbers = []
                command = ch
            } else if ch == " " || ch == "," {
                flushNumber()
            } else if (ch == "-" && !token.isEmpty) || (ch == "." && token.contains(".")) {
                flushNumber()
                token = String(ch)
            } else {
                token.append(ch)
            }
        }
        flushNumber(); apply()
        return path
    }
}
