const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

// Trigger when a new notification document is created
exports.sendBreachNotification = functions.firestore
    .document("users/{userId}/notifications/{notificationId}")
    .onCreate(async (snap, context) => {
      const notificationData = snap.data();
      const userId = context.params.userId;

      try {
        // Get the user's FCM token
        const userDoc = await admin.firestore()
            .collection("users")
            .doc(userId)
            .get();

        const userData = userDoc.data();
        const fcmToken = userData ? userData.fcmToken : null;

        if (!fcmToken) {
          console.log("No FCM token found for user:", userId);
          return null;
        }

        // Prepare the notification message
        const message = {
          notification: {
            title: notificationData.title || "⚠️ Data Breach Alert",
            body: notificationData.body ||
              "Your email was found in a data breach",
          },
          data: {
            email: notificationData.email || "",
            breachCount: String(notificationData.breachCount || 0),
            type: notificationData.type || "breach_alert",
            timestamp: new Date().toISOString(),
          },
          android: {
            priority: "high",
            notification: {
              channelId: "breach_alerts",
              sound: "default",
              color: "#ff0000",
              priority: "high",
            },
          },
          token: fcmToken,
        };

        // Send the notification
        const response = await admin.messaging().send(message);
        console.log("Successfully sent notification:", response);

        // Update the notification document with sent status
        await snap.ref.update({
          sent: true,
          sentAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        return response;
      } catch (error) {
        console.error("Error sending notification:", error);

        // Mark notification as failed
        await snap.ref.update({
          sent: false,
          error: error.message,
        });

        return null;
      }
    });

// Optional: Clean up old notifications
exports.cleanupOldNotifications = functions.pubsub
    .schedule("every 24 hours")
    .onRun(async (context) => {
      const thirtyDaysAgo = new Date();
      thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

      const usersSnapshot = await admin.firestore()
          .collection("users").get();

      for (const userDoc of usersSnapshot.docs) {
        const notificationsRef = userDoc.ref.collection("notifications");
        const oldNotifications = await notificationsRef
            .where("timestamp", "<", thirtyDaysAgo)
            .get();

        const batch = admin.firestore().batch();
        oldNotifications.docs.forEach((doc) => {
          batch.delete(doc.ref);
        });

        await batch.commit();
        console.log("Cleaned up notifications for user:", userDoc.id);
      }

      return null;
    });
