//
//  CalendarView.swift
//  PolaroidApp
//
//  Created by Codex on 2026/5/22.
//

import SwiftUI
import UIKit

struct CalendarView: View {
    let weekStartDate: Date
    let slideDirection: Int
    let moveWeek: (Int) -> Void

    private let calendar = Calendar.current

    var body: some View {
        VStack(spacing: 0) {
            calendarWeekHeader
                .padding(.top, 8)

            Spacer(minLength: 0)

        }
    }

    private var calendarWeekHeader: some View {
        VStack(spacing: 18) {
            ZStack {
                HStack(spacing: 6) {
                    Image("Year left")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16)

                    Text(yearText)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color(red: 0.808, green: 0.808, blue: 0.808))

                    Image("Year Right")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                }
                .id(yearText)
                .transition(pageFlipTransition)
            }
            .frame(height: 27)

            HStack {
                Button {
                    moveWeek(-1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Color(red: 0.93, green: 0.93, blue: 0.93)))
                }
                .buttonStyle(.plain)

                Spacer()

                ZStack {
                    Text(weekRangeText)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .id(weekRangeText)
                        .transition(pageFlipTransition)
                }
                .frame(width: 190, height: 38)

                Spacer()

                Button {
                    moveWeek(1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Color(red: 0.93, green: 0.93, blue: 0.93)))
                }
                .buttonStyle(.plain)
                .opacity(canMoveWeekForward ? 1 : 0.35)
                .disabled(!canMoveWeekForward)
            }
        }
        .padding(.horizontal, 8)
    }

    private var pageFlipTransition: AnyTransition {
        .asymmetric(
            insertion: .modifier(
                active: PageFlipEffect(angle: slideDirection > 0 ? -92 : 92, opacity: 0),
                identity: PageFlipEffect(angle: 0, opacity: 1)
            ),
            removal: .modifier(
                active: PageFlipEffect(angle: slideDirection > 0 ? 92 : -92, opacity: 0),
                identity: PageFlipEffect(angle: 0, opacity: 1)
            )
        )
    }

    private var weekRangeText: String {
        guard let weekEndDate = calendar.date(byAdding: .day, value: 6, to: weekStartDate) else {
            return ""
        }

        return "\(weekStartDate.monthDayText) - \(weekEndDate.monthDayText)"
    }

    private var yearText: String {
        String(calendar.component(.year, from: weekStartDate))
    }

    private var canMoveWeekForward: Bool {
        guard let nextWeekStart = calendar.date(byAdding: .day, value: 7, to: weekStartDate) else {
            return false
        }

        return nextWeekStart <= Date().startOfWeek
    }

}

private struct PageFlipEffect: ViewModifier {
    let angle: Double
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .opacity(opacity)
            .rotation3DEffect(
                .degrees(angle),
                axis: (x: 1, y: 0, z: 0),
                anchor: angle > 0 ? .top : .bottom,
                perspective: 0.65
            )
            .scaleEffect(opacity < 1 ? 0.98 : 1)
    }
}
