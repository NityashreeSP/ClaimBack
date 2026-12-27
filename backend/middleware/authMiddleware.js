
const jwt = require("jsonwebtoken");
const User = require("../models/User");

const protect = async (req, res, next) => {
    try {
        let token;

        // 1. Get token from Authorization header
        console.log("Authorization Header:", req.headers.authorization);

        if (
            req.headers.authorization &&
            req.headers.authorization.startsWith("Bearer ")
        ) {
            token = req.headers.authorization.split(" ")[1];
        }

        if (!token) {
            return res.status(401).json({
                success: false,
                message: "Not authorized. Please login first."
            });
        }

        console.log("Token received successfully");

        // 2. Verify JWT token
        const decoded = jwt.verify(token, process.env.JWT_SECRET);

        console.log("JWT verified successfully");

        // 3. Find the user associated with the token
        const user = await User.findById(decoded.userId);

        console.log("User found:", user ? "Yes" : "No");

        if (!user || !user.isActive) {
            return res.status(401).json({
                success: false,
                message: "User not found or account is inactive"
            });
        }

        // 4. Attach user information to request
        req.user = user;

        // 5. Continue to the next middleware/controller
        next();

    } catch (error) {
        console.error("Authentication error:", error.message);

        if (error.name === "TokenExpiredError") {
            return res.status(401).json({
                success: false,
                message: "Session expired. Please login again."
            });
        }

        if (
            error.name === "JsonWebTokenError" ||
            error.name === "NotBeforeError"
        ) {
            return res.status(401).json({
                success: false,
                message: "Invalid authentication token"
            });
        }

        return res.status(500).json({
            success: false,
            message: "Authentication failed"
        });
    }
};

module.exports = protect;
