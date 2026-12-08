import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { initializeApp } from "firebase-admin/app";
import { getFirestore, Timestamp } from "firebase-admin/firestore";

initializeApp();
const db = getFirestore();

/**
 * Alleen een geautoriseerde moderator mag status op 'approved' zetten.
 * We plannen publicatie 30 minuten na het goedkeurmoment.
 */
const VISIBLE_HOURS = 3; // zo lang blijft een melding op de kaart

export const scheduleApprovedReport = onDocumentUpdated(
  "reports/{reportId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;
    if (before.status === "approved" || after.status !== "approved") return;

    const publishAt = Timestamp.fromMillis(Date.now() + 30 * 60 * 1000);
    await event.data!.after.ref.update({
      publishAt,
      approvedAt: Timestamp.now(),
    });
  }
);

/**
 * Publiceer goedgekeurde meldingen zodra hun wachttijd voorbij is.
 * De kaart krijgt alleen afgeronde/coarsened coördinaten; exacte GPS blijft privé.
 */
export const publishDueReports = onSchedule("every 1 minutes", async () => {
  const now = Timestamp.now();
  const due = await db.collection("reports")
    .where("status", "==", "approved")
    .where("publishAt", "<=", now)
    .limit(100)
    .get();

  const batch = db.batch();
  for (const doc of due.docs) {
    const d = doc.data();
    if (typeof d.latitude !== "number" || typeof d.longitude !== "number") continue;

    // Afronden op ongeveer 1 km. Dit is een privacymaatregel, geen exacte afstandsmeting.
    const mapLatitude = Math.round(d.latitude * 100) / 100;
    const mapLongitude = Math.round(d.longitude * 100) / 100;
    const publicRef = db.collection("publicReports").doc(doc.id);

    const expiresAt = Timestamp.fromMillis(now.toMillis() + VISIBLE_HOURS * 60 * 60 * 1000);

    // Live kaart: verdwijnt automatisch na VISIBLE_HOURS.
    batch.set(publicRef, {
      mapLatitude,
      mapLongitude,
      publishedAt: now,
      expiresAt,
      verified: true,
    });
    // Archief: blijft bewaard (datum, tijd en globale plek van de waarneming).
    batch.set(db.collection("sightings").doc(doc.id), {
      mapLatitude,
      mapLongitude,
      sightedAt: d.createdAt ?? now,
      publishedAt: now,
    });
    batch.update(doc.ref, { status: "published", publishedAt: now });
  }
  await batch.commit();
});

/**
 * Haal verlopen meldingen van de live kaart. Het archief (sightings) blijft staan.
 */
export const expireOldReports = onSchedule("every 5 minutes", async () => {
  const expired = await db.collection("publicReports")
    .where("expiresAt", "<=", Timestamp.now())
    .limit(200)
    .get();
  if (expired.empty) return;
  const batch = db.batch();
  expired.docs.forEach((d) => batch.delete(d.ref));
  await batch.commit();
});

// Pushmeldingen zijn bewust nog niet ingeschakeld. Eerst moeten gebruikers
// hun waarschuwingsradius kiezen en moet geohash/radiusselectie getest zijn.
