const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");

admin.initializeApp();

const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: "roomsyncsystem@gmail.com",
    pass: "YOUR_APP_PASSWORD"
  }
});

exports.scheduleReminder = functions.pubsub
  .schedule("every day 08:00")
  .timeZone("Asia/Manila")
  .onRun(async () => {

    const db = admin.firestore();

    const tomorrow = new Date();
    tomorrow.setDate(tomorrow.getDate() + 1);

    const tomorrowDate =
      tomorrow.getFullYear() +
      "-" +
      String(tomorrow.getMonth() + 1).padStart(2, "0") +
      "-" +
      String(tomorrow.getDate()).padStart(2, "0");

    const schedules = await db
      .collection("schedules")
      .where("date", "==", tomorrowDate)
      .get();

    for (const doc of schedules.docs) {
      const sched = doc.data();

      const teacherDoc = await db
        .collection("teachers")
        .doc(sched.teacherId)
        .get();

      const teacher = teacherDoc.data();

      const mailOptions = {
        from: "RoomSync <roomsyncsystem@gmail.com>",
        to: teacher.email,
        subject: "RoomSync Schedule Reminder",
        text: `
Hello ${teacher.name},

Reminder: You have a class tomorrow.

Subject: ${sched.subject}
Room: ${sched.room}
Time: ${sched.startTime} - ${sched.endTime}

Please be prepared.

RoomSync System
`
      };

      await transporter.sendMail(mailOptions);
    }

    console.log("Schedule reminders sent.");
  });