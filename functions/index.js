const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

const labels = { picked: 'Picked Up', on_the_way: 'On the Way', arrived: 'Arrived' };

// Runs every time a shipment document changes.
exports.notifyStatusChange = onDocumentUpdated('shipments/{id}', async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before.status === after.status) return; // status didn't change

  const user = await getFirestore().doc(`users/${after.customerId}`).get();
  const token = user.get('fcmToken');
  if (!token) return; // customer hasn't enabled notifications

  await getMessaging().send({
    token,
    notification: {
      title: `Shipment ${event.params.id}`,
      body: `Status: ${labels[after.status] || after.status}`,
    },
    data: { shipmentId: event.params.id },
  });
});
