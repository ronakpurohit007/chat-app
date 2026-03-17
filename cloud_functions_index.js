const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

exports.sendNotificationOnMessage = functions.firestore
  .document("chatRooms/{roomId}/messages/{messageId}")
  .onCreate(async (snapshot, context) => {
    try {
      const messageData = snapshot.data();
      const senderId = messageData.senderId;
      const senderName = messageData.senderName;
      const content = messageData.content;
      // You must add receiverId to messages on creation, or parse it from roomId
      const roomId = context.params.roomId;

      // Extract receiverId from roomId (since our room IDs are 'uid1_uid2')
      const memberIds = roomId.split("_");
      const receiverId = memberIds.find((id) => id !== senderId);

      if (!receiverId) return null;

      // Get receiver's FCM token from 'users' collection
      const userDoc = await admin.firestore().collection("users").doc(receiverId).get();
      const userData = userDoc.data();

      if (!userData || !userData.fcmToken) {
        console.log(`User ${receiverId} has no fcmToken - skipping notification.`);
        return null; // device has no token
      }

      // Send Firebase Cloud Messaging
      const payload = {
        notification: {
          title: senderName || "New Message",
          body: messageData.type === "image" ? "📷 Image" : content,
        },
        data: {
          click_action: "FLUTTER_NOTIFICATION_CLICK",
          roomId: roomId,
        },
      };

      await admin.messaging().sendToDevice(userData.fcmToken, payload);
      console.log(`Successfully sent message to ${receiverId}`);
      return null;
    } catch (error) {
      console.error("Error sending notification:", error);
      return null;
    }
  });
