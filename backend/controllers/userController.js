const User = require("../models/User");

// 1. Get logged-in user's profile
const getUserProfile = async (req, res) => {
    try {
        // req.user is already fetched by the protect middleware
        return res.status(200).json({
            success: true,
            user: {
                id: req.user._id,
                fullName: req.user.fullName,
                email: req.user.email,
                phone: req.user.phone,
                profileImage: req.user.profileImage,
                createdAt: req.user.createdAt
            }
        });
    } catch (error) {
        console.error("Get profile error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch profile"
        });
    }
};

// 2. Update logged-in user's profile
const updateUserProfile = async (req, res) => {
    try {
        const { fullName, phone } = req.body;

        // Only allow updating specific fields (never password, role, or isActive here)
        const user = await User.findById(req.user._id);

        if (!user) {
            return res.status(404).json({
                success: false,
                message: "User not found"
            });
        }

        if (fullName !== undefined) {
            if (fullName.trim().length < 2) {
                return res.status(400).json({
                    success: false,
                    message: "Full name must be at least 2 characters"
                });
            }
            user.fullName = fullName.trim();
        }

        if (phone !== undefined) {
            user.phone = phone.trim() || null;
        }

        await user.save();

        return res.status(200).json({
            success: true,
            message: "Profile updated successfully",
            user: {
                id: user._id,
                fullName: user.fullName,
                email: user.email,
                phone: user.phone,
                profileImage: user.profileImage
            }
        });
    } catch (error) {
        console.error("Update profile error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to update profile"
        });
    }
};

// 3. Change password
const changePassword = async (req, res) => {
    try {
        const { currentPassword, newPassword } = req.body;

        if (!currentPassword || !newPassword) {
            return res.status(400).json({
                success: false,
                message: "Both current password and new password are required"
            });
        }

        if (newPassword.length < 8) {
            return res.status(400).json({
                success: false,
                message: "New password must be at least 8 characters"
            });
        }

        // Explicitly select password because User model sets select: false
        const user = await User.findById(req.user._id).select("+password");

        const isMatch = await user.comparePassword(currentPassword);
        if (!isMatch) {
            return res.status(401).json({
                success: false,
                message: "Current password is incorrect"
            });
        }

        // Setting user.password triggers your pre("save") bcrypt hook automatically
        user.password = newPassword;
        await user.save();

        return res.status(200).json({
            success: true,
            message: "Password changed successfully"
        });
    } catch (error) {
        console.error("Change password error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to change password"
        });
    }
};

module.exports = {
    getUserProfile,
    updateUserProfile,
    changePassword
};