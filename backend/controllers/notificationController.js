const Notification = require("../models/Notification");
const ReturnPolicy = require("../models/ReturnPolicy");
const Warranty = require("../models/Warranty");
const Payment = require("../models/Payment");
const User = require("../models/User");

const { getReturnSuggestion } = require("./returnPolicyController");
const { getWarrantySuggestion } = require("./warrantyController");
const { buildPaymentSummary } = require("./paymentController");
const sendEmail = require("../utils/sendEmail");

// Helper: avoid creating duplicate unread notifications for the same event today
const createIfNotExists = async ({ userId, productId, type, title, message }) => {
    const startOfDay = new Date();
    startOfDay.setHours(0, 0, 0, 0);

    const existing = await Notification.findOne({
        user: userId,
        product: productId,
        type,
        createdAt: { $gte: startOfDay }
    });

    if (existing) return null;

    return await Notification.create({
        user: userId,
        product: productId,
        type,
        title,
        message
    });
};

// Core reminder checker (used by both cron job and manual test route)
const generateRemindersForUser = async (userId) => {
    const user = await User.findById(userId);
    if (!user || !user.isActive) return [];

    const created = [];

    const [policies, warranties, payments] = await Promise.all([
        ReturnPolicy.find({ user: userId }).populate("product", "productName"),
        Warranty.find({ user: userId }).populate("product", "productName"),
        Payment.find({ user: userId }).populate("product", "productName")
    ]);

    // 1. Return deadline reminders
    for (const policy of policies) {
        const result = getReturnSuggestion(policy);
        if (result.status === "expiring_soon" || result.status === "expiring_today") {
            const name = policy.product?.productName || "Product";
            const notif = await createIfNotExists({
                userId,
                productId: policy.product?._id,
                type: "return_deadline",
                title: `Return Deadline: ${name}`,
                message: result.suggestion
            });
            if (notif) created.push(notif);
        }
    }

    // 2. Warranty expiry reminders
    for (const warranty of warranties) {
        const result = getWarrantySuggestion(warranty);
        if (result.status === "expiring_soon" || result.status === "expiring_this_month") {
            const name = warranty.product?.productName || "Product";
            const notif = await createIfNotExists({
                userId,
                productId: warranty.product?._id,
                type: "warranty_expiring",
                title: `Warranty Expiring: ${name}`,
                message: result.suggestion
            });
            if (notif) created.push(notif);
        }
    }

    // 3. Overdue EMI reminders
    for (const payment of payments) {
        if (payment.paymentMethod === "full_payment") continue;
        const summary = buildPaymentSummary(payment);
        if (summary.overdueCount > 0) {
            const name = payment.product?.productName || "Product";
            const notif = await createIfNotExists({
                userId,
                productId: payment.product?._id,
                type: "emi_overdue",
                title: `Overdue EMI: ${name}`,
                message: `You have ${summary.overdueCount} overdue EMI instalment(s) for ${name}.`
            });
            if (notif) created.push(notif);
        }
    }

    // Optionally send one summary email if new notifications were created
    if (created.length > 0 && user.email) {
        const emailBody = created
            .map((n) => `• ${n.title}: ${n.message}`)
            .join("\n");

        await sendEmail({
            to: user.email,
            subject: `ClaimBack: ${created.length} New Reminder(s)`,
            text: `Hi ${user.fullName},\n\nHere are your latest ClaimBack reminders:\n\n${emailBody}\n\nLog in to ClaimBack to view details.`
        }).catch((err) => console.error("Email send error:", err.message));
    }

    return created;
};

// 1. Get all notifications for the logged-in user
const getNotifications = async (req, res) => {
    try {
        const notifications = await Notification.find({ user: req.user._id })
            .populate("product", "productName")
            .sort({ createdAt: -1 });

        const unreadCount = notifications.filter((n) => !n.isRead).length;

        return res.status(200).json({
            success: true,
            unreadCount,
            count: notifications.length,
            notifications
        });
    } catch (error) {
        console.error("Get notifications error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch notifications"
        });
    }
};

// 2. Mark a single notification as read
const markAsRead = async (req, res) => {
    try {
        const notification = await Notification.findOneAndUpdate(
            { _id: req.params.id, user: req.user._id },
            { isRead: true },
            { new: true }
        );

        if (!notification) {
            return res.status(404).json({
                success: false,
                message: "Notification not found"
            });
        }

        return res.status(200).json({
            success: true,
            message: "Marked as read",
            notification
        });
    } catch (error) {
        console.error("Mark as read error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to update notification"
        });
    }
};

// 3. Mark all notifications as read
const markAllAsRead = async (req, res) => {
    try {
        await Notification.updateMany(
            { user: req.user._id, isRead: false },
            { isRead: true }
        );

        return res.status(200).json({
            success: true,
            message: "All notifications marked as read"
        });
    } catch (error) {
        console.error("Mark all read error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to update notifications"
        });
    }
};

// 4. Delete a notification
const deleteNotification = async (req, res) => {
    try {
        const notification = await Notification.findOneAndDelete({
            _id: req.params.id,
            user: req.user._id
        });

        if (!notification) {
            return res.status(404).json({
                success: false,
                message: "Notification not found"
            });
        }

        return res.status(200).json({
            success: true,
            message: "Notification deleted"
        });
    } catch (error) {
        console.error("Delete notification error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to delete notification"
        });
    }
};

// 5. Manually trigger reminder check for the logged-in user (great for Postman testing!)
const triggerReminderCheck = async (req, res) => {
    try {
        const created = await generateRemindersForUser(req.user._id);
        return res.status(200).json({
            success: true,
            message: `Reminder check complete. ${created.length} new notification(s) created.`,
            notifications: created
        });
    } catch (error) {
        console.error("Trigger reminder error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to run reminder check"
        });
    }
};

module.exports = {
    getNotifications,
    markAsRead,
    markAllAsRead,
    deleteNotification,
    triggerReminderCheck,
    generateRemindersForUser
};