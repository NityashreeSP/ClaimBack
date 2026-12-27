
const express = require("express");

const router = express.Router();

const {
    registerUser,
    loginUser,
    getMe
} = require("../controllers/authController");

const validate = require("../middleware/validate");
const protect = require("../middleware/authMiddleware");

const {
    registerSchema,
    loginSchema
} = require("../validators/authValidator");

// Registration API
router.post("/register", validate(registerSchema), registerUser);

// Login API
router.post("/login", validate(loginSchema), loginUser);

// Get currently logged-in user
router.get("/me", protect, getMe);

module.exports = router;
