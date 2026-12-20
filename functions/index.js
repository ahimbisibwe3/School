const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();

// Notifies students of new content.
exports.onContentUploaded = functions.firestore
  .document('content_items/{itemId}')
  .onCreate(async (snap, context) => {
    const contentItem = snap.data();
    const subjectId = contentItem.subjectId;

    if (!subjectId) {
      console.error('onContentUploaded: missing subjectId on content item', snap.id);
      return null;
    }

    // --- 1. Resolve the Subject to get its academic scope ---
    let subjectDoc;
    try {
      subjectDoc = await db.collection('subjects').doc(subjectId).get();
    } catch (err) {
      console.error('onContentUploaded: failed to fetch subject', subjectId, err);
      return null;
    }

    if (!subjectDoc.exists) {
      console.error('onContentUploaded: subject not found', subjectId);
      return null;
    }

    const subject = subjectDoc.data();
    const { programType, year, semester, name: subjectName } = subject;

    if (!programType || year == null || semester == null) {
      console.error(
        'onContentUploaded: subject missing scope fields',
        subjectId,
        { programType, year, semester }
      );
      return null;
    }

    // --- 2. Find all students scoped to this subject ---
    let studentSnapshots;
    try {
      studentSnapshots = await db
        .collection('students')
        .where('programType', '==', programType)
        .where('year', '==', year)
        .where('semester', '==', semester)
        .where('status', '==', 'active') // don't notify suspended/terminated students
        .get();
    } catch (err) {
      console.error('onContentUploaded: failed to query students', err);
      return null;
    }

    if (studentSnapshots.empty) {
      console.log(
        'onContentUploaded: no active students found for scope',
        { programType, year, semester }
      );
      return null;
    }

    const studentCount = studentSnapshots.size;
    console.log(
      `onContentUploaded: found ${studentCount} student(s) for ` +
        `${programType} Y${year} S${semester}`
    );

    // --- 3. Build the notification payload ---
    const contentTypeName = contentItem.description ?? contentItem.fileName;
    const title = `New ${subjectName ?? 'content'} uploaded`;
    const body = contentTypeName
      ? `"${contentTypeName}" has been added to ${subjectName ?? 'your subject'}.`
      : `New content has been added to ${subjectName ?? 'your subject'}.`;

    // data payload: carries enough context for the Flutter app to
    // navigate directly to the relevant subject when the student taps
    // the notification (see NotificationService.onMessageOpenedApp).
    const dataPayload = {
      subjectId: subjectId,
      contentItemId: snap.id,
      click_action: 'FLUTTER_NOTIFICATION_CLICK',
    };

    // --- 4. Send to each student's registered devices ---
    const sendPromises = [];

    for (const studentDoc of studentSnapshots.docs) {
      const studentId = studentDoc.id;

      // Read the student's device tokens from the separate
      // student_devices collection.
      let deviceDoc;
      try {
        deviceDoc = await db.collection('student_devices').doc(studentId).get();
      } catch (err) {
        console.error(
          `onContentUploaded: failed to fetch device tokens for student ${studentId}`,
          err
        );
        continue;
      }

      if (!deviceDoc.exists) {
        // Student has never opened the app on any device — no token
        // to send to. This is normal for newly admitted students.
        continue;
      }

      const tokens = deviceDoc.data().tokens;
      if (!tokens || !Array.isArray(tokens) || tokens.length === 0) {
        continue;
      }

      // Send one message per token. At scale, use sendMulticast()
      // with up to 500 tokens per call instead.
      for (const token of tokens) {
        sendPromises.push(
          messaging
            .send({
              token: token,
              notification: { title, body },
              data: dataPayload,
              android: {
                priority: 'high',
                notification: {
                  channelId: 'content_uploads',
                  sound: 'default',
                },
              },
              apns: {
                payload: {
                  aps: {
                    sound: 'default',
                    badge: 1,
                  },
                },
              },
            })
            .then(() => {
              console.log(`Notification sent to student ${studentId}`);
            })
            .catch((err) => {
              // Individual send failures (invalid token, device
              // unregistered, etc.) are logged but don't fail the
              // function. The Firebase Admin SDK will return specific
              // error codes like 'messaging/registration-token-not-
              // registered' — in production, you'd want to clean up
              // stale tokens here.
              console.error(
                `Failed to send notification to student ${studentId}`,
                err.code ?? err.message
              );
            })
        );
      }
    }

    if (sendPromises.length === 0) {
      console.log(
        'onContentUploaded: no device tokens to send to — ' +
          'students exist but none have registered devices yet'
      );
      return null;
    }

    // Wait for all sends to settle. Individual failures are caught
    // inside each promise's .catch() above, so Promise.all will never
    // reject here even if some sends fail.
    await Promise.all(sendPromises);

    console.log(
      `onContentUploaded: finished — ${sendPromises.length} notification(s) ` +
        `attempted for ${studentCount} student(s)`
    );

    return null;
  });
