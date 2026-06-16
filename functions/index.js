const { onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

/**
 * Triggers when a business document's `status` field changes.
 * Sends an FCM push notification to the business owner if they
 * have a saved FCM token.
 */
exports.notifyBusinessStatusChange = onDocumentUpdated(
  "businesses/{docId}",
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();

    // Only act when status actually changed
    if (before.status === after.status) return null;

    const newStatus = after.status; // 'approved' | 'rejected'
    if (newStatus !== "approved" && newStatus !== "rejected") return null;

    const ownerId = after.ownerId;
    if (!ownerId) return null;

    // Look up the owner's FCM token
    const userSnap = await getFirestore()
      .collection("users")
      .doc(ownerId)
      .get();

    const fcmToken = userSnap.data()?.fcmToken;
    if (!fcmToken) {
      console.log(`No FCM token for owner ${ownerId} — skipping notification`);
      return null;
    }

    const businessName = after.businessName ?? "Your business";
    const rejectionReason = after.rejectionReason ?? "";

    const title =
      newStatus === "approved"
        ? "🎉 Registration Approved!"
        : "Registration Rejected";

    const body =
      newStatus === "approved"
        ? `${businessName} has been approved. You can now manage your listing.`
        : `${businessName} was rejected. Reason: ${rejectionReason}`;

    const message = {
      token: fcmToken,
      notification: { title, body },
      data: {
        type: "business_status",
        status: newStatus,
        businessId: event.params.docId,
      },
      android: { priority: "high" },
      apns: { payload: { aps: { sound: "default" } } },
    };

    try {
      const response = await getMessaging().send(message);
      console.log(`FCM sent to ${ownerId}: ${response}`);
    } catch (err) {
      console.error("FCM send error:", err);
    }

    return null;
  }
);
