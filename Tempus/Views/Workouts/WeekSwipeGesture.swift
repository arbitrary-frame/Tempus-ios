//
//  WeekSwipeGesture.swift
//  Tempus
//
//  Horizontal swipe anywhere on the Workouts list to change week.
//  A UIKit pan is used because a SwiftUI DragGesture is cancelled when the List's own
//  scroll pan starts. It only begins for sideways movement and leaves a row's
//  swipe-to-delete alone.
//

import SwiftUI
import UIKit

struct WeekSwipeGesture: UIGestureRecognizerRepresentable {
    enum Direction {
        /// Swiped right: the week before
        case previous
        /// Swiped left: the week after
        case next
    }

    let onSwipe: (Direction) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.maximumNumberOfTouches = 1
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        // A row showing (or being dragged towards) Delete takes the swipe
        guard recognizer.state == .ended, !context.coordinator.hasSwipedRow else { return }

        let distance = recognizer.translation(in: recognizer.view).x
        let velocity = recognizer.velocity(in: recognizer.view).x
        let isFlick = abs(velocity) > 500 && velocity * distance > 0
        guard abs(distance) > 80 || (isFlick && abs(distance) > 24) else { return }
        onSwipe(distance > 0 ? .previous : .next)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private weak var list: UICollectionView?

        var hasSwipedRow: Bool {
            list?.visibleCells.contains { $0.configurationState.isSwiped } ?? false
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return false }
            let velocity = pan.velocity(in: view)
            guard abs(velocity.x) > abs(velocity.y) * 1.5 else { return false }

            var touched = view.hitTest(pan.location(in: view), with: nil)
            while let current = touched, !(current is UICollectionView) { touched = current.superview }
            list = touched as? UICollectionView

            // With Delete already showing, this swipe is closing it
            return !hasSwipedRow
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            // Share with the list's scroll and swipe-to-delete pans only, so a swipe that
            // starts on a workout card cancels the card's tap
            other is UIPanGestureRecognizer && other.view is UICollectionView
        }
    }
}
