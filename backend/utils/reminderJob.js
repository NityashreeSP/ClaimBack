const cron = require("node-cron");
const User = require("../models/User");
const { generateRemindersForUser } = require("../controllers/notificationController");

const startReminderJob = () => {
    // Runs every day at 9:00 AM
    cron.schedule("0 9 * * *", async () => {
        console.log("Running daily ClaimBack reminder job...");
        try {
            const users = await User.find({ isActive: true }).select("_id");
            for (const user of users) {
                await generateRemindersForUser(user._id);
            }
            console.log("Daily reminder job completed.");
        } catch (error) {
            console.error("Reminder job error:", error.message);
        }
    });
};

module.exports = startReminderJob;