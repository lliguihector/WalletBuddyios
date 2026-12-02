//
//  NotificationsView.swift
//  Determit
//
//  Created by Hector Lliguichuzhca on 8/25/26.
//

import SwiftUI

// MARK: - Notification Type

enum NotificationType: String, Codable {
    case announcement
    case event
    case eventCancelled
    case safety
    case shift
    case policy
}

// MARK: - Notification Section

enum NotificationSection: String, CaseIterable {
    case announcements = "Announcements"
    case activity = "Activity"
}

// MARK: - Notification Model

struct AppNotification: Identifiable, Codable {
    let id: String
    let type: NotificationType
    let title: String
    let message: String
    let createdAt: Date
    let imageURL: String?
    var isRead: Bool
    let isUrgent: Bool

    var section: NotificationSection {
        switch type {
        case .shift:
            return .activity

        case .announcement,
             .event,
             .eventCancelled,
             .safety,
             .policy:
            return .announcements
        }
    }
}

// MARK: - Notifications View

struct NotificationsView: View {

    @Environment(\.dismiss) private var dismiss

    @State private var selectedSection: NotificationSection = .announcements
    @State private var notifications = AppNotification.dummyData

    private var displayedNotifications: [AppNotification] {
        notifications
            .filter { $0.section == selectedSection }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private var unreadCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    private var hasUnreadDisplayedNotifications: Bool {
        displayedNotifications.contains { !$0.isRead }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                sectionPicker
                notificationsHeader
                notificationsList
            }
        }
        .background(Color(.systemBackground))
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.large)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                backButton
            }

            ToolbarItem(placement: .topBarTrailing) {
                notificationBell
            }
        }
    }
}

// MARK: - Main View Components

private extension NotificationsView {

    var sectionPicker: some View {
        Picker("Notification section", selection: $selectedSection) {
            ForEach(NotificationSection.allCases, id: \.self) { section in
                Text(section.rawValue)
                    .tag(section)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 14)
    }

    var notificationsHeader: some View {
        HStack {
            Text(selectedSection.rawValue)
                .font(.headline)

            Spacer()

            if hasUnreadDisplayedNotifications {
                Button("Mark all as read") {
                    markDisplayedNotificationsAsRead()
                }
                .font(.subheadline.weight(.semibold))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    var notificationsList: some View {
        if displayedNotifications.isEmpty {
            emptyState
        } else {
            ForEach(Array(displayedNotifications.enumerated()), id: \.element.id) {
                index,
                notification in

                NotificationRowView(
                    notification: notification,
                    onTap: {
                        openNotification(notification)
                    }
                )

                if index < displayedNotifications.count - 1 {
                    Divider()
                        .padding(.leading, 72)
                }
            }
        }
    }

    var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "bell.slash")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)

            Text("No Notifications")
                .font(.headline)

            Text(
                "New \(selectedSection.rawValue.lowercased()) will appear here."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 30)
        .padding(.vertical, 80)
    }

    var backButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Back")
    }

    var notificationBell: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: unreadCount > 0 ? "bell.fill" : "bell")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 38, height: 38)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: Circle()
                )

            if unreadCount > 0 {
                Circle()
                    .fill(.red)
                    .frame(width: 10, height: 10)
                    .overlay {
                        Circle()
                            .stroke(
                                Color(.systemBackground),
                                lineWidth: 2
                            )
                    }
                    .offset(x: 1, y: -1)
            }
        }
        .accessibilityLabel(
            unreadCount > 0
                ? "\(unreadCount) unread notifications"
                : "No unread notifications"
        )
    }
}

// MARK: - Notification Actions

private extension NotificationsView {

    func openNotification(_ notification: AppNotification) {
        markAsRead(notification.id)

        switch notification.type {
        case .announcement:
            print("Open announcement")

        case .event:
            print("Open event")

        case .eventCancelled:
            print("Open cancelled event")

        case .safety:
            print("Open safety notification")

        case .shift:
            print("Open shift details")

        case .policy:
            print("Open policy details")
        }
    }

    func markAsRead(_ notificationID: String) {
        guard let index = notifications.firstIndex(
            where: { $0.id == notificationID }
        ) else {
            return
        }

        notifications[index].isRead = true
    }

    func markDisplayedNotificationsAsRead() {
        let displayedIDs = Set(displayedNotifications.map(\.id))

        for index in notifications.indices {
            if displayedIDs.contains(notifications[index].id) {
                notifications[index].isRead = true
            }
        }
    }
}

// MARK: - Notification Row

struct NotificationRowView: View {

    let notification: AppNotification
    let onTap: () -> Void

