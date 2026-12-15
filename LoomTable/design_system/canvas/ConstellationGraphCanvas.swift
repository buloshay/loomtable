//
//  ConstellationGraphCanvas.swift
//  LoomTable
//
//  【职责说明】：自研「星图关系网」交互式矢量 Canvas 画布（零第三方图库），支持黄道坐标底盘、5 类实体专属星徽节点、二次贝塞尔有向星轨连线、环路朱砂高亮、双指缩放/平移/点击命中与单节点拖拽钉定。
//  【设计模式】：纯表现层 Canvas 渲染组件 + 坐标投影转换策略。
//  【设计原则】：遵循单一职责原则 (SRP) 与 Swift 6 并发安全（Canvas 闭包仅捕获不可变 Sendable 快照）。
//

import SwiftUI

/// 【职责说明】：星图画布几何投影辅助工具（世界归一化坐标 [0,1] ↔ 屏幕像素坐标双向转换）。
/// 【设计模式】：无状态数学投影器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ConstellationViewportProjector {
    private static let horizontalInset: CGFloat = 36
    private static let topInset: CGFloat = 28
    private static let bottomInset: CGFloat = 112

    /// 将归一化坐标 `(nx, ny)` 投影到当前画布尺寸与缩放/平移状态下的屏幕像素点（预留四周安全边距避免被顶部/底部浮层遮挡）。
    public static func screenPoint(
        normalizedX: Double,
        normalizedY: Double,
        canvasSize: CGSize,
        scale: CGFloat,
        offset: CGSize
    ) -> CGPoint {
        let usableWidth = max(40, canvasSize.width - horizontalInset * 2)
        let usableHeight = max(40, canvasSize.height - topInset - bottomInset)
        let centerX = canvasSize.width * 0.5
        let centerY = topInset + usableHeight * 0.5
        let baseX = horizontalInset + CGFloat(normalizedX) * usableWidth
        let baseY = topInset + CGFloat(normalizedY) * usableHeight
        return CGPoint(
            x: (baseX - centerX) * scale + centerX + offset.width,
            y: (baseY - centerY) * scale + centerY + offset.height
        )
    }

    /// 将屏幕像素点反算为归一化坐标 `[0.06, 0.94]`，用于节点点击命中与拖拽钉定。
    public static func normalizedPoint(
        from screenPoint: CGPoint,
        canvasSize: CGSize,
        scale: CGFloat,
        offset: CGSize
    ) -> (x: Double, y: Double) {
        guard canvasSize.width > 1, canvasSize.height > 1, abs(scale) > 0.01 else {
            return (0.5, 0.5)
        }
        let usableWidth = max(40, canvasSize.width - horizontalInset * 2)
        let usableHeight = max(40, canvasSize.height - topInset - bottomInset)
        let centerX = canvasSize.width * 0.5
        let centerY = topInset + usableHeight * 0.5
        let baseX = ((screenPoint.x - offset.width - centerX) / scale) + centerX
        let baseY = ((screenPoint.y - offset.height - centerY) / scale) + centerY
        let nx = max(0.06, min(0.94, Double((baseX - horizontalInset) / usableWidth)))
        let ny = max(0.06, min(0.94, Double((baseY - topInset) / usableHeight)))
        return (nx, ny)
    }

    /// 命中测试：在给定容差半径内查找距离点击位置最近的星座节点 ID。
    public static func hitTestNode(
        at location: CGPoint,
        snapshot: ConstellationGraphSnapshot,
        canvasSize: CGSize,
        scale: CGFloat,
        offset: CGSize
    ) -> ConstellationNode? {
        var bestNode: ConstellationNode?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for node in snapshot.nodes {
            let pt = screenPoint(
                normalizedX: node.normalizedX,
                normalizedY: node.normalizedY,
                canvasSize: canvasSize,
                scale: scale,
                offset: offset
            )
            let radius = nodeRadius(for: node, scale: scale) + 14.0
            let dist = hypot(location.x - pt.x, location.y - pt.y)
            if dist <= radius && dist < bestDist {
                bestDist = dist
                bestNode = node
            }
        }
        return bestNode
    }

    /// 根据节点度数与画布缩放比例计算星徽显示半径。
    public static func nodeRadius(for node: ConstellationNode, scale: CGFloat) -> CGFloat {
        let base: CGFloat = switch node.kind {
        case .faction: 17
        case .location: 15
        case .quest: 14.5
        case .npc: 14
        case .item: 13
        }
        let degreeBoost = min(6.0, CGFloat(node.degree) * 1.1)
        return (base + degreeBoost) * min(1.35, max(0.72, scale * 0.85))
    }
}

