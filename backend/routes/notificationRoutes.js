const express = require("express");
const router = express.Router();

const protect = require("../middleware/authMiddleware");
const {
    getNotifications,
    markAsRead,
    markAllAsRead,
    deleteNotification,
    triggerReminderCheck
} = require("../controllers/notificationController");

router.use(protect);

router.get("/", getNotifications);
router.post("/check-reminders", triggerReminderCheck);
router.put("/read-all", markAllAsRead);
router.put("/:id/read", markAsRead);
router.delete("/:id", deleteNotification);

module.exports = router;