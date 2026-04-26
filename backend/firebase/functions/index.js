const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();


// 🔴 OXYGEN ALERT
exports.oxygenAlert = functions.firestore
  .document("hospitals/{id}")
  .onWrite((change, context) => {

    const data = change.after.data();
    if (!data) return null;

    if (data.oxygen_available < 3) {
      return db.collection("alerts").add({
        type: "OXYGEN_LOW",
        hospital: data.name,
        message: "Low Oxygen in " + data.name,
        timestamp: Date.now()
      });
    }

    return null;
  });


// 🏥 LOAD BALANCING
exports.loadBalancer = functions.firestore
  .document("hospitals/{id}")
  .onWrite((change, context) => {

    const data = change.after.data();
    if (!data) return null;

    const icuUsed = data.icu_used || 0;
    const icuTotal = data.icu_total || 1;

    const load = icuUsed / icuTotal;

    if (load > 0.8) {
      return db.collection("alerts").add({
        type: "OVERLOADED",
        hospital: data.name,
        message: "ICU Overloaded at " + data.name,
        timestamp: Date.now()
      });
    }

    return null;
  });