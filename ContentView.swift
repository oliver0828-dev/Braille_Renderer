//
//  ContentView.swift
//  Braille_V1
//
//  Created by Oliver Park on 10/25/25.
//

import SwiftUI
import UIKit
import Accessibility

private struct BrailleRendererView: UIViewRepresentable {
    var activeDots: Set<Int>
    var size: CGSize

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isAccessibilityElement = false
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        
        uiView.layer.sublayers?.forEach { $0.removeFromSuperlayer() }

        let cols = 2
        let rows = 3
        let cellW = size.width / CGFloat(cols)
        let cellH = size.height / CGFloat(rows)
        let dotRadius = min(cellW, cellH) * 0.22

        for r in 0..<rows {
            for c in 0..<cols {
                let index = r + 1 + (c * rows)
                let center = CGPoint(x: (CGFloat(c) + 0.5) * cellW,
                                     y: (CGFloat(r) + 0.5) * cellH)
                let dotPath = UIBezierPath(ovalIn: CGRect(x: center.x - dotRadius,
                                                          y: center.y - dotRadius,
                                                          width: dotRadius * 2,
                                                          height: dotRadius * 2))
                let shape = CAShapeLayer()
                shape.path = dotPath.cgPath
                shape.fillColor = (activeDots.contains(index) ? UIColor.tintColor : UIColor.systemGray3).cgColor
                shape.strokeColor = UIColor.secondaryLabel.cgColor
                shape.lineWidth = 1
                uiView.layer.addSublayer(shape)
            }
        }
    }
}


private struct BraillePattern {
    // Set of active dot indices (1...6)
    let activeDots: Set<Int>
    let label: String

    static let a = BraillePattern(activeDots: [1], label: "A")
    static let b = BraillePattern(activeDots: [1,2], label: "B")
    static let c = BraillePattern(activeDots: [1,4], label: "C")
    static let d = BraillePattern(activeDots: [1,4,5], label: "D")
    static let e = BraillePattern(activeDots: [1,5], label: "E")
    static let f = BraillePattern(activeDots: [1,2,4], label: "F")
}

private struct BrailleDotButton: View {
    let index: Int
    let isInTarget: Bool
    @State private var isPressed = false

    var body: some View {
        Button {
            if isInTarget {
                isPressed.toggle()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                print("Dot \(index) tapped (target)")
            } else {
                print("Dot \(index) tapped (non-target)")
            }
        } label: {
            Circle()
                .fill((isInTarget && isPressed) ? Color.accentColor : Color.gray.opacity(0.3))
                .overlay(Circle().stroke(Color.secondary, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Braille dot \(index)" + (isInTarget ? ", target" : ", not in target"))
    }
}

struct ContentView: View {
    @State private var pressedDots: Set<Int> = []
    @State private var lastHapticDot: Int? = nil

    private let patterns: [BraillePattern] = [.a, .b, .c, .d, .e, .f]
    @State private var currentIndex: Int = 0

    private var target: BraillePattern { patterns[currentIndex] }

    private func advanceIfComplete() {
        if target.activeDots.isSubset(of: pressedDots) {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            nextPattern()
        }
    }

    private func nextPattern() {
        pressedDots.removeAll()
        lastHapticDot = nil
        if currentIndex < patterns.count - 1 {
            currentIndex += 1
        } else {
            currentIndex = 0
        }
    }

    private func previousPattern() {
        pressedDots.removeAll()
        lastHapticDot = nil
        if currentIndex > 0 {
            currentIndex -= 1
        } else {
            currentIndex = patterns.count - 1
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            Text("Braille: \(target.label)")
                .font(.headline)
                .accessibilityHint("Slide your finger to feel haptics on active Braille dots. Use Previous/Next to switch letters.")

            HStack(spacing: 24) {
                Button("Previous") { previousPattern() }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Previous letter")
                Button("Next") { nextPattern() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Next letter")
            }

            ZStack {
                BrailleRendererView(activeDots: pressedDots, size: CGSize(width: 180, height: 260))
                    .frame(width: 180, height: 260)
                    .accessibilityHidden(true)

                GeometryReader { proxy in
                    let cols = 2
                    let rows = 3
                    let cellW = proxy.size.width / CGFloat(cols)
                    let cellH = proxy.size.height / CGFloat(rows)

                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                
                                    let x = max(0, min(proxy.size.width, value.location.x))
                                    let y = max(0, min(proxy.size.height, value.location.y))
                                    let c = Int(x / cellW)
                                    let r = Int(y / cellH)
                                    guard r >= 0, r < rows, c >= 0, c < cols else { return }
                                    let index = r + 1 + (c * rows)

                                    
                                    if target.activeDots.contains(index) {
                                        if lastHapticDot != index {
                                            
                                            if pressedDots.contains(index) {
                                                pressedDots.remove(index)
                                            } else {
                                                pressedDots.insert(index)
                                            }
                                            #if canImport(UIKit)
                                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                            #endif
                                            lastHapticDot = index
                                            advanceIfComplete()
                                        }
                                    } else {
                                        
                                        lastHapticDot = nil
                                    }
                                }
                                .onEnded { _ in
                                    lastHapticDot = nil
                                }
                        )
                        .accessibilityHidden(true)
                }
            }
            .frame(width: 180, height: 260)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
