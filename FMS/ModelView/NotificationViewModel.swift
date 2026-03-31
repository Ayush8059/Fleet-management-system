//
//  NotificationViewModel.swift
//  FMS
//
//  ViewModel for managing in-app notifications across all roles.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

class NotificationViewModel: ObservableObject {
    @Published var notifications: [NotificationItem] = []
    @Published var unreadCount: Int = 0
    
    private let db = Firestore.firestore()
    private var notificationsListener: ListenerRegistration?
    
    // MARK: - Fetch Notifications for Current User
    
    func fetchNotifications(forRole role: String, userID: String) {
        notificationsListener?.remove()

        var query: Query = db.collection("notifications")
            .whereField("recipientRole", isEqualTo: role)
            .order(by: "createdAt", descending: true)
            .limit(to: 15)

        if !userID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            query = query.whereField("recipientID", in: [userID, ""])
        }

        notificationsListener = query.addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if error != nil {
                    // print("❌ Error fetching notifications: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                DispatchQueue.main.async {
                    let fetchedNotifications = documents.compactMap { doc -> NotificationItem? in
                        let data = doc.data()
                        
                        guard let typeString = data["type"] as? String,
                              let type = NotificationType(rawValue: typeString) else {
                            return nil
                        }
                        
                        let createdAt: Date
                        if let timestamp = data["createdAt"] as? Timestamp {
                            createdAt = timestamp.dateValue()
                        } else {
                            createdAt = Date()
                        }
                        
                        return NotificationItem(
                            id: doc.documentID,
                            type: type,
                            title: data["title"] as? String ?? "",
                            message: data["message"] as? String ?? "",
                            recipientRole: data["recipientRole"] as? String ?? "",
                            recipientID: data["recipientID"] as? String ?? "",
                            relatedID: data["relatedID"] as? String ?? "",
                            isRead: data["isRead"] as? Bool ?? false,
                            createdAt: createdAt
                        )
                    }
                    
                    self.notifications = fetchedNotifications.sorted(by: { $0.createdAt > $1.createdAt })
                    self.unreadCount = self.notifications.filter { !$0.isRead }.count
                }
            }
    }

    func stopNotificationsListener() {
        notificationsListener?.remove()
        notificationsListener = nil
    }
    
    // MARK: - Create Notification
    
    static func sendNotification(
        type: NotificationType,
        title: String,
        message: String,
        recipientRole: String,
        recipientID: String = "",
        relatedID: String = ""
    ) {
        let db = Firestore.firestore()
        let notifData: [String: Any] = [
            "type": type.rawValue,
            "title": title,
            "message": message,
            "recipientRole": recipientRole,
            "recipientID": recipientID,
            "relatedID": relatedID,
            "isRead": false,
            "createdAt": Timestamp()
        ]
        
        db.collection("notifications").addDocument(data: notifData) { error in
            if error != nil {
                // print("❌ Notification save error: \(error.localizedDescription)")
            } else {
                // print("✅ Notification sent: \(type.rawValue)")
            }
        }
    }
    
    // MARK: - Mark as Read
    
    func markAsRead(_ notification: NotificationItem) {
        db.collection("notifications").document(notification.id).updateData([
            "isRead": true
        ]) { error in
            if error != nil {
                // print("❌ Error marking notification read: \(error.localizedDescription)")
            }
        }
        
        if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
            DispatchQueue.main.async {
                self.notifications[index].isRead = true
                self.unreadCount = self.notifications.filter { !$0.isRead }.count
            }
        }
    }
    
    // MARK: - Mark All as Read
    
    func markAllAsRead() {
        let batch = db.batch()
        for notif in notifications where !notif.isRead {
            let ref = db.collection("notifications").document(notif.id)
            batch.updateData(["isRead": true], forDocument: ref)
        }
        batch.commit { [weak self] error in
            if error != nil {
                // print("❌ Error marking all notifications read: \(error.localizedDescription)")
            } else {
                DispatchQueue.main.async {
                    for i in self?.notifications.indices ?? 0..<0 {
                        self?.notifications[i].isRead = true
                    }
                    self?.unreadCount = 0
                }
            }
        }
    }

    deinit {
        notificationsListener?.remove()
    }
}