    var body: some View {
        Button {
            onTap()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                notificationImage

                notificationContent

                Spacer(minLength: 8)

                trailingContent
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .background(rowBackground)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Notification Row Components

private extension NotificationRowView {

    @ViewBuilder
    var notificationImage: some View {
        if let imageURL = notification.imageURL,
           let url = URL(string: imageURL) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()

                case .failure:
                    fallbackIcon

                case .empty:
                    ProgressView()
                        .frame(width: 46, height: 46)

                @unknown default:
                    fallbackIcon
                }
            }
            .frame(width: 46, height: 46)
            .background(Color(.secondarySystemBackground))
            .clipShape(Circle())
            .overlay {
                Circle()
                    .stroke(
                        Color(.separator).opacity(0.2),
                        lineWidth: 1
                    )
            }
        } else {
            fallbackIcon
        }
    }

    var fallbackIcon: some View {
        Image(systemName: notification.type.icon)
            .font(.system(size: 19, weight: .semibold))
            .foregroundStyle(notification.type.color)
            .frame(width: 46, height: 46)
            .background(
                notification.type.color.opacity(0.12),
                in: Circle()
            )
    }

    var notificationContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Text(notification.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                if notification.isUrgent {
                    Text("Urgent")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Color.red.opacity(0.10),
                            in: Capsule()
                        )
                }
            }

            Text(notification.message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .lineLimit(3)

            Text(notification.createdAt, style: .relative)
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.top, 1)
        }
    }

    var trailingContent: some View {
        VStack(spacing: 13) {
            if !notification.isRead {
                Circle()
                    .fill(.blue)
                    .frame(width: 9, height: 9)
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 5)
    }

    var rowBackground: Color {
        notification.isRead
            ? Color.clear
            : Color.blue.opacity(0.045)
    }
}

// MARK: - Notification Appearance

extension NotificationType {

    var icon: String {
        switch self {
        case .announcement:
            return "megaphone.fill"

        case .event:
            return "calendar"

        case .eventCancelled:
            return "calendar.badge.exclamationmark"

        case .safety:
            return "shield.fill"

        case .shift:
            return "person.crop.circle.badge.checkmark"

        case .policy:
            return "doc.text.fill"
        }
    }

    var color: Color {
        switch self {
        case .announcement:
            return .blue

        case .event:
            return .blue

        case .eventCancelled:
            return .red

        case .safety:
            return .orange

        case .shift:
            return .green

        case .policy:
            return .purple
        }
    }
}

// MARK: - Dummy Data

extension AppNotification {

    static let dummyData: [AppNotification] = [
        AppNotification(
            id: UUID().uuidString,
            type: .eventCancelled,
            title: "Event Cancelled",
            message: "Saturday’s employee training was cancelled due to weather.",
            createdAt: Date().addingTimeInterval(-900),
            imageURL: nil,
            isRead: false,
            isUrgent: true
        ),

        AppNotification(
            id: UUID().uuidString,
            type: .announcement,
            title: "Company Announcement",
            message: "We’re updating our employee attendance policy beginning next month.",
            createdAt: Date().addingTimeInterval(-3_600),
            imageURL: nil,
            isRead: false,
            isUrgent: false
        ),

        AppNotification(
            id: UUID().uuidString,
            type: .safety,
            title: "Safety Meeting",
            message: "The monthly safety meeting will take place tomorrow at 10:00 AM.",
            createdAt: Date().addingTimeInterval(-7_200),
            imageURL: nil,
            isRead: false,
            isUrgent: false
        ),

        AppNotification(
            id: UUID().uuidString,
            type: .shift,
            title: "New Shift Assigned",
            message: "You’ve been assigned to the morning shift on Tuesday from 8:00 AM to 4:00 PM.",
            createdAt: Date().addingTimeInterval(-86_400),
            imageURL: nil,
            isRead: true,
            isUrgent: false
        ),

        AppNotification(
            id: UUID().uuidString,
            type: .policy,
            title: "Policy Updated",
            message: "The company vacation policy has been updated. Tap to review the changes.",
            createdAt: Date().addingTimeInterval(-172_800),
            imageURL: nil,
            isRead: true,
            isUrgent: false
        ),

        AppNotification(
            id: UUID().uuidString,
            type: .event,
            title: "Employee Appreciation Day",
            message: "Join us Friday at 1:00 PM for food, games, and employee recognition.",
            createdAt: Date().addingTimeInterval(-259_200),
            imageURL: nil,
            isRead: true,
            isUrgent: false
        )
    ]
}

// MARK: - Preview

#Preview {
    NavigationStack {
        NotificationsView()
    }
}
