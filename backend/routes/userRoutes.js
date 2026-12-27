const express = require("express");
const router = express.Router();

const protect = require("../middleware/authMiddleware");
const {
    getUserProfile,
    updateUserProfile,
    changePassword
} = require("../controllers/userController");

// All routes below require a valid JWT token
router.get("/profile", protect, getUserProfile);
router.put("/profile", protect, updateUserProfile);
router.put("/change-password", protect, changePassword);

module.exports = router;