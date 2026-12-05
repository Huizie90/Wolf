// Gebruik: node scripts/set-moderator.mjs beheerder@example.nl
// Vereist: GOOGLE_APPLICATION_CREDENTIALS wijst naar een service-account JSON
// (Firebase Console > Projectinstellingen > Serviceaccounts). Bewaar die NOOIT in git.
// Maak de beheerder eerst aan in Authentication > Users (Email/Password).
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

const email = process.argv[2];
if (!email) { console.error('Geef een e-mailadres op.'); process.exit(1); }
initializeApp({ credential: applicationDefault() });
const user = await getAuth().getUserByEmail(email);
await getAuth().setCustomUserClaims(user.uid, { moderator: true });
console.log(`${email} is nu moderator. Laat de gebruiker opnieuw inloggen.`);
