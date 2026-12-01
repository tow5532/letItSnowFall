/// 한 표면(화면 바닥, 창 윗면, Dock) 위에 쌓이는 눈의 높이 지도. 열(column) 단위로 높이를 저장한다.
public struct SnowPile {
    public let columnWidth: Double
    public let maxHeight: Double
    /// 이웃 열과의 최대 높이 차. 이보다 가파르면 눈이 낮은 쪽으로 미끄러진다.
    public let maxStep: Double
    /// 양 끝에서 이 거리 안쪽은 최대 높이를 줄여 둥근 모서리처럼 얇아지게 한다. 0이면 끔.
    public let taper: Double
    public private(set) var heights: [Double]
    /// 다른 창에 가려진 열. 눈이 내려앉지도, 미끄러져 들어가지도 않는다.
    public var blocked: [Bool]

    public init(width: Double, columnWidth: Double = 4, maxHeight: Double = 60, maxStep: Double = 3, taper: Double = 0) {
        precondition(width > 0 && columnWidth > 0 && maxStep > 0)
        self.columnWidth = columnWidth
        self.maxHeight = maxHeight
        self.maxStep = maxStep
        self.taper = taper
        let count = max(1, Int((width / columnWidth).rounded(.up)))
        heights = Array(repeating: 0, count: count)
        blocked = Array(repeating: false, count: count)
    }

    public func column(atX x: Double) -> Int {
        min(max(Int(x / columnWidth), 0), heights.count - 1)
    }

    public func height(atX x: Double) -> Double {
        heights[column(atX: x)]
    }

    public func cap(at i: Int) -> Double {
        guard taper > 0 else { return maxHeight }
        let edge = (Double(min(i, heights.count - 1 - i)) + 0.5) * columnWidth
        return maxHeight * min(1, edge / taper)
    }

    /// 눈을 x 위치에 더한다. 가려진 열이면 false.
    @discardableResult
    public mutating func add(atX x: Double, amount: Double) -> Bool {
        var i = column(atX: x)
        guard !blocked[i] else { return false }
        // amount < maxStep 이어야 미끄러짐 루프가 반드시 끝난다
        let amount = min(max(amount, 0), maxStep * 0.5)
        while true {
            let lower = [i - 1, i + 1]
                .filter { heights.indices.contains($0) && !blocked[$0] }
                .min { heights[$0] < heights[$1] }
            guard let n = lower, heights[i] + amount - heights[n] > maxStep else { break }
            i = n
        }
        heights[i] = min(heights[i] + amount, cap(at: i))
        return true
    }

    /// 각 열에서 fraction 비율만큼 눈을 털어내고, 털린 양을 열별로 돌려준다.
    @discardableResult
    public mutating func shake(fraction: Double) -> [Double] {
        let f = min(max(fraction, 0), 1)
        let removed = heights.map { $0 * f }
        heights = zip(heights, removed).map { $0 - $1 }
        return removed
    }

    /// x 위치 열에서 최대 amount만큼 눈을 퍼 가고, 실제로 퍼 간 양을 돌려준다.
    @discardableResult
    public mutating func take(atX x: Double, amount: Double) -> Double {
        let i = column(atX: x)
        let taken = min(heights[i], max(amount, 0))
        heights[i] -= taken
        return taken
    }

    public mutating func clear() {
        heights = Array(repeating: 0, count: heights.count)
    }
}
