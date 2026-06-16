// Firebase Cloud Messaging Service Worker
// Required for web push notifications via FCM

importScripts("https://www.gstatic.com/firebasejs/10.12.0/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.12.0/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyA1-knwCOVBg3scCx4WggV5dNJkkG8GQMs",
  authDomain: "jomtravel.firebaseapp.com",
  projectId: "jomtravel",
  storageBucket: "jomtravel.firebasestorage.app",
  messagingSenderId: "964815772839",
  appId: "1:964815772839:web:f74d2ac28b99298a220f82",
});

const messaging = firebase.messaging();

// Handle background messages (app not in foreground)
messaging.onBackgroundMessage((payload) => {
  console.log("[SW] Background message received:", payload);

  const { title, body } = payload.notification ?? {};
  if (!title) return;

  self.registration.showNotification(title, {
    body: body ?? "",
    icon: "/icons/Icon-192.png",
  });
});