/// 【职责说明】：交互式星座关系网画布视图，呈现节点、有向星轨、环路高亮与标签文字。
/// 【设计模式】：Canvas + Overlay 交互视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConstellationGraphCanvas: View {
    @Environment(\.arcaneTheme) private var theme

    public let snapshot: ConstellationGraphSnapshot
    public let selectedNodeId: UUID?
    public let highlightCycleNodes: Bool
    public let showEdgeLabels: Bool

    @Binding public var scale: CGFloat
    @Binding public var offset: CGSize

    public let onSelectNode: (ConstellationNode?) -> Void
    public let onDragPinNode: (UUID, Double, Double) -> Void

    @State private var gestureScaleBase: CGFloat = 1.0
    @State private var isDraggingCanvas: Bool = false
    @State private var panStartOffset: CGSize = .zero
    @State private var draggingNodeId: UUID? = nil

    public init(
        snapshot: ConstellationGraphSnapshot,
        selectedNodeId: UUID?,
        highlightCycleNodes: Bool = true,
        showEdgeLabels: Bool = true,
        scale: Binding<CGFloat>,
        offset: Binding<CGSize>,
        onSelectNode: @escaping (ConstellationNode?) -> Void,
        onDragPinNode: @escaping (UUID, Double, Double) -> Void
    ) {
        self.snapshot = snapshot
        self.selectedNodeId = selectedNodeId
        self.highlightCycleNodes = highlightCycleNodes
        self.showEdgeLabels = showEdgeLabels
        self._scale = scale
        self._offset = offset
        self.onSelectNode = onSelectNode
        self.onDragPinNode = onDragPinNode
    }

    public var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let activeNeighborIds = neighborSet(for: selectedNodeId)
            let themeCopy = theme

            ZStack(alignment: .topLeading) {
                Canvas { context, canvasSize in
                    drawCelestialBackdrop(context: &context, size: canvasSize, theme: themeCopy)
                    drawEdges(
                        context: &context,
                        size: canvasSize,
                        theme: themeCopy,
                        activeNeighborIds: activeNeighborIds
                    )
                    drawNodes(
                        context: &context,
                        size: canvasSize,
                        theme: themeCopy,
                        activeNeighborIds: activeNeighborIds
                    )
                }
                .frame(width: size.width, height: size.height)
                .contentShape(Rectangle())
                .onTapGesture { location in
                    if let hit = ConstellationViewportProjector.hitTestNode(
                        at: location,
                        snapshot: snapshot,
                        canvasSize: size,
                        scale: scale,
                        offset: offset
                    ) {
                        onSelectNode(hit)
                    } else {
                        onSelectNode(nil)
                    }
                }

                // 节点独立 Button 交互与标题无障碍覆盖层（使用 topLeading + offset 精确锚定 44x44 命中区，绝不产生全屏 .position 遮挡）
                ForEach(snapshot.nodes) { node in
                    let pt = ConstellationViewportProjector.screenPoint(
                        normalizedX: node.normalizedX,
                        normalizedY: node.normalizedY,
                        canvasSize: size,
                        scale: scale,
                        offset: offset
                    )
                    let r = ConstellationViewportProjector.nodeRadius(for: node, scale: scale)
                    let hitDiameter = max(44, r * 2.6)
                    let isSelected = node.id == selectedNodeId
                    let isDimmed = selectedNodeId != nil && !isSelected && !activeNeighborIds.contains(node.id)

                    Button {
                        onSelectNode(node)
                    } label: {
                        Circle()
                            .fill(theme.brassBrightHighlight.opacity(0.025))
                            .frame(width: hitDiameter, height: hitDiameter)
                    }
                    .buttonStyle(.plain)
                    .contentShape(Circle())
                    .accessibilityLabel("\(node.kind.shortLabel) \(node.title)")
                    .accessibilityIdentifier("constellation.node.\(node.title)")
                    .offset(x: pt.x - hitDiameter * 0.5, y: pt.y - hitDiameter * 0.5)

                    Text(node.title)
                        .font(.system(size: isSelected ? 12 : 10, weight: isSelected ? .bold : .semibold, design: .serif))
                        .foregroundStyle(isSelected ? theme.brassBrightHighlight : theme.primaryText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(theme.canvasBackground.opacity(0.84))
                        .clipShape(Capsule())
                        .overlay {
                            Capsule().stroke(
                                isSelected ? theme.brassBrightHighlight.opacity(0.9) : theme.brassBorderStroke.opacity(0.3),
                                lineWidth: 0.7
                            )
                        }
                        .lineLimit(1)
                        .fixedSize()
                        .opacity(isDimmed ? 0.36 : 1.0)
                        .offset(x: max(4, pt.x - 44), y: pt.y + r + 5)
                        .frame(minWidth: 88, alignment: .center)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .simultaneousGesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { value in
                        if draggingNodeId == nil && !isDraggingCanvas {
                            if let hit = ConstellationViewportProjector.hitTestNode(
                                at: value.startLocation,
                                snapshot: snapshot,
                                canvasSize: size,
                                scale: scale,
                                offset: offset
                            ) {
                                draggingNodeId = hit.id
                            } else {
                                isDraggingCanvas = true
                                panStartOffset = offset
                            }
                        }

                        if let draggedId = draggingNodeId {
                            let norm = ConstellationViewportProjector.normalizedPoint(
                                from: value.location,
                                canvasSize: size,
                                scale: scale,
                                offset: offset
                            )
                            onDragPinNode(draggedId, norm.x, norm.y)
                        } else if isDraggingCanvas {
                            offset = CGSize(
                                width: panStartOffset.width + value.translation.width,
                                height: panStartOffset.height + value.translation.height
                            )
                        }
                    }
                    .onEnded { _ in
                        draggingNodeId = nil
                        isDraggingCanvas = false
                    }
            )
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        let next = gestureScaleBase * value.magnification
                        scale = max(0.45, min(2.4, next))
                    }
                    .onEnded { _ in
                        gestureScaleBase = scale
                    }
            )
            .onChange(of: scale) { _, newVal in
                if abs(newVal - gestureScaleBase) > 0.01 && !isDraggingCanvas {
                    gestureScaleBase = newVal
                }
            }
        }
    }

    // MARK: - 邻域计算

    private func neighborSet(for centerId: UUID?) -> Set<UUID> {
        guard let centerId else { return [] }
        var set = Set<UUID>([centerId])
        for edge in snapshot.edges {
            if edge.sourceId == centerId { set.insert(edge.targetId) }
            if edge.targetId == centerId { set.insert(edge.sourceId) }
        }
        return set
    }

    // MARK: - 1. 星象黄道底盘

    private func drawCelestialBackdrop(context: inout GraphicsContext, size: CGSize, theme: any IArcaneThemeFactory) {
        let center = CGPoint(
            x: size.width * 0.5 + offset.width * 0.35,
            y: size.height * 0.5 + offset.height * 0.35
        )
        let maxR = max(size.width, size.height) * 0.72 * min(1.4, max(0.7, scale))

        for ring in 1...4 {
            let r = maxR * CGFloat(ring) / 4.0
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(theme.brassPrimary.opacity(ring == 4 ? 0.22 : 0.12)),
                style: StrokeStyle(lineWidth: 0.9, dash: ring.isMultiple(of: 2) ? [4, 6] : [])
            )
        }

        // 12 宫径向星象分割线
        var rays = Path()
        for idx in 0..<12 {
            let angle = Double(idx) * (.pi / 6.0)
            rays.move(to: center)
            rays.addLine(to: CGPoint(
                x: center.x + CGFloat(cos(angle)) * maxR,
                y: center.y + CGFloat(sin(angle)) * maxR
            ))
        }
        context.stroke(rays, with: .color(theme.brassPrimary.opacity(0.09)), lineWidth: 0.7)
    }

    // MARK: - 2. 二次贝塞尔星轨连线与箭头

    private func drawEdges(
        context: inout GraphicsContext,
        size: CGSize,
        theme: any IArcaneThemeFactory,
        activeNeighborIds: Set<UUID>
    ) {
        let nodeById = Dictionary(uniqueKeysWithValues: snapshot.nodes.map { ($0.id, $0) })

        for (index, edge) in snapshot.edges.enumerated() {
            guard let src = nodeById[edge.sourceId], let dst = nodeById[edge.targetId] else { continue }
            let p1 = ConstellationViewportProjector.screenPoint(
                normalizedX: src.normalizedX,
                normalizedY: src.normalizedY,
                canvasSize: size,
                scale: scale,
                offset: offset
            )
            let p2 = ConstellationViewportProjector.screenPoint(
                normalizedX: dst.normalizedX,
                normalizedY: dst.normalizedY,
                canvasSize: size,
                scale: scale,
                offset: offset
            )

            let touchesSelected = selectedNodeId != nil && (edge.sourceId == selectedNodeId || edge.targetId == selectedNodeId)
            let isDimmed = selectedNodeId != nil && !touchesSelected
            let isCycleEdge = highlightCycleNodes && src.isInCycle && dst.isInCycle

            // 计算略微弯曲的二次贝塞尔控制点，防止双向边重合成直线
            let dx = p2.x - p1.x
            let dy = p2.y - p1.y
            let length = max(1, hypot(dx, dy))
            let nx = -dy / length
            let ny = dx / length
            let curveSign: CGFloat = index.isMultiple(of: 2) ? 1.0 : -1.0
            let curvature = min(34.0, length * 0.14) * curveSign
            let control = CGPoint(
                x: (p1.x + p2.x) * 0.5 + nx * curvature,
                y: (p1.y + p2.y) * 0.5 + ny * curvature
            )

            var path = Path()
            path.move(to: p1)
            path.addQuadCurve(to: p2, control: control)

            let strokeColor: Color = isCycleEdge
                ? theme.waxSealCrimson
                : Color(hex: edge.colorHex)
            let opacity: Double = isDimmed ? 0.16 : (touchesSelected ? 0.92 : 0.62)
            let lineWidth: CGFloat = (touchesSelected ? 2.2 : (1.0 + CGFloat(edge.weight) * 0.24))

            context.stroke(
                path,
                with: .color(strokeColor.opacity(opacity)),
                style: StrokeStyle(
                    lineWidth: lineWidth,
                    lineCap: .round,
                    dash: (edge.isDashed || edge.isSecret) ? [5, 4] : []
                )
            )

            // 有向箭头绘制在距目标节点边界处
            if edge.isDirected && !isDimmed {
                let dstRadius = ConstellationViewportProjector.nodeRadius(for: dst, scale: scale) + 3
                let t = max(0.55, 1.0 - (dstRadius / max(24.0, length)))
                let tip = quadBezierPoint(p0: p1, p1: control, p2: p2, t: t)
                let tangent = quadBezierTangent(p0: p1, p1: control, p2: p2, t: t)
                let angle = atan2(tangent.y, tangent.x)
                let arrowSize: CGFloat = touchesSelected ? 8.5 : 6.5

                var arrow = Path()
                arrow.move(to: tip)
                arrow.addLine(to: CGPoint(
                    x: tip.x - arrowSize * cos(angle - .pi / 6),
                    y: tip.y - arrowSize * sin(angle - .pi / 6)
                ))
                arrow.addLine(to: CGPoint(
                    x: tip.x - arrowSize * cos(angle + .pi / 6),
                    y: tip.y - arrowSize * sin(angle + .pi / 6)
                ))
                arrow.closeSubpath()
                context.fill(arrow, with: .color(strokeColor.opacity(opacity)))
            }

            // 连线中点标签（选中关联或放大视图时显示，避免小缩略视图拥挤）
            if showEdgeLabels && (touchesSelected || scale >= 1.15) && !isDimmed {
                let mid = quadBezierPoint(p0: p1, p1: control, p2: p2, t: 0.5)
                let labelText = Text(edge.isSecret ? "🔒\(edge.label)" : edge.label)
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundColor(theme.secondaryText)
                context.draw(labelText, at: mid, anchor: .center)
            }
        }
    }

    // MARK: - 3. 五类几何星徽节点绘制

    private func drawNodes(
        context: inout GraphicsContext,
        size: CGSize,
        theme: any IArcaneThemeFactory,
        activeNeighborIds: Set<UUID>
    ) {
        for node in snapshot.nodes {
            let center = ConstellationViewportProjector.screenPoint(
                normalizedX: node.normalizedX,
                normalizedY: node.normalizedY,
                canvasSize: size,
                scale: scale,
                offset: offset
            )
            let radius = ConstellationViewportProjector.nodeRadius(for: node, scale: scale)
            let isSelected = node.id == selectedNodeId
            let isDimmed = selectedNodeId != nil && !isSelected && !activeNeighborIds.contains(node.id)
            let nodeAccent = Color(hex: node.accentHex)

            context.drawLayer { layer in
                if isDimmed {
                    layer.opacity = 0.32
                }

                // 外环星晕（选中节点使用黄铜亮环，环路节点叠朱砂警戒环）
                if isSelected || (highlightCycleNodes && node.isInCycle) {
                    let haloR = radius + (isSelected ? 7 : 5)
                    let haloRect = CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)
                    let haloColor = isSelected ? theme.brassBrightHighlight : theme.waxSealCrimson
                    layer.stroke(
                        Path(ellipseIn: haloRect),
                        with: .color(haloColor.opacity(0.82)),
                        style: StrokeStyle(lineWidth: isSelected ? 2.0 : 1.4, dash: isSelected ? [] : [3, 3])
                    )
                }

                // 节点几何本体
                let shapePath = nodeGeometryPath(for: node.kind, center: center, radius: radius)
                layer.fill(shapePath, with: .color(theme.cardElevatedSurface))
                layer.fill(shapePath, with: .color(nodeAccent.opacity(0.24)))
                layer.stroke(
                    shapePath,
                    with: .color(isSelected ? theme.brassBrightHighlight : nodeAccent),
                    lineWidth: isSelected ? 2.2 : 1.5
                )

                // 内部微星点/钉定指示
                let coreR: CGFloat = node.isPinned ? 4.0 : 2.8
                let coreRect = CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)
                layer.fill(
                    Path(ellipseIn: coreRect),
                    with: .color(node.isPinned ? theme.candleAccent : nodeAccent)
                )
            }
        }
    }

    private func nodeGeometryPath(for kind: WikiEntityKind, center: CGPoint, radius: CGFloat) -> Path {
        switch kind {
        case .npc:
            // 圆形人物星徽
            return Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        case .location:
            // 六角地点坐标徽
            return regularPolygonPath(center: center, radius: radius, sides: 6, rotation: 0)
        case .quest:
            // 四角星芒任务徽
            return starPath(center: center, outerR: radius * 1.08, innerR: radius * 0.56, points: 4)
        case .item:
            // 菱形/八角遗物徽
            return regularPolygonPath(center: center, radius: radius, sides: 4, rotation: 0)
        case .faction:
            // 盾徽五边形派系节点
            return regularPolygonPath(center: center, radius: radius * 1.04, sides: 5, rotation: -.pi / 2)
        }
    }

    private func regularPolygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: Double) -> Path {
        var path = Path()
        for i in 0..<sides {
            let angle = rotation + Double(i) * (2.0 * .pi / Double(sides))
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func starPath(center: CGPoint, outerR: CGFloat, innerR: CGFloat, points: Int) -> Path {
        var path = Path()
        let total = points * 2
        for i in 0..<total {
            let r = i.isMultiple(of: 2) ? outerR : innerR
            let angle = -.pi / 2 + Double(i) * (.pi / Double(points))
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func quadBezierPoint(p0: CGPoint, p1: CGPoint, p2: CGPoint, t: CGFloat) -> CGPoint {
        let u = 1 - t
        return CGPoint(
            x: u * u * p0.x + 2 * u * t * p1.x + t * t * p2.x,
            y: u * u * p0.y + 2 * u * t * p1.y + t * t * p2.y
        )
    }

    private func quadBezierTangent(p0: CGPoint, p1: CGPoint, p2: CGPoint, t: CGFloat) -> CGPoint {
        let u = 1 - t
        return CGPoint(
            x: 2 * u * (p1.x - p0.x) + 2 * t * (p2.x - p1.x),
            y: 2 * u * (p1.y - p0.y) + 2 * t * (p2.y - p1.y)
        )
    }
}
